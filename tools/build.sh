#!/usr/bin/env bash
# Builds dist/ForgeAtlas-<version>.zip with the ForgeAtlas and ForgeAtlas_Spots folders inside.
set -euo pipefail
cd "$(dirname "$0")/.."
v=$(grep '^## Version' ForgeAtlas/ForgeAtlas_Forever.toc | awk '{print $3}')
mkdir -p dist; rm -f "dist/ForgeAtlas-$v.zip"
zip -qr "dist/ForgeAtlas-$v.zip" ForgeAtlas ForgeAtlas_Spots
echo "dist/ForgeAtlas-$v.zip"
