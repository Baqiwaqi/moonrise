#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
dest="$(cd .. && pwd)"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
# Export from a staging copy to keep the original scene and save directory intact.
cp -R art fonts moonrise *.gd *.gdshader *.gdshaderinc *.tscn *.uid *.txt export_presets.cfg "$stage/"
cp project.godot "$stage/"
cd "$stage"
"${GODOT:-godot}" --headless --import
"${GODOT:-godot}" --headless --export-release Linux "$dest/Moonrise.x86_64"
cp "$dest/Moonrise.x86_64" .
cp moonrise/README.md README.md
zip -q -6 -FS "$dest/Moonrise-Linux-x86_64.zip" Moonrise.x86_64 README.md *.txt fonts/*.txt
