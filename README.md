# Deploy Elínea

Deploy de produção permanente e homologação sob demanda para uma VPS Debian 13 com 1 vCPU, 4 GB de RAM e 50 GB. O `scripts/deploy.sh` constrói as imagens na própria VPS a partir dos repositórios locais. Os workflows de publicação no GitHub Container Registry (GHCR) também estão disponíveis.

## Arquivos Compose

- `compose.yml`: serviços compartilhados pelos dois ambientes.
- `compose.production.yml`: adiciona o Traefik, as portas 80/443 e o certificado TLS.
- `compose.homologation.yml`: reduz os limites de CPU e memória da homologação.

Produção e homologação possuem projetos Compose, MySQL, Redis, storage e redes internas independentes. Somente a rede `elinea-proxy` e o Traefik são compartilhados.

## Domínios

Produção:

- `elinea.com.br`: site institucional e compra dos planos
- `api.elinea.com.br`: API Laravel
- `admin.elinea.com.br`: painel do lojista
- `gestao.elinea.com.br`: gestão da plataforma
- `hub.elinea.com.br`: Hub com Core habilitado
- `*.elinea.com.br`: lojas dos tenants

Homologação:

- `homolog.elinea.com.br`: site institucional
- `api.homolog.elinea.com.br`: API Laravel
- `admin.homolog.elinea.com.br`: painel do lojista
- `gestao.homolog.elinea.com.br`: gestão da plataforma
- `hub.homolog.elinea.com.br`: Elínea Hub
- `*.homolog.elinea.com.br`: lojas de teste

No Cloudflare, aponte todos esses nomes e wildcards para o IPv4 da VPS. O Traefik usa DNS-01 com a API da Cloudflare para emitir os certificados wildcard. Mantenha os registros abaixo de `homolog.elinea.com.br` como Somente DNS, salvo se houver cobertura adicional de certificados na borda do Cloudflare. Site, admin e gestão voltam a ser publicados pelos containers da VPS.

## Publicação das imagens

O workflow `.github/workflows/publish-images.yml` baixa os repositórios, gera as seis imagens e publica duas tags para cada imagem:

```text
production
production-2026.09.10-1

homologation
homologation-2026.09.10-1
```

A primeira acompanha a versão atual do ambiente. A segunda é imutável e permite rollback. Para um deploy controlado, altere `IMAGE_TAG` no arquivo do ambiente para a tag imutável.

Pré-requisitos no GitHub:

1. Crie os repositórios privados `xploter13/elinea-deploy` e `xploter13/elinea-site` e envie os respectivos projetos.
2. No repositório `elinea-deploy`, crie o secret `REPOSITORIES_TOKEN` com um fine-grained personal access token que tenha `Contents: Read` nos repositórios `elinea-api`, `elinea-ecommerce-admin`, `elinea-gestao`, `elinea-ecommerce-storefront`, `elinea-sdk`, `elinea-ui` e `elinea-site`.
3. Nas configurações de Actions do `elinea-deploy`, mantenha a permissão de escrita em Packages para o `GITHUB_TOKEN`.
4. Faça merge da versão desejada em `develop` para homologação ou em `master` para produção em cada repositório. O workflow seleciona a branch explicitamente pelo ambiente.
5. Execute manualmente o workflow `Publicar imagens`, selecione `homologation` ou `production` e informe uma versão, como `2026.09.10-1`.

O workflow compila cada frontend com a URL da API correspondente ao ambiente. Nenhum segredo da aplicação é incluído nas imagens.

## Preparação da VPS

1. Instale Docker Engine e o plugin Compose pelo repositório oficial do Docker.
2. Crie 2 GB de swap e habilite o firewall somente para SSH, 80 e 443.
3. Clone o `elinea-deploy` na VPS. Para construir pelo script, mantenha
   os checkouts dos projetos ao lado dele em `/opt/elinea-build` ou no
   diretório informado por `--source-root`.
4. Crie a rede compartilhada:

```bash
docker network create elinea-proxy
```

5. Se for baixar imagens publicadas, autentique a VPS no GHCR usando um
   token com `Packages: Read`.

```bash
echo "$GHCR_TOKEN" | docker login ghcr.io -u xploter13 --password-stdin
```

6. Crie os arquivos de configuração:

```bash
cp .env.example .env.production
cp .env.homologation.example .env.homologation
```

Use senhas, `APP_KEY`, banco, Redis, SMTP, Stripe e tokens diferentes nos dois arquivos. Em homologação, utilize somente chaves de teste do Stripe.

## Primeiro deploy de produção

Leia o [diagnóstico e roteiro de promoção](docs/production.md) antes do corte.
Use o checkout de `elinea-deploy` em `master` e mantenha um checkout separado
em `develop` para homologação. O script atualiza os projetos irmãos.
O próprio Deploy deve estar atualizado antes de executar o script.

```bash
docker compose --env-file .env.production -p elinea-production -f compose.yml -f compose.production.yml config --quiet
./scripts/deploy.sh --production --dry-run
./scripts/deploy.sh --production
```

O dry run apenas imprime o plano. A execução real pede confirmação, constrói
as imagens locais, espera MySQL e Redis, faz backup, migra e verifica os
serviços. Com `HUB_ENABLED=true`, exige o Core e publica o Hub como serviço
`hub` dentro do projeto `elinea-production` (via `compose.hub.yml`). Arquivos antigos sem essa opção mantêm o Hub
fora do script. O workflow GHCR publica o Hub separadamente via
`publish-spa.yml`. Dê ao token de leitura acesso ao `elinea-hub-spa`.

Cadastre o webhook do E-commerce em `https://api.elinea.com.br/stripe/webhook`
e configure `STRIPE_WEBHOOK_SECRET`.

### Volumes de produção

`PRODUCTION_DATA_PREFIX` define o prefixo dos volumes MySQL, Redis e storage.
Sem valor, o Compose usa o nome do projeto como nas instalações existentes.
Os certificados do Traefik continuam no volume original. Escolha um prefixo
exclusivo para uma base nova e preserve esse valor no arquivo de produção.
Alterar o prefixo troca os volumes usados no próximo deploy. O Compose
não copia dados entre eles. Nunca reutilize o prefixo da homologação.

Confira os nomes antes de publicar com
`docker compose --env-file .env.production -p elinea-production -f compose.yml -f compose.production.yml config --format json | python3 -c 'import json,sys; print({k:v["name"] for k,v in json.load(sys.stdin)["volumes"].items()})'`.

## Adminer

O script `./scripts/adminer.sh` automatiza a subida do Adminer, o túnel SSH
e a remoção do container ao pressionar `Ctrl+C` (sem executar `down` no
projeto compartilhado):

```bash
# Produção (abre em http://127.0.0.1:18085)
./scripts/adminer.sh --production --host usuario@vps

# Homologação (abre em http://127.0.0.1:18086)
./scripts/adminer.sh --homologation --host usuario@vps

# Banco local de desenvolvimento (abre em http://127.0.0.1:8085)
./scripts/adminer.sh --local
./scripts/adminer.sh --local --stop
```

Você pode omitir `--host` definindo `ADMINER_SSH_HOST=usuario@vps` ou
configurando um alias `Host elinea-vps` no `~/.ssh/config`. Caso precise
garantir a remoção do container remotamente, use `--stop`.

No login do Adminer, informe servidor `mysql` (ou `host.docker.internal` no
modo local) e as credenciais do banco. O Adminer não recebe senhas pelo
Compose. Para uso manual sem o script:

```bash
db_console() {
  docker compose --env-file .env.production -p elinea-production -f compose.yml -f compose.production.yml -f compose.adminer.yml "$@"
}
db_console up -d --no-deps adminer
# Ao terminar
db_console rm -sf adminer
```

## Homologação sob demanda

Na VPS, execute este comando a partir do `elinea-deploy`.

```bash
./scripts/deploy.sh --homologation
```

O script atualiza os fontes em `develop`, constrói as imagens locais,
executa as migrations e publica o Hub pelo Traefik como serviço `hub`
dentro do projeto Compose `elinea-homologation` (via `compose.hub.yml`). Por padrão os fontes ficam em `/opt/elinea-build`.
O Admin e o Storefront também aceitam os diretórios legados `elinea-admin`
e `elinea-storefront`. Se o checkout de um deles ou do Hub estiver ausente,
o script o clona pelo SSH do GitHub no diretório esperado. A chave da VPS
precisa ter acesso de leitura aos repositórios `xploter13/elinea-ecommerce-admin`,
`xploter13/elinea-ecommerce-storefront` e `xploter13/elinea-hub-spa`. Com
`--skip-update`, prepare todos os checkouts em `develop` antes do deploy.

O endereço padrão é `https://hub.homolog.elinea.com.br`. Confira se esse
host resolve para o Traefik da VPS. Para usar outro host, configure
`HUB_HOST` em `.env.homologation`. O deploy habilita o Core, acrescenta
a origem do Hub ao CORS e configura o Site e o Hub com a API unificada.
Para usar o login único do Hub no Admin, ative
`CORE_SINGLE_SIGN_ON_ENABLED=true` no mesmo arquivo.

Mantenha `AI_MODULE_ENABLED=false` e `BILLING_MODULE_ENABLED=false`
no arquivo de homologação enquanto a AI estiver fora do ambiente.
A imagem da SPA da AI fica fora do build e o checkout da AI permanece
indisponível no Site com a AI desativada.

Use este comando para desligar o ambiente depois dos testes.

```bash
./scripts/deploy.sh --homologation --stop
```

O script desliga o Hub e os serviços de homologação, preservando os volumes
e o banco.

## Hub e painel da AI

Cada painel também tem publicação de imagem, configuração e rollback próprios.
Consulte o [procedimento da Fase 12](docs/ecosystem/phase-12-infra.md)
para configurar as origens, validar a imagem e publicar um painel por vez.

## AI e Billing na API unificada

Consulte o [roteiro da transição](docs/ecosystem/unified-api-deploy.md)
para preparar os bancos, ativar os módulos e preservar os endereços
anteriores, as filas e o Paperclip.

## Atualização e rollback

Depois de publicar uma nova versão, defina a tag imutável no arquivo do ambiente, por exemplo:

```text
IMAGE_TAG=production-2026.09.10-2
```

Depois execute `pull`, as migrations e `up -d` usando o comando Compose daquele ambiente. Para rollback, restaure a tag anterior e repita o processo. Migrations destrutivas precisam ser planejadas separadamente, pois trocar a imagem não desfaz alterações no banco.

## Operação e recursos

A homologação foi limitada a aproximadamente 1,8 GB no pior caso. Mesmo assim, ela deve permanecer ligada somente durante os testes, pois o único vCPU será compartilhado com produção.

Comandos úteis de produção:

```bash
docker compose --env-file .env.production -p elinea-production -f compose.yml -f compose.production.yml ps
docker compose --env-file .env.production -p elinea-production -f compose.yml -f compose.production.yml logs --tail=200 api horizon
docker compose --env-file .env.production -p elinea-production -f compose.yml -f compose.production.yml exec api php artisan about
docker compose --env-file .env.production -p elinea-production -f compose.yml -f compose.production.yml exec horizon php artisan horizon:status
```

O backup da Hostinger deve cobrir a VPS inteira, mas mantenha também dumps lógicos de cada banco em armazenamento externo e teste a restauração periodicamente.

## Repositórios e ambientes

`master` representa produção e `develop` representa homologação, inclusive neste repositório. A publicação das imagens continua manual e não executa deploy.

Os diretórios locais de e-commerce são `elinea-api`, `elinea-ecommerce-admin` e `elinea-ecommerce-storefront`. Os nomes dos repositórios remotos e das imagens GHCR permanecem os existentes por compatibilidade.

O progresso da reorganização está em [docs/ecosystem/progress.md](docs/ecosystem/progress.md).
