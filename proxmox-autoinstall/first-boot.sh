#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
exec > /var/log/pve-first-boot.log 2>&1

for repo in /etc/apt/sources.list.d/pve-enterprise.sources /etc/apt/sources.list.d/ceph.sources; do
  if [ -f "$repo" ]; then
    if grep -q '^Enabled:' "$repo"; then
      sed -i 's/^Enabled:.*/Enabled: false/' "$repo"
    else
      echo "Enabled: false" >> "$repo"
    fi
  fi
done

cat << 'EOF' > /etc/apt/sources.list.d/pve-no-subscription.sources
Types: deb
URIs: http://download.proxmox.com/debian/pve
Suites: trixie
Components: pve-no-subscription
Signed-By: /usr/share/keyrings/proxmox-archive-keyring.gpg
EOF

apt-get update
apt-get install -y curl vim htop net-tools
