#!/usr/bin/env bash
# Draw Google Play's icon, feature graphic and phone screenshots from the app
# into docs/store/, in the goldens' Linux image (needs Docker).
set -euo pipefail
tool="$(cd "$(dirname "$0")" && pwd)"
mobile="$(dirname "$tool")"
out="$(dirname "$mobile")/docs/store"
mkdir -p "$out"
version="$(sed -nE 's/^\s*flutter-version:\s*"?([0-9.]+)"?.*/\1/p' "$mobile/../.github/workflows/ci.yml" | head -1)"
if command -v cygpath >/dev/null 2>&1; then
  mobile="$(cygpath -m "$mobile")"
  out="$(cygpath -m "$out")"
  export MSYS_NO_PATHCONV=1
fi
docker run --rm --platform linux/amd64 -e PUB_CACHE=/pub-cache \
  -v "$mobile:/src:ro" -v "$out:/out" -v rafiq-pub-cache:/pub-cache \
  "rafiq-goldens:$version" bash -euc '
    mkdir /work
    tar -C /src --exclude=./.dart_tool --exclude=./build --exclude=./android/.gradle -cf - . | tar -C /work -xf -
    cd /work
    flutter pub get >/dev/null
    flutter test tool/store_assets_test.dart
    cp tool/store_out/*.png /out/
  '
