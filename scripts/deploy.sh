#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export STUDIO_TAG="${1:?Usage: bash scripts/deploy.sh TAG}"
docker compose config --quiet
docker compose build api
docker compose up -d --no-build --wait
