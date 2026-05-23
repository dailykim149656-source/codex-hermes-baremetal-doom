#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ASSET_DIR="$ROOT_DIR/artifacts/assets/freedoom"
ZIP_FILE="$ASSET_DIR/freedoom-0.13.0.zip"
WAD_FILE="$ASSET_DIR/freedoom2.wad"
URL="https://github.com/freedoom/freedoom/releases/download/v0.13.0/freedoom-0.13.0.zip"
ZIP_SHA256="3f9b264f3e3ce503b4fb7f6bdcb1f419d93c7b546f4df3e874dd878db9688f59"
WAD_SHA256="a8772e088847032510d97ba2312406a6998f21cbab44d4ff10696faa9c0ecd4b"

mkdir -p "$ASSET_DIR"

if [[ ! -f "$ZIP_FILE" ]]; then
  curl -L --fail --retry 3 --silent --show-error -o "$ZIP_FILE" "$URL"
fi

python3 - "$ZIP_FILE" "$WAD_FILE" "$ZIP_SHA256" "$WAD_SHA256" <<'PY'
import hashlib
import pathlib
import shutil
import sys
import zipfile

zip_path = pathlib.Path(sys.argv[1])
wad_path = pathlib.Path(sys.argv[2])
zip_sha = sys.argv[3]
wad_sha = sys.argv[4]

def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()

if sha256(zip_path) != zip_sha:
    raise SystemExit(f"Freedoom zip checksum mismatch: {zip_path}")

if not wad_path.exists():
    with zipfile.ZipFile(zip_path) as archive:
        matches = [name for name in archive.namelist() if name.endswith("freedoom2.wad")]
        if not matches:
            raise SystemExit("freedoom2.wad not found in Freedoom archive")
        with archive.open(matches[0]) as src, wad_path.open("wb") as dst:
            shutil.copyfileobj(src, dst)

if sha256(wad_path) != wad_sha:
    raise SystemExit(f"Freedoom WAD checksum mismatch: {wad_path}")

print(wad_path)
PY
