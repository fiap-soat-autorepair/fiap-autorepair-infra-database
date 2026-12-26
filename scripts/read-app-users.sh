#!/usr/bin/env bash
# Lê do output do Terraform os dados de conexão de um ambiente e os publica como outputs do step,
# mascarados no log. Uso (dentro de terraform/): ../scripts/read-app-users.sh <hom|prod>
set -euo pipefail

target="$1"
users=$(terraform output -json app_users)

for field in admin_connection api_user api_password auth_user auth_password; do
  value=$(jq -r --arg env "$target" --arg field "$field" '.[$env][$field]' <<< "$users")
  if [ -z "$value" ] || [ "$value" = "null" ]; then
    echo "Campo $field ausente para o ambiente $target." >&2
    exit 1
  fi
  echo "::add-mask::$value"
  echo "$field=$value" >> "$GITHUB_OUTPUT"
done
