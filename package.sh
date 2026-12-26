#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="${1:-v1.0.1}"
OUT_DIR="${ROOT}/dist"
OUT_ZIP="${OUT_DIR}/Vesperveil-Shaders-${VERSION}.zip"

mkdir -p "${OUT_DIR}"

python3 - "${ROOT}" "${OUT_ZIP}" <<'PY'
from pathlib import Path
from tempfile import TemporaryDirectory
import sys
import zipfile

root, output = map(Path, sys.argv[1:])
files = [root / name for name in (
    'LICENSE', 'README.md', 'README.zh-CN.md', 'docs/cover.jpg', 'docs/end-palettes.jpg',
)]
files.extend(sorted(f for f in (root / 'shaders').rglob('*') if f.is_file()))
entries = [(path, path.relative_to(root)) for path in files]
# Older OptiFine checks ZipFile.getEntry for each dimension, not file prefixes.
dirs = sorted({p for _, name in entries for p in name.parents if p != Path('.')})
required = {'shaders/', 'shaders/shaders.properties'}
for world in ('world0', 'world-1', 'world1'):
    required.update(f'shaders/{world}/{name}' for name in ('', 'final.vsh', 'final.fsh'))

# Validate before replacing a previously working build.
with TemporaryDirectory(dir=output.parent) as temp:
    archive = Path(temp) / output.name
    with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for directory in dirs:
            z.write(root / directory, directory.as_posix() + '/')
        for path, name in entries:
            z.write(path, name.as_posix())

    with zipfile.ZipFile(archive) as z:
        missing = required.difference(z.namelist())
        if missing:
            raise SystemExit(f"Missing shader pack entries: {sorted(missing)}")
        corrupt = z.testzip()
        if corrupt is not None:
            raise SystemExit(f"Invalid ZIP member: {corrupt}")
    archive.replace(output)

print(f"Built {output} ({output.stat().st_size} bytes, {len(files)} files, {len(dirs)} directories)")
PY
