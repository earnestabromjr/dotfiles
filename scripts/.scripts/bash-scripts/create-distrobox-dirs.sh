#!/usr/bin/env bash
set -Eeuo pipefail

BASE="$HOME/Distrobox"
PROJECTS="$HOME/Projects"

echo "Creating Distrobox home directories..."

mkdir -p "$BASE"/{rocky,almalinux,amazonlinux,ubuntu}
mkdir -p "$BASE"/{rocky-systemd,amazonlinux-systemd,ubuntu-systemd}

echo "Creating shared project directories..."

mkdir -p "$PROJECTS"/{ansible,terraform,kubernetes,docker,aws,scripts}

echo
echo "Directory structure created:"
tree -L 3 "$HOME/Distrobox" "$PROJECTS" 2>/dev/null ||
  find "$BASE" "$PROJECTS" -maxdepth 2 -type d | sort

echo
echo "Done!"
