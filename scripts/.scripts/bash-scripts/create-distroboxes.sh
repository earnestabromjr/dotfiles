#!/usr/bin/env bash
set -Eeuo pipefail

BASE="$HOME/Distrobox"

# Ensure required applications exist
for cmd in distrobox podman; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: $cmd is not installed."
    exit 1
  fi
done

# Verify Podman is working
if ! podman info >/dev/null 2>&1; then
  echo "Error: Podman is not available."
  exit 1
fi

# Create a Distrobox if it doesn't already exist
create_box() {
  local name="$1"
  local image="$2"
  local home="$3"
  local init="${4:-false}"

  mkdir -p "$home"

  if podman container exists "$name"; then
    echo "[SKIP] $name already exists."
    return
  fi

  echo "[CREATE] $name"

  local args=(
    --name "$name"
    --image "$image"
    --home "$home"
  )

  if [[ "$init" == "true" ]]; then
    args+=(--init)
  fi

  CONTAINER_MANAGER=podman distrobox create "${args[@]}"
}

echo "===================================="
echo " Creating development environments"
echo "===================================="

create_box rocky \
  docker.io/rockylinux:10.3 \
  "$BASE/rocky"

create_box almalinux \
  docker.io/almalinux:10.3 \
  "$BASE/almalinux"

create_box amazonlinux \
  docker.io/amazonlinux:2023 \
  "$BASE/amazonlinux"

create_box ubuntu \
  docker.io/library/ubuntu:26.04 \
  "$BASE/ubuntu"

echo
echo "===================================="
echo " Creating systemd environments"
echo "===================================="

create_box rocky-systemd \
  docker.io/rockylinux:10.3 \
  "$BASE/rocky-systemd" true

create_box amazonlinux-systemd \
  docker.io/amazonlinux:2023 \
  "$BASE/amazonlinux-systemd" true

create_box ubuntu-systemd \
  docker.io/library/ubuntu:26.04 \
  "$BASE/ubuntu-systemd" true

echo
echo "===================================="
echo " Distrobox creation complete!"
echo "===================================="

distrobox list
