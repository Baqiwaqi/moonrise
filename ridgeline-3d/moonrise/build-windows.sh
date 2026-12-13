#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
dest="$(cd .. && pwd)"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/project" "$stage/release/Licenses/fonts"
cp -R art fonts moonrise *.gd *.gdshader *.gdshaderinc *.tscn *.uid *.txt export_presets.cfg "$stage/project/"
cp project.godot "$stage/project/"
cd "$stage/project"
"${GODOT:-godot}" --headless --import
"${GODOT:-godot}" --headless --export-release Windows "$stage/release/Moonrise.exe"
cp *.txt ../release/Licenses/
cp fonts/*.txt ../release/Licenses/fonts/
sed -n '1,/^## Linux x86-64/{ /^## Linux x86-64/!p; }' moonrise/README.md >../release/Guide.md
sed 's/$/\r/' moonrise/Windows.txt >../release/Start.txt
cd ../release
test -s Moonrise.exe
zip -qr -6 ../Moonrise-Windows-x86_64.zip .
unzip -tq ../Moonrise-Windows-x86_64.zip
mv ../Moonrise-Windows-x86_64.zip "$dest/"
