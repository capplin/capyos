#!/usr/bin/env bash
# ============================================================
#  Capy OS ISO builder
#  Turns the official Arch install ISO recipe (archiso "releng")
#  into a Capy OS installer ISO, the same way CachyOS and
#  EndeavourOS start from Arch.
#
#  Run on Arch Linux (Arch in WSL, an Arch VM, or real Arch), as root:
#     sudo bash build-capyos-iso.sh [output-folder]
#
#  Result: capyos-YYYY.MM.DD-x86_64.iso in the output folder.
#  Boot it, and the Capy OS installer starts by itself.
# ============================================================
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${1:-$HERE/out}"
BUILD="${CAPY_BUILD_DIR:-/var/tmp/capyos-iso-build}"
PROFILE="$BUILD/profile"
WORK="$BUILD/work"

say() { printf '\n\033[1;33m==> %s\033[0m\n' "$*"; }
die() { printf '\n\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Run as root:  sudo bash $0"
command -v pacman >/dev/null || die "This must run on Arch Linux (pacman not found)."
for f in install.sh capyos-setup.sh archinstall-config.json; do
  [[ -f "$HERE/capyos/$f" ]] || die "Missing capyos/$f next to this script."
done

say "Installing archiso (the official Arch ISO build tool)"
pacman -Sy --needed --noconfirm archiso

say "Starting from the official Arch install ISO recipe"
rm -rf "$BUILD"
mkdir -p "$BUILD" "$OUT"
cp -r /usr/share/archiso/configs/releng "$PROFILE"

say "Branding it Capy OS"
sed -i \
  -e 's/^iso_name=.*/iso_name="capyos"/' \
  -e 's/^iso_label=.*/iso_label="CAPYOS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"/' \
  -e 's/^iso_publisher=.*/iso_publisher="Capy OS"/' \
  -e 's/^iso_application=.*/iso_application="Capy OS Installer"/' \
  "$PROFILE/profiledef.sh"

# Boot menu text: "Arch Linux install medium" -> "Capy OS installer"
find "$PROFILE/efiboot" "$PROFILE/syslinux" "$PROFILE/grub" -type f 2>/dev/null \
  -exec sed -i 's/Arch Linux install medium/Capy OS installer/g' {} + || true

echo "capyos-live" > "$PROFILE/airootfs/etc/hostname"
cat > "$PROFILE/airootfs/etc/motd" <<'MOTD'

   Capy OS installer
   -----------------
   The installer starts by itself on the first screen.
   To run it again:   capyos-install

MOTD

say "Adding the Capy OS installer files"
mkdir -p "$PROFILE/airootfs/root/capyos" "$PROFILE/airootfs/usr/local/bin"
cp "$HERE"/capyos/* "$PROFILE/airootfs/root/capyos/"

cat > "$PROFILE/airootfs/usr/local/bin/capyos-install" <<'CMD'
#!/usr/bin/env bash
exec bash /root/capyos/install.sh "$@"
CMD

# Auto-start the installer on the first screen (tty1), once per boot.
# The live ISO already logs in root on tty1 and runs ~/.zlogin.
cat >> "$PROFILE/airootfs/root/.zlogin" <<'ZLOGIN'

# --- Capy OS: start the installer automatically ---
if [[ "$(tty)" == /dev/tty1 && ! -e /tmp/.capyos-autostarted ]]; then
  touch /tmp/.capyos-autostarted
  clear
  printf '\n   \e[1;33mWelcome to Capy OS\e[0m\n\n'
  printf '   Press Enter to install Capy OS.\n'
  printf '   Press Ctrl+C for a normal Arch shell instead.\n\n'
  if read -r; then
    bash /root/capyos/install.sh || printf '\nInstaller stopped. Run  capyos-install  to try again.\n'
  fi
fi
ZLOGIN

# File permissions inside the ISO
sed -i '/^file_permissions=(/a\
  ["/root/capyos/install.sh"]="0:0:755"\
  ["/root/capyos/capyos-setup.sh"]="0:0:755"\
  ["/usr/local/bin/capyos-install"]="0:0:755"' "$PROFILE/profiledef.sh"

say "Building the ISO (this takes 10-30 minutes and needs ~10 GB free)"
mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE"

say "Cleaning up build files"
rm -rf "$BUILD"

ISO="$(ls -t "$OUT"/capyos-*.iso | head -1)"
say "Done!  $ISO"
sha256sum "$ISO"
