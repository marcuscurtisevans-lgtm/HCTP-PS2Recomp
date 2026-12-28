#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
sdk="${PS2_SDK:-sdk}"
if [ ! -f "$sdk/cmake/Ps2Recomp.cmake" ] && [ -f ../PS2-ELFRecomp/cmake/Ps2Recomp.cmake ]; then sdk=../PS2-ELFRecomp; fi
missing=0
for f in "$sdk/cmake/Ps2Recomp.cmake" config/game.toml src/game/glb_model.cpp src/game/mod_packs.cpp src/game/vu1_native_overrides.cpp; do
 if [ -f "$f" ]; then printf 'OK %s\n' "$f"; else printf 'MISSING %s\n' "$f"; missing=1; fi
done
if command -v xcrun >/dev/null 2>&1; then xcrun --sdk iphoneos --show-sdk-path || missing=1; else echo 'MISSING Xcode iPhoneOS SDK'; missing=1; fi
if [ -d generated/game ]; then echo 'Generated game directory exists'; else echo 'Generated game sources not present; generation required'; fi
printf '\nSDK platform assumptions to review:\n'
if [ -d "$sdk/cmake" ]; then grep -RnE 'ANDROID|WIN32|APPLE|IOS|add_elf_image|Vulkan|SDL' "$sdk/cmake" || true; fi
exit "$missing"
