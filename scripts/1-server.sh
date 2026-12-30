#!/bin/bash
# Run on the VPS: prepares Ubuntu and installs Coolify.
#   sudo bash scripts/1-server.sh you@example.com
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run with sudo"; exit 1; }
EMAIL="${1:?Usage: sudo bash scripts/1-server.sh your@email}"

free_gb=$(df -BG --output=avail / | tail -1 | tr -dc 0-9)
[ "$free_gb" -ge 25 ] || { echo "Only ${free_gb} GB free on the disk, 25 GB is needed. In Azure: stop the VM > Disks > OS disk > Size, then start it again."; exit 1; }

apt-get update -q && apt-get install -yq curl git jq openssl

# 4 GB swap: a safety net while everything starts at the same time
if ! swapon --show | grep -q /swapfile; then
  fallocate -l 4G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  grep -q /swapfile /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

if [ -d /data/coolify/source ]; then
  echo "Coolify is already installed."
  exit 0
fi

# Creating the owner account here means nobody else can register it first
PASSWORD="$(openssl rand -hex 12)Aa1!"
curl -fsSL https://cdn.coollabs.io/coolify/install.sh -o /tmp/coolify-install.sh
env ROOT_USERNAME=admin ROOT_USER_EMAIL="$EMAIL" ROOT_USER_PASSWORD="$PASSWORD" bash /tmp/coolify-install.sh

echo
echo "Coolify is installed. Save this login now, it is not shown again:"
echo "  E-mail:   $EMAIL"
echo "  Password: $PASSWORD"
