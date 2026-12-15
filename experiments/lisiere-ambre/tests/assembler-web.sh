#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
runtime="$(realpath "${RUNTIME:-../guet-public/dist}")"
mkdir -p build
godot --headless --editor --import --quit
godot --headless --export-pack 'Web (portrait)' build/lisiere.pck
python3 tests/preparer_web.py build/lisiere.pck "$runtime" build/dist
