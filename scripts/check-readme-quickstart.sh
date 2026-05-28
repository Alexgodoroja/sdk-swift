#!/usr/bin/env bash
# check-readme-quickstart.sh
# Verifies the "## Quick start" code block in README.md matches Examples/Quickstart/main.swift byte-for-byte.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
README="$ROOT/README.md"
EXAMPLE="$ROOT/Examples/Quickstart/main.swift"

if [[ ! -f "$README" || ! -f "$EXAMPLE" ]]; then
  echo "ERROR: missing $README or $EXAMPLE" >&2
  exit 2
fi

extracted="$(awk '
  /^## Quick start/ { in_section = 1; next }
  /^## /            { in_section = 0 }
  in_section && /^```swift$/ { capturing = 1; next }
  capturing && /^```/        { exit }
  capturing                   { print }
' "$README")"

if [[ -z "$extracted" ]]; then
  echo "ERROR: no swift code block found under '## Quick start' in $README" >&2
  exit 3
fi

if ! diff -u <(printf '%s\n' "$extracted") "$EXAMPLE"; then
  echo "" >&2
  echo "ERROR: README quickstart code block diverges from $EXAMPLE" >&2
  exit 1
fi

echo "OK: README quickstart matches $EXAMPLE"
