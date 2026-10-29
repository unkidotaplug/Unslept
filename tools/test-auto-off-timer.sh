#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"
BIN="${TMPDIR:-/tmp}/unslept-auto-off-tests-$$"
trap 'rm -f "$BIN"' EXIT

swiftc "$DIR/Sources/AutoOffTimer.swift" "$DIR/Tests/main.swift" -o "$BIN"
"$BIN"
