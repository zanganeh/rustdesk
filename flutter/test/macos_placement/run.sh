#!/usr/bin/env bash
# Needs a Mac with Xcode. Usage: flutter/test/macos_placement/run.sh
set -euo pipefail
cd "$(dirname "$0")"
plugin=../../third_party/desktop_multi_window/macos/Classes/FlutterWindow.swift
out="$(mktemp -d)"
{
  echo 'import AppKit'
  awk '/^extension NSRect \{/{p=1} p{print} p&&/^}/{exit}' "$plugin"
} > "$out/rect.swift"
grep -q 'var topLeft' "$out/rect.swift"
swiftc -import-objc-header virtual_display.h main.swift "$out/rect.swift" -o "$out/test"
"$out/test"
