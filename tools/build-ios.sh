#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
if [[ "${1:-}" != "--help" && "$(uname -s)" != "Darwin" ]]; then
  echo "Bu derleme macOS ve Xcode 26+ gerektirir." >&2
  exit 2
fi
for interpreter in python3 python; do
  if "$interpreter" -c 'import sys; sys.exit(sys.version_info < (3, 10))' >/dev/null 2>&1; then
    exec "$interpreter" "$root/tools/ios/build.py" "$@"
  fi
done
echo 'Python 3.10+ gerektirir.' >&2
exit 2
