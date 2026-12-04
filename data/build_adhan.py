"""The adhan recordings the Android app plays at prayer time.

The source is data/adhan/adhan.mp3, the recording the app's owner chose for
every prayer (SHA-1 pinned below; its origin is in
mobile/assets/adhan/NOTICE.txt): MP3, 44.1 kHz stereo, 3 min 33 s, of
which the first 8.7 s are silence; it peaks above full scale.

Two files are made from it, in mobile/android/app/src/main/res/raw/ (Android
plays a notification's sound from there, by name, so these names stay):

    adhan_full.mp3    the whole adhan from its first sound (the leading
                      silence would hold the notification mute for 9 s),
                      mono 22.05 kHz, set to a peak of -1 dBFS
    adhan_takbir.mp3  its opening, up to the silence after the second
                      voiced phrase, with a short fade (the owner confirms
                      by ear that this is the four takbirs)

Usage:
    py data/build_adhan.py          # make both files from the source
    py data/build_adhan.py --check  # CI: the source is the pinned one, both files exist

Making them needs PyAV and numpy (`pip install av numpy`); the check needs
nothing.
"""

from __future__ import annotations

import argparse
import hashlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "data" / "adhan" / "adhan.mp3"
SHA1 = "963d6696d2e33cce75c3d9bf7ddff2609e3d0ea8"
RAW_DIR = ROOT / "mobile" / "android" / "app" / "src" / "main" / "res" / "raw"
FULL = RAW_DIR / "adhan_full.mp3"
TAKBIR = RAW_DIR / "adhan_takbir.mp3"

# In the source's time: the first sound is at 8.7 s, so the files start
# 0.3 s before it. The second voiced phrase ends at 45.8 s and the third
# begins at 46.9 s: the takbir's cut falls in the silence between them.
START_SECONDS = 8.4
TAKBIR_SECONDS = 46.3
FADE_SECONDS = 0.3
PEAK_DBFS = -1.0
RATE = 22_050
BITRATE = 48_000


class BuildError(Exception):
    """A source inconsistency. Always fatal."""


def sha1(path: Path) -> str:
    return hashlib.sha1(path.read_bytes()).hexdigest()


def check() -> None:
    if not SOURCE.exists():
        raise BuildError(f"{SOURCE} is missing")
    if sha1(SOURCE) != SHA1:
        raise BuildError(f"{SOURCE.name} is not the pinned recording (SHA-1 {sha1(SOURCE)})")
    for path in (FULL, TAKBIR):
        if not path.exists():
            raise BuildError(f"{path} is missing: run `py data/build_adhan.py`")
    # Android refuses two raw resources of the same name.
    names = [p.stem for p in RAW_DIR.iterdir() if p.suffix != ".xml"]
    if len(names) != len(set(names)):
        raise BuildError(f"two raw resources share a name in {RAW_DIR}: {sorted(names)}")


def build() -> None:
    if not SOURCE.exists() or sha1(SOURCE) != SHA1:
        raise BuildError(f"{SOURCE} is missing or is not the pinned recording")
    try:
        import av
        import numpy as np
    except ImportError as e:
        raise BuildError("making the files needs PyAV and numpy: pip install av numpy") from e

    with av.open(str(SOURCE)) as source:
        stream = source.streams.audio[0]
        rate = RATE
        resampler = av.AudioResampler(format="flt", layout="mono", rate=rate)
        chunks = [
            resampled.to_ndarray().reshape(-1)
            for frame in source.decode(stream)
            for resampled in resampler.resample(frame)
        ]
        chunks += [flushed.to_ndarray().reshape(-1) for flushed in resampler.resample(None)]
    samples = np.concatenate(chunks).astype(np.float32)
    takbir_end = int((TAKBIR_SECONDS - START_SECONDS) * rate)
    samples = samples[int(START_SECONDS * rate) :]
    peak = float(np.abs(samples).max())
    if peak <= 0:
        raise BuildError(f"{SOURCE.name} is silent")
    samples *= 10 ** (PEAK_DBFS / 20) / peak

    def write(path: Path, x: np.ndarray) -> None:
        with av.open(str(path), "w", format="mp3") as target:
            out = target.add_stream("libmp3lame", rate=rate)
            out.layout = "mono"
            out.bit_rate = BITRATE
            frame = av.AudioFrame.from_ndarray(x.reshape(1, -1), format="flt", layout="mono")
            frame.sample_rate = rate
            for packet in out.encode(frame):
                target.mux(packet)
            for packet in out.encode(None):
                target.mux(packet)
        print(f"{path.name}: {path.stat().st_size:,} bytes, {len(x) / rate:.1f} s")

    write(FULL, samples)
    takbir = samples[:takbir_end].copy()
    fade = int(FADE_SECONDS * rate)
    takbir[-fade:] *= np.linspace(1, 0, fade, dtype=np.float32)
    write(TAKBIR, takbir)
    for old in (RAW_DIR / "adhan_full.ogg", RAW_DIR / "adhan_takbir.ogg"):
        old.unlink(missing_ok=True)
    print(f"gain {PEAK_DBFS - 20 * np.log10(peak):+.1f} dB")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true", help="only verify the source and the files")
    args = parser.parse_args()
    try:
        if args.check:
            check()
        else:
            build()
            check()
    except BuildError as e:
        print(f"error: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
