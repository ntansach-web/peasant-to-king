#!/usr/bin/env bash
# Exports the web build to build/web and drops in the opaque iPhone home-screen icon.
set -e
cd "$(dirname "$0")/.."
rm -rf build && mkdir -p build/web && touch build/.gdignore
godot --headless --path . --export-release "Web" build/web/index.html
cp web/brand/apple-touch-icon.png build/web/index.apple-touch-icon.png
