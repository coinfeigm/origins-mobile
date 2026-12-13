#!/usr/bin/env bash
set -euo pipefail
home=$PWD
engine="$RUNNER_TEMP/engine"
rev=5de56ef82ee7cc21e95e259871a2d1c0c4916ae2
git clone -q --depth 1 --branch v3.1.56 https://github.com/Kelsidavis/WoWee.git "$engine"
cd "$engine"
[[ "$(git rev-parse HEAD)" == "$rev" ]]
git submodule update --init --depth 1 extern/imgui extern/vk-bootstrap
git apply "$home/native/ArcTouch.patch"
python3 "$home/tools/customize.py" "$engine"
git diff --check
g++ -std=c++20 -Wall -Wextra -Werror -Iinclude "$home/native/bridge_test.cpp" -o "$RUNNER_TEMP/bridge"
"$RUNNER_TEMP/bridge"
cp -r extern/lua-5.1.5/src "$RUNNER_TEMP/lua"
make -C "$RUNNER_TEMP/lua" -j2 generic
(cd "$home"; "$RUNNER_TEMP/lua/lua" test.lua)
mkdir -p "$RUNNER_TEMP/java"
javac -d "$RUNNER_TEMP/java" "$home/android/PackReader.java" "$home/tools/CheckPack.java"
