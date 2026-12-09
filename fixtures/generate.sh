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
from pathlib import Path
import sys

out = Path(sys.argv[1])
lines = [f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.name}"
         for path in sorted(out.iterdir()) if path.suffix in {".mp4", ".webm"}]
(out / 'SHA256SUMS.txt').write_text('\n'.join(lines) + '\n')
PY
