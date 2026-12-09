#!/usr/bin/env bash
# ==============================================================
#  Capy OS installer (runs from the Arch Linux USB)
#  1. installs Arch with the right choices filled in
#  2. puts Capy OS setup on the new system so it runs by itself
#     the first time the iMac starts
#
#  On the Arch USB, run:   bash /run/archiso/bootmnt/capyos/install.sh
# ==============================================================
set -uo pipefail
G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; B=$'\e[1m'; N=$'\e[0m'
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
say(){ printf '\n%s==> %s%s\n' "$G" "$*" "$N"; }
warn(){ printf '%s[!] %s%s\n' "$Y" "$*" "$N"; }
die(){ printf '%s[x] %s%s\n' "$R" "$*" "$N"; exit 1; }

[[ -f /etc/arch-release && -d /run/archiso ]] || die "Run this from the Arch Linux USB (the live installer)."
[[ -f "$HERE/capyos-setup.sh" ]] || die "capyos-setup.sh is missing next to this script."

clear
cat <<HELLO
${B}   Capy OS installer${N}
   -----------------
   This installs Arch Linux, then Capy OS sets itself up on first start.

   ${R}${B}Warning: the drive you pick will be completely erased.${N}

HELLO

say "Checking the internet"
if ! ping -c1 -W3 archlinux.org >/dev/null 2>&1; then
  warn "No internet. Plug in an Ethernet cable (easiest)."
  warn "For Wi-Fi run:  iwctl  then  station wlan0 connect YOUR-NETWORK"
  read -rp "Press Enter once you're connected... "
  ping -c1 -W3 archlinux.org >/dev/null 2>&1 || die "Still no internet."
fi
timedatectl set-ntp true >/dev/null 2>&1 || true

cat <<STEPS

${B}In the installer menu, most things are already filled in.${N} You only need to set:

  ${B}1. Disk configuration${N}  ->  Use a best-effort default partition layout
                          ->  pick the iMac's drive
                          ->  filesystem: ${B}btrfs${N}  ->  ${B}use subvolumes: yes${N}
                          ->  compression: yes
  ${B}2. Root password${N}     (any password; you'll rarely need it)
  ${B}3. User account${N}      ->  add a user  ->  ${B}superuser: yes${N}
  ${B}4. Install${N}           ->  confirm

  Already set for you: Minimal profile, GRUB, NetworkManager, PipeWire audio,
  hostname "capyos", timezone America/Halifax (change it in the menu if needed).

STEPS
read -rp "Press Enter to open the installer... "

say "Updating the installer"
pacman -Sy --noconfirm archinstall >/dev/null 2>&1 || warn "Couldn't update archinstall, using the one on the USB."

if ! archinstall --config "$HERE/archinstall-config.json"; then
  warn "The installer didn't accept the preset (its format changes between versions)."
  warn "Opening it without presets. Set the choices listed above, plus:"
  warn "Profile: Minimal   Bootloader: Grub   Network: NetworkManager   Audio: pipewire"
  read -rp "Press Enter to continue... "
  archinstall || die "Installer closed without finishing. Run this script again to retry."
fi

say "Finding the new system"
TARGET=""
for m in /mnt /mnt/archinstall; do
  [[ -f "$m/etc/arch-release" && -d "$m/home" ]] && TARGET="$m" && break
done
if [[ -z $TARGET ]]; then
  part=$(lsblk -rpno NAME,FSTYPE | awk '$2=="btrfs"{print $1; exit}')
  [[ -n $part ]] || die "Couldn't find the installed system. Reboot and run capyos-setup.sh by hand."
  mkdir -p /mnt/capy && mount -o subvol=@ "$part" /mnt/capy 2>/dev/null || mount "$part" /mnt/capy
  [[ -f /mnt/capy/etc/arch-release ]] || die "Couldn't open the installed system. Reboot and run capyos-setup.sh by hand."
  TARGET=/mnt/capy
fi

USERNAME=$(awk -F: '$3>=1000 && $3<60000 {print $1; exit}' "$TARGET/etc/passwd")
[[ -n $USERNAME ]] || die "No user account was created. Run the installer again and add a superuser."
UIDGID=$(awk -F: -v u="$USERNAME" '$1==u {print $3":"$4}' "$TARGET/etc/passwd")
HOMEDIR="$TARGET/home/$USERNAME"

say "Adding Capy OS setup for ${USERNAME}"
install -m 755 "$HERE/capyos-setup.sh" "$HOMEDIR/capyos-setup.sh"
cat >> "$HOMEDIR/.bash_profile" <<'PRO'

# Capy OS first start: runs setup once, then deletes itself
if [ -f "$HOME/capyos-setup.sh" ] && [ "$(tty)" = "/dev/tty1" ]; then
  bash "$HOME/capyos-setup.sh" --firstboot && rm -f "$HOME/capyos-setup.sh"
fi
PRO
chown "$UIDGID" "$HOMEDIR/capyos-setup.sh" "$HOMEDIR/.bash_profile"

# log in automatically on first start too, so setup begins by itself
install -d "$TARGET/etc/systemd/system/getty@tty1.service.d"
cat > "$TARGET/etc/systemd/system/getty@tty1.service.d/autologin.conf" <<AUTO
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty -o '-p -f -- \\\\u' --noclear --autologin ${USERNAME} %I \$TERM
AUTO

sync
cat <<DONE

${G}${B}Arch is installed.${N}

  1. Remove the USB stick.
  2. Run:  ${B}reboot${N}
  3. The iMac starts, logs in, and Capy OS setup begins by itself.
     Keep the Ethernet cable plugged in. Type your password once when asked.
  4. When it's done it restarts straight into Capy OS.

DONE
