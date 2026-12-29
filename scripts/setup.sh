#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
if [[ ! -e .env ]]; then
  for key in APP_DB_PASSWORD WORKER_DB_PASSWORD MQ_PASSWORD ALICE_PASSWORD BOB_PASSWORD; do
    printf '%s=%s\n' "$key" "$(openssl rand -hex 24)"
  done > .env
fi
if [[ ! -e .env.db ]]; then
  printf 'POSTGRES_PASSWORD=%s\n' "$(openssl rand -hex 24)" > .env.db
fi
for key in GRAFANA_PASSWORD STUDIO_LOAD_PASSWORD BOT_CHALLENGE_SECRET; do
  if ! grep -q "^$key=" .env; then printf '\n%s=%s\n' "$key" "$(openssl rand -hex 24)" >> .env; fi
done
docker compose config --quiet
