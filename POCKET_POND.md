# Pocket Pond: Android / Termux build

Build the existing VRC6 Hello Frog ROM directly on Android without root or Windows. The original PowerShell build is unchanged.

## Install tools

Install Termux from https://f-droid.org/packages/com.termux/ (do not mix app or add-on signing sources). In Termux:

```sh
pkg update && pkg upgrade
pkg install git bash python python-pillow cc65
```

Keep the checkout in Termux's private home directory, not shared Android storage. If a package is unavailable, inspect `pkg search cc65` or `pkg search python-pillow` and report the result before continuing.

## Clone and build

```sh
mkdir -p ~/PocketPond
cd ~/PocketPond
git clone --branch pocket-pond/android-build https://github.com/atoadwhocodes/Hello_Frog.git
cd Hello_Frog
bash build.sh
```

The branch-specific clone is for testing before merge. After merge, use the default branch. The build regenerates CHR assets, assembles the main program plus three VRC6 audio units, links using `nes.cfg`, and checks the iNES header, mapper 24, PRG/CHR capacities, total ROM length, and prints SHA-256. A successful build produces `hello-pond.nes` (98,320 bytes). Failed builds leave any previous ROM in place; do not treat an older file as a new successful build. Generated CHR files may change in the checkout; review `git status --short` before committing.

## Play on Android

```sh
termux-setup-storage
mkdir -p ~/storage/downloads/PocketPond
cp hello-pond.nes ~/storage/downloads/PocketPond/
```

Grant storage access when prompted. Open the ROM in an NES emulator supporting mapper 24 (VRC6a) and expansion audio, e.g. RetroArch with FCEUmm. Test title screen, hat/tint selection, movement, jumps, swimming, and music/SFX. This is a VRC6 baseline, not yet an ATWC-1 ROM.

## Rebuild and verify

```sh
bash build.sh
sha256sum hello-pond.nes
bash build.sh
sha256sum hello-pond.nes
```

Matching hashes demonstrate repeatability with the same installed toolchain and assets. Record `uname -m`, `python --version`, `ca65 --version`, and `git rev-parse HEAD` with any bug report. Header validation does not prove runtime correctness. Native Android and emulator tests are pending.
