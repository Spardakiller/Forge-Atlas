#!/usr/bin/env bash
# Sizes, settings pages and the on-screen arrow, against the stand-in game in forge-library (next to this repo).
set -euo pipefail
cd "$(dirname "$0")/.."
LUA=$(command -v luajit) || { echo "TEST FAILED: needs luajit"; exit 1; }
H=../forge-library/tools/harness
a=$(grep '^## Version' ForgeAtlas/ForgeAtlas.toc); b=$(grep '^## Version' ForgeAtlas/ForgeAtlas_Forever.toc)
[ "$a" = "$b" ] || { echo "TEST FAILED: .toc versions differ"; exit 1; }
"$LUA" "$H/size_check.lua" ForgeAtlas tools/size_exceptions.lua || { echo "SIZE CHECK FAILED"; exit 1; }
mkdir -p tools/harness_out
"$LUA" tools/arrow_size_test.lua || { echo "ARROW TEST FAILED"; exit 1; }
"$LUA" tools/trainers_test.lua || { echo "TRAINERS TEST FAILED"; exit 1; }
"$LUA" tools/gather_test.lua || { echo "GATHERING TEST FAILED"; exit 1; }
"$LUA" tools/icon_size_test.lua || { echo "ICON SIZE TEST FAILED"; exit 1; }
"$LUA" tools/guests_test.lua || { echo "MARKERS TEST FAILED"; exit 1; }
# nothing touching, cut off, too small or too faint (exceptions, with reasons, in tools/look_exceptions.lua)
"$H/look_all.sh" tools/look_exceptions.lua tools/icon_size_test.lua tools/guests_test.lua tools/arrow_size_test.lua tools/trainers_test.lua tools/gather_test.lua "$H/app_pages.lua $PWD/ForgeAtlas ForgeAtlas atlas" || exit 1
"$LUA" "$H/app_pages.lua" "$PWD/ForgeAtlas" ForgeAtlas atlas
