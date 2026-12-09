# Capy OS

A console-style OS built on Arch Linux: boots straight into a console UI
(gamescope + Steam for now), with Firefox, Spotify and Vesktop preinstalled,
no auto-updates, and PS4/Switch controller auto-connect.

## Download
Grab the latest `capyos-*.iso` from **Releases**.

## Install
1. Write the ISO to a USB with Rufus (ISO mode, GPT, UEFI) or boot it in a VM.
2. Boot it and press Enter on "Welcome to Capy OS".
3. Answer the installer's questions; it installs Arch, then Capy OS on first boot.

## Build the ISO
GitHub builds it automatically: Actions tab -> "Build Capy OS ISO" -> Run workflow.
Or on any Arch machine: `sudo bash build-capyos-iso.sh`

## Updating
Capy OS never updates on its own. Run `capy-update` when you choose to.
