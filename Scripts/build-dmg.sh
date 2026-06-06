#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIGURATION="${CONFIGURATION:-Debug}"
APP_NAME="MacExplorer"
APP_PATH="$ROOT_DIR/.build/$APP_NAME.app"
DIST_DIR="$ROOT_DIR/dist"
STAGING_DIR="$DIST_DIR/dmg-staging"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT_DIR/Resources/Info.plist")"
DMG_NAME="$APP_NAME-$VERSION-$CONFIGURATION.dmg"
TEMP_DMG="$DIST_DIR/$APP_NAME-$VERSION-$CONFIGURATION.temp.dmg"
FINAL_DMG="$DIST_DIR/$DMG_NAME"
VOLUME_NAME="$APP_NAME $VERSION $CONFIGURATION"

cleanup() {
    hdiutil detach "/Volumes/$VOLUME_NAME" -quiet >/dev/null 2>&1 || true
    rm -rf "$STAGING_DIR"
    rm -f "$TEMP_DMG"
}

trap cleanup EXIT

mkdir -p "$DIST_DIR"
rm -rf "$STAGING_DIR" "$TEMP_DMG" "$FINAL_DMG"

if [[ ! -d "$APP_PATH" || "${FORCE_BUILD:-0}" == "1" ]]; then
    "$ROOT_DIR/Scripts/package-app.sh"
else
    echo "Using existing app bundle: $APP_PATH"
fi

if [[ ! -d "$APP_PATH" ]]; then
    echo "App bundle not found: $APP_PATH" >&2
    exit 1
fi

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP_PATH"
else
    echo "SIGN_IDENTITY not set; creating an unsigned DMG."
fi

mkdir -p "$STAGING_DIR"
ditto "$APP_PATH" "$STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$STAGING_DIR/Applications"

hdiutil create \
    -volname "$VOLUME_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDRW \
    "$TEMP_DMG"

hdiutil convert "$TEMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$FINAL_DMG"
hdiutil verify "$FINAL_DMG"

echo "$FINAL_DMG"
