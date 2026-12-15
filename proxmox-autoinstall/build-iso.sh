#!/usr/bin/env bash
set -euo pipefail

# Elimina answer.toml al finalizar o ante cualquier error para no dejar credenciales en disco
trap 'rm -f answer.toml' EXIT

if [ ! -f .env ]; then
  echo "Error: falta el archivo .env (copiá .env.example a .env y completalo)."
  exit 1
fi
source .env

CONTAINER_BIN="${CONTAINER_BIN:-$(command -v podman || command -v docker || true)}"
if [ -z "$CONTAINER_BIN" ]; then
  echo "Error: se requiere podman o docker instalado."
  exit 1
fi

IMAGE_NAME="${IMAGE_NAME:-pve-autoinstall-builder:trixie}"
FQDN="${1:-$PVE_FQDN}"
NODE_SHORT="${FQDN%%.*}"
OUTPUT_ISO="proxmox-${NODE_SHORT}-auto.iso"
DISK_FILTER="${PVE_DISK_FILTER:-disk}"

if [ ! -f "$PVE_ISO_INPUT" ]; then
  echo "Error: no se encuentra la ISO base '$PVE_ISO_INPUT' en $(pwd)."
  exit 1
fi

SSH_PUB_KEY="$(head -n 1 ~/.ssh/id_ed25519.pub 2>/dev/null || head -n 1 ~/.ssh/id_rsa.pub 2>/dev/null || true)"

echo "[1/3] Generando answer.toml para $FQDN..."
cat << TOML > answer.toml
[global]
keyboard = "$PVE_KEYBOARD"
country = "$PVE_COUNTRY"
fqdn = "$FQDN"
mailto = "$PVE_MAILTO"
timezone = "$PVE_TIMEZONE"
root-password-hashed = "$PVE_PASSWORD_HASH"
reboot-on-error = false
$(if [ -n "$SSH_PUB_KEY" ]; then printf 'root-ssh-keys = ["%s"]' "$SSH_PUB_KEY"; fi)

[network]
source = "from-dhcp"

[disk-setup]
filesystem = "ext4"
filter.DEVTYPE = "$DISK_FILTER"

[first-boot]
source = "from-iso"
ordering = "fully-up"
TOML

if ! "$CONTAINER_BIN" image exists "$IMAGE_NAME" 2>/dev/null && ! "$CONTAINER_BIN" image inspect "$IMAGE_NAME" >/dev/null 2>&1; then
  echo "[2/3] Construyendo imagen $IMAGE_NAME..."
  "$CONTAINER_BIN" build -t "$IMAGE_NAME" -f Containerfile .
fi

echo "[2/3] Generando $OUTPUT_ISO con $CONTAINER_BIN..."
"$CONTAINER_BIN" run --rm \
  -v "$PWD":/work \
  -w /work \
  -e PVE_ISO_INPUT="$PVE_ISO_INPUT" \
  -e OUTPUT_ISO="$OUTPUT_ISO" \
  "$IMAGE_NAME" \
  bash -c 'proxmox-auto-install-assistant prepare-iso "$PVE_ISO_INPUT" \
    --fetch-from iso \
    --answer-file answer.toml \
    --first-boot-script first-boot.sh \
    --output "$OUTPUT_ISO"'

if [ -n "${OUTPUT_COPY_DIR:-}" ] && [ -d "$OUTPUT_COPY_DIR" ]; then
  echo "[3/3] Copiando $OUTPUT_ISO a $OUTPUT_COPY_DIR..."
  cp "$OUTPUT_ISO" "$OUTPUT_COPY_DIR/"
fi

echo "Listo: $OUTPUT_ISO generado correctamente."
