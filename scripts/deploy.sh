#!/usr/bin/env bash
set -Eeuo pipefail

umask 077

deploy_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source "$deploy_root/scripts/checkouts.sh"
source_root=${SOURCE_ROOT:-/opt/elinea-build}
environment=
version=$(date -u +%Y.%m.%d-%H%M%S)
action=deploy
dry_run=0
version_set=0
legacy_ai=0
legacy_billing=0
paperclip=0
repositories=(elinea-api elinea-ecommerce-admin elinea-gestao elinea-ecommerce-storefront elinea-sdk elinea-ui elinea-site)

usage() {
  cat <<'EOF'
Uso:
  ./scripts/deploy.sh --homologation [opções]
  ./scripts/deploy.sh --production [opções]

Flags:
  --homologation                 Deploy de develop em homologação, com o Hub.
  --production                   Deploy de master em produção.
  -e, --env AMBIENTE              production ou homologation.
  -v, --version VERSAO            Tag da versão (padrão: data/hora UTC).
  -y, --yes                       Confirma produção sem prompt.
  --source-root DIRETORIO         Local dos repositórios usados no build.
  --skip-update                   Usa fontes locais sem fetch.
  --legacy-ai                     Inclui o proxy do endereço antigo da AI.
  --legacy-billing                Inclui o proxy do endereço antigo do Billing.
  --paperclip                     Inclui a ponte privada do Paperclip existente.
  --stop                         Desliga somente homologação, preservando dados.
  --dry-run                      Mostra o plano sem alterar arquivos ou serviços.
  -h, --help                     Mostra esta ajuda.

Exemplos:
  ./scripts/deploy.sh --homologation
  ./scripts/deploy.sh --production --version 2026.09.11-2 --yes
  ./scripts/deploy.sh --homologation --stop

Compatibilidade: homologation [versao], production [versao], stop-homologation.
Variáveis opcionais: SOURCE_ROOT, SKIP_SOURCE_UPDATE=1, DEPLOY_YES=1.
EOF
}

fail() {
  echo "Erro: $*" >&2
  exit 1
}

on_error() {
  echo "Deploy interrompido. Consulte a saída acima e o estado do projeto Compose." >&2
}
trap on_error ERR

set_environment() {
  [[ -z "$environment" || "$environment" == "$1" ]] || fail "selecione apenas um ambiente"
  environment=$1
}

require_value() {
  [[ $# -ge 2 && -n "$2" && "$2" != -* ]] || fail "a flag $1 exige um valor"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --production|--homologation) set_environment "${1#--}"; shift ;;
    -e|--env) require_value "$@"; set_environment "$2"; shift 2 ;;
    -v|--version)
      require_value "$@"
      [[ "$version_set" == 0 ]] || fail "versão informada mais de uma vez"
      version=$2; version_set=1; shift 2 ;;
    --source-root) require_value "$@"; source_root=$2; shift 2 ;;
    -y|--yes) DEPLOY_YES=1; shift ;;
    --skip-update) SKIP_SOURCE_UPDATE=1; shift ;;
    --legacy-ai) legacy_ai=1; shift ;;
    --legacy-billing) legacy_billing=1; shift ;;
    --paperclip) paperclip=1; shift ;;
    --stop) action=stop; shift ;;
    --dry-run) dry_run=1; shift ;;
    -h|--help|help) usage; exit 0 ;;
    production|homologation) set_environment "$1"; shift ;;
    stop-homologation) set_environment homologation; action=stop; shift ;;
    -*) fail "flag desconhecida: $1" ;;
    *)
      [[ -n "$environment" && "$version_set" == 0 ]] || fail "argumento inesperado: $1"
      version=$1; version_set=1; shift ;;
  esac
done

[[ "$version" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || fail "versão inválida: $version"
[[ "$action" != stop || "$environment" == homologation ]] || fail "--stop exige --homologation"
[[ "$action" != stop || "$version_set" == 0 ]] || fail "--stop não aceita versão"

case "$environment" in
  homologation)
    branch=develop
    env_file="$deploy_root/.env.homologation"
    project=elinea-homologation
    legacy_hub_project=elinea-hub-homologation
    override_file="$deploy_root/compose.homologation.yml"
    repositories+=(elinea-hub-spa)
    ;;
  production)
    branch=master
    env_file="$deploy_root/.env.production"
    legacy_hub_project=elinea-hub-production
    project=elinea-production
    override_file="$deploy_root/compose.production.yml"
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac

compose=(docker compose --env-file "$env_file" -p "$project" -f "$deploy_root/compose.yml" -f "$override_file")
[[ "$legacy_ai" == 0 ]] || compose+=(-f "$deploy_root/compose.legacy-ai.yml")
[[ "$legacy_billing" == 0 ]] || compose+=(-f "$deploy_root/compose.legacy-billing.yml")
[[ "$paperclip" == 0 ]] || compose+=(-f "$deploy_root/compose.paperclip.yml")

if [[ "$dry_run" == 1 ]]; then
  update_sources=sim
  [[ "${SKIP_SOURCE_UPDATE:-0}" != 1 ]] || update_sources=não
  printf 'Ação: %s\nAmbiente: %s\nBranch: %s\nProjeto Compose: %s\nTag: %s-%s\nFontes: %s\nAtualizar fontes: %s\n' \
    "$action" "$environment" "$branch" "$project" "$environment" "$version" "$source_root" "$update_sources"
  printf 'Proxy legado da AI: %s\nProxy legado do Billing: %s\nPonte Paperclip: %s\n' "$legacy_ai" "$legacy_billing" "$paperclip"
  if [[ "$environment" == production ]]; then
    echo "Hub opcional (HUB_ENABLED=true): serviço hub em $project"
  else
    printf 'Hub: serviço hub em %s\n' "$project"
  fi
  exit 0
fi

for command in docker git awk; do
  command -v "$command" >/dev/null || fail "comando obrigatório não encontrado: $command"
done

[[ -f "$env_file" ]] || fail "arquivo não encontrado: $env_file"

export IMAGE_TAG="$environment-$version"
compose_settings=$("${compose[@]}" config --environment)
setting() {
  awk -v prefix="$1=" 'index($0, prefix) == 1 { print substr($0, length(prefix) + 1); exit }' <<< "$compose_settings"
}
enabled() {
  local value
  value=$(setting "$1")
  [[ "$value" == true || "$value" == 1 ]]
}

domain=$(setting DOMAIN)
namespace=$(setting REGISTRY_NAMESPACE)
hub_url=$(setting NUXT_PUBLIC_HUB_URL)
core_api_base=$(setting NUXT_PUBLIC_CORE_API_BASE)
billing_api_base=$(setting NUXT_PUBLIC_BILLING_API_BASE)
hub_build_settings=(HUB_ENABLED=false)
with_hub=0
if [[ "$environment" == production ]]; then
  if [[ -e "$deploy_root/.git" ]]; then
    [[ "$(git -C "$deploy_root" branch --show-current)" == master ]] ||
      fail "execute a produção pelo elinea-deploy em master"
    [[ -z "$(git -C "$deploy_root" status --porcelain --untracked-files=no)" ]] ||
      fail "elinea-deploy possui alterações locais"
  fi
  [[ "$domain" == elinea.com.br && "$(setting ENVIRONMENT_SLUG)" == production && "$(setting APP_ENV)" == production ]] ||
    fail "confira DOMAIN, ENVIRONMENT_SLUG e APP_ENV de produção"
  for key in REGISTRY_NAMESPACE APP_KEY DB_DATABASE DB_USERNAME DB_PASSWORD MYSQL_ROOT_PASSWORD REDIS_PASSWORD CF_DNS_API_TOKEN ACME_EMAIL; do
    [[ -n "$(setting "$key")" ]] || fail "defina $key em $env_file"
  done
  if enabled HUB_ENABLED; then
    enabled CORE_MODULE_ENABLED || fail "o Hub exige CORE_MODULE_ENABLED=true em produção"
    repositories=(elinea-hub-spa "${repositories[@]}")
  fi
fi
if [[ "$environment" == homologation ]] || enabled HUB_ENABLED; then
  with_hub=1
  [[ -n "$domain" && -n "$namespace" ]] || fail "defina DOMAIN e REGISTRY_NAMESPACE em $env_file"
  hub_host=$(setting HUB_HOST)
  hub_host=${hub_host:-hub.$domain}
  hub_url="https://$hub_host"
  export HUB_HOST="$hub_host"
  compose+=(-f "$deploy_root/compose.hub.yml")
  if [[ "$action" == stop ]]; then
    docker compose -p "$legacy_hub_project" down --remove-orphans >/dev/null 2>&1 || true
    exec "${compose[@]}" down
  fi

  core_api_base="https://api.$domain/api/v1/core"
  cors_origins=$(setting CORS_ALLOWED_ORIGINS)
  if [[ ",$cors_origins," != *",$hub_url,"* ]]; then
    cors_origins="${cors_origins:+$cors_origins,}$hub_url"
  fi
  export CORE_MODULE_ENABLED=true CORE_HUB_URL="$hub_url" CORS_ALLOWED_ORIGINS="$cors_origins"

  admin_url="https://admin.$domain"
  sign_on=false
  if enabled CORE_SINGLE_SIGN_ON_ENABLED; then
    sign_on=true
    admin_origin=$(setting CORE_SINGLE_SIGN_ON_ECOMMERCE_ORIGIN)
    export CORE_SINGLE_SIGN_ON_ECOMMERCE_ORIGIN="${admin_origin:-$admin_url}"
  fi
  ai_url=
  if enabled AI_MODULE_ENABLED; then
    ai_url=$(setting NUXT_PUBLIC_AI_URL)
  else
    billing_api_base=
  fi
  hub_build_settings=(
    HUB_ENABLED=true
    "NUXT_PUBLIC_ECOMMERCE_ADMIN_URL=$admin_url"
    "NUXT_PUBLIC_ECOMMERCE_CHECKOUT_URL=https://$domain/e-commerce/contratar-loja"
    "NUXT_PUBLIC_CORE_SIGN_ON_ENABLED=$sign_on"
    "NUXT_PUBLIC_AI_URL=$ai_url"
  )
fi
"${compose[@]}" config --quiet

if [[ "$legacy_ai" == 1 || "$paperclip" == 1 ]]; then
  enabled AI_MODULE_ENABLED || fail "o proxy legado da AI e a ponte Paperclip exigem AI_MODULE_ENABLED=true"
fi
if [[ "$legacy_billing" == 1 ]]; then
  enabled BILLING_MODULE_ENABLED || fail "o proxy legado do Billing exige BILLING_MODULE_ENABLED=true"
fi
api_host="api.$domain"
ai_host=$(setting AI_LEGACY_HOST)
billing_host=$(setting BILLING_LEGACY_HOST)
if [[ "$legacy_ai" == 1 && "$ai_host" == "$api_host" ]] ||
   [[ "$legacy_billing" == 1 && "$billing_host" == "$api_host" ]] ||
   [[ "$legacy_ai" == 1 && "$legacy_billing" == 1 && "$ai_host" == "$billing_host" ]]; then
  fail "use hosts diferentes para a API unificada e cada proxy legado"
fi

if [[ "$environment" == production && "${DEPLOY_YES:-0}" != 1 ]]; then
  [[ -t 0 ]] || fail "produção exige terminal interativo ou --yes"
  echo "Você está prestes a publicar a versão $version em PRODUÇÃO."
  read -r -p "Digite production para continuar: " confirmation
  [[ "$confirmation" == production ]] || fail "publicação cancelada"
fi

if [[ "${SKIP_SOURCE_UPDATE:-0}" != 1 ]]; then
  echo "Atualizando fontes para $branch..."
  # Git honors the process umask when checking out newly added files. Runtime
  # images execute as non-root users, so source files must be world-readable.
  umask 022
  for repository in "${repositories[@]}"; do
    repository_path=$(checkout_path "$source_root" "$repository")
    if [[ ! -e "$repository_path" && ! -L "$repository_path" ]]; then
      case "$repository" in
        elinea-ecommerce-admin|elinea-ecommerce-storefront|elinea-hub-spa)
          git clone --branch "$branch" --single-branch "git@github.com:xploter13/$repository.git" "$repository_path"
          continue
          ;;
      esac
    fi
    [[ -d "$repository_path/.git" ]] || fail "repositório ausente: $repository_path"
    [[ -z "$(git -C "$repository_path" status --porcelain)" ]] || fail "$repository possui alterações locais"
    # Fetch the selected branch even when the clone tracks only an old default.
    git -C "$repository_path" fetch origin "refs/heads/$branch:refs/remotes/origin/$branch"
    if git -C "$repository_path" show-ref --verify --quiet "refs/heads/$branch"; then
      git -C "$repository_path" switch "$branch"
    else
      git -C "$repository_path" switch --no-track -c "$branch" "refs/remotes/origin/$branch"
    fi
    git -C "$repository_path" merge --ff-only "origin/$branch"
    [[ "$(git -C "$repository_path" rev-parse HEAD)" == "$(git -C "$repository_path" rev-parse "origin/$branch")" ]] ||
      fail "$repository contém commits locais fora de origin/$branch"
  done
  # Keep generated environment files and database backups private.
  umask 077
else
  echo "Atualização dos fontes ignorada por SKIP_SOURCE_UPDATE=1."
fi

echo "Construindo imagens $environment-$version..."
env "REGISTRY_NAMESPACE=$namespace" \
  "NUXT_PUBLIC_SITE_URL=$(setting NUXT_PUBLIC_SITE_URL)" \
  "NUXT_PUBLIC_HUB_URL=$hub_url" \
  "NUXT_PUBLIC_CORE_API_BASE=$core_api_base" \
  "NUXT_PUBLIC_BILLING_API_BASE=$billing_api_base" \
  "${hub_build_settings[@]}" \
  "$deploy_root/scripts/build-images-local.sh" "$environment" "$source_root" "$version"

docker network inspect elinea-proxy >/dev/null 2>&1 || docker network create elinea-proxy >/dev/null
"${compose[@]}" up -d --wait mysql redis

if [[ "$environment" == production ]]; then
  backup_dir="$deploy_root/backups"
  backup_file="$backup_dir/production-before-$version.sql.gz"
  mkdir -p "$backup_dir"
  [[ ! -e "$backup_file" ]] || fail "backup já existe, escolha outra versão"
  tables=$("${compose[@]}" exec -T mysql sh -c \
    'MYSQL_PWD="$MYSQL_PASSWORD" exec mysql -N -B -u"$MYSQL_USER" "$MYSQL_DATABASE" -e "SHOW TABLES"')
  if enabled CORE_MODULE_ENABLED && grep -Fxq core_users <<< "$tables"; then
    echo "Pausando as escritas durante a migração de identidades do Core."
    echo "Em caso de falha, confira o banco antes de reiniciar API e workers."
    "${compose[@]}" stop api-web scheduler horizon api
  fi
  pending_backup=$(mktemp "$backup_dir/.backup.XXXXXX")
  trap 'rm -f "$pending_backup"' EXIT
  echo "Criando backup em $backup_file..."
  "${compose[@]}" exec -T mysql sh -c \
    'MYSQL_PWD="$MYSQL_PASSWORD" exec mysqldump --no-tablespaces --single-transaction --quick --lock-tables=false -u"$MYSQL_USER" "$MYSQL_DATABASE"' \
    | gzip > "$pending_backup"
  gzip -dc "$pending_backup" | LC_ALL=C grep -a . >/dev/null || fail "o backup do banco ficou vazio"
  mv "$pending_backup" "$backup_file"
  trap - EXIT
fi

echo "Executando migrations..."
"${compose[@]}" run --rm -T api sh -se < "$deploy_root/scripts/migrate-api.sh"

echo "Iniciando serviços..."
"${compose[@]}" up -d

echo "Validando serviços..."
"${compose[@]}" exec -T api php artisan about --only=environment,cache,drivers
# The container entrypoint prepares caches before Horizon starts.
horizon_ready=0
for attempt in {1..30}; do
  if "${compose[@]}" exec -T horizon php artisan horizon:status; then
    horizon_supervisors=$("${compose[@]}" exec -T horizon php artisan horizon:list --no-ansi)
    if grep -Eq '\|[[:space:]]*supervisor-[^|]*\|[[:space:]]*running' <<< "$horizon_supervisors"; then
      horizon_ready=1
      break
    fi
  fi
  sleep 2
done
[[ "$horizon_ready" == 1 ]] || fail "Horizon não iniciou um supervisor no prazo esperado"
"${compose[@]}" exec -T site wget -qO /dev/null http://127.0.0.1/
if [[ "$environment" == homologation ]]; then
  site_redirect=$("${compose[@]}" exec -T site wget -SO /dev/null 'http://127.0.0.1/precos?periodo=monthly' 2>&1)
  redirect_status=$(awk '$1 ~ /^HTTP\// { print $2; exit }' <<< "$site_redirect")
  redirect_location=$(awk 'tolower($1) == "location:" { print $2; exit }' <<< "$site_redirect")
  if [[ "$redirect_status" != 301 || "$redirect_location" != '/e-commerce/precos?periodo=monthly' ]]; then
    fail "o Site deve redirecionar /precos para /e-commerce/precos com HTTP 301 e preservar a query"
  fi
fi
"${compose[@]}" exec -T api-web wget -qO /dev/null http://127.0.0.1/
if enabled AI_MODULE_ENABLED; then
  "${compose[@]}" exec -T api-web wget -qO /dev/null http://127.0.0.1/api/v1/ai/health/ready
fi
if enabled BILLING_MODULE_ENABLED; then
  "${compose[@]}" exec -T api-web wget -qO /dev/null http://127.0.0.1/api/v1/billing/health/live
fi
if [[ "$legacy_ai" == 1 ]]; then
  "${compose[@]}" exec -T legacy-ai wget -qO /dev/null http://127.0.0.1/api/v1/health/ready
fi
if [[ "$legacy_billing" == 1 ]]; then
  "${compose[@]}" exec -T legacy-billing wget -qO /dev/null http://127.0.0.1/api/v1/health/live
fi
"${compose[@]}" exec -T admin wget -qO /dev/null http://127.0.0.1/
"${compose[@]}" exec -T gestao wget -qO /dev/null http://127.0.0.1/
"${compose[@]}" exec -T storefront wget -qO /dev/null http://127.0.0.1:3000/
"${compose[@]}" ps
if [[ "$with_hub" == 1 ]]; then
  "${compose[@]}" exec -T api-web wget -qO /dev/null http://127.0.0.1/api/v1/core/health
  "${compose[@]}" exec -T hub wget -qO /dev/null http://127.0.0.1/index.html
  # Remove projeto separado legado do Hub, caso ainda exista no host.
  docker compose -p "$legacy_hub_project" down --remove-orphans >/dev/null 2>&1 || true
fi

temporary_env=$(mktemp "$deploy_root/.env.deploy.XXXXXX")
trap 'rm -f "$temporary_env"' EXIT
awk -v value="$IMAGE_TAG" '
  BEGIN { updated = 0 }
  /^IMAGE_TAG=/ { print "IMAGE_TAG=" value; updated = 1; next }
  { print }
  END { if (!updated) print "IMAGE_TAG=" value }
' "$env_file" > "$temporary_env"
mv "$temporary_env" "$env_file"

echo "Deploy concluído: $environment-$version"
if [[ "$with_hub" == 1 ]]; then
  echo "Hub: $hub_url"
fi
