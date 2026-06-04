#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_PATH="${1:-$ROOT_DIR/.derivedData/Build/Products/Debug/MacExplorer.app}"

if [[ ! -d "$APP_PATH" ]]; then
  echo "App bundle not found: $APP_PATH" >&2
  exit 1
fi

open "$APP_PATH"
sleep 2

swift -e '
import CoreGraphics
import Foundation

let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
let matches = windows.filter { window in
    String(describing: window[kCGWindowOwnerName as String] ?? "") == "MacExplorer"
}

guard let window = matches.first else {
    fputs("No on-screen MacExplorer window found\n", stderr)
    exit(2)
}

let bounds = window[kCGWindowBounds as String] ?? [:]
let pid = window[kCGWindowOwnerPID as String] ?? "unknown"
print("MacExplorer window found pid=\(pid) bounds=\(bounds)")
'

pkill -x MacExplorer || true
