#!/usr/bin/env bash
set -euo pipefail

if ! command -v pacman >/dev/null 2>&1; then
  echo "pacman not found; this script is for Arch Linux." >&2
  exit 1
fi

if pacman -Q mako >/dev/null 2>&1; then
  echo "Note: 'mako' is installed. This script will not remove it."
fi

packages=(
  # Core + portals (screenshare / file dialogs)
  hyprland
  xorg-xwayland
  xdg-desktop-portal
  xdg-desktop-portal-hyprland
  xdg-desktop-portal-gtk
  xdg-utils
  xdg-user-dirs
  qt5-wayland
  qt6-wayland

  # Auth agent (for GUI privilege prompts)
  polkit-gnome

  # Audio (Wayland-friendly stack)
  pipewire
  pipewire-pulse
  wireplumber
  pavucontrol
  pamixer
  playerctl

  # Common Hyprland companions
  waybar
  hyprpaper
  hyprlock
  hypridle
  wlogout

  # Screenshots / clipboard
  grim
  slurp
  wl-clipboard
  swappy

  # Notifications (NOT mako)
  swaync

  # Tray applets (optional but common)
  network-manager-applet
  blueman

  # Brightness
  brightnessctl

  # Apps referenced by the default hyprland.conf in this folder
  dolphin
)

installable=()
missing=()
for pkg in "${packages[@]}"; do
  if pacman -Si "$pkg" >/dev/null 2>&1; then
    installable+=("$pkg")
  else
    missing+=("$pkg")
  fi
done

if ((${#missing[@]})); then
  echo "Skipping packages not found in repos:"
  printf '  - %s\n' "${missing[@]}"
  echo
fi

echo "About to install/upgrade ${#installable[@]} packages (mako is NOT included)."
echo "You will be prompted for your sudo password by pacman."
echo

set -x
sudo pacman -Syu --needed "${installable[@]}"
