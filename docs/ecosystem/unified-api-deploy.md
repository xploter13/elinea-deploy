# Transição da AI e do Billing no Deploy

Os módulos são ativados por ambiente no `elinea-api`. A AI usa o MySQL da
plataforma com tabelas `ai_`. O Billing usa seu banco dedicado existente.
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
