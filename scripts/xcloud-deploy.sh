#!/bin/bash
# Openship — one-shot self-hosted install for the xCloud "WebApps" server.
# Pulls prebuilt images via docker/docker-compose.yml (bundled Postgres + Redis).
set -e
export DEBIAN_FRONTEND=noninteractive

command -v docker >/dev/null 2>&1 || curl -fsSL https://get.docker.com | sh

# Fail fast — BEFORE generating any secrets or writing .env — if the daemon
# isn't reachable or Compose v2 isn't available. A Docker-in-Docker or
# partial install can pass the `command -v docker` check above and still
# fail at `up -d`; catching it here means a retry doesn't burn a fresh
# secret set first.
docker info >/dev/null 2>&1 || { echo "Docker daemon not reachable" >&2; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "docker compose (v2) not available" >&2; exit 1; }

mkdir -p /opt/openship
if [ ! -d /opt/openship/.git ]; then
  git clone https://github.com/oblien/openship.git /opt/openship
fi
cd /opt/openship
git fetch origin main
git checkout main
git pull --ff-only origin main

# Re-running this script must NOT rotate secrets while the postgres_data
# volume still holds the old POSTGRES_PASSWORD — Postgres only applies
# POSTGRES_PASSWORD on first init, so a fresh .env would leave the API
# with a password Postgres no longer recognizes (crash-loop).
if [ -f .env ]; then
  echo "Existing .env found — reusing it (not rotating secrets)."
else
  BETTER_AUTH_SECRET=$(openssl rand -hex 32)
  INTERNAL_TOKEN=$(openssl rand -hex 32)
  POSTGRES_PASSWORD=$(openssl rand -hex 16)
  # OPENSHIP_PUBLIC_URL is IP+http for now — this box has no domain/TLS yet
  # (the edge container can't bind :80/:443, owned by the server's own
  # nginx; see PR description). Override via env when a domain is ready.
  PUBLIC_URL="${OPENSHIP_PUBLIC_URL:-http://95.179.161.119:3001}"

  # set -x would trace these values (including into any log capture) —
  # keep tracing off for secret generation and the heredoc below. umask
  # 077 + chmod 600 keep the credential file from being world-readable.
  umask 077
  cat > .env <<ENVEOF
NODE_ENV=production
CLOUD_MODE=false
DEPLOY_MODE=docker
DATABASE_URL=postgresql://openship:${POSTGRES_PASSWORD}@postgres:5432/openship
POSTGRES_USER=openship
POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
POSTGRES_DB=openship
REDIS_URL=redis://redis:6379
OPENSHIP_REQUIRE_REDIS=true
BETTER_AUTH_SECRET=${BETTER_AUTH_SECRET}
INTERNAL_TOKEN=${INTERNAL_TOKEN}
OPENSHIP_PUBLIC_URL=${PUBLIC_URL}
SYSTEM_DEBUG_LOGS=false
ENVEOF
  chmod 600 .env
fi

docker compose -f docker/docker-compose.yml --env-file .env up -d

# Wait for the API to actually answer before anything (e.g. the bootstrap
# script) depends on it — `up -d`/`ps` don't block on readiness.
api_ready=false
for _ in $(seq 1 30); do
  if curl -fsS -m 2 http://127.0.0.1:4000/api/health >/dev/null 2>&1; then
    api_ready=true
    break
  fi
  sleep 2
done
if [ "$api_ready" != true ]; then
  echo "API did not become ready" >&2
  exit 1
fi
docker compose -f docker/docker-compose.yml --env-file .env ps
