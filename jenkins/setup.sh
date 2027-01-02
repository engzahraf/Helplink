#!/usr/bin/env bash
# Installs the HelpLink Jenkins on this Ubuntu server, with its credentials and both jobs.
# Usage: bash setup.sh <public-ip-of-this-server>
# Safe to run again: existing database settings, keys and build history are kept.
set -euo pipefail

PUBLIC_IP="${1:?Usage: bash setup.sh <public-ip-of-this-server>}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SECRETS="$HOME/.helplink-jenkins"
HUB_USER="${DOCKERHUB_USER:-fatheehazeenath}"
PRIVATE_IP="$(hostname -I | awk '{print $1}')"

docker info >/dev/null 2>&1 || { echo "Docker is not usable by $USER. Check 'docker ps'." >&2; exit 1; }

umask 077
mkdir -p "$SECRETS" "$HOME/.ssh"

read -rsp "Docker Hub access token for $HUB_USER: " HUB_TOKEN </dev/tty; echo
printf '%s' "$HUB_TOKEN" | docker login -u "$HUB_USER" --password-stdin >/dev/null \
  || { echo "Docker Hub rejected the token. Nothing was installed." >&2; exit 1; }
docker logout >/dev/null
while :; do
  read -rsp "Choose a Jenkins admin password (at least 10 characters): " ADMIN_PW </dev/tty; echo
  [ "${#ADMIN_PW}" -ge 10 ] && break
  echo "Too short."
done
printf '%s' "$HUB_TOKEN" > "$SECRETS/dockerhub-token"
printf '%s' "$ADMIN_PW" > "$SECRETS/admin-password"

# A key only Jenkins uses, so nobody's personal key has to be copied here.
[ -f "$SECRETS/deploy_key" ] || ssh-keygen -q -t ed25519 -N '' -C helplink-jenkins -f "$SECRETS/deploy_key"
touch "$HOME/.ssh/authorized_keys"
grep -qF "$(cat "$SECRETS/deploy_key.pub")" "$HOME/.ssh/authorized_keys" \
  || { echo; cat "$SECRETS/deploy_key.pub"; } >> "$HOME/.ssh/authorized_keys"

# Keep the first database password: MySQL only reads it when the volume is created.
if [ ! -f "$SECRETS/helplink.env" ]; then
  cat > "$SECRETS/helplink.env" <<ENV
DB_HOST=mysql
DB_PORT=3306
DB_USER=root
DB_PASSWORD=$(openssl rand -hex 16)
DB_NAME=helplink_db
JWT_SECRET=$(openssl rand -hex 32)
FRONTEND_URL=http://$PUBLIC_IP:8081
PORT=5000
ENV
fi

echo "Building Jenkins (a few minutes the first time)..."
docker build -t helplink-jenkins "$HERE"
docker rm -f helplink-jenkins >/dev/null 2>&1 || true
# Published on localhost only. Reach it through an SSH tunnel, never directly from the internet.
docker run -d --name helplink-jenkins --restart unless-stopped \
  -p 127.0.0.1:8082:8080 \
  -e HELPLINK_DEPLOY_HOST="$PRIVATE_IP" \
  -e HELPLINK_PUBLIC_URL="http://$PUBLIC_IP:8081" \
  -e DEPLOY_USER="$USER" \
  -e DOCKERHUB_USER="$HUB_USER" \
  -v helplink_jenkins_home:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$SECRETS:/run/helplink:ro" \
  helplink-jenkins >/dev/null

jenkins_has_job() {
  curl -fs -o /dev/null -K - "http://127.0.0.1:8082/job/$1/api/json" <<CURL
user = "admin:$(printf '%s' "$ADMIN_PW" | sed 's/[\\"]/\\&/g')"
CURL
}

echo -n "Starting Jenkins"
for _ in $(seq 60); do
  # Signing in and finding both jobs proves the whole configuration loaded, not just the web server.
  if jenkins_has_job helplink-ci && jenkins_has_job helplink-cd; then
    echo; echo "Jenkins is ready, with helplink-ci and helplink-cd. User: admin"
    exit 0
  fi
  echo -n .; sleep 3
done
echo; echo "Jenkins did not start. See: docker logs helplink-jenkins" >&2
exit 1
