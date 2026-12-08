# Fase 12 — Publicação independente do Hub e da AI SPA

O build gera uma imagem estática por painel e ambiente. O Nginx
serve o HTML do Nuxt, os assets e as rotas abertas diretamente no navegador.
Cada painel usa seu próprio projeto Compose na rede `elinea-proxy`. O
Traefik identifica o painel pelo host e aplica as regras existentes de TLS,
segurança e compressão.

## Publicar o Hub direto na VPS em homologação

Execute `./scripts/deploy.sh --homologation` no `elinea-deploy`.
O script constrói a imagem do Hub de `develop` junto das demais imagens,
habilita e migra o Core e sobe o Hub no projeto `elinea-hub-homologation`
depois de validar `/api/v1/core/health`. O Compose aguarda a saúde do
Nginx antes de registrar a tag da versão. O endereço é
`https://hub.homolog.elinea.com.br` com o domínio padrão. O valor
`HUB_HOST` em `.env.homologation` permite usar um host existente.
O script usa a mesma origem no CORS, no Site e na configuração do Core.
Confira o DNS e o certificado TLS no host público durante o aceite.

Com `AI_MODULE_ENABLED=false`, o build omite o destino da AI no Hub
e a base do checkout da AI no Site. Mantenha `BILLING_MODULE_ENABLED=false`
enquanto a contratação da AI estiver desativada. O comando
`./scripts/deploy.sh --homologation --stop` desliga os dois projetos
Compose da homologação e preserva os volumes. Consulte o
[README do Deploy](../../README.md#homologação-sob-demanda) para os
pré-requisitos do checkout e configuração.

## Preparar a imagem

No repositório `elinea-deploy`, o workflow manual **Publicar Hub ou painel
da AI** recebe `hub` ou `ai`, o ambiente e uma versão inédita. Ele usa o
`develop` em `homologation` e o `master` em `production`. O checkout inclui
o painel escolhido, o SDK, o UI e o Deploy. O remoto da AI mantém o nome
`eliena-ai-spa`. O workflow usa `REPOSITORIES_TOKEN` para ler os repositórios
e o `GITHUB_TOKEN` do Actions para publicar no GHCR.
Disponibilize o workflow na branch padrão do Deploy para o disparo
manual. A primeira publicação de produção depende da promoção das
revisões dos painéis para `master` nos repositórios correspondentes.

Cadastre os valores públicos em **Settings → Environments** no GitHub,
no ambiente correspondente. As URLs entram no HTML durante a geração
estática. Mudanças de origem exigem uma nova imagem. Guarde as credenciais
de terceiros na API proprietária e as credenciais do registry na máquina
que fará o `pull`.

| Variável | Painel e configuração |
| --- | --- |
| `NUXT_PUBLIC_CORE_API_BASE` | Obrigatória para o Hub. Configure também na AI para login pelo Hub. Use a base HTTPS completa com `/api/v1/core` na API unificada. |
| `NUXT_PUBLIC_AI_API_BASE` | Obrigatória para a AI. Use a base HTTPS completa com `/api/v1/ai` quando o módulo estiver ativo no backend do ambiente. Durante a transição, pode apontar para a base compatível já em operação. |
| `NUXT_PUBLIC_AI_URL` | URL pública da AI usada pelo Hub para abrir workspaces vinculados. |
| `NUXT_PUBLIC_ECOMMERCE_ADMIN_URL` | URL pública atual do Admin usada pelo Hub. |
| `NUXT_PUBLIC_ECOMMERCE_CHECKOUT_URL` | Página de contratação de loja já publicada no Site, incluindo `/e-commerce` se a Fase 11 estiver ativa no ambiente. |
| `NUXT_PUBLIC_SUPPORT_URL` | Destino externo de suporte opcional no Hub. O suporte integrado continua no Core. |
| `NUXT_PUBLIC_CORE_SIGN_ON_ENABLED` | Defina `true` no Hub quando o login único estiver ativo nas APIs e os destinos estiverem configurados. |
| `NUXT_PUBLIC_CORE_SIGN_ON_HUB_ORIGIN` | Origem HTTPS do Hub na AI, sem caminho ou barra final, para troca do código de login único. Pode ficar vazia quando a AI usa acesso direto. |

O resumo do workflow exibe a referência `ghcr.io/...@sha256:...`. Registre
a referência junto da versão e dos endereços públicos de cada painel. A
imagem pode ser usada posteriormente sem depender de uma tag flutuante.

## Preparar DNS, TLS e acesso às APIs

1. Escolha dois hosts exclusivos por ambiente e confira os registros
   atuais. Aponte cada host para o ingresso Traefik do ambiente e confirme
   que ele resolve para a VPS esperada. O Compose usa a regra `Host` com
   prioridade acima do roteamento genérico das lojas e o emissor ACME
   `cloudflare` já configurado no Traefik. Confira a emissão e a validade
   do certificado de cada host e o redirecionamento HTTP para HTTPS.
2. Acrescente as origens HTTPS exatas do Hub e da AI em
   `CORS_ALLOWED_ORIGINS` na API unificada. O Core também recebe a troca
   de código iniciada pela AI. Mantenha as origens dos consumidores
   atuais. Se a AI ainda usar a API independente, confira o CORS nesse
   ingresso. Confirme o preflight de `POST` com `Content-Type` no login e
   o acesso com `Authorization` nas rotas autenticadas. Os painéis usam
   bearer tokens, com cookies omitidos nas chamadas às APIs.
3. Confirme que a base da API da AI escolhida atende o login direto.
   No Core, habilite `CORE_MODULE_ENABLED` e configure `CORE_HUB_URL`
   com a URL do Hub. Para acessar a AI pelo Hub, confirme que a API da AI
   aceita a sessão emitida pelo Core. Ative essas opções quando o módulo
   da AI já atender o ambiente e configure `CORE_SINGLE_SIGN_ON_ENABLED`
   e `CORE_SINGLE_SIGN_ON_AI_ORIGIN`. Mantenha a origem do Admin em
   `CORE_SINGLE_SIGN_ON_ECOMMERCE_ORIGIN`. As origens de troca de código
   devem coincidir com as dos painéis publicados. No Site, use
   `NUXT_PUBLIC_HUB_URL` para direcionar o visitante ao Hub quando o
   novo host estiver validado.
4. Confira worker, scheduler e Redis do backend que atende a AI e os
   serviços Horizon e scheduler da API unificada para as rotinas que
   já operam nela. As SPAs usam somente Nginx. As filas, os webhooks,
   o callback privado do Paperclip e a revisão humana continuam com o
   backend responsável por cada fluxo.

## Publicar e reverter um painel

Crie um arquivo `.env.spa.hub.homologation` a partir de `.env.spa.example`
e preencha `SPA_PROJECT`, `SPA_HOST` e `SPA_IMAGE`. Para a AI, use outro
arquivo com projeto próprio, por exemplo `elinea-ai-homologation`, e a
referência da imagem `elinea-ai-spa`. Use nomes distintos também em
produção. A rede externa `elinea-proxy` precisa existir na máquina de
destino. Execute os comandos no projeto Deploy do ambiente autorizado.

```bash
spa_env=.env.spa.hub.homologation
docker compose --env-file "$spa_env" -f compose.spa.yml config --quiet
docker compose --env-file "$spa_env" -f compose.spa.yml pull spa
docker compose --env-file "$spa_env" -f compose.spa.yml up -d --wait spa
```

Use o arquivo do outro painel para publicá-lo separadamente. Em cada host,
confirme a página inicial e recarregue uma rota interna. No Hub, entre,
selecione a empresa e abra uma solução vinculada. Na AI, entre diretamente
no workspace, acesse campanhas e confirme o acesso pelo Hub quando o login
único estiver ativo. Confirme também o acesso pelos endereços já usados
pelos produtos.

Antes de substituir uma versão, salve o arquivo de configuração vigente
e o digest da última imagem aprovada do painel. Para reverter, restaure o
`SPA_IMAGE` anterior no arquivo correspondente e repita `pull` e `up` só
para aquele projeto. Na primeira publicação, `down` nesse projeto retira
o painel. Se houver ajustes de DNS ou links externos na mesma janela,
guarde os valores anteriores para restaurá-los nesse cenário.

Os projetos Compose das SPAs não possuem volumes de dados ou migrations.
Mantenha os backups e a restauração dos bancos, storage e chaves de
criptografia com a operação das APIs. Mudanças de backend exigem o
procedimento de backup e retorno da API correspondente, incluindo a
preservação dos ambientes legados durante a transição.

## Validação local

- As imagens do Hub e da AI foram construídas com Node 22 e Nginx 1.28,
  em contextos separados com as fontes versionadas de cada painel, SDK
  e UI. A imagem final serviu os arquivos estáticos. Os três testes e
  a checagem de tipos de cada painel passaram.
- O Compose gerou dois projetos com regras `Host` distintas, TLS e
  a rede externa prevista. Em rede local separada, ambos passaram pelo
  healthcheck e pelo `nginx -t`. A troca da referência da imagem e a
  retirada do Hub mantiveram o mesmo contêiner da AI disponível.
- O Chromium conferiu o login direto da AI, a recarga de `/campanhas`,
  o login do Hub, a empresa selecionada, a recarga de `/solucoes` e a
  abertura da AI pelo Hub com troca de código entre origens. As chamadas
  das SPAs usaram respostas simuladas. O Nginx respondeu a uma rota
  dinâmica da AI e retornou 404 para um asset inexistente.
- Na API unificada, nove testes de Core, AI, login único e CORS passaram
  com 123 assertions. Preflights locais confirmaram os cabeçalhos de
  CORS das origens configuradas e a restrição para uma origem ausente.
- O YAML do workflow foi lido e o comando de validação passou em oito
  casos. Os oito testes de infraestrutura passaram. O build do Site
  no Dockerfile compartilhado preservou o 301 de `/precos` e a query.

A auditoria npm registrou oito alertas moderados e um alto na dependência
transitiva `tar` usada no build. As imagens finais contêm os arquivos
estáticos e o Nginx. A revisão das dependências permanece na matriz da
Fase 13.

A integração com `deploy.sh` foi validada localmente com os builds Docker
do Hub, Site e Admin. Um projeto Compose isolado confirmou o healthcheck
do Hub e o desligamento. O Nginx serviu `/`, `/solucoes` e `/ativar-loja`.
Os HTMLs gerados confirmaram a base do Core, o link para o Hub no Site,
a origem de login único no Admin e o checkout da AI desativado. O teste
do script simulou a publicação e o desligamento da homologação com a AI
desativada, e os dry runs confirmaram a seleção de cada ambiente.

O aceite na VPS inclui o DNS, o certificado TLS, o login com a API do
ambiente e a navegação entre o Hub, o Site e o Admin. Para a publicação
independente via GHCR, valide também o workflow e a leitura da imagem
no registry. O aceite da AI fica para a ativação do produto.

## Validação do Hub em homologação

- O DNS do Hub resolveu para a VPS, o certificado foi aceito com
  TLS 1.3 e a entrada HTTP redirecionou com 301 para HTTPS.
- A home, `/solucoes` e `/ativar-loja` responderam 200. Um asset
  inexistente em `/_nuxt/` respondeu 404. No Chromium, abrir e
  recarregar `/solucoes` sem sessão exibiu a tela de login.
- O link **Área do cliente** no Site abriu o Hub. O Core respondeu
  `ok` em `/api/v1/core/health` e aceitou a origem do Hub no
  preflight de login com `Content-Type` e `Authorization`. A origem
  de controle não recebeu permissão de CORS. `/me` sem sessão e uma
  tentativa de login com dados fictícios responderam 401. O painel
  exibiu o erro da API no formulário.
- A tela de login direto do Admin abriu em homologação. O Hub usa
  o Admin desse ambiente como destino e foi publicado com o login
  único desativado.
- O Hub foi publicado sem URL de destino para a AI. Os endpoints de
  saúde da AI e do Billing retornaram 503 e a página da AI no Site
  não apresentou botão de contratação. O aceite da SPA da AI foi
  adiado para a ativação do produto.

Em 08/12/2026, o Chromium confirmou que o Admin preservou e exibiu
duas referências fictícias distintas em `/login?conta=…` e que o
login direto continuou disponível. O aceite do fluxo completo depende
de uma conta de teste do Hub com uma loja vinculada em homologação.

A conta de teste autenticou no Hub e conseguiu abrir a empresa
`Teste Fase 12`. O Core respondeu 200 para a sessão, as empresas e
a consulta de vínculos da empresa 1. A lista veio vazia na primeira
consulta e o painel informou que a empresa não tinha soluções vinculadas.

### Aceite do Hub em homologação

Depois de salvar o vínculo na Gestão, **Minhas soluções** exibiu
**Loja 1** na empresa de teste. No Chromium, o botão **Abrir Elínea
E-commerce** abriu o Admin de homologação em `/login?conta=1`. O
Admin exibiu **Loja vinculada no Hub · 1**, confirmando que recebeu
o mesmo identificador. A abertura usa o login direto do Admin, com o
login único desativado na configuração publicada.

O Hub foi aceito em homologação. Os endpoints de saúde da AI e do
Billing continuam com HTTP 503 e o aceite da SPA da AI fica para
a ativação do produto.
