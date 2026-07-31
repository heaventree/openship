#!/bin/bash
set -e
TOKEN=$(grep INTERNAL_TOKEN /opt/openship/.env | cut -d= -f2)
curl -sS -i -X POST http://127.0.0.1:4000/api/system/bootstrap-admin \
  -H "X-Internal-Token: $TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"$1\",\"email\":\"$2\",\"password\":\"$3\"}"
