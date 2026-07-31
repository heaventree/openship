#!/bin/bash
set -e
command -v jq >/dev/null 2>&1 || apt-get -y -qq install jq >/dev/null
TOKEN=$(grep INTERNAL_TOKEN /opt/openship/.env | cut -d= -f2)
BODY=$(jq -n --arg name "$1" --arg email "$2" --arg password "$3" \
  '{name: $name, email: $email, password: $password}')
curl -sS -i --fail-with-body -X POST http://127.0.0.1:4000/api/system/bootstrap-admin \
  -H "X-Internal-Token: $TOKEN" \
  -H "Content-Type: application/json" \
  -d "$BODY"
