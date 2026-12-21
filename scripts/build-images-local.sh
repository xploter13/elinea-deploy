#!/usr/bin/env bash
set -euo pipefail

environment=${1:-}
source_root=${2:-/opt/elinea-build}
version=${3:-$(date -u +%Y.%m.%d-%H%M)}
namespace=${REGISTRY_NAMESPACE:-elinea}
deploy_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source "$deploy_root/scripts/checkouts.sh"

case "$environment" in
  homologation)
    branch=develop
    api_url=https://api.homolog.elinea.com.br/api/v1
    site_url=https://homolog.elinea.com.br
    ;;
  production)
    branch=master
    api_url=https://api.elinea.com.br/api/v1
    site_url=https://elinea.com.br
    ;;
  *)
    echo "Uso: $0 {homologation|production} [diretorio-dos-fontes] [versao]" >&2
    exit 1
    ;;
esac

repositories=(elinea-api elinea-ecommerce-admin elinea-gestao elinea-ecommerce-storefront elinea-sdk elinea-ui elinea-site)
build_hub=false
if [[ "$environment" == homologation || "${HUB_ENABLED:-false}" == true ]]; then
  build_hub=true
  repositories+=(elinea-hub-spa)
fi
for repository in "${repositories[@]}"; do
  repository_path=$(checkout_path "$source_root" "$repository")
  if [[ ! -d "$repository_path/.git" ]]; then
    echo "Repositório ausente: $repository_path" >&2
    exit 1
  fi
  current_branch=$(git -C "$repository_path" branch --show-current)
  if [[ "$current_branch" != "$branch" ]]; then
    echo "$repository deve estar em $branch, mas está em $current_branch" >&2
    exit 1
  fi
done

install -m 0644 "$deploy_root/root.dockerignore" "$source_root/.dockerignore"

static_build_options=(
  --file "$deploy_root/docker/static.Dockerfile"
  --build-context "nginx_config=$deploy_root/docker/nginx"
)

build_image() {
  local name=$1
  shift
  docker build \
    --tag "$namespace/$name:$environment" \
    --tag "$namespace/$name:$environment-$version" \
    "$@"
}

build_image elinea-api --target app "$source_root/elinea-api"
build_image elinea-api-web --target web "$source_root/elinea-api"

build_image elinea-site \
  "${static_build_options[@]}" \
  --build-arg APP_DIR=elinea-site \
  --build-arg NUXT_PUBLIC_API_BASE="$api_url" \
  --build-arg NUXT_PUBLIC_SITE_URL="${NUXT_PUBLIC_SITE_URL:-$site_url}" \
  --build-arg NUXT_PUBLIC_HUB_URL="${NUXT_PUBLIC_HUB_URL:-}" \
  --build-arg NUXT_PUBLIC_CORE_API_BASE="${NUXT_PUBLIC_CORE_API_BASE:-}" \
  --build-arg NUXT_PUBLIC_BILLING_API_BASE="${NUXT_PUBLIC_BILLING_API_BASE:-}" \
  "$source_root"

for app in elinea-ecommerce-admin elinea-gestao; do
  image_name=$app
  [[ "$app" != elinea-ecommerce-admin ]] || image_name=elinea-admin
  panel_args=()
  if [[ "$app" == elinea-ecommerce-admin && "$build_hub" == true ]]; then
    panel_args=(
      --build-arg NUXT_PUBLIC_CORE_API_BASE="${NUXT_PUBLIC_CORE_API_BASE:-$api_url/core}"
      --build-arg NUXT_PUBLIC_CORE_SIGN_ON_HUB_ORIGIN="${NUXT_PUBLIC_HUB_URL:-}"
    )
  fi
  build_image "$image_name" \
    "${static_build_options[@]}" \
    --build-arg APP_DIR="$(basename "$(checkout_path "$source_root" "$app")")" \
    --build-arg NUXT_PUBLIC_API_BASE="$api_url" \
    --build-arg NUXT_PUBLIC_SITE=default \
    "${panel_args[@]}" \
    "$source_root"
done

build_image elinea-storefront \
  --file "$deploy_root/docker/nuxt.Dockerfile" \
  --build-arg APP_DIR="$(basename "$(checkout_path "$source_root" elinea-ecommerce-storefront)")" \
  "$source_root"

if [[ "$build_hub" == true ]]; then
  build_image elinea-hub-spa \
    "${static_build_options[@]}" \
    --build-arg APP_DIR=elinea-hub-spa \
    --build-arg NUXT_PUBLIC_CORE_API_BASE="${NUXT_PUBLIC_CORE_API_BASE:-$api_url/core}" \
    --build-arg NUXT_PUBLIC_CORE_SIGN_ON_ENABLED="${NUXT_PUBLIC_CORE_SIGN_ON_ENABLED:-false}" \
    --build-arg NUXT_PUBLIC_ECOMMERCE_ADMIN_URL="${NUXT_PUBLIC_ECOMMERCE_ADMIN_URL:-https://admin.${site_url#https://}}" \
    --build-arg NUXT_PUBLIC_ECOMMERCE_CHECKOUT_URL="${NUXT_PUBLIC_ECOMMERCE_CHECKOUT_URL:-$site_url/e-commerce/contratar-loja}" \
    --build-arg NUXT_PUBLIC_AI_URL="${NUXT_PUBLIC_AI_URL:-}" \
    "$source_root"
fi

echo "Imagens locais criadas com as tags $environment e $environment-$version."
