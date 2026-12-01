"""Put the on-device speech model into the app.

Copies the trimmed, int8 Quran Whisper (built by trim_vocab.py into
build/whisper_onnx/), under the names the app expects, with manifest.json
(each file's size and SHA-256), to the two places a build takes it from:

- mobile/assets/models/: bundled in the `sideload` build (an APK installed by
  hand), which copies it to its own storage on first use: Taraweeh mode works
  offline from the first run.
- mobile/android/model_pack/src/main/assets/: the `model_pack` asset pack of
  the `play` build (an AAB for Google Play), which Play downloads right after
  the install (fast-follow) and the app opens where Play put it.

The model files are not kept in git (55 MB). A release build must be made
after running this script; a build without it says it has no speech model.

    py tools/whisper_export/install_model.py           # copy and write the manifest
    py tools/whisper_export/install_model.py --check   # the bundle matches build/whisper_onnx
"""

from __future__ import annotations

import argparse
import hashlib
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "build" / "whisper_onnx"
BUNDLE = ROOT / "mobile" / "assets" / "models"
PACK = ROOT / "mobile" / "android" / "model_pack" / "src" / "main" / "assets"
TARGETS = (BUNDLE, PACK)

MODEL = "quran-basetrim"
# Bump when the model changes: the app then replaces its installed copy.
VERSION = 1
FILES = {
    "encoder.int8.onnx": f"{MODEL}-encoder.int8.onnx",
    "decoder.int8.onnx": f"{MODEL}-decoder.int8.onnx",
    "tokens.txt": f"{MODEL}-tokens.txt",
}


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            h.update(chunk)
    return h.hexdigest()


def manifest(directory: Path, names: dict[str, str]) -> dict:
    files = {}
    for target, source in names.items():
        path = directory / source
        files[target] = {"bytes": path.stat().st_size, "sha256": sha256(path)}
    return {"model": MODEL, "version": VERSION, "files": files}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    missing = [s for s in FILES.values() if not (SOURCE / s).exists()]
    if missing:
        print(f"missing in {SOURCE}: {missing}", file=sys.stderr)
        print("run export_quran_whisper.py, then trim_vocab.py", file=sys.stderr)
        return 1
    want = manifest(SOURCE, FILES)
    if args.check:
        stale = [t for t in TARGETS if not current(t, want)]
        for t in stale:
            print(f"the model in {t} is missing or stale; run install_model.py", file=sys.stderr)
        if stale:
            return 1
        print("bundled model and asset pack are current")
        return 0
    text = json.dumps(want, indent=2) + "\n"
    total = sum(f["bytes"] for f in want["files"].values())
    for target_dir in TARGETS:
        target_dir.mkdir(parents=True, exist_ok=True)
        for target, source in FILES.items():
            shutil.copyfile(SOURCE / source, target_dir / target)
        # Written last: a manifest says the files beside it are whole.
        (target_dir / "manifest.json").write_bytes(text.encode("utf-8"))
        print(f"{MODEL} v{VERSION}: {total / 1e6:.1f} MB in {target_dir}")
    return 0


def current(directory: Path, want: dict) -> bool:
    path = directory / "manifest.json"
    have = json.loads(path.read_text(encoding="utf-8")) if path.exists() else None
    return have == want and all((directory / f).exists() for f in FILES)


if __name__ == "__main__":
    sys.exit(main())
