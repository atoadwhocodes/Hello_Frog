#!/usr/bin/env bash
set -euo pipefail

# Run with bash build.sh on Termux or Linux.
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
PYTHON=${PYTHON:-python3}
ASSEMBLER=${ASSEMBLER:-ca65}
LINKER=${LINKER:-ld65}
audio_root='frog assets/music & Sound Fx/hello_frog_vrc6_audio_pack_v1/hello_frog_vrc6_audio_pack_v1'

for tool in "$PYTHON" "$ASSEMBLER" "$LINKER"; do
    command -v "$tool" >/dev/null 2>&1 || { printf 'Missing required tool: %s\n' "$tool" >&2; exit 1; }
done
"$PYTHON" -c 'import PIL' || { printf '%s\n' 'Pillow missing: on Termux run pkg install python-pillow' >&2; exit 1; }

for source in hello-pond.asm nes.cfg gen-chr.py \
    "$audio_root/audio/audio_vrc6.asm" \
    "$audio_root/audio/audio_sfx_data_vrc6.asm" \
    "$audio_root/audio/audio_music_data_vrc6.asm"; do
    [[ -f "$source" ]] || { printf 'Missing source: %s\n' "$source" >&2; exit 1; }
done

work=$(mktemp -d "${TMPDIR:-/tmp}/hello-pond.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

printf '%s\n' '==> Generating CHR assets'
"$PYTHON" gen-chr.py
printf '%s\n' '==> Assembling game and VRC6 audio'
"$ASSEMBLER" hello-pond.asm -I "$audio_root" -o "$work/hello-pond.o"
for unit in audio_vrc6 audio_sfx_data_vrc6 audio_music_data_vrc6; do
    "$ASSEMBLER" "$audio_root/audio/$unit.asm" -I "$audio_root" -o "$work/$unit.o"
done

printf '%s\n' '==> Linking ROM'
"$LINKER" "$work/hello-pond.o" "$work/audio_vrc6.o" \
    "$work/audio_sfx_data_vrc6.o" "$work/audio_music_data_vrc6.o" \
    -C nes.cfg -o "$work/hello-pond.nes"

printf '%s\n' '==> Validating ROM header and size'
"$PYTHON" - "$work/hello-pond.nes" <<'PY'
import hashlib
import sys
from pathlib import Path

rom = Path(sys.argv[1]).read_bytes()
def require(ok, message):
    if not ok:
        raise SystemExit(message)

require(len(rom) >= 16 and rom[:4] == b'NES\x1a', 'Invalid iNES header')
require((rom[7] & 0x0c) == 0, 'Expected iNES 1.0 header')
require(not (rom[6] & 4), 'Unexpected trainer')
mapper = (rom[6] >> 4) | (rom[7] & 0xf0)
require(mapper == 24, f'Unexpected mapper: {mapper}')
require(rom[4:6] == bytes((4, 4)), 'Expected 64 KiB PRG and 32 KiB CHR')
require(len(rom) == 16 + 4 * 16384 + 4 * 8192, f'Unexpected ROM size: {len(rom)}')
print(f'PASS: mapper {mapper}, {len(rom)} bytes')
print(f'SHA-256: {hashlib.sha256(rom).hexdigest()}')
PY

# Only replace the previous ROM after successful validation.
mv -f -- "$work/hello-pond.nes" hello-pond.nes
printf '%s\n' 'Build completed: hello-pond.nes'
