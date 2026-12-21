#!/usr/bin/env bash

legacy_checkout_name() {
  case "$1" in
    elinea-ecommerce-admin) printf '%s\n' elinea-admin ;;
    elinea-ecommerce-storefront) printf '%s\n' elinea-storefront ;;
    *) printf '%s\n' "$1" ;;
  esac
}

checkout_path() {
  local root=$1
  local repository=$2
  local expected="$root/$repository"
  local legacy="$root/$(legacy_checkout_name "$repository")"

  if [[ ! -e "$expected" && ! -L "$expected" && -d "$legacy/.git" ]]; then
    printf '%s\n' "$legacy"
  else
    printf '%s\n' "$expected"
  fi
}
