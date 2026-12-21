#!/bin/sh
set -eu

enabled() {
    [ "$1" = true ] || [ "$1" = 1 ]
}

if enabled "${AI_MODULE_ENABLED:-false}" && [ -z "${AI_ENCRYPTION_KEY:-}" ]; then
    echo 'Configure AI_ENCRYPTION_KEY antes de ativar a AI.' >&2
    exit 1
fi

if enabled "${BILLING_MODULE_ENABLED:-false}"; then
    case "${BILLING_DB_CONNECTION:-}" in
        mysql) ;;
        pgsql)
            if [ -z "${BILLING_DB_HOST:-}" ] || [ -z "${BILLING_DB_DATABASE:-}" ] || [ -z "${BILLING_DB_USERNAME:-}" ]; then
                echo 'Configure o host, o banco dedicado e o usuário do PostgreSQL do Billing.' >&2
                exit 1
            fi
            ;;
        sqlite)
            database_file=$(realpath "${BILLING_DB_DATABASE:-}" 2>/dev/null) || database_file=
            if [ "${database_file#/var/www/html/storage/}" = "$database_file" ] ||
                [ "${database_file#/var/www/html/storage/app/public/}" != "$database_file" ] ||
                [ ! -s "$database_file" ] || [ ! -w "$database_file" ] || [ ! -w "$(dirname "$database_file")" ]; then
                echo 'Restaure o SQLite do Billing em um diretório privado e gravável do volume storage.' >&2
                exit 1
            fi
            ;;
        *)
            echo 'Configure a conexão do Billing com mysql, pgsql ou sqlite.' >&2
            exit 1
            ;;
    esac
fi

php artisan migrate --force --no-interaction
if enabled "${CORE_MODULE_ENABLED:-false}"; then
    php artisan core:migrate --force --no-interaction
fi
if enabled "${AI_MODULE_ENABLED:-false}"; then
    php artisan ai:migrate --force --no-interaction
fi
if enabled "${BILLING_MODULE_ENABLED:-false}"; then
    php artisan billing:migrate --force --no-interaction
fi
