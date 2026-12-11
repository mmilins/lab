#!/usr/bin/env bash
# Usage: make-vm.sh <name> [vcpus] [memory_mib] [disk_gb]
set -euo pipefail
NAME=${1:?vm name}; CPUS=${2:-2}; MEM=${3:-2048}; DISK=${4:-20}
IMG_DIR=/var/lib/libvirt/images
BASE=$IMG_DIR/noble-base.qcow2
DISK_PATH=$IMG_DIR/$NAME.qcow2
HERE=$(cd "$(dirname "$0")" && pwd)

# Remove an old VM with the same name (lab VMs are disposable)
if virsh dominfo "$NAME" &>/dev/null; then
  virsh destroy "$NAME" 2>/dev/null || true
  virsh undefine "$NAME" --nvram 2>/dev/null || virsh undefine "$NAME"
fi
sudo rm -f "$DISK_PATH"

# Thin overlay on top of the read-only base image
sudo qemu-img create -f qcow2 -F qcow2 -b "$BASE" "$DISK_PATH" "${DISK}G"

virt-install \
  --name "$NAME" \
  --vcpus "$CPUS" --memory "$MEM" \
  --osinfo ubuntu24.04 \
  --import \
  --disk path="$DISK_PATH",format=qcow2,bus=virtio \
  --network network=default,model=virtio \
  --cloud-init user-data="$HERE/user-data.yaml",meta-data=<(printf 'instance-id: %s\nlocal-hostname: %s\n' "$NAME-$(date +%s)" "$NAME") \
  --graphics none --noautoconsole