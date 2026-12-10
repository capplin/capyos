#!/usr/bin/env bash
# ==============================================================
#  Capy OS setup — turns a fresh *minimal* Arch Linux install
#  into Capy OS: a console that boots straight into games.
#
#  Run it once, as your normal user (not root):
#      bash capyos-setup.sh
#
#  Best results: in archinstall pick
#    Profile: Minimal   Filesystem: btrfs   Bootloader: GRUB
#  (btrfs + GRUB = snapshots you can roll back to from the boot menu)
#
#  Built for: iMac 21.5" 4K 2017 (iMac18,2, Radeon Pro 555,
#  Broadcom Wi-Fi). Works on most AMD-graphics PCs too.
# ==============================================================
set -euo pipefail

CAPY_VERSION="0.1"
FIRSTBOOT=0; [[ "${1:-}" == "--firstboot" ]] && FIRSTBOOT=1
LOGO_B64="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"

# ---------- helpers ----------
c_ok=$'\e[32m'; c_warn=$'\e[33m'; c_bad=$'\e[31m'; c_off=$'\e[0m'
step(){ printf '\n%s==> %s%s\n' "$c_ok" "$*" "$c_off"; }
warn(){ printf '%s[!] %s%s\n' "$c_warn" "$*" "$c_off"; }
die(){ printf '%s[x] %s%s\n' "$c_bad" "$*" "$c_off"; exit 1; }
LOG=/tmp/capyos-setup.log
exec > >(tee -a "$LOG") 2>&1

# ---------- safety checks ----------
[[ $EUID -eq 0 ]] && die "Run this as your normal user, not root. It will ask for your password with sudo."
[[ -f /etc/arch-release ]] || die "This isn't Arch Linux."
command -v sudo >/dev/null || die "sudo is missing. In archinstall, make your user a superuser (or run: pacman -S sudo)."
for _ in $(seq 1 60); do ping -c1 -W2 archlinux.org >/dev/null 2>&1 && break; sleep 2; done
ping -c1 -W3 archlinux.org >/dev/null 2>&1 || die "No internet. Plug in Ethernet (easiest), or connect Wi-Fi with: nmcli device wifi connect NAME password PASS"
for de in plasma-desktop gnome-shell xfce4-session cinnamon; do
  if pacman -Qq "$de" >/dev/null 2>&1; then
    warn "A desktop ($de) is installed. Capy OS works best on a Minimal install,"
    warn "because desktops bring their own taskbar, tray and update pop-ups."
  fi
done

CAPY_USER="$USER"
ROOT_FS=$(findmnt -no FSTYPE /)
BOOTLOADER="other"
[[ -d /boot/grub ]] && BOOTLOADER="grub"
[[ -d /boot/loader/entries ]] && BOOTLOADER="systemd-boot"

cat <<INFO

   Capy OS ${CAPY_VERSION} setup
   ---------------------------------
   User:        ${CAPY_USER}
   Filesystem:  ${ROOT_FS} $( [[ $ROOT_FS == btrfs ]] && echo "(snapshots + rollback: yes)" || echo "(snapshots need btrfs: skipped)" )
   Bootloader:  ${BOOTLOADER}

   This installs: graphics drivers, Broadcom Wi-Fi, Bluetooth + controller
   support, audio, Steam, gamescope, Firefox, Spotify, Vesktop and Heroic
   (Epic / GOG / Amazon games), the
   Capy OS boot screen, and makes the console log in and start by itself.
   Nothing on this system will ever update by itself.

INFO
if [[ $FIRSTBOOT == 1 ]]; then
  echo "First start: setting up Capy OS automatically. This takes 10-20 minutes."
else
  read -rp "Continue? [y/N] " yn; [[ ${yn,,} == y* ]] || exit 0
fi
sudo -v

# ---------- 1. pacman: enable 32-bit repo (Steam needs it) ----------
step "Enabling the multilib repository"
if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
  sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
fi
sudo pacman -Syu --noconfirm

# ---------- 2. packages ----------
step "Installing drivers, Steam, gamescope and system pieces"
PKGS=(
  # build tools (for one AUR package) and basics
  base-devel git sudo nano
  # graphics: AMD Radeon (Polaris) with 32-bit for Steam games
  mesa lib32-mesa vulkan-radeon lib32-vulkan-radeon vulkan-icd-loader lib32-vulkan-icd-loader
  # iMac Broadcom Wi-Fi driver (needs kernel headers)
  linux-headers broadcom-wl-dkms
  # network, bluetooth, audio
  networkmanager bluez bluez-utils
  pipewire pipewire-pulse pipewire-alsa wireplumber lib32-pipewire
  # the console layer
  gamescope steam xorg-xwayland
  # apps + portals so Flatpak apps open files/links
  flatpak xdg-desktop-portal xdg-desktop-portal-gtk
  # fonts Steam and apps expect
  noto-fonts noto-fonts-emoji ttf-liberation
  # boot screen
  plymouth
  # adds the Capy apps to Steam's library
  python
)
# virtual machines have no real graphics card: add software Vulkan for gamescope
VIRT=$(systemd-detect-virt 2>/dev/null) || true
if [[ -n $VIRT && $VIRT != none ]]; then
  warn "Virtual machine detected ($VIRT): adding software graphics. Games will be slow here."
  PKGS+=(vulkan-swrast)
fi
sudo pacman -S --needed --noconfirm "${PKGS[@]}"

# ---------- 3. services ----------
step "Turning on networking and Bluetooth"
sudo systemctl enable --now NetworkManager.service
sudo systemctl enable --now bluetooth.service
sudo sed -i 's/^#\?AutoEnable=.*/AutoEnable=true/' /etc/bluetooth/main.conf
grep -q '^AutoEnable=true' /etc/bluetooth/main.conf || echo -e '[Policy]\nAutoEnable=true' | sudo tee -a /etc/bluetooth/main.conf >/dev/null

# ---------- 4. controllers ----------
step "Controller support (PS4 and Switch are built into the kernel; adding Joy-Con pairing)"
# hid-playstation (PS4/PS5) and hid-nintendo (Switch) ship with the kernel.
# joycond joins a left + right Joy-Con into one controller.
if ! pacman -Qq joycond-git >/dev/null 2>&1 && ! pacman -Qq joycond >/dev/null 2>&1; then
  tmp=$(mktemp -d); git clone --depth 1 https://aur.archlinux.org/joycond-git.git "$tmp/joycond" \
    && (cd "$tmp/joycond" && makepkg -si --noconfirm) \
    && sudo systemctl enable --now joycond.service \
    || warn "Joy-Con helper didn't install. PS4 and Switch Pro controllers still work; pair Joy-Cons one at a time for now."
  rm -rf "$tmp"
fi

# ---------- 5. apps: only Firefox, Spotify, Vesktop ----------
step "Installing Firefox, Spotify, Vesktop and Heroic (Flatpak, manual updates only)"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
sudo flatpak install -y --noninteractive flathub org.mozilla.firefox com.spotify.Client dev.vencord.Vesktop com.heroicgameslauncher.hgl
# Make sure nothing updates Flatpaks in the background
sudo systemctl disable --now flatpak-system-update.timer 2>/dev/null || true

# Show the Capy apps in the console (Steam's library) as non-Steam shortcuts
sudo tee /usr/local/bin/capy-steam-shortcuts >/dev/null <<'PYEOF'
#!/usr/bin/env python3
"""Capy OS: make sure the Capy apps show up in Steam's library.

Adds Heroic (Epic/GOG/Amazon games), Firefox, Spotify and Vesktop as
non-Steam shortcuts for every Steam account on this PC. Keeps any
shortcuts that are already there. Run it while Steam is closed
(capy-session runs it just before starting Steam).
"""
import glob
import os
import struct
import zlib

APPS = [
    ("Heroic Games Launcher", "com.heroicgameslauncher.hgl"),
    ("Firefox", "org.mozilla.firefox"),
    ("Spotify", "com.spotify.Client"),
    ("Vesktop", "dev.vencord.Vesktop"),
]
EXE = '"/usr/bin/flatpak"'


# ---------- Steam's binary VDF format ----------
def parse(data, i=0):
    """Return (dict, next_index). Keys keep their order."""
    out = {}
    while True:
        t = data[i]
        i += 1
        if t == 0x08:
            return out, i
        end = data.index(b"\x00", i)
        key = data[i:end].decode("utf-8", "replace")
        i = end + 1
        if t == 0x00:
            out[key], i = parse(data, i)
        elif t == 0x01:
            end = data.index(b"\x00", i)
            out[key] = data[i:end].decode("utf-8", "replace")
            i = end + 1
        elif t == 0x02:
            out[key] = struct.unpack("<i", data[i:i + 4])[0]
            i += 4
        else:
            raise ValueError("unknown VDF type %d" % t)


def dump(d):
    b = b""
    for k, v in d.items():
        kb = k.encode() + b"\x00"
        if isinstance(v, dict):
            b += b"\x00" + kb + dump(v)
        elif isinstance(v, int):
            b += b"\x02" + kb + struct.pack("<i", v)
        else:
            b += b"\x01" + kb + str(v).encode() + b"\x00"
    return b + b"\x08"


def shortcut(name, flatpak_id):
    appid = (zlib.crc32((EXE + name).encode()) | 0x80000000) - (1 << 32)
    return {
        "appid": appid,
        "AppName": name,
        "Exe": EXE,
        "StartDir": '"/usr/bin/"',
        "icon": "",
        "ShortcutPath": "",
        "LaunchOptions": "run " + flatpak_id,
        "IsHidden": 0,
        "AllowDesktopConfig": 1,
        "AllowOverlay": 1,
        "OpenVR": 0,
        "Devkit": 0,
        "DevkitGameID": "",
        "DevkitOverrideAppID": 0,
        "LastPlayTime": 0,
        "FlatpakAppID": flatpak_id,
        "tags": {},
    }


def update(path):
    shortcuts = {}
    if os.path.exists(path):
        with open(path, "rb") as f:
            data = f.read()
        try:
            top, _ = parse(data, 0)
            shortcuts = top.get("shortcuts", {})
        except (ValueError, IndexError, struct.error):
            return  # unreadable file: leave it alone rather than lose anything
    have = {s.get("AppName", s.get("appname", "")) for s in shortcuts.values()}
    entries = list(shortcuts.values())
    added = False
    for name, fid in APPS:
        if name not in have and os.path.isdir("/var/lib/flatpak/app/" + fid):
            entries.append(shortcut(name, fid))
            added = True
    if not added:
        return
    out = {"shortcuts": {str(i): e for i, e in enumerate(entries)}}
    tmp = path + ".capy-tmp"
    with open(tmp, "wb") as f:
        f.write(dump(out))
    os.replace(tmp, path)
    print("Capy OS: added apps to Steam for", path)


def main():
    home = os.path.expanduser("~")
    for cfg in glob.glob(home + "/.local/share/Steam/userdata/*/config"):
        if os.path.basename(os.path.dirname(cfg)) == "0":
            continue
        update(os.path.join(cfg, "shortcuts.vdf"))


if __name__ == "__main__":
    main()
PYEOF
sudo chmod 755 /usr/local/bin/capy-steam-shortcuts

# ---------- 6. no auto-updates, no tray, no pop-ups ----------
step "Making sure nothing updates or pops up by itself"
for t in pamac-updater.timer packagekit.service packagekit-offline-update.service; do
  sudo systemctl disable --now "$t" 2>/dev/null || true
done
for p in dunst mako xfce4-notifyd notification-daemon pamac-tray-icon-plasma packagekit; do
  pacman -Qq "$p" >/dev/null 2>&1 && warn "$p is installed and may show pop-ups. Remove it with: sudo pacman -Rns $p"
done

# ---------- 7. snapshots + the one update command ----------
if [[ $ROOT_FS == btrfs ]]; then
  step "Setting up snapshots (a restore point before every update)"
  sudo pacman -S --needed --noconfirm snapper snap-pac
  if ! sudo snapper list-configs 2>/dev/null | grep -q '^root'; then
    if mountpoint -q /.snapshots; then
      sudo umount /.snapshots && sudo rmdir /.snapshots
      sudo snapper -c root create-config /
      sudo btrfs subvolume delete /.snapshots
      sudo mkdir /.snapshots && sudo mount -a && sudo chmod 750 /.snapshots
    else
      sudo snapper -c root create-config /
    fi
  fi
  sudo sed -i 's/^TIMELINE_CREATE=.*/TIMELINE_CREATE="no"/; s/^NUMBER_LIMIT=.*/NUMBER_LIMIT="10"/' /etc/snapper/configs/root
  if [[ $BOOTLOADER == grub ]]; then
    sudo pacman -S --needed --noconfirm grub-btrfs inotify-tools
    sudo systemctl enable --now grub-btrfsd.service
  fi
else
  warn "Root isn't btrfs, so update snapshots are skipped. (Choose btrfs in archinstall to get rollback.)"
fi

sudo install -d /usr/local/bin /etc/capyos
sudo tee /usr/local/bin/capy-update >/dev/null <<'UPD'
#!/usr/bin/env bash
# The ONLY way Capy OS updates. Nothing runs this automatically.
set -e
echo "Capy OS update: a snapshot is taken before and after (if btrfs)."
sudo pacman -Syu --noconfirm
flatpak update -y --noninteractive || true
sudo flatpak update -y --noninteractive || true
echo "Done. If something broke, restart and pick an earlier snapshot in the boot menu (press Esc while booting)."
UPD
sudo chmod 755 /usr/local/bin/capy-update

# Secure Boot helper: run  capy-secureboot  any time to turn Secure Boot on
sudo tee /usr/local/bin/capy-secureboot >/dev/null <<'SBEOF'
#!/usr/bin/env bash
# ==============================================================
#  capy-secureboot: run Capy OS with Secure Boot ON.
#
#  Capy OS is installed with Secure Boot off (like CachyOS). This
#  creates Capy OS's own Secure Boot keys, adds them to the PC
#  (next to Microsoft's, so Windows and graphics cards keep
#  working), signs the boot files, and re-signs them after every
#  kernel update automatically.
#
#  One manual step: the PC's firmware must be in "Setup Mode".
# ==============================================================
set -euo pipefail
G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; B=$'\e[1m'; N=$'\e[0m'
say(){ printf '\n%s==> %s%s\n' "$G" "$*" "$N"; }
warn(){ printf '%s[!] %s%s\n' "$Y" "$*" "$N"; }
die(){ printf '\n%s[x] %s%s\n' "$R" "$*" "$N"; exit 1; }

[[ -d /sys/firmware/efi ]] || die "This PC starts in BIOS mode, which has no Secure Boot. (The 2017 iMac has none either.)"
command -v sbctl >/dev/null || { say "Installing sbctl"; sudo pacman -S --needed --noconfirm sbctl; }

STATUS=$(sudo sbctl status 2>/dev/null || true)
if grep -qi 'Secure Boot:.*Enabled' <<<"$STATUS" && sudo sbctl verify 2>/dev/null | grep -q '✓'; then
  printf '\n%sSecure Boot is already on and Capy OS is signed. Nothing to do.%s\n\n' "$G" "$N"
  exit 0
fi

if ! grep -qi 'Setup Mode:.*Enabled' <<<"$STATUS"; then
  cat <<STEP

${B}One step in the PC's settings first: put Secure Boot in "Setup Mode".${N}

  1. Restart into the PC's settings (UEFI / BIOS).
  2. Find ${B}Secure Boot${N} (often under Boot or Security).
  3. Set Secure Boot Mode to ${B}Custom${N}, open ${B}Key Management${N}, and choose
     ${B}"Delete all Secure Boot Variables"${N} or ${B}"Reset to Setup Mode"${N}.
     (Names differ by brand. Leave Secure Boot itself OFF for now.)
  4. Save, start Capy OS again, and run  ${B}capy-secureboot${N}  once more.

STEP
  read -rp "Restart into the PC's settings now? [y/N] " yn
  [[ ${yn,,} == y* ]] && sudo systemctl reboot --firmware-setup
  exit 0
fi

say "Re-installing the boot loader in Secure Boot mode"
GRUB_MODS="tpm part_gpt part_msdos btrfs fat ext2 normal linux boot echo test search search_fs_uuid search_label configfile gzio all_video gfxterm font png loadenv"
sudo grub-install --target=x86_64-efi --efi-directory=/efi --bootloader-id=CapyOS \
  --modules="$GRUB_MODS" --disable-shim-lock >/dev/null
sudo grub-install --target=x86_64-efi --efi-directory=/efi --removable \
  --modules="$GRUB_MODS" --disable-shim-lock >/dev/null
sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1

say "Creating Capy OS Secure Boot keys"
sudo sbctl status 2>/dev/null | grep -qi 'Installed:.*sbctl is installed' || sudo sbctl create-keys

say "Adding the keys to the PC (Microsoft's stay too)"
sudo sbctl enroll-keys --microsoft

say "Signing the boot files (they stay signed after updates)"
for f in /efi/EFI/CapyOS/grubx64.efi /efi/EFI/BOOT/BOOTX64.EFI /boot/vmlinuz-linux; do
  [[ -f $f ]] && sudo sbctl sign -s "$f"
done
# anything else sbctl finds unsigned on the boot partition
sudo sbctl verify 2>/dev/null | awk '/✗/ {print $2}' | while read -r f; do
  [[ -f $f ]] && sudo sbctl sign -s "$f" || true
done

cat <<DONE

${G}${B}Capy OS is ready for Secure Boot.${N}

  1. Restart into the PC's settings.
  2. Turn ${B}Secure Boot ON${N} (mode: Custom / User keys), save, and start.
  Capy OS starts with Secure Boot on. Kernel updates are re-signed by themselves.

  If it ever says "Secure Boot Violation": turn Secure Boot off, start Capy OS,
  run  capy-secureboot  again, then turn it back on.

DONE
read -rp "Restart into the PC's settings now? [y/N] " yn
[[ ${yn,,} == y* ]] && sudo systemctl reboot --firmware-setup
exit 0
SBEOF
sudo chmod 755 /usr/local/bin/capy-secureboot

# ---------- 8. boot screen ----------
step "Installing the Capy OS boot screen"
THEME=/usr/share/plymouth/themes/capyos
sudo install -d "$THEME"
echo "$LOGO_B64" | base64 -d | sudo tee "$THEME/capy.png" >/dev/null
sudo tee "$THEME/capyos.plymouth" >/dev/null <<'PLY'
[Plymouth Theme]
Name=Capy OS
Description=Capy OS boot screen
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/capyos
ScriptFile=/usr/share/plymouth/themes/capyos/capyos.script
PLY
sudo tee "$THEME/capyos.script" >/dev/null <<'SCR'
Window.SetBackgroundTopColor(0.043, 0.047, 0.059);
Window.SetBackgroundBottomColor(0.043, 0.047, 0.059);
logo.image = Image("capy.png");
logo.sprite = Sprite(logo.image);
logo.sprite.SetX(Window.GetWidth() / 2 - logo.image.GetWidth() / 2);
logo.sprite.SetY(Window.GetHeight() / 2 - logo.image.GetHeight() / 2);
logo.sprite.SetOpacity(0);
fade = 0;
fun refresh_callback() {
  if (fade < 1) { fade = fade + 0.03; logo.sprite.SetOpacity(fade); }
}
Plymouth.SetRefreshFunction(refresh_callback);
SCR
# add plymouth to the initramfs right after udev/systemd
if ! grep -q 'plymouth' /etc/mkinitcpio.conf; then
  if grep -q '^HOOKS=.*\bsystemd\b' /etc/mkinitcpio.conf; then
    sudo sed -i 's/^\(HOOKS=.*\bsystemd\b\)/\1 plymouth/' /etc/mkinitcpio.conf
  else
    sudo sed -i 's/^\(HOOKS=.*\budev\b\)/\1 plymouth/' /etc/mkinitcpio.conf
  fi
fi
sudo plymouth-set-default-theme capyos
sudo mkinitcpio -P
QUIET="quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0"
if [[ $BOOTLOADER == grub ]]; then
  sudo sed -i "s/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT=\"$QUIET\"/" /etc/default/grub
  sudo sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=2/' /etc/default/grub
  grep -q '^GRUB_TIMEOUT_STYLE=' /etc/default/grub && sudo sed -i 's/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=hidden/' /etc/default/grub || echo 'GRUB_TIMEOUT_STYLE=hidden' | sudo tee -a /etc/default/grub >/dev/null
  sudo grub-mkconfig -o /boot/grub/grub.cfg
elif [[ $BOOTLOADER == systemd-boot ]]; then
  for e in /boot/loader/entries/*.conf; do
    grep -q 'splash' "$e" || sudo sed -i "s/^options \(.*\)/options \1 $QUIET/" "$e"
  done
  sudo sed -i 's/^timeout.*/timeout 0/' /boot/loader/loader.conf 2>/dev/null || true
else
  warn "Unknown bootloader: add these to your kernel options yourself: $QUIET"
fi

# ---------- 9. the console session ----------
step "Making Capy OS start by itself"
sudo tee /etc/capyos/session.conf >/dev/null <<'CONF'
# Capy OS session settings. Edit with: sudo nano /etc/capyos/session.conf
# Screen size Capy OS renders at (your TV's resolution)
CAPY_WIDTH=1920
CAPY_HEIGHT=1080
CAPY_REFRESH=60
# What shows on screen after boot.
# Until the Capy OS launcher is built, this is Steam's controller UI.
# Later this becomes:  CAPY_LAUNCHER="/opt/capyos/launcher/capyos"
CAPY_LAUNCHER="steam -gamepadui -steamos3"
CONF
sudo tee /usr/local/bin/capy-session >/dev/null <<'SES'
#!/usr/bin/env bash
# Starts the Capy OS console: gamescope fullscreen, nothing else.
source /etc/capyos/session.conf
export STEAM_GAMESCOPE_HAS_TEARING_SUPPORT=1
while true; do
  # put Heroic, Firefox, Spotify and Vesktop in Steam's library (Steam is closed here)
  /usr/local/bin/capy-steam-shortcuts || true
  gamescope -e -f -W "$CAPY_WIDTH" -H "$CAPY_HEIGHT" -r "$CAPY_REFRESH" -- $CAPY_LAUNCHER
  # If the launcher closes or crashes, start it again after a moment.
  sleep 2
done
SES
sudo chmod 755 /usr/local/bin/capy-session

# auto-login on the first screen
sudo install -d /etc/systemd/system/getty@tty1.service.d
sudo tee /etc/systemd/system/getty@tty1.service.d/autologin.conf >/dev/null <<AUTO
[Service]
ExecStart=
ExecStart=-/usr/bin/agetty -o '-p -f -- \\\\u' --noclear --skip-login --nonewline --noissue --autologin ${CAPY_USER} %I \$TERM
AUTO
# start the console on tty1 only (other ttys stay normal for fixing things)
PROFILE="/home/${CAPY_USER}/.bash_profile"
touch "$PROFILE"
if ! grep -q 'capy-session' "$PROFILE"; then
  cat >> "$PROFILE" <<'PRO'

# Capy OS: start the console on the first screen
if [ -z "$DISPLAY" ] && [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
  exec /usr/local/bin/capy-session
fi
PRO
fi
# quiet login text
sudo touch "/home/${CAPY_USER}/.hushlogin" && sudo chown "${CAPY_USER}:" "/home/${CAPY_USER}/.hushlogin"

# ---------- 10. name ----------
echo "capyos" | sudo tee /etc/hostname >/dev/null
echo "$CAPY_VERSION" | sudo tee /etc/capyos/version >/dev/null

cat <<DONE

${c_ok}Capy OS ${CAPY_VERSION} is installed.${c_off}

  Restart now:          sudo reboot
  It will show the Capy boot screen, log in by itself and open the console.

  Good to know
  - Update (only ever when you choose):   capy-update
  - Get to a terminal:   press Ctrl + Alt + F2 and log in. Ctrl + Alt + F1 goes back.
  - Change TV resolution:   sudo nano /etc/capyos/session.conf
  - Undo a bad update:   restart, press Esc while booting, pick a snapshot.
  - Pair controllers the first time:   bluetoothctl  ->  scan on, pair, trust, connect
  - In Vesktop's settings, turn off "Check for updates".
  - Secure Boot (other PCs; the 2017 iMac has none):   capy-secureboot
  - Epic games: open Heroic from your Steam library, sign in to Epic, and
    installed games are added to the console automatically.

  Setup log: $LOG
DONE
if [[ $FIRSTBOOT == 1 ]]; then
  echo "Restarting into Capy OS in 10 seconds (Ctrl + C to stay here)..."
  sleep 10 && sudo reboot
fi
