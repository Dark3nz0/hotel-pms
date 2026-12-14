#!/usr/bin/env bash
# Starts a throwaway stack (own compose project, own ports, own volumes), runs the suite against it, removes it.
# Needs the pms-api service in docker-compose.yml, which does not exist yet (see docs/TASKS.md FND-9, FND-10).
set -euo pipefail
cd "$(dirname "$0")/.."

PROJECT=pms-conformance
export PMS_API_HOST_PORT="${PMS_API_HOST_PORT:-18080}"
export POSTGRES_HOST_PORT="${POSTGRES_HOST_PORT:-15433}"
export RABBITMQ_AMQP_HOST_PORT="${RABBITMQ_AMQP_HOST_PORT:-15673}"
export RABBITMQ_UI_HOST_PORT="${RABBITMQ_UI_HOST_PORT:-25673}"

if ! docker compose config --services | grep -qx 'pms-api'; then
  echo "docker-compose.yml has no pms-api service yet, so there is nothing to test." >&2
  echo "Run the suite against a running system instead: BASE_URL=http://localhost:8080 behave conformance/features" >&2
  exit 2
fi

ENV_FILE=$(mktemp)
cp .env.example "$ENV_FILE"
cleanup() { docker compose -p "$PROJECT" --env-file "$ENV_FILE" down -v >/dev/null 2>&1 || true; rm -f "$ENV_FILE"; }
trap cleanup EXIT

docker compose -p "$PROJECT" --env-file "$ENV_FILE" up -d --build --wait
cd conformance
BASE_URL="http://localhost:${PMS_API_HOST_PORT}" behave features "$@"
