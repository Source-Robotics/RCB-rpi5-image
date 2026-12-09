#!/bin/bash

set -xe

export DEBIAN_FRONTEND=noninteractive
sudo apt-get update
sudo apt-get install -y parted pv rsync wget systemd-container qemu-user-static make zip zstd xz-utils
# For the par6 profile's phase2-host: fdtget / fdtput (the Pi 5 device trees) and git (the runtime's setup script).
sudo apt-get install -y device-tree-compiler git
# For build.sh: fills the image's free blocks with zeros before it is compressed.
sudo apt-get install -y zerofree
