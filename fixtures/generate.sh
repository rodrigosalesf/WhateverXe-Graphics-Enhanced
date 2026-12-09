#!/usr/bin/env bash
set -euo pipefail
output=${1:-fixtures/generated}
mkdir -p "$output"
while read -r encoder extension name; do
    ffmpeg -nostdin -hide_banner -loglevel error -y -f lavfi -i 'testsrc2=size=320x180:rate=1' \
        -frames:v 1 -an -pix_fmt yuv420p -threads 2 -c:v "$encoder" "$output/$name.$extension"
done <<'FORMATS'
libvpx webm vp8
libvpx-vp9 mp4 vp9
libaom-av1 mp4 av1
FORMATS
python3 - "$output" <<'PY'
import hashlib
import struct
import zlib
from pathlib import Path
import sys

out = Path(sys.argv[1])
codes = [round(step / 63 * 255) for step in range(64)]
(out / "srgb-six-bit-ramp.csv").write_text("step,channel_code\n" + "".join(
    f"{step},{value}\n" for step, value in enumerate(codes)
))

def png_chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

raw = b"\x00" + bytes(channel for value in codes for channel in (value, value, value))
header = struct.pack(">IIBBBBB", len(codes), 1, 8, 2, 0, 0, 0)
(out / "srgb-six-bit-ramp.png").write_bytes(
    b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", header) + png_chunk(b"sRGB", b"\x00")
    + png_chunk(b"IDAT", zlib.compress(raw)) + png_chunk(b"IEND", b"")
)
lines = [f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.name}"
         for path in sorted(out.iterdir()) if path.suffix in {".mp4", ".webm", ".png", ".csv"}]
(out / 'SHA256SUMS.txt').write_text('\n'.join(lines) + '\n')
PY
