#!/bin/bash

set -xe

make $1
sudo chown -R $(id -u):$(id -g) out

# The free blocks of the root partition still hold the files that were deleted from them during the build (the
# folder of Python packages the par6 profile installs from, the packages apt downloaded). Fill them with zeros,
# so they compress to almost nothing. GitHub takes release files up to 2 GiB; the par6 image with the runtime in it
# was 1.93 GiB without this (build of 2026-12-09).
for img in out/*.img; do
  loop="$(sudo losetup --find --partscan --show "$img")"
  sudo udevadm settle
  sudo zerofree "${loop}p2"
  # -n: check only, change nothing. It ends with an error if the filesystem is not clean.
  sudo e2fsck -f -n "${loop}p2"
  sudo losetup --detach "$loop"
done

echo "Before compression:"
ls -lh out/
cd out

echo "After compression:"
time zstd -12 *.img
ls -lh .
