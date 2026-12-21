# Transição da AI e do Billing no Deploy

Os módulos são ativados por ambiente no `elinea-api`. A AI usa o MySQL da
plataforma com tabelas `ai_`. O Billing usa tabelas `billing_` no MySQL
local. A conexão dedicada em PostgreSQL ou SQLite permanece disponível
durante a transição dos outros ambientes.
API, Horizon e scheduler recebem as mesmas configurações de módulo via
Compose. Os exemplos de ambiente mantêm ambos desativados.

## Preparar os dados

1. Registre os hosts, as imagens e as configurações atuais. Faça backups
   restauráveis do MySQL da plataforma, PostgreSQL da AI, banco dedicado
   do Billing e storage associado. Preserve as chaves da AI, inclusive
   as de rotação, e os segredos de assinatura dos webhooks. Pause as
   escritas nos módulos legados e deixe os workers concluírem as tarefas
   em curso antes da janela de transição.
2. Mantenha `AI_MODULE_ENABLED=false` durante a cópia. Ajuste
   `AI_ENCRYPTION_KEY`, `AI_PREVIOUS_KEYS`, `AI_ENCRYPTION_CIPHER` e
   `AI_SESSION_MINUTES` aos valores usados na origem. Aplique a estrutura
   do destino com `ai:migrate --force`. Depois execute `ai:import-postgres`
   com `AI_SOURCE_DB_URL` apontando para um usuário com leitura dos dados,
   do histórico de migrations e das sequências da origem. O importador
   exige o destino vazio, preserva os identificadores e valida as chaves
   criptografadas. A URL da origem entra apenas no contêiner descartável
   da importação.
3. Para o Billing, configure `BILLING_DB_CONNECTION=pgsql` e os dados da
   conexão existente ou configure `sqlite` com o arquivo original em uma
   área privada do volume `api_storage`, por exemplo
   `/var/www/html/storage/app/private/billing.sqlite`. O arquivo e seu
   diretório precisam ser graváveis pelo PHP. Para copiar uma base SQLite,
   use um backup consistente que inclua as transações do WAL. Com o
   módulo desativado, aplique `billing:migrate --force` e confira os
   pedidos, assinaturas e eventos já processados. Confira o segredo do
   endpoint do Billing e mantenha o webhook do Cashier em `/stripe/webhook`
   com sua própria configuração.

Exemplo de preparação com a imagem local já disponível no projeto Compose
de homologação. Exporte `AI_SOURCE_DB_URL` temporariamente no shell antes
do comando de cópia.

```bash
compose=(docker compose --env-file .env.homologation -p elinea-homologation
  -f compose.yml -f compose.homologation.yml)
"${compose[@]}" up -d --wait mysql redis
"${compose[@]}" run --rm -T -e AI_MODULE_ENABLED=false api php artisan ai:migrate --force
"${compose[@]}" run --rm -T -e AI_MODULE_ENABLED=false -e AI_SOURCE_DB_URL api php artisan ai:import-postgres
unset AI_SOURCE_DB_URL
"${compose[@]}" run --rm -T -e BILLING_MODULE_ENABLED=false api php artisan billing:migrate --force
```

## Ativar a operação e a compatibilidade

Ative `AI_MODULE_ENABLED` e `BILLING_MODULE_ENABLED` só depois de validar
os dados do ambiente. Para provisionamento da AI, use `AI_CORE_PROVISIONING_URL`
com a base `/api/v1/core` e configure `CORE_PROVISIONING_AI_KEY` no backend.
Configure `BILLING_SITE_ORIGIN` com a origem do Site, além do preço e das
credenciais do Billing. O Core pode encaminhar ao Billing independente via
`CORE_BILLING_API_URL` enquanto o módulo local estiver desativado.

As rotas canônicas são `/api/v1/ai` e `/api/v1/billing`. Para manter as
origens existentes no mesmo Traefik, informe `AI_LEGACY_HOST` e
`BILLING_LEGACY_HOST` com os respectivos nomes DNS, sem protocolo e sem
caminho. Acrescente `--legacy-ai` e/ou `--legacy-billing` ao executar o
script. Cada proxy mantém seu contrato em `/api/v1`, encaminha a requisição
ao `api-web` pela rede de backend do próprio ambiente e preserva o corpo
e o cabeçalho de assinatura do webhook. Os
dois hosts devem ser diferentes entre si e exclusivos no ingresso. A
configuração do host e a troca de DNS ou upstream ocorrem na janela do
ambiente correspondente.

Para preservar o Paperclip existente, use `--paperclip` e informe o nome
da rede de orquestração existente em `PAPERCLIP_NETWORK`. O runtime
`paperclip` fica nessa rede com o volume atual. A ponte nova assume o
endereço `paperclip-bridge` depois que a anterior for parada nessa rede.
Ela limita as chamadas que a API pode encaminhar ao runtime e conserva o
callback legado na porta privada `8081`. O Nginx da API e o proxy legado
bloqueiam esse caminho no ingresso público. O callback privado continua
validando o segredo e o agente configurados para o workspace. Para um
bridge gerenciado separadamente, aponte `AI_PAPERCLIP_URL` para ele e use
o listener privado do `api-web` como destino do callback.

```bash
./scripts/deploy.sh --homologation --legacy-ai --legacy-billing --paperclip --dry-run
```

O deploy aplica as migrations dos módulos ativos antes de iniciar a nova
versão. A importação do PostgreSQL da AI é uma etapa explícita do corte.
O script verifica Horizon, a disponibilidade da AI e as rotas de saúde
do Billing e dos proxies selecionados antes de gravar a nova tag no
arquivo do ambiente. Na homologação, acompanhe também o scheduler e
confirme os fluxos com cada origem e ao menos um workspace real de teste.

## Configurar os consumidores

- No Site, use `NUXT_PUBLIC_CORE_API_BASE` e
  `NUXT_PUBLIC_BILLING_API_BASE` para o build local. No workflow
  `Publicar imagens`, configure as variáveis do repositório
  `NUXT_PUBLIC_HML_CORE_API_BASE` e `NUXT_PUBLIC_HML_BILLING_API_BASE`
  para homologação e as equivalentes com `PROD` para produção.
- Na SPA da AI, configure `NUXT_PUBLIC_AI_API_BASE`. Mantenha `CORS_ALLOWED_ORIGINS`
  com as origens atuais do Site e dos painéis. Confira o login direto,
  a abertura pelo Hub, a contratação no Site e o acompanhamento de
  chamados pelos painéis.

## Rollback

Na janela de corte, mantenha uma origem de escrita por módulo. Para voltar
as rotas, pause escritas e filas, restaure o encaminhamento e as imagens
anteriores e pare os proxies que perderam o host. Restaure a configuração
da ponte anterior antes de reabrir os callbacks. Se houve gravações no
MySQL desde a troca da AI, reconcilie-as antes de voltar ao PostgreSQL.
O Billing pode continuar no mesmo banco dedicado se o esquema for
compatível com a versão anterior. Use os backups coordenados quando a
reversão também exigir retorno de esquema ou dados.

## Validação local

- As imagens da API e do Nginx foram construídas. O ensaio usou MySQL
  8.4, PostgreSQL 17 e Redis em um projeto Compose descartável, com
  schemas legados e dados fictícios. O deploy padrão mantém a AI e o
  Billing desativados. Os proxies foram conferidos de forma independente.
- A importação preservou IDs do workspace e do token, a sequência da
  origem, o vínculo no Core e a chave do Google Places criptografada.
  Uma cópia com chave incorreta reverteu as gravações. Uma segunda
  cópia para o destino preenchido foi recusada.
- O Billing conservou o histórico de migration, o pedido e o evento
  Stripe já processado no PostgreSQL. O webhook assinado de teste foi
  aceito nos dois caminhos com deduplicação, enquanto o Cashier rejeitou
  a assinatura destinada ao Billing.
- Passaram 30 verificações HTTP, incluindo autenticação da AI, sessão
  importada, revogação entre endereços, CORS, acesso aos dados de Billing
  e bloqueio público do callback. A ponte do Paperclip encaminhou a
  consulta ao runtime simulado e aceitou o callback privado autenticado
  nos dois caminhos. Horizon iniciou e o scheduler listou as rotinas da AI.
- Passaram 403 testes da API, com 3.540 verificações, e nove testes de
  infraestrutura. O Site gerou o HTML com as duas bases públicas e
  manteve um endereço válido para o sitemap quando a URL é omitida no
  build Docker.

O aceite em homologação precisa conferir os backups reais, o volume de
dados, os endereços com TLS, o Stripe sandbox e o runtime do Paperclip
desse ambiente. A matriz completa continua na Fase 13.

### Transição dos previews locais

O Core e a AI usam `elinea-api` na porta 8000. O
[proxy local](../../docker/nginx/local-api-compat.conf) mantém os
endereços anteriores nas portas 8190 e 8180, inclusive para sessões
autenticadas. O Nginx vincula as portas ao loopback e bloqueia a rota
privada do Paperclip na porta pública da AI.

Foram preservados backups dos dois PostgreSQL legados e um snapshot
das tabelas da AI de destino. O preview com dados contribuiu com um
workspace, um usuário, duas campanhas, três empresas prospectadas,
três leads, uma execução e as configurações de Google Places e Paperclip.
O outro PostgreSQL tinha apenas o histórico de migrations. A cópia
remapeou os IDs que colidiam, manteve o workspace e a sessão existentes
e recriptografou as chaves importadas. A API unificada listou as campanhas
e integrações do workspace e confirmou o acesso às empresas do Core.
O runtime existente do Paperclip reconheceu o agente preservado em
uma consulta autenticada. A ponte privada preserva o endereço
`paperclip-bridge:8081` na rede de orquestração e encaminha o callback
para um pool FastCGI do `elinea-api` por socket Unix. O callback
autenticado de um workspace descartável retornou 204. As portas
públicas retornaram 404 para esse caminho.

Os containers dos backends antigos de Core e AI foram parados e os
clones foram arquivados em `.local-backups`. O proxy atual usa a
configuração guardada junto à cópia local. Os volumes, os PostgreSQL
e os runtimes do Paperclip foram preservados. Para desfazer apenas
a troca de portas, restaure os diretórios aos caminhos originais,
pare `elinea-unified-preview-compat` e reinicie os contêineres
de origem. As tabelas importadas continuam no MySQL. A configuração
local da ponte fica na subpasta `paperclip` do diretório de backup.
Após reiniciar o host, inicie o pool com
`php-fpm8.4 --daemonize --fpm-config <backup>/paperclip/fpm.conf`
antes de reiniciar o container `elinea-unified-paperclip-callback`.

O preview de compra do Site mantém o endereço 8194, encaminhado pelo
mesmo proxy local ao Billing do `elinea-api`. A instalação local do Site
usa a rota canônica `/api/v1/billing`. O Core continua usando o MySQL.

### Recuperação do histórico do Billing

O arquivo original não foi encontrado nos backups locais, nos mounts
dos previews ou entre os arquivos abertos pelo processo antigo. A
consulta ao sandbox Stripe encontrou três checkouts da AI, um pago e
dois expirados, e uma assinatura ativa. O inventário privado ficou em
`.local-backups`. O Stripe preserva as referências dos pedidos e das
sessões. Os IDs numéricos do Core antigo serviram de referência para
reconciliação. O histórico de recebimento de eventos pela API antiga
continua indisponível.

O ensaio com dados fictícios usou a API antiga para criar o esquema
SQLite e gravou um pedido, uma assinatura ativa e um evento com WAL
pendente de checkpoint. O backup consistente abriu no módulo unificado
com a verificação de integridade aprovada. `billing:migrate` reconheceu
o histórico e preservou os registros. Passaram cinco testes de Billing
com 79 verificações, incluindo o checkout simulado, a autorização do
proprietário e a deduplicação dos webhooks.

Uma segunda consulta ao sandbox correlacionou cinco eventos aos três
pedidos. O usuário autorizou a associação do pedido pago e da assinatura
ativa à **Empresa Teste Login Único**. Os identificadores de pedido,
checkout e assinatura foram preservados. Os dois pedidos expirados
ficaram no inventário privado, sem vínculo a empresas. O SQLite dedicado
do Billing fica em `storage/app/private/billing.sqlite`. Três eventos
do pedido pago foram registrados como conciliados a partir do estado
consultado no Stripe.

O teste local confirmou que o proprietário consegue consultar a
assinatura ativa e que uma nova tentativa para a mesma empresa
reutiliza o pedido pago. Uma empresa descartável abriu um novo checkout
real no sandbox. A segunda tentativa reutilizou a sessão. A sessão de
teste foi expirada sem pagamento. O evento de expiração do sandbox foi
reapresentado com uma assinatura local e passou duas vezes pelo webhook
unificado com deduplicação. Os registros descartáveis foram removidos.

Após esses checks, o backend antigo foi desligado e arquivado em
`.local-backups`. O preview confirmou a oferta na porta 8194 e o
proxy preservou os endereços antigos de Core e AI. Para desfazer
apenas a troca de porta, restaure o diretório arquivado e a configuração
anterior do proxy antes de reiniciar o contêiner antigo. A reversão do
Billing também exige uma base local consistente. A assinatura recuperada
foi preservada no SQLite até a mudança para MySQL descrita abaixo.

### Billing no MySQL da plataforma

O Billing local usa `BILLING_DB_CONNECTION=mysql` e herda a conexão
MySQL principal. Deixe os parâmetros dedicados de banco do Billing sem
valor para herdar o banco da plataforma, inclusive `BILLING_DB_PORT`.
As tabelas físicas são `billing_ai_checkouts`, `billing_stripe_events`
e `billing_migrations`.

Para mover uma base SQLite, pause a contratação e as entregas de webhook
durante a cópia. Desative o módulo, faça um backup consistente do SQLite
e configure o destino MySQL. Rode `php artisan billing:migrate --force`
e `php artisan billing:import-sqlite /caminho/privado/backup.sqlite`.
O importador abre o backup em modo de leitura, exige o mesmo histórico
de migrations e importa em uma transação para tabelas vazias. Compare
pedidos, estados das assinaturas e eventos antes de reativar o módulo.
Se já houve novas escritas no MySQL, reconcilie os registros antes de
retornar ao SQLite.

A cópia local preservou o pedido pago da Empresa Teste Login Único,
a assinatura ativa e os três eventos conciliados. A consulta autenticada
reutilizou o pedido pago. Outro checkout real do sandbox foi aberto e
expirado sem pagamento. O evento de expiração reapresentado com
assinatura local foi aceito e deduplicado. O backup SQLite continua
guardado em `.local-backups`.
