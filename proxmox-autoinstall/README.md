# Proxmox VE Autoinstall

Scripts para generar una ISO de instalación desatendida de Proxmox VE 9.x utilizando `proxmox-auto-install-assistant` dentro de un contenedor (`podman` o `docker`).
Documentacion: https://pve.proxmox.com/wiki/Automated_Installation

## Requisitos

- `podman` o `docker`
- ISO oficial de Proxmox VE 9.x descargada en esta carpeta

## Uso

1. Copiá la plantilla de variables de entorno:

   ```bash
   cp .env.example .env
   ```

2. Generá el hash SHA-512 de la contraseña de `root` y pegalo en `PVE_PASSWORD_HASH` entre comillas simples:

   ```bash
   openssl passwd -6
   ```

3. Completá el resto de las variables en `.env` y ejecutá el script:

   ```bash
   chmod +x build-iso.sh first-boot.sh
   ./build-iso.sh
   ```

   También podés pasar otro FQDN como argumento:

   ```bash
   ./build-iso.sh pve02.homelab.local
   ```

## Notas

- `build-iso.sh` detecta automáticamente `~/.ssh/id_ed25519.pub` o `~/.ssh/id_rsa.pub` si existen y los agrega a `root-ssh-keys`.
- `PVE_DISK_FILTER="disk"` aplica sobre cualquier disco detectado; en equipos con más de un disco conviene ajustar `[disk-setup]` antes de instalar.
- El log de `first-boot.sh` se guarda en `/var/log/pve-first-boot.log` dentro del nodo instalado.
