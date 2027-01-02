#!/usr/bin/env bash
# Runs on the deployment VM. Jenkinsfile.cd sends it over SSH.
set -eu
cd ~/helplink
trap 'docker logout >/dev/null 2>&1 || true' EXIT

chmod 600 .env
docker compose -f docker-compose.cd.yml config --quiet
docker compose -f docker-compose.cd.yml pull

# Remove containers created by the earlier standalone CD pipeline if present.
docker rm -f helplink-frontend helplink-backend >/dev/null 2>&1 || true

docker compose -f docker-compose.cd.yml up -d --remove-orphans --wait --wait-timeout 180
# "</dev/null" matters: this script arrives on stdin, and exec would swallow the rest of it.
docker compose -f docker-compose.cd.yml exec -T frontend wget -qO- http://127.0.0.1/healthz </dev/null >/dev/null
docker compose -f docker-compose.cd.yml exec -T backend node -e 'fetch("http://127.0.0.1:5000/health").then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))' </dev/null

echo "HelpLink frontend, backend, and MySQL are healthy."
