#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export STUDIO_TAG="${1:?Usage: bash scripts/rollback.sh TAG}"
docker image inspect "videostudio:$STUDIO_TAG" --format '{{.Id}}'
docker compose up -d --no-build --wait api worker
