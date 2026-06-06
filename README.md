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

## Build a DMG Installer

Create a local drag-to-Applications DMG in `dist/`:

```bash
chmod +x Scripts/build-dmg.sh
Scripts/build-dmg.sh
```

The script defaults to a Debug build for fast local installation. To request a Release DMG:

```bash
CONFIGURATION=Release Scripts/build-dmg.sh
```

The current DMG is unsigned unless `SIGN_IDENTITY` is provided. For public distribution, build with a Developer ID Application identity and notarize the DMG:

```bash
CONFIGURATION=Release SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" Scripts/build-dmg.sh
```
