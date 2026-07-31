#!/bin/bash
# Openship — one-shot self-hosted install for the xCloud "WebApps" server.
# Pulls prebuilt images via docker/docker-compose.yml (bundled Postgres + Redis).
set -ex
export DEBIAN_FRONTEND=noninteractive

command -v docker >/dev/null 2>&1 || curl -fsSL https://get.docker.com | sh

mkdir -p /opt/openship
if [ ! -d /opt/openship/.git ]; then
  git clone https://github.com/oblien/openship.git /opt/openship
fi
cd /opt/openship
git fetch origin main
git checkout main
git pull --ff-only origin main

BETTER_AUTH_SECRET=$(openssl rand -hex 32)
INTERNAL_TOKEN=$(openssl rand -hex 32)
POSTGRES_PASSWORD=$(openssl rand -hex 16)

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
OPENSHIP_PUBLIC_URL=http://95.179.161.119:3001
SYSTEM_DEBUG_LOGS=false
ENVEOF

docker compose -f docker/docker-compose.yml --env-file .env up -d
sleep 5
docker compose -f docker/docker-compose.yml --env-file .env ps
