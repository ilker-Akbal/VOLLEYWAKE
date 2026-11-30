#!/usr/bin/env bash
set -euo pipefail
[[ "$(uname -m)" == arm64 ]]
xcodebuild -version
for sdk in iphoneos iphonesimulator; do
  version="$(xcrun --sdk "$sdk" --show-sdk-version)"
  [[ "${version%%.*}" -ge 26 ]]
done
python -m pip install --disable-pip-version-check --no-deps --require-hashes -r tools/ios/ci/requirements.txt
archive_dir="$(mktemp -d "$RUNNER_TEMP/volley-toolchain.XXXXXX")"
trap 'rm -rf "$archive_dir"' EXIT
base=https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable
editor=Godot_v4.7.2-stable_macos.universal.zip
templates=Godot_v4.7.2-stable_export_templates.tpz
cd "$archive_dir"
curl --fail --silent --show-error --location "$base/$editor" -o "$editor"
curl --fail --silent --show-error --location "$base/$templates" -o "$templates"
echo "c58a24e31d720be9d62f60cb5627c4e695fb72f21b0cfe1bc9ccaa9a3b3ba63e  $editor" | shasum -a 256 -c -
echo "f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011  $templates" | shasum -a 256 -c -
toolbase="$RUNNER_TEMP/volley-godot"
mkdir -p "$toolbase"
ditto -x -k "$editor" "$toolbase"
godot="$toolbase/Godot.app/Contents/MacOS/Godot"
[[ "$("$godot" --version)" == "4.7.2.stable.official.ed1daf0bf" ]]
dest="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable"
mkdir -p "$dest"
unzip -joq "$templates" 'templates/ios.zip' 'templates/version.txt' -d "$dest"
grep -Fxq '4.7.2.stable' "$dest/version.txt"
echo "GODOT_BIN=$godot" >> "$GITHUB_ENV"
xcode_id="$(xcodebuild -version | awk '/Build version/{print $3}')"
echo "toolchain=$xcode_id-$(xcrun --sdk iphoneos --show-sdk-build-version)-$(xcrun --sdk iphonesimulator --show-sdk-build-version)" >> "$GITHUB_OUTPUT"
