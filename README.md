# RCB-rpi5-image

**The SD card image for the RCB robot control box: write it to a card, switch the box on, and the PAR6 runtime
starts.** One file holds the whole system: an Ubuntu 24.04 base with a real-time kernel, RCB-Runtime with its Python
environment, and the PAR6 description package, set up for the box's Raspberry Pi 5.

[Download](https://github.com/Source-Robotics/RCB-rpi5-image/releases) ·
[Documentation](https://docs.source-robotics.com/par6/latest/rcb/05-software-setup/) ·
[RCB-Runtime](https://github.com/Source-Robotics/RCB-Runtime) ·
[Discord](https://discord.com/invite/prjUvjmGpZ)

[![Status](https://img.shields.io/badge/status-beta,_no_release_yet-143952?style=flat-square)](https://github.com/Source-Robotics/RCB-rpi5-image/releases)
[![Platform](https://img.shields.io/badge/platform-Raspberry_Pi_5-143952?style=flat-square)](https://github.com/Source-Robotics/RCB-Robot-Control-Box)
[![License](https://img.shields.io/badge/license-Apache--2.0-143952?style=flat-square)](https://github.com/Source-Robotics/RCB-rpi5-image/blob/main/LICENSE)
[![Discord](https://img.shields.io/discord/1072498136284667955?style=flat-square&logo=discord&logoColor=white&label=discord&color=292B37)](https://discord.com/invite/prjUvjmGpZ)

> [!NOTE]
> The image is in testing on the robot and has no release yet. The first release will be on the
> [releases page](https://github.com/Source-Robotics/RCB-rpi5-image/releases). Until then, set a box up by hand:
> [Software setup](https://docs.source-robotics.com/par6/latest/rcb/05-software-setup/) in the PAR6 manual.

## Install

You need the [RCB control box](https://github.com/Source-Robotics/RCB-Robot-Control-Box) with its Raspberry Pi 5,
a microSD card of 32 GB or more, and a computer with a card reader.

1. Download the `.img.zst` file from the latest release. Do not unpack it.
2. Open [Raspberry Pi Imager](https://www.raspberrypi.com/software/). Device: **Raspberry Pi 5**. Operating
   system: **Use custom**, then the file. Storage: the card.
3. Choose **Skip customisation** when Imager offers it: the image makes its own user and names the box itself.
4. Write the card, put it in the box, connect Ethernet, and switch the box on. The first start takes a few minutes.

## Quick start

The front panel shows the box's address. Open the dashboard in a browser on the same network:

```
http://par6-xxxx.local
```

`par6-xxxx` is the box's name, made from its serial number at the first start; the panel's Info page shows it.
The address the panel shows works too, as does `http://10.42.0.1` over the box's own Wi-Fi hotspot (switched on at
the front panel).

Log in over SSH as `robot` with the password `boxsetup`. It is the same on every box and it is public: until you
change it, anyone on the network can log in. The dashboard shows a red banner with **Change the password…** for as
long as it is set.

## What is on the card

| Part | What the image has |
|---|---|
| **System** | Ubuntu 24.04.2 LTS (arm64) with the real-time kernel `6.8.4-rt11` (PREEMPT_RT). The kernel and boot firmware packages are held: `apt upgrade` does not replace them. No automatic package updates. |
| **Real-time settings** | No limit on real-time tasks (`sched_rt_runtime_us = -1`), memory compaction off, the robot's service allowed `SCHED_FIFO 99` and locked memory. The runtime puts its control loop alone on core 3 and the CAN chip's interrupt alone on core 2. |
| **The runtime** | An [RCB-Runtime](https://github.com/Source-Robotics/RCB-Runtime) release, installed by its own updater as a box installs an update; its Python 3.11 environment; the PAR6 description package. `autorun.service` starts it at power-on. Its shared memory stays when the `robot` user logs out (logind's `RemoveIPC=no`). |
| **Updates** | From the dashboard: download a new runtime release from the public link, or upload the file on a network without internet. No GitHub account needed. A new Ubuntu or kernel comes as a new image; "Save this box" carries the box's own data over. |
| **Network** | Ethernet from the router, or an address of its own when none answers; a fixed address can be set in the dashboard, and the box checks that no other device has it. The dashboard on port 80 and 8081. The box's own Wi-Fi hotspot, off until switched on. |
| **Tools** | `cyclictest` (rt-tests), `can-utils`, `i2c-tools`. |

Measured on a Raspberry Pi 5 in a control box (2026-12-11): `cyclictest` on all four cores, 1 ms interval, for
5 minutes with every core under full load (`stress-ng`). Average 9 µs, 99.99 % of wake-ups within 74 µs, the
longest 112 µs. The runtime's control loop runs every 4 ms.

<details>
<summary><b>Build the image yourself</b></summary>

GitHub Actions builds the image on every push that changes the build
([`.github/workflows/build.yml`](https://github.com/Source-Robotics/RCB-rpi5-image/blob/main/.github/workflows/build.yml)):
about an hour on `ubuntu-24.04`, the result is the workflow run's `rpi-image-par6` artifact. Start one by hand from
the Actions tab (**Run workflow**).

On an x86-64 Ubuntu 24.04 computer, as the workflow does it (only tried on GitHub Actions so far):

```
.github/workflows/setup-dependencies.sh
.github/workflows/build.sh par6
```

The card image is `out/rcb-par6-rt-arm64.img.zst`. `make par6` alone leaves the image unpacked,
`out/rcb-par6-rt-arm64.img`.

The build downloads Ubuntu's Raspberry Pi image, the real-time kernel packages (from this repository's releases,
checked against their SHA-256) and the runtime's release file named in
[`image_builder/data/par6/config.ini`](https://github.com/Source-Robotics/RCB-rpi5-image/blob/main/image_builder/data/par6/config.ini),
then sets the system up inside the image under QEMU. How the builder works:
[docs/BuilderDesignAndUsageGuide.md](https://github.com/Source-Robotics/RCB-rpi5-image/blob/main/docs/BuilderDesignAndUsageGuide.md).

</details>

<details>
<summary><b>What is in this repository</b></summary>

| Folder or file | What it is |
|---|---|
| `image_builder/data/noble-rt/` | The base: Ubuntu 24.04 for the Raspberry Pi with the real-time kernel and its settings |
| `image_builder/data/par6/` | The robot box layer: packages, the robot's user, the runtime from its release file, the box's network, hotspot and name helpers (`rootfs/usr/local/sbin/rcb-*`) |
| `image_builder/`, `ros-rt-img` | The image builder: downloads an image, mounts it, runs the profiles' scripts in it |
| `.github/workflows/` | The build on GitHub Actions |
| `Makefile` | `make par6` builds the image, `make noble-rt` the base alone |
| `scripts/cleanup.sh` | Unmounts what a failed build left behind |
| `docs/` | The builder's design guide |

The releases hold the card images and the files the build downloads: the kernel packages, the runtime's release
files and one Python wheel the runtime needs.

</details>

## Credits

The image builder and the real-time base come from
[ros-realtime/ros-realtime-rpi4-image](https://github.com/ros-realtime/ros-realtime-rpi4-image) by Shuhao Wu and
its contributors; the real-time kernel packages from
[shuhaowu/rt-kernel-docker-builder](https://github.com/shuhaowu/rt-kernel-docker-builder/releases/tag/6.8.4-r11).
This repository started as a fork of the first and keeps only what the RCB image uses; the other images (ROS 2,
Raspberry Pi 3 and 4, Ubuntu 20.04 and 22.04) are in the original.

Ubuntu is a registered trademark of Canonical Ltd. This image is based on Ubuntu; it is not made or endorsed by
Canonical.

## Community

Ask in [Discussions](https://github.com/orgs/Source-Robotics/discussions), chat on
[Discord](https://discord.com/invite/prjUvjmGpZ), report a bug in
[Issues](https://github.com/Source-Robotics/RCB-rpi5-image/issues). Follow Source Robotics:

[![Discord](https://img.shields.io/discord/1072498136284667955?style=flat-square&logo=discord&logoColor=white&label=discord&color=143952)](https://discord.com/invite/prjUvjmGpZ)
[![Discussions](https://img.shields.io/badge/discussions-ask_a_question-143952?style=flat-square&logo=github&logoColor=white)](https://github.com/orgs/Source-Robotics/discussions)
[![YouTube](https://img.shields.io/badge/youtube-%40source--robotics-143952?style=flat-square&logo=youtube&logoColor=white)](https://www.youtube.com/@source-robotics)
[![Instagram](https://img.shields.io/badge/instagram-%40source__robotics-143952?style=flat-square&logo=instagram&logoColor=white)](https://www.instagram.com/source_robotics/)
[![X](https://img.shields.io/badge/x-%40SourceRobotics-143952?style=flat-square&logo=x&logoColor=white)](https://x.com/SourceRobotics)
[![LinkedIn](https://img.shields.io/badge/linkedin-Source_Robotics-143952?style=flat-square&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPHBhdGggZmlsbD0id2hpdGUiIGQ9Ik0yMC40NDcgMjAuNDUyaC0zLjU1NHYtNS41NjljMC0xLjMyOC0uMDI3LTMuMDM3LTEuODUyLTMuMDM3LTEuODUzIDAtMi4xMzYgMS40NDUtMi4xMzYgMi45Mzl2NS42NjdIOS4zNTFWOWgzLjQxNHYxLjU2MWguMDQ2Yy40NzctLjkgMS42MzctMS44NSAzLjM3LTEuODUgMy42MDEgMCA0LjI2NyAyLjM3IDQuMjY3IDUuNDU1djYuMjg2ek01LjMzNyA3LjQzM2MtMS4xNDQgMC0yLjA2My0uOTI2LTIuMDYzLTIuMDY1IDAtMS4xMzguOTItMi4wNjMgMi4wNjMtMi4wNjMgMS4xNCAwIDIuMDY0LjkyNSAyLjA2NCAyLjA2MyAwIDEuMTM5LS45MjUgMi4wNjUtMi4wNjQgMi4wNjV6bTEuNzgyIDEzLjAxOUgzLjU1NVY5aDMuNTY0djExLjQ1MnpNMjIuMjI1IDBIMS43NzFDLjc5MiAwIDAgLjc3NCAwIDEuNzI5djIwLjU0MkMwIDIzLjIyNy43OTIgMjQgMS43NzEgMjRoMjAuNDUxQzIzLjIgMjQgMjQgMjMuMjI3IDI0IDIyLjI3MVYxLjcyOUMyNCAuNzc0IDIzLjIgMCAyMi4yMjIgMGguMDAzeiIvPjwvc3ZnPg%3D%3D)](https://www.linkedin.com/company/source-robotics/)
[![Blog](https://img.shields.io/badge/blog-source--robotics.com-143952?style=flat-square&logo=rss&logoColor=white)](https://source-robotics.com/blogs/blog)

## Licensing

The repository is under the [Apache License 2.0](https://github.com/Source-Robotics/RCB-rpi5-image/blob/main/LICENSE),
as the project it is based on. A card image holds Ubuntu, the Linux kernel and many other packages, each under its
own licence; the runtime on it is under the
[GNU GPL v3](https://github.com/Source-Robotics/RCB-Runtime/blob/main/LICENSE), RCB-Runtime's licence.
