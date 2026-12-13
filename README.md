# Origins Mobile

Private Android test client using WoWee v3.1.56 with an ArcTouch input patch, an embedded Lua HUD and a separate local game data importer. Authentication is pinned to play.originswow.asia on port 3724.

## Install on a phone

1. Use ARM64 Android 13+ with Vulkan 1.3 support. Start with 28 GiB available if storing the import file on the phone.
2. Sign into GitHub with access to this private repository. Open [Releases](https://github.com/coinfeigm/origins-mobile/releases) and download OriginsMobile-arm64.apk from the desired beta. Install only the APK from your trusted build.
3. Transfer your own matching Origins-WotLK.origins file to the phone by USB file transfer or use an external drive accessible through the Android file picker. No debugging or PC Android software is required. The APK checks the entire file against pack.sha256.
4. Open Origins Mobile, choose the data file and keep the app open until login appears. After a successful import the phone copy of the source pack can be removed. Keep a backup on your PC.
5. Use a test account. Check movement and the 12 action slots, then hold the stick while tapping an ability. Try Jump, Use, and Menu > Edit.

This is a separate application (asia.originswow.mobile). The stock WoWee setup and USB updater target another package. This build uses the runner's temporary test signing key. Subsequent builds can require uninstalling and importing again. Keep your source pack. A stable signing key is needed before wider testing.

## Build

A main branch push or manual dispatch runs [Android beta](https://github.com/coinfeigm/origins-mobile/actions/workflows/android.yml) while the repository is private. It fetches the pinned engine revision, applies the patch, tests the input state and Lua HUD, and builds ARM64 with Java 17 and NDK 28.2.13676358. The workflow checks the signature, app ID, launcher, native libraries and HUD before creating a private prerelease. No Android emulator runs in CI.

The local packer requires Node 24. Use node tools/pack.cjs EXTRACTED_WOTLK COMPACT_MANIFEST OUTPUT.origins on your own curated data. A different pack requires changing the pinned digest and rebuilding. Never commit the game data, account settings or signing credentials.

## Upstream

[WoWee](https://github.com/Kelsidavis/WoWee/tree/5de56ef82ee7cc21e95e259871a2d1c0c4916ae2) provides the engine. Its [license](native/WoWee-LICENSE.txt) restricts commercial game use. This repository contains no extracted game assets.
