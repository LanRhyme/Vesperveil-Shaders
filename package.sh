#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="${1:-v1.1.3}"
OUT_DIR="${ROOT}/dist"
OUT_ZIP="${OUT_DIR}/Vesperveil-Shaders-${VERSION}.zip"

mkdir -p "${OUT_DIR}"
rm -f "${OUT_ZIP}"

python3 - "${ROOT}" "${OUT_ZIP}" <<'PY'
import sys, zipfile
from pathlib import Path

root = Path(sys.argv[1])
out_zip = Path(sys.argv[2])
include_top = ('LICENSE', 'README.md', 'README.zh-CN.md', 'docs/cover.jpg', 'docs/end-palettes.jpg', 'shaders')

files = []
for name in include_top:
    p = root / name
    if p.is_file():
        files.append(p)
    elif p.is_dir():
        files.extend(sorted(f for f in p.rglob('*') if f.is_file()))

with zipfile.ZipFile(out_zip, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for f in files:
        z.write(f, f.relative_to(root).as_posix())

with zipfile.ZipFile(out_zip) as z:
    assert z.testzip() is None
    print(f"Built {out_zip} ({out_zip.stat().st_size} bytes, {len(z.namelist())} files)")
PY
