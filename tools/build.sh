#!/usr/bin/env bash
set -euo pipefail
out="$PWD/dist"
mkdir -p "$out"
cd "$RUNNER_TEMP/engine"
export ANDROID_NDK_ROOT="$ANDROID_HOME/ndk/28.2.13676358"
export CMAKE_BUILD_PARALLEL_LEVEL=3
tools/build-android-deps.sh arm64-v8a
cd android
log="$RUNNER_TEMP/gradle.log"
for attempt in 1 2 3; do
  if ./gradlew :app:assembleRelease --no-daemon --max-workers=3 2>&1 | tee "$log"; then break; fi
  if [[ $attempt -eq 3 ]] || ! grep -Eq 'Received status code (429|50[0234])|Connection timed out|Read timed out' "$log"; then
    grep -E 'error:|CMake Error|^> |^FAILURE:|^Execution failed' "$log" | head -n 6 | cut -c1-400 | sed 's/^/::error::/' || true
    exit 1
  fi
  sleep $((attempt * 30))
done
apk="$out/OriginsMobile-arm64.apk"
cp app/build/outputs/apk/release/app-release.apk "$apk"
bt="$ANDROID_HOME/build-tools/34.0.0"
"$bt/apksigner" verify --print-certs "$apk"
"$bt/aapt" dump badging "$apk" > "$RUNNER_TEMP/badging"
grep -F "package: name='asia.originswow.mobile'" "$RUNNER_TEMP/badging"
grep -F "launchable-activity: name='com.wowee.client.OriginsActivity'" "$RUNNER_TEMP/badging"
python3 - "$apk" <<'PY'
from zipfile import ZipFile
import sys
with ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    for file in ['lib/arm64-v8a/libwowee.so','lib/arm64-v8a/libSDL3.so',
                 'assets/Data/expansions/wotlk/interface/addons/ArcTouch/ArcTouch.lua',
                 'assets/Data/expansions/wotlk/interface/addons/ArcTouch/ArcTouch.toc',
                 'assets/Data/expansions/wotlk/expansion.json']:
        assert z.getinfo(file).file_size>0,file
PY
cd "$out"
sha256sum OriginsMobile-arm64.apk > SHA256SUMS
