# MacExplorerNative

Native macOS file manager inspired by Windows Explorer, built with Swift and AppKit.

## Current Milestone

Milestones 1 and 2 are underway:

- Single native AppKit main window
- Top path/address bar
- Sidebar placeholder with common locations
- Main `NSTableView` details view
- Home directory loaded by default
- Folders-first sorting
- Native file icons
- Columns for Name, Date Modified, Type, and Size
- Double-click folders to navigate
- Double-click files to open with the default macOS app

## Run

```bash
swift run MacExplorer
```

The app currently runs as a Swift Package executable. A bundled `.app` target can be added once the browsing MVP is stable.

## Package as a Local App

For UI smoke testing with macOS automation:

```bash
chmod +x Scripts/package-app.sh
Scripts/package-app.sh
open .build/MacExplorer.app
```

For the Xcode-built app:

```bash
xcodebuild -project MacExplorerNative.xcodeproj -scheme MacExplorer -configuration Debug -derivedDataPath .derivedData CODE_SIGNING_ALLOWED=NO build
Scripts/smoke-window.sh
```

For XCTest UI automation:

```bash
xcodebuild -project MacExplorerNative.xcodeproj -scheme MacExplorer -configuration Debug -derivedDataPath .derivedData -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO test
```
