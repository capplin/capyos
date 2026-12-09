#!/usr/bin/env bash
# Capy OS quick fix: run as root on a fresh Arch install.
# Creates your user (if needed) and runs Capy OS setup as that user.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Log in as root first, then run: bash go"; exit 1; }

echo "== Capy OS quick setup =="
if ! ping -c1 -W3 archlinux.org >/dev/null 2>&1; then
  systemctl enable --now NetworkManager >/dev/null 2>&1 || true
  sleep 5
  ping -c1 -W3 archlinux.org >/dev/null 2>&1 || { echo "No internet. Check the VM's network and try again."; exit 1; }
fi

pacman -Sy --needed --noconfirm sudo curl

U=$(awk -F: '$3>=1000 && $3<60000 {print $1; exit}' /etc/passwd)
if [[ -z $U ]]; then
  read -rp "Pick a username (lowercase, no spaces): " U
  [[ $U =~ ^[a-z_][a-z0-9_-]*$ ]] || { echo "Use lowercase letters and numbers only."; exit 1; }
  useradd -m -G wheel "$U"
  echo "Set a password for $U:"
  until passwd "$U"; do echo "Try again."; done
else
  echo "Using existing user: $U"
  usermod -aG wheel "$U"
fi
echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/wheel
chmod 440 /etc/sudoers.d/wheel

# Virtual machines have no real graphics card: add software Vulkan
VIRT=$(systemd-detect-virt 2>/dev/null) || true
if [[ -n $VIRT && $VIRT != none ]]; then
  echo "Virtual machine detected: adding software graphics."
  grep -q '^\[multilib\]' /etc/pacman.conf || sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
  pacman -Sy --needed --noconfirm vulkan-swrast
fi

H=$(getent passwd "$U" | cut -d: -f6)
curl -fsSL https://raw.githubusercontent.com/capplin/capyos/main/capyos/capyos-setup.sh -o "$H/capyos-setup.sh"
chown "$U:" "$H/capyos-setup.sh"
echo
echo "Starting Capy OS setup as $U. Type y to continue, and $U's password when asked."
su - "$U" -c "bash ~/capyos-setup.sh"
