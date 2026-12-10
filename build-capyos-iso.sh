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
for f in install.sh capyos-setup.sh installer/index.html installer/server.py; do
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

# Quiet boot: no scrolling Arch boot text
QUIET="quiet loglevel=3 systemd.show_status=false rd.udev.log_level=3 vt.global_cursor_default=0"
for f in "$PROFILE"/syslinux/*.cfg "$PROFILE"/efiboot/loader/entries/*.conf "$PROFILE"/grub/*.cfg; do
  [[ -f $f ]] || continue
  sed -i -E "s/(archisosearchuuid=%ARCHISO_UUID%)/\1 $QUIET/" "$f"
done

# Graphical installer: a full-screen kiosk (cage + Firefox) showing the Capy installer
cat >> "$PROFILE/packages.x86_64" <<'PKG'
cage
firefox
python
noto-fonts
noto-fonts-emoji
mesa
PKG
install -d "$PROFILE/airootfs/etc/firefox/policies"
cat > "$PROFILE/airootfs/etc/firefox/policies/policies.json" <<'POL'
{
  "policies": {
    "DisableTelemetry": true,
    "DisableFirefoxStudies": true,
    "DisablePocket": true,
    "DontCheckDefaultBrowser": true,
    "DisableDefaultBrowserAgent": true,
    "OverrideFirstRunPage": "",
    "OverridePostUpdatePage": "",
    "NoDefaultBookmarks": true,
    "DisableAppUpdate": true,
    "UserMessaging": { "WhatsNew": false, "ExtensionRecommendations": false, "FeatureRecommendations": false, "SkipOnboarding": true, "MoreFromMozilla": false }
  }
}
POL

# BIOS boot menu: replace Arch's menu with a clean Capy OS one
CAPY_SPLASH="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w29fhhRVCEyajtx85ZhJFQClVSjeFwyrN1xKiF0Pi6qOZg14o3hL3RLOJQpqxVeU0ShrtV2rFR0ZjpGdkEMBs5m01etZUpnotZy+Rah3NTK5SMj3N3cKadV4MeTm0f5JuiChTgfeRDLabClIEWJQBd9uEg6KiYyRM6KuS7qQlsSqA1dWhujzciGTNZI7ATNGKimbxOKfWBn55kZBVDdzjocdekZSDZ6qe6sd5KShLFUCys23H5mTevumM/CNT0QHC8uQlrBhFAoybJCKtngLUmQY8lPSkoZMZl+EJC21g1GQ+eldey8qbjMfmoD7ZrQM1ki/We6dz6gZGvW//GBi6oH8gvpMmVctHAVPBLydGOirx4Z0jErIdEB7GKgx1aJqAibN9tJUkhy0YZZWQY9dtVdvg/m6La23hr24iVe/XTSinrZR3M4WioFOu7j9zESqYDk37R+PZS42rt54a/eGi7Vq2k2WofSI273xyhsqxsF014iWQkXeOVx7b/5OpGjJvJ9DOLx5sJ47PX1zZ74O3kRbbFYjfdlqO8P1YsI0zE2nYen+rdU8/WrhR4+AeHoAfxWo5z/0oyE7Adfjhapdwzdl5MWNGoQ5bGZ/eDDYX6ze3Tz6SE/GHdSHrlfhxONkhOmtn8yhHznaCyKGRD++PRu334pTb929MZAHR3qyCyJzCLOTfZTtzb3jgznU5Yk/5WgO+PvHN/d7we86fTIGLeXEx10QQMCrCyjz+aljAWUrWOapiuHU55eEgD8bAVOpowgYPaqULo5Dj98RAv7o5JbTEz4c4hI9rNl2lviHgD9toJ7RX3xItLpaXi898i8C/ngSnkxiKtbtgR2AgICAAAgICAiAgICAAAgICAiAgICAAAgICAiAgICAAAgICAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICAgIgICAgAAICAgIgICAgAAICAgIgICAgAAICAgIgICAgAAICAgIgICAgAAICAgIgICAgAAICAgIgICAgAAICAgIgICAgICAAAgICAiAgICAAAgICAiAgICAAAgICAiAgICAAAgICAiAgICAAAgICAiAgICAAAgICAiAgICAAAgICAiAgICAAAgICAiAgICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICICAgIAACAgICAjIrwAQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEBARAQEBAAAQEBARAQEBAAAQEBARAQEBAAAQEBARAQEBAAAQEBARAQEBAAAQEBARAQEBAAAQEBARAQEBAAAQEBARAQEBAAAQEBAQEBEBAQEAABAQEBEBAQEAABAQEBEBAQEAABAQEBEBAQEAABAQEBEBAQEAABAQEBEBAQEAABAQEBEBAQEAABAQEBEBAQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQAAEBAQEQEBAQEBDgP8X/A2phmJAhV3iWAAAAAElFTkSuQmCC"
SYS="$PROFILE/syslinux"
if [[ -d $SYS ]]; then
  echo "$CAPY_SPLASH" | base64 -d > "$SYS/splash.png"
  # reuse the kernel lines from Arch's own entry so paths stay correct
  SRC="$SYS/archiso_sys-linux.cfg"
  [[ -f $SRC ]] || SRC=$(grep -l '^[[:space:]]*LINUX' "$SYS"/*.cfg | grep -v pxe | head -1)
  K_LINUX=$(grep -m1 '^[[:space:]]*LINUX' "$SRC" | sed 's/^[[:space:]]*//')
  K_INITRD=$(grep -m1 '^[[:space:]]*INITRD' "$SRC" | sed 's/^[[:space:]]*//')
  K_APPEND=$(grep -m1 '^[[:space:]]*APPEND' "$SRC" | sed 's/^[[:space:]]*//')
  [[ $K_APPEND == *quiet* ]] || K_APPEND="$K_APPEND quiet loglevel=3 systemd.show_status=false rd.udev.log_level=3 vt.global_cursor_default=0"
  cat > "$SYS/syslinux.cfg" <<SYSCFG
UI vesamenu.c32
MENU BACKGROUND splash.png
MENU WIDTH 40
MENU MARGIN 20
MENU ROWS 3
MENU VSHIFT 15
MENU HELPMSGROW 22
MENU HELPMSGENDROW 24
MENU TIMEOUTROW 26
MENU TABMSGROW 40
MENU CMDLINEROW 40
MENU TABMSG
MENU AUTOBOOT Starting in # seconds
MENU COLOR screen      37;40 #00000000 #00000000 none
MENU COLOR border      30;40 #00000000 #00000000 none
MENU COLOR title       1;37  #00000000 #00000000 none
MENU COLOR sel         7;37  #ffffffff #ffe8792b none
MENU COLOR hotsel      7;37  #ffffffff #ffe8792b none
MENU COLOR unsel       37;40 #ffc9d0dc #00000000 none
MENU COLOR hotkey      37;40 #ffc9d0dc #00000000 none
MENU COLOR help        37;40 #ff98a1b1 #00000000 none
MENU COLOR timeout_msg 37;40 #ff98a1b1 #00000000 none
MENU COLOR timeout     1;37  #ffe8792b #00000000 none
MENU COLOR tabmsg      30;40 #00000000 #00000000 none
DEFAULT capyos
TIMEOUT 50

LABEL capyos
  MENU LABEL Install Capy OS
  TEXT HELP
  Starts the Capy OS installer.
  ENDTEXT
  $K_LINUX
  $K_INITRD
  $K_APPEND

LABEL disk
  MENU LABEL Start from hard drive
  TEXT HELP
  Starts Capy OS that's already installed on this computer.
  ENDTEXT
  COM32 chain.c32
  APPEND hd0 0

LABEL off
  MENU LABEL Turn off
  COM32 poweroff.c32
SYSCFG
fi

# UEFI boot menu: one Capy OS entry, short wait, no Arch extras
EFI="$PROFILE/efiboot/loader"
if [[ -d $EFI ]]; then
  rm -f "$EFI"/entries/*speech* "$EFI"/entries/*memtest*
  for e in "$EFI"/entries/*.conf; do sed -i 's/^title.*/title    Install Capy OS/' "$e"; done
  sed -i 's/^timeout.*/timeout 3/' "$EFI/loader.conf"
  grep -q '^auto-entries' "$EFI/loader.conf" || printf 'auto-entries no\nauto-firmware no\n' >> "$EFI/loader.conf"
fi

# no "Arch Linux (tty1)" login banner
printf '\n' > "$PROFILE/airootfs/etc/issue"

echo "capyos-live" > "$PROFILE/airootfs/etc/hostname"
cat > "$PROFILE/airootfs/etc/motd" <<'MOTD'

   Capy OS installer
   -----------------
   The installer starts by itself on the first screen.
   To run it again:   capyos-install

MOTD

say "Adding the Capy OS installer files"
mkdir -p "$PROFILE/airootfs/root/capyos" "$PROFILE/airootfs/usr/local/bin"
cp "$HERE"/capyos/install.sh "$HERE"/capyos/capyos-setup.sh "$PROFILE/airootfs/root/capyos/"
cp -r "$HERE"/capyos/installer "$PROFILE/airootfs/root/capyos/"

cat > "$PROFILE/airootfs/usr/local/bin/capyos-gui" <<'GUI'
#!/usr/bin/env bash
# Start the Capy graphical installer full screen. Returns non-zero if it couldn't.
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/0}"
mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
export MOZ_ENABLE_WAYLAND=1 WLR_NO_HARDWARE_CURSORS=1 MOZ_WEBRENDER=0
pgrep -f capyos/installer/server.py >/dev/null || \
  python3 /root/capyos/installer/server.py >/tmp/capyos-installer-server.log 2>&1 &
for _ in 1 2 3 4 5 6 7 8 9 10; do
  curl -fs http://127.0.0.1:7777/ >/dev/null 2>&1 && break; sleep 0.5
done
rm -rf /tmp/capy-ff; mkdir -p /tmp/capy-ff
run(){ local t0; t0=$(date +%s)
  cage -s -- firefox --kiosk --no-remote --profile /tmp/capy-ff http://127.0.0.1:7777 >>/tmp/capyos-cage.log 2>&1
  # ran for a while = it worked (closed on purpose); quick exit = it failed to start
  (( $(date +%s) - t0 > 20 ))
}
echo "== try 1: normal graphics" >/tmp/capyos-cage.log
run && exit 0
echo "== try 2: software graphics" >>/tmp/capyos-cage.log
WLR_RENDERER=pixman LIBGL_ALWAYS_SOFTWARE=1 run && exit 0
exit 1
GUI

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
  # Capy graphical installer first; the text installer is the fallback
  if [[ ! -e /tmp/capyos-text-installer ]] && ! capyos-gui; then
    clear
    printf '\n   \e[1;33mCapy OS\e[0m\n\n'
    printf '   The graphical installer could not start on this screen.\n'
    printf '   (VirtualBox: Settings -> Display -> Graphics Controller: VMSVGA, 128 MB.)\n\n'
    printf '   What went wrong:\n'
    grep -iE 'error|fail|cannot|unable|no such' /tmp/capyos-cage.log | tail -6 | sed 's/^/     /'
    printf '\n   Using the simple installer instead. Press Enter.\n'
    read -r
  fi
  clear
  bash /root/capyos/install.sh || true
fi
ZLOGIN

# File permissions inside the ISO
sed -i '/^file_permissions=(/a\
  ["/root/capyos/install.sh"]="0:0:755"\
  ["/root/capyos/capyos-setup.sh"]="0:0:755"\
  ["/usr/local/bin/capyos-install"]="0:0:755"\
  ["/usr/local/bin/capyos-gui"]="0:0:755"\
  ["/root/capyos/installer/server.py"]="0:0:755"' "$PROFILE/profiledef.sh"

say "Building the ISO (this takes 10-30 minutes and needs ~10 GB free)"
mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE"

say "Cleaning up build files"
rm -rf "$BUILD"

ISO="$(ls -t "$OUT"/capyos-*.iso | head -1)"
say "Done!  $ISO"
sha256sum "$ISO"
