#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
if [[ "${1:-}" == "--help" ]]; then exec python3 "$root/tools/ios/build.py" --help; fi
if [[ "$(uname -s)" != "Darwin" ]]; then echo "Bu derleme macOS ve Xcode 26+ gerektirir." >&2; exit 2; fi
exec python3 "$root/tools/ios/build.py" "$@"
