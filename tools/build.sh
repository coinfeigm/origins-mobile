#!/usr/bin/env bash
set -euo pipefail
out="$PWD/dist"
mkdir -p "$out"
cd "$RUNNER_TEMP/engine"
export ANDROID_NDK_ROOT="$ANDROID_HOME/ndk/28.2.13676358"
export CMAKE_BUILD_PARALLEL_LEVEL=3
tools/build-android-deps.sh arm64-v8a
cd android
./gradlew :app:assembleRelease --no-daemon --max-workers=3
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
