# Elínea em produção

**Referência de 22/12/2026** · Versão `production-2026.12.22-194744` · Branch `master`

A publicação foi concluída pelo `elinea-deploy`. A consulta à VPS confirmou
12 containers em execução. Os testes de envio por SMTP e de pagamento pelo
Stripe ficaram para depois da publicação.

## Endereços e acessos

| Serviço | Endereço | Função |
|---|---|---|
| Site | [elinea.com.br](https://elinea.com.br/) | Apresentação e contratação |
| Preços | [Planos de e-commerce](https://elinea.com.br/e-commerce/precos) | Oferta comercial |
| Gestão | [gestao.elinea.com.br/login](https://gestao.elinea.com.br/login) | Administração da plataforma pelo usuário `super` |
| Admin | [admin.elinea.com.br/login](https://admin.elinea.com.br/login) | Administração de cada loja |
| Hub | [hub.elinea.com.br/solucoes](https://hub.elinea.com.br/solucoes) | Empresas, membros e contas vinculadas |
| API | [Saúde do Core](https://api.elinea.com.br/api/v1/core/health) | API unificada sob `https://api.elinea.com.br/api/v1` |
| Lojas | [default.elinea.com.br](https://default.elinea.com.br/) | Loja técnica padrão. As demais usam subdomínios de `*.elinea.com.br` ou domínios configurados |

A Gestão usa o contexto `default`. A base inicial tinha **um usuário ativo
de nível `super`**, nenhum produto, pedido ou plano comercial. As migrations
criaram a loja técnica, o template padrão e os termos de serviço. O login
interno retornou HTTP 200 e a sessão de teste foi revertida. Essas
contagens descrevem a implantação inicial e podem mudar com o uso.

## Infraestrutura e serviços

| Recurso | Especificação verificada |
|---|---|
| VPS | Hostinger, Debian GNU/Linux 13 (trixie), 1 vCPU |
| Memória | 4 GB de RAM (3,8 GiB visíveis) e 2 GiB de swap |
| Disco | 50 GB, com 11 GB livres e 78% de ocupação na consulta |
| Containers | Docker Engine 29.8.0 e Docker Compose v5.5.1 |
| Diretórios | `/opt/elinea-deploy` para operação e `/opt/elinea-build` para os fontes |
| Configuração | `/opt/elinea-deploy/.env.production`, fora do Git |
| Projeto principal | `elinea-production` com `compose.yml` e `compose.production.yml` |
| Projeto do Hub | `elinea-hub-production` com `compose.spa.yml` |
| Entrada pública | Traefik v3.6.7, portas 80 e 443, redirecionamento para HTTPS, certificados wildcard via ACME e DNS-01 da Cloudflare |

| Serviços Compose | Responsabilidade |
|---|---|
| `traefik` | Roteamento HTTP e TLS pela rede compartilhada `elinea-proxy` |
| `api-web`, `api` | Nginx e backend Laravel 12 com PHP-FPM 8.4 |
| `horizon`, `scheduler` | Filas e rotinas agendadas usando a mesma imagem da API |
| `mysql`, `redis` | MySQL 8.4.7 e Redis 8.2.4 Alpine para dados, cache, sessões e filas |
| `site`, `admin`, `gestao` | Aplicações Nuxt geradas estaticamente e servidas por Nginx |
| `storefront` | Lojas multi-tenant com Nuxt SSR e Nitro, porta interna 3000 |
| `spa` no projeto do Hub | Portal estático com domínio e verificação de saúde próprios |

Produção e homologação compartilham a VPS, o Traefik e a rede de entrada.
Cada ambiente mantém sua própria rede interna, seu MySQL, seu Redis e seus
arquivos. A loja usa `http://elinea-api-backend/api/v1`. Esse alias existe
apenas na rede privada de cada ambiente. O nome `api-web` também existe na
rede compartilhada e pode resolver para o outro ambiente.

Parar o Traefik de produção também afeta o acesso à homologação.

## Versões publicadas

O script montou as imagens na VPS a partir dos commits abaixo. Os diretórios
de build podem mudar de branch no próximo deploy. Para identificar a versão
em execução, confira as tags dos containers.

| Repositório | Commit em `master` | Diretório na VPS |
|---|---|---|
| `elinea-deploy` | `cb39665` | `/opt/elinea-deploy` |
| `elinea-api` | `f515c03` | `/opt/elinea-build/elinea-api` |
| `elinea-sdk` | `9acf730` | `/opt/elinea-build/elinea-sdk` |
| `elinea-ui` | `5fe2fb0` | `/opt/elinea-build/elinea-ui` |
| `elinea-ecommerce-admin` | `caf124e` | `/opt/elinea-build/elinea-admin` |
| `elinea-ecommerce-storefront` | `a1f7ae0` | `/opt/elinea-build/elinea-storefront` |
| `elinea-gestao` | `d17edf8` | `/opt/elinea-build/elinea-gestao` |
| `elinea-site` | `9891dd4` | `/opt/elinea-build/elinea-site` |
| `elinea-hub-spa` | `76a084d` | `/opt/elinea-build/elinea-hub-spa` |

## Configuração e persistência

| Configuração | Valor na publicação |
|---|---|
| `APP_ENV` / `APP_DEBUG` | `production` / `false` |
| `DOMAIN` / `HUB_HOST` | `elinea.com.br` / `hub.elinea.com.br` |
| `HUB_ENABLED` / `CORE_MODULE_ENABLED` | `true` / `true` |
| `CORE_SINGLE_SIGN_ON_ENABLED` | `false` — login direto nos painéis |
| `AI_MODULE_ENABLED` / `BILLING_MODULE_ENABLED` | `false` / `false` |
| `PRODUCTION_DATA_PREFIX` | `elinea-production-clean-20261221` |

**Preserve o prefixo de dados.** Removê-lo ou trocá-lo pode fazer o próximo
deploy montar volumes antigos ou vazios. Os volumes anteriores foram
preservados. Os certificados mantêm o nome original.

| Volume ativo | Destino no container |
|---|---|
| `elinea-production-clean-20261221_mysql_data` | `/var/lib/mysql` |
| `elinea-production-clean-20261221_redis_data` | `/data` |
| `elinea-production-clean-20261221_api_storage` | `/var/www/html/storage` |
| `elinea-production_traefik_certs` | `/letsencrypt` |

O dump anterior à publicação está em
`/opt/elinea-deploy/backups/production-before-2026.12.22-194744.sql.gz`.
A integridade do gzip foi verificada. A restauração precisa ser ensaiada em
ambiente isolado. Esse dump cobre o banco antes do deploy. Para recuperar
arquivos enviados, preserve também o volume de storage. Mantenha cópias externas.

## SMTP e Stripe

Em [Gestão → Sistema → Integrações](https://gestao.elinea.com.br/sistema/integracoes),
o usuário `super` configura o envio de e-mail e a cobrança do E-commerce
para todas as lojas do ambiente. Cada serviço pode ser salvo separadamente.

- SMTP exige servidor, porta, STARTTLS ou TLS implícito, usuário, senha e
  remetente. Informe a senha novamente se alterar os dados da conexão.
- Stripe usa chaves `live` em produção e `test` em homologação. Ao trocar
  a chave publicável, informe a chave secreta e o segredo do webhook.
  A URL de produção é `https://api.elinea.com.br/stripe/webhook`.
- A API armazena os valores criptografados em `platform_integrations`.
  Preserve a `APP_KEY` do ambiente ao restaurar o banco. As respostas da API
  omitem a senha e os segredos do Stripe.
- A próxima requisição ou tarefa de fila usa a configuração salva.
  **Voltar ao ambiente** exclui o cadastro do serviço selecionado e restaura
  os valores definidos pelo ambiente. Verifique esses valores antes de confirmar.

Salvar os dados não testa a entrega de e-mails nem efetua pagamentos.

## Verificação operacional

Os comandos abaixo consultam o estado na VPS sem publicar uma versão.

```bash
cd /opt/elinea-deploy
producao() {
  docker compose --env-file .env.production -p elinea-production \
    -f compose.yml -f compose.production.yml "$@"
}
producao config --quiet
producao ps
docker ps --filter label=com.docker.compose.project=elinea-hub-production
producao exec -T horizon php artisan horizon:status
producao exec -T api php artisan migrate:status
curl -fsS https://api.elinea.com.br/api/v1/core/health
df -h /opt
```

No aceite, Site, Preços, Gestão, Admin, Hub e loja padrão responderam HTTP
200 no Chromium. O Core retornou `{"status":"ok"}`. O CORS aceitou Hub,
Gestão e Admin. Os redirecionamentos de `www` e `/precos` retornaram 301.
O supervisor do Horizon estava ativo e as migrations do E-commerce e do
Core estavam em dia.

Para futuras publicações, confira a branch do próprio Deploy e use
`./scripts/deploy.sh --production --dry-run` para visualizar o plano.
A execução real usa `./scripts/deploy.sh --production` e pede confirmação.
Antes de reverter uma versão, confira a compatibilidade do banco e as
imagens do projeto principal e do Hub. Consulte o [README](../README.md)
e o [roteiro de preparação e recuperação](production.md).

## Pendências para a operação comercial

- **SMTP.** Na inspeção, a API usava `MAIL_SCHEME=smtp` e `MAIL_PORT=587`.
  Validar autenticação, remetente e entrega de uma mensagem de teste.
- **Stripe do E-commerce.** Validar as credenciais de produção, o segredo
  de assinatura e a entrega de eventos em `https://api.elinea.com.br/stripe/webhook`.
  A cobrança do E-commerce usa Cashier e independe do módulo Billing da AI.
- **Catálogo comercial.** Cadastrar planos na Gestão e conferir os preços
  correspondentes no Stripe antes de oferecer contratações.
- **Frete.** PAC e SEDEX foram validados na loja de homologação com Correios
  configurados. Repetir a validação na loja de produção após configurar a
  integração e cadastrar produtos.
- **Privacidade.** A rota `/privacidade` do banner de cookies retornou 404
  em homologação. Verificar a rota na loja publicada antes do aceite comercial.

Mantenha senhas, tokens, chaves privadas e segredos de webhook fora deste
documento e do Git. Atualize a versão, os commits e as evidências de
validação a cada publicação.
