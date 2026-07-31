#!/bin/bash
# n8n — one-shot Docker install for the xCloud "WebApps" server.
# Uses the official n8nio/n8n image; avoids the pnpm-monorepo build entirely.
set -e
export DEBIAN_FRONTEND=noninteractive

command -v docker >/dev/null 2>&1 || curl -fsSL https://get.docker.com | sh
docker info >/dev/null 2>&1 || { echo "Docker daemon not reachable" >&2; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "docker compose (v2) not available" >&2; exit 1; }

mkdir -p /opt/n8n
cd /opt/n8n

PUBLIC_HOST="${N8N_PUBLIC_HOST:-95.179.161.119}"
PORT="${N8N_PORT:-5678}"

umask 077
cat > docker-compose.yml <<COMPOSEEOF
services:
  n8n:
    image: n8nio/n8n
    restart: unless-stopped
    ports:
      - "${PORT}:5678"
    environment:
      - N8N_HOST=${PUBLIC_HOST}
      - N8N_PORT=5678
      - N8N_PROTOCOL=http
      - WEBHOOK_URL=http://${PUBLIC_HOST}:${PORT}/
      - GENERIC_TIMEZONE=UTC
    volumes:
      - n8n_data:/home/node/.n8n

volumes:
  n8n_data:
COMPOSEEOF
chmod 600 docker-compose.yml

docker compose -f docker-compose.yml up -d

ready=false
for _ in $(seq 1 30); do
  if curl -fsS -m 2 "http://127.0.0.1:${PORT}/healthz" >/dev/null 2>&1; then
    ready=true
    break
  fi
  sleep 2
done
if [ "$ready" != true ]; then
  echo "n8n did not become ready" >&2
  exit 1
fi
docker compose -f docker-compose.yml ps
