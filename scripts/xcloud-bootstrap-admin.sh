#!/bin/bash
set -e
command -v jq >/dev/null 2>&1 || apt-get -y -qq install jq >/dev/null

TOKEN=$(grep INTERNAL_TOKEN /opt/openship/.env | cut -d= -f2)
if [ -z "$TOKEN" ]; then
  echo "INTERNAL_TOKEN missing or empty in /opt/openship/.env" >&2
  exit 1
fi

BODY=$(jq -n --arg name "$1" --arg email "$2" --arg password "$3" \
  '{name: $name, email: $email, password: $password}')

# Keep the token and password out of argv (visible to other local users via
# `ps`) by passing them through a curl config file instead of -H/-d flags.
CONF=$(mktemp)
DATAFILE=$(mktemp)
trap 'rm -f "$CONF" "$DATAFILE"' EXIT
umask 077
printf '%s' "$BODY" > "$DATAFILE"
cat > "$CONF" <<CONFEOF
header = "X-Internal-Token: ${TOKEN}"
header = "Content-Type: application/json"
data = @${DATAFILE}
CONFEOF

curl -sS -i --fail-with-body --connect-timeout 10 --max-time 30 \
  -X POST http://127.0.0.1:4000/api/system/bootstrap-admin \
  --config "$CONF"
