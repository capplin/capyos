# Capy OS

A console-style OS built on Arch Linux: boots straight into a console UI
(gamescope + Steam for now), with Firefox, Spotify and Vesktop preinstalled,
no auto-updates, and PS4/Switch controller auto-connect.

## Download
Grab the latest `capyos-*.iso` from **Releases**.

## Install
1. Write the ISO to a USB with Rufus (ISO mode, GPT, UEFI), or boot it in a VM
   (VirtualBox: type Arch Linux 64-bit, EFI on, 4 GB RAM, 40 GB disk).
2. Boot it. It shows the drive it will erase: press **Enter** to confirm.
3. Everything else is automatic: Arch installs, the PC restarts, Capy OS
   sets itself up (10-20 min, keep the internet connected) and restarts
   into the console. Remove the USB when it says so.

Login for fixing things (Ctrl+Alt+F2): user `capy`, password `capy`.
Change it any time with `passwd`.

## Build the ISO
GitHub builds it automatically: Actions tab -> "Build Capy OS ISO" -> Run workflow.
Or on any Arch machine: `sudo bash build-capyos-iso.sh`

## Updating
Capy OS never updates on its own. Run `capy-update` when you choose to.
