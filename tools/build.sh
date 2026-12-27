#!/usr/bin/env bash
# Builds dist/ForgeAtlas-<version>.zip with the ForgeAtlas folder inside.
set -euo pipefail
cd "$(dirname "$0")/.."
v=$(grep '^## Version' ForgeAtlas/ForgeAtlas_Forever.toc | awk '{print $3}')
mkdir -p dist; rm -f "dist/ForgeAtlas-$v.zip"
zip -qr "dist/ForgeAtlas-$v.zip" ForgeAtlas
echo "dist/ForgeAtlas-$v.zip"
