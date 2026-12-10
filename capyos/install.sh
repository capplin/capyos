#!/usr/bin/env bash
# ==============================================================
#  Capy OS automatic installer (runs from the Capy OS ISO / USB)
#
#  Does everything by itself:
#    erases the main drive, installs Arch Linux, creates the
#    "capy" user, installs the boot loader, and sets Capy OS
#    to finish setting itself up on the first start.
#
#  The only question: confirming which drive will be erased.
# ==============================================================
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CAPY_USER="capy"
CAPY_PASS="capy"           # change later with: passwd
HOSTNAME_="capyos"
DEFAULT_TZ="America/Halifax"
MNT=/mnt

# Modes:  (none) text installer   --detect  print drive info as JSON and exit
#         --auto  no questions; used by the Capy graphical installer
MODE="${1:-}"
AUTO=0; [[ $MODE == --auto ]] && AUTO=1
progress(){ [[ $AUTO == 1 ]] && echo "@@PROGRESS $1 $2"; return 0; }

G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; B=$'\e[1m'; N=$'\e[0m'
say(){ printf '\n%s==> %s%s\n' "$G" "$*" "$N"; }
warn(){ printf '%s[!] %s%s\n' "$Y" "$*" "$N"; }
die(){
  [[ -n $MODE ]] && echo "@@ERROR $*"
  printf '\n%s[x] %s%s\n' "$R" "$*" "$N"; printf 'Type  capyos-install  to try again.\n'; exit 1
}

[[ $EUID -eq 0 ]] || die "Run this as root (the ISO logs in as root)."
[[ -d /run/archiso ]] || die "Run this from the Capy OS ISO / USB."
[[ -f "$HERE/capyos-setup.sh" ]] || die "capyos-setup.sh is missing next to this script."

if [[ -z $MODE ]]; then
  clear
  printf '\n   %sCapy OS installer%s\n   -----------------\n\n' "$B" "$N"
fi

# ---------- internet ----------
[[ $MODE == --detect ]] || say "Checking the internet"
progress 2 "Checking the internet"
for _ in $(seq 1 20); do
  ping -c1 -W2 archlinux.org >/dev/null 2>&1 && break
  sleep 1
done
ONLINE=1
ping -c1 -W3 archlinux.org >/dev/null 2>&1 || ONLINE=0
if [[ $ONLINE == 0 && -n $MODE ]]; then
  [[ $MODE == --auto ]] && die "No internet. Plug in an Ethernet cable and try again."
elif [[ $ONLINE == 0 ]]; then
  warn "No internet. Plug in an Ethernet cable (easiest), then press Enter."
  warn "For Wi-Fi instead, press Ctrl+C and run:  iwctl  ->  station wlan0 connect YOUR-NETWORK"
  read -r
  ping -c1 -W3 archlinux.org >/dev/null 2>&1 || die "Still no internet."
fi
timedatectl set-ntp true >/dev/null 2>&1 || true

# ---------- pick the drive ----------
BOOTDEV=$(findmnt -no SOURCE /run/archiso/bootmnt 2>/dev/null || true)
BOOTDISK=""
[[ -n $BOOTDEV ]] && BOOTDISK="/dev/$(lsblk -no PKNAME "$BOOTDEV" 2>/dev/null | head -1)"
DISK=$(lsblk -dpnbo NAME,SIZE,TYPE,RO,TRAN | awk -v boot="$BOOTDISK" \
  '$3=="disk" && $4=="0" && $5!="usb" && $1!=boot && $1 !~ /(loop|zram|sr)/ {print $2, $1}' \
  | sort -nr | head -1 | awk '{print $2}')
[[ -n $DISK ]] || die "No drive found to install to."
SIZE=$(lsblk -dno SIZE "$DISK" | tr -d ' ')
MODEL=$(lsblk -dno MODEL "$DISK" | sed 's/ *$//')
[[ $(lsblk -dnbo SIZE "$DISK") -ge 20000000000 ]] || die "$DISK is smaller than 20 GB. Capy OS needs more space."

# Capy OS already installed? Don't reinstall by accident.
EXISTING=$(lsblk -pnlo NAME,LABEL "$DISK" | awk '$2=="capyos"{print $1; exit}')
if [[ $MODE == --detect ]]; then
  printf '{"disk":"%s","size":"%s","model":"%s","existing":%s,"online":%s,"uefi":%s}\n' \
    "$DISK" "$SIZE" "${MODEL:-Drive}" "$([[ -n $EXISTING ]] && echo true || echo false)" \
    "$([[ $ONLINE == 1 ]] && echo true || echo false)" "$([[ -d /sys/firmware/efi ]] && echo true || echo false)"
  exit 0
fi
if [[ -n $EXISTING && $AUTO == 0 ]]; then
  printf '\n   %sCapy OS is already installed on %s.%s\n\n' "$B" "$DISK" "$N"
  printf '   To use it: remove the USB / ISO, then turn the PC on again.\n'
  printf '   (VirtualBox: Settings -> Storage -> remove the disc.)\n\n'
  printf '   Press %sR%s to erase it and reinstall, or any other key to turn off.\n\n' "$B" "$N"
  key=""; read -rsn1 key || true
  if [[ ${key,,} != r ]]; then poweroff; exit 0; fi
fi

[[ $AUTO == 1 ]] || cat <<WARN

   Capy OS will be installed on:

      ${B}${DISK}   ${SIZE}   ${MODEL:-drive}${N}

   ${R}${B}Everything on this drive will be erased.${N}
WARN
printf '\n   Press %sEnter%s to erase it and install Capy OS.\n   Press %sCtrl+C%s to cancel.\n\n' "$B" "$N" "$B" "$N"
[[ $AUTO == 1 ]] || read -r

# ---------- partition ----------
say "Preparing ${DISK}"
progress 5 "Preparing the drive"
umount -R "$MNT" 2>/dev/null || true
swapoff -a 2>/dev/null || true
wipefs -af "$DISK" >/dev/null
sgdisk --zap-all "$DISK" >/dev/null
UEFI=0; [[ -d /sys/firmware/efi ]] && UEFI=1
if [[ $UEFI == 1 ]]; then
  sgdisk -n1:0:+1G -t1:ef00 -c1:EFI -n2:0:0 -t2:8300 -c2:capyos "$DISK" >/dev/null
else
  sgdisk -n1:0:+1M -t1:ef02 -c1:BIOSBOOT -n2:0:0 -t2:8300 -c2:capyos "$DISK" >/dev/null
fi
partprobe "$DISK" 2>/dev/null || true
udevadm settle
sleep 1
P=""; [[ $DISK =~ [0-9]$ ]] && P="p"
PART1="${DISK}${P}1"; PART2="${DISK}${P}2"

say "Formatting"
progress 8 "Formatting"
[[ $UEFI == 1 ]] && mkfs.fat -F32 -n EFI "$PART1" >/dev/null
mkfs.btrfs -f -L capyos "$PART2" >/dev/null
mount "$PART2" "$MNT"
for sv in @ @home @log @pkg; do btrfs subvolume create "$MNT/$sv" >/dev/null; done
umount "$MNT"
OPTS="noatime,compress=zstd"
mount -o "$OPTS,subvol=@" "$PART2" "$MNT"
mkdir -p "$MNT"/{home,var/log,var/cache/pacman/pkg}
mount -o "$OPTS,subvol=@home" "$PART2" "$MNT/home"
mount -o "$OPTS,subvol=@log" "$PART2" "$MNT/var/log"
mount -o "$OPTS,subvol=@pkg" "$PART2" "$MNT/var/cache/pacman/pkg"
if [[ $UEFI == 1 ]]; then mkdir -p "$MNT/efi"; mount "$PART1" "$MNT/efi"; fi

# ---------- install Arch ----------
say "Installing Arch Linux (5-15 minutes)"
progress 10 "Downloading Capy OS"
pacman -Sy --noconfirm archlinux-keyring >/dev/null 2>&1 || true
UCODE=amd-ucode; grep -q GenuineIntel /proc/cpuinfo && UCODE=intel-ucode
PKGS=(base linux linux-firmware "$UCODE" btrfs-progs grub networkmanager sudo nano git curl)
[[ $UEFI == 1 ]] && PKGS+=(efibootmgr)
pacstrap -K "$MNT" "${PKGS[@]}" || die "Downloading Arch failed. Check the internet and try again."
genfstab -U "$MNT" >> "$MNT/etc/fstab"

# ---------- configure ----------
say "Setting up the system"
progress 85 "Setting up the system"
TZ_=$(curl -fsS --max-time 5 https://ipapi.co/timezone 2>/dev/null || true)
[[ -n $TZ_ && -f /usr/share/zoneinfo/$TZ_ ]] || TZ_=$DEFAULT_TZ
arch-chroot "$MNT" /bin/bash -e <<CHROOT
ln -sf /usr/share/zoneinfo/$TZ_ /etc/localtime
hwclock --systohc || true
sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen >/dev/null
echo 'LANG=en_US.UTF-8' > /etc/locale.conf
echo 'KEYMAP=us' > /etc/vconsole.conf
echo '$HOSTNAME_' > /etc/hostname
printf '127.0.0.1 localhost\n::1 localhost\n127.0.1.1 $HOSTNAME_\n' > /etc/hosts
systemctl enable NetworkManager >/dev/null
useradd -m -G wheel -s /bin/bash $CAPY_USER
echo '$CAPY_USER:$CAPY_PASS' | chpasswd
passwd -l root >/dev/null
echo '%wheel ALL=(ALL:ALL) NOPASSWD: ALL' > /etc/sudoers.d/capyos
chmod 440 /etc/sudoers.d/capyos
CHROOT

say "Installing the boot loader"
progress 92 "Installing the boot loader"
if [[ $UEFI == 1 ]]; then
  arch-chroot "$MNT" grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=CapyOS >/dev/null \
    || warn "Couldn't add a boot entry; using the fallback location instead."
  # fallback path: what Macs and VirtualBox look for
  arch-chroot "$MNT" grub-install --target=x86_64-efi --efi-directory=/efi --removable >/dev/null
else
  arch-chroot "$MNT" grub-install --target=i386-pc "$DISK" >/dev/null
fi
arch-chroot "$MNT" grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1

# ---------- Capy OS finishes on first start ----------
say "Adding Capy OS"
progress 97 "Adding Capy OS"
HOMEDIR="$MNT/home/$CAPY_USER"
install -m 755 "$HERE/capyos-setup.sh" "$HOMEDIR/capyos-setup.sh"
cat > "$HOMEDIR/.bash_profile" <<'PRO'
[[ -f ~/.bashrc ]] && . ~/.bashrc

# Capy OS first start: runs setup once, then deletes itself
if [ -f "$HOME/capyos-setup.sh" ] && [ "$(tty)" = "/dev/tty1" ]; then
  bash "$HOME/capyos-setup.sh" --firstboot && rm -f "$HOME/capyos-setup.sh"
fi
PRO
arch-chroot "$MNT" chown "$CAPY_USER:$CAPY_USER" "/home/$CAPY_USER/capyos-setup.sh" "/home/$CAPY_USER/.bash_profile"
install -d "$MNT/etc/systemd/system/getty@tty1.service.d"
cat > "$MNT/etc/systemd/system/getty@tty1.service.d/autologin.conf" <<AUTO
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty -o '-p -f -- \\\\u' --noclear --autologin ${CAPY_USER} %I \$TERM
AUTO

sync
umount -R "$MNT"

# ---------- done ----------
progress 100 "Done"
if [[ $AUTO == 1 ]]; then echo "@@DONE"; exit 0; fi
cat <<DONE

${G}${B}Arch Linux is installed.${N}

   The PC will now turn off.
   ${B}1.${N} Remove the USB stick  (VirtualBox: Settings -> Storage -> remove the disc)
   ${B}2.${N} Turn it on again. Capy OS finishes setting itself up (10-20 minutes,
      keep the internet connected), then restarts into the console.

DONE
for i in 15 14 13 12 11 10 9 8 7 6 5 4 3 2 1; do
  printf '\r   Turning off in %2s seconds (Ctrl+C to stay here)... ' "$i"; sleep 1
done
echo
poweroff
