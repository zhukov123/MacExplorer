# Repository Instructions

MacExplorer is a public repository for a native macOS file manager built with Swift and AppKit.

## Project Direction

- Build the main app with AppKit, not SwiftUI-first.
- Preserve the Windows Explorer mental model: visible editable path bar, folders-first details table, sidebar navigation, keyboard navigation, and practical file operations.
- Keep local file browsing reliable before adding heavier Git, GitHub, or network features.
- Prefer native macOS APIs for file operations, icons, Quick Look, drag/drop, and app launching.
- Keep changes scoped to the current milestone and avoid unrelated refactors.

## Privacy and Public Repo Safety

This is a public repo. Never save private information to the repository.

Do not commit or write into tracked files:

- Passwords, tokens, API keys, OAuth secrets, cookies, or credentials.
- Private SMB/server usernames, share names, hostnames, IPs, or mounted network paths.
- Personal home-directory details beyond generic examples.
- Private Git remote URLs, private repository names, private branch names, or customer/project names.
- Logs, screenshots, crash dumps, or test artifacts that may contain private file paths or file names.
- Real saved favorites, recent folders, settings, bookmarks, or local machine state.

Use sanitized examples such as `smb://server/share`, `/Users/example/Projects`, and `owner/repo`.

Runtime user data such as network favorites must be stored outside the repo, for example in `UserDefaults` or Application Support. Tests must use temporary directories and synthetic sample data.

## Verification

Before handing off code changes, run the relevant checks:

```bash
swift test
xcodebuild -project MacExplorerNative.xcodeproj -scheme MacExplorer -configuration Debug -derivedDataPath .derivedData CODE_SIGNING_ALLOWED=NO build
Scripts/smoke-window.sh
```

If a UI automation command cannot run because of macOS permissions, report the exact limitation and keep deterministic unit/service tests passing.
