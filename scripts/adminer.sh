#!/usr/bin/env bash
set -Eeuo pipefail

umask 077

deploy_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
remote_deploy_root=${ADMINER_REMOTE_DEPLOY_ROOT:-/opt/elinea-deploy}
ssh_host=${ADMINER_SSH_HOST:-}
environment=
action=open
dry_run=0
local_port=
remote_port=

usage() {
  cat <<'EOF'
Uso:
  ./scripts/adminer.sh --production [opções]
  ./scripts/adminer.sh --homologation [opções]
  ./scripts/adminer.sh --local [opções]

Flags:
  --production                   Abre o Adminer do MySQL de produção via túnel SSH.
  --homologation                 Abre o Adminer do MySQL de homologação via túnel SSH.
  --local                        Sobe o Adminer para o MySQL local de desenvolvimento.
  --host USUARIO@HOST            Destino SSH da VPS (ou defina ADMINER_SSH_HOST / alias SSH elinea-vps).
  --port PORTA                   Porta local (padrão: 18085 prod, 18086 hml, 8085 local).
  --remote-port PORTA            Porta loopback na VPS (padrão: 8085 prod, 8086 hml).
  --stop                         Remove o container do Adminer sem afetar os demais serviços.
  --dry-run                      Mostra os comandos sem executá-los.
  -h, --help                     Mostra esta ajuda.

Exemplos:
  ./scripts/adminer.sh --production --host root@SUA_VPS
  ADMINER_SSH_HOST=root@SUA_VPS ./scripts/adminer.sh --homologation
  ./scripts/adminer.sh --production --stop
  ./scripts/adminer.sh --local
  ./scripts/adminer.sh --local --stop

Ao pressionar Ctrl+C no modo remoto, o túnel é fechado e o container do Adminer
é removido automaticamente da VPS (sem executar `docker compose down`).
EOF
}

fail() {
  echo "Erro: $*" >&2
  exit 1
}

set_environment() {
  [[ -z "$environment" || "$environment" == "$1" ]] || fail "selecione apenas um ambiente"
  environment=$1
}

require_value() {
  [[ $# -ge 2 && -n "$2" && "$2" != -* ]] || fail "a flag $1 exige um valor"
}

validate_port() {
  [[ "$1" =~ ^[0-9]+$ ]] && (( "$1" >= 1 && "$1" <= 65535 )) || fail "porta inválida: $1"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --production|--homologation|--local) set_environment "${1#--}"; shift ;;
    production|homologation|local) set_environment "$1"; shift ;;
    --host) require_value "$@"; ssh_host=$2; shift 2 ;;
    --port) require_value "$@"; local_port=$2; shift 2 ;;
    --remote-port) require_value "$@"; remote_port=$2; shift 2 ;;
    --stop) action=stop; shift ;;
    --dry-run) dry_run=1; shift ;;
    -h|--help|help) usage; exit 0 ;;
    -*) fail "flag desconhecida: $1" ;;
    *) fail "argumento inesperado: $1" ;;
  esac
done

[[ -n "$environment" ]] || fail "informe --production, --homologation ou --local (use --help)"

if [[ "$environment" == "local" ]]; then
  local_port=${local_port:-8085}
  validate_port "$local_port"

  if [[ "$action" == "stop" ]]; then
    if [[ "$dry_run" == 1 ]]; then
      echo "ADMINER_PORT=$local_port docker compose -p elinea-db-local -f $deploy_root/compose.adminer-local.yml down"
      exit 0
    fi
    ADMINER_PORT=$local_port docker compose -p elinea-db-local -f "$deploy_root/compose.adminer-local.yml" down
    echo "Adminer local encerrado."
    exit 0
  fi

  if [[ "$dry_run" == 1 ]]; then
    echo "ADMINER_PORT=$local_port docker compose -p elinea-db-local -f $deploy_root/compose.adminer-local.yml up -d"
    echo "URL: http://127.0.0.1:$local_port"
    exit 0
  fi

  ADMINER_PORT=$local_port docker compose -p elinea-db-local -f "$deploy_root/compose.adminer-local.yml" up -d
  echo "Adminer local disponível em: http://127.0.0.1:$local_port"
  echo "Servidor sugerido: host.docker.internal"
  echo "Para encerrar: ./scripts/adminer.sh --local --stop"
  exit 0
fi

# Ambientes remotos (production / homologation)
if [[ "$environment" == "production" ]]; then
  remote_port=${remote_port:-8085}
  local_port=${local_port:-18085}
else
  remote_port=${remote_port:-8086}
  local_port=${local_port:-18086}
fi

validate_port "$local_port"
validate_port "$remote_port"

env_file=".env.$environment"
project="elinea-$environment"
compose_env="compose.$environment.yml"

# Detecta se está rodando diretamente na VPS (sem SSH)
if [[ -z "$ssh_host" && -f "$deploy_root/$env_file" && "$deploy_root" == "$remote_deploy_root" ]]; then
  if [[ "$action" == "stop" ]]; then
    if [[ "$dry_run" == 1 ]]; then
      echo "ADMINER_PORT=$remote_port docker compose --env-file $env_file -p $project -f compose.yml -f $compose_env -f compose.adminer.yml rm -sf adminer"
      exit 0
    fi
    cd "$deploy_root"
    ADMINER_PORT=$remote_port docker compose --env-file "$env_file" -p "$project" -f compose.yml -f "$compose_env" -f compose.adminer.yml rm -sf adminer
    echo "Adminer ($environment) removido."
    exit 0
  fi

  if [[ "$dry_run" == 1 ]]; then
    echo "ADMINER_PORT=$remote_port docker compose --env-file $env_file -p $project -f compose.yml -f $compose_env -f compose.adminer.yml up -d --no-deps adminer"
    echo "Loopback na VPS: http://127.0.0.1:$remote_port"
    exit 0
  fi

  cd "$deploy_root"
  ADMINER_PORT=$remote_port docker compose --env-file "$env_file" -p "$project" -f compose.yml -f "$compose_env" -f compose.adminer.yml up -d --no-deps adminer
  echo "Adminer ($environment) ativo em 127.0.0.1:$remote_port na VPS."
  echo "Abra o túnel no computador: ssh -N -L 127.0.0.1:$local_port:127.0.0.1:$remote_port <usuario@vps>"
  echo "Para encerrar: ./scripts/adminer.sh --$environment --stop"
  exit 0
fi

# Resolve alias SSH padrão `elinea-vps` se configurado em ~/.ssh/config
if [[ -z "$ssh_host" && -f "$HOME/.ssh/config" ]] && grep -qE '^[[:space:]]*Host[[:space:]]+.*\<elinea-vps\>' "$HOME/.ssh/config"; then
  ssh_host=elinea-vps
fi

[[ -n "$ssh_host" ]] || fail "informe --host usuario@vps, defina ADMINER_SSH_HOST ou configure o alias 'elinea-vps' no ~/.ssh/config"

remote_compose_cmd="cd '$remote_deploy_root' && ADMINER_PORT=$remote_port docker compose --env-file '$env_file' -p '$project' -f compose.yml -f '$compose_env' -f compose.adminer.yml"

if [[ "$action" == "stop" ]]; then
  if [[ "$dry_run" == 1 ]]; then
    echo "ssh $ssh_host \"$remote_compose_cmd rm -sf adminer\""
    exit 0
  fi
  ssh -o ConnectTimeout=15 "$ssh_host" "$remote_compose_cmd rm -sf adminer"
  echo "Adminer ($environment) removido da VPS."
  exit 0
fi

if [[ "$dry_run" == 1 ]]; then
  echo "Ambiente: $environment"
  echo "SSH: $ssh_host"
  echo "1) ssh $ssh_host \"$remote_compose_cmd up -d --no-deps adminer\""
  echo "2) ssh -N -L 127.0.0.1:$local_port:127.0.0.1:$remote_port $ssh_host"
  echo "3) URL local: http://127.0.0.1:$local_port"
  echo "4) Ao sair (Ctrl+C): ssh $ssh_host \"$remote_compose_cmd rm -sf adminer\""
  exit 0
fi

cleaned=0
ssh_pid=
cleanup() {
  if [[ "$cleaned" == 0 ]]; then
    cleaned=1
    if [[ -n "$ssh_pid" ]]; then
      kill "$ssh_pid" >/dev/null 2>&1 || true
    fi
    echo ""
    echo "Encerrando Adminer ($environment) na VPS..."
    ssh -o ConnectTimeout=15 "$ssh_host" "$remote_compose_cmd rm -sf adminer" >/dev/null 2>&1 || true
    echo "Adminer ($environment) encerrado."
  fi
}
trap cleanup EXIT INT TERM

echo "Iniciando Adminer ($environment) na VPS ($ssh_host)..."
db_info=$(ssh -o ConnectTimeout=15 "$ssh_host" "
  set -e
  $remote_compose_cmd up -d --no-deps adminer >&2
  grep -E '^(DB_DATABASE|DB_USERNAME|MYSQL_DATABASE|MYSQL_USER)=' '$remote_deploy_root/$env_file' || true
")

db_name=$(printf '%s\n' "$db_info" | awk -F= '$1=="DB_DATABASE" || $1=="MYSQL_DATABASE"{print $2; exit}' | tr -d "\"'")
db_user=$(printf '%s\n' "$db_info" | awk -F= '$1=="DB_USERNAME" || $1=="MYSQL_USER"{print $2; exit}' | tr -d "\"'")

cat <<EOF

Adminer ($environment) pronto!
  URL:      http://127.0.0.1:$local_port
  Sistema:  MySQL
  Servidor: mysql
  Usuário:  ${db_user:-<DB_USERNAME>}
  Base:     ${db_name:-<DB_DATABASE>}
  Senha:    consulte DB_PASSWORD em $remote_deploy_root/$env_file na VPS

Pressione Ctrl+C para fechar o túnel e remover o container da VPS.
EOF

ssh -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -N \
  -L "127.0.0.1:$local_port:127.0.0.1:$remote_port" \
  "$ssh_host" &
ssh_pid=$!
wait "$ssh_pid"
