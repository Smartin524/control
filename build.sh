#!/bin/bash
# Builds 桌面控制.app into ./build using Swift Package Manager.
# Usage: ./build.sh            (release build)
#        ./build.sh --open     (build, install in Applications, reset old permission, then launch)
set -euo pipefail
cd "$(dirname "$0")"

APP="build/桌面控制.app"

swift build -c release

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp ".build/release/Control" "$APP/Contents/MacOS/Control"
cp "Resources/Info.plist" "$APP/Contents/Info.plist"
echo -n "APPL????" > "$APP/Contents/PkgInfo"

# Compile the editable Icon Composer document, including its dark appearance.
ICON_TMP=$(mktemp -d)
trap 'rm -rf "$ICON_TMP"' EXIT
xcrun actool "$PWD/Resources/AppIcon.icon" --compile "$ICON_TMP" --app-icon AppIcon \
    --output-partial-info-plist "$ICON_TMP/icon.plist" --minimum-deployment-target 15.0 \
    --platform macosx --target-device mac --errors --warnings
cp "$ICON_TMP/Assets.car" "$ICON_TMP/AppIcon.icns" "$APP/Contents/Resources/"

# Ad-hoc signing provides a bundle identity, but changed builds may still need
# Accessibility permission to be granted again (the code hash can change).
codesign --force --sign - --identifier com.smartin.control "$APP"

# Zip for distribution (keeps the bundle's resource forks / permissions).
rm -f build/桌面控制.zip
ditto -c -k --keepParent "$APP" build/桌面控制.zip

echo "Built $APP"

if [[ "${1:-}" == "--open" ]]; then
    # Local updates only: CI/package builds must not alter the host's permissions.
    # Stop the old process before resetting so it cannot re-register its old code.
    pkill -x Control || [[ "$?" == 1 ]]
    BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist")
    if [[ "$BUNDLE_ID" != "com.smartin.control" ]]; then
        echo "Unexpected bundle identifier; refusing to reset permissions." >&2
        exit 1
    fi
    INSTALLED_APP="/Applications/桌面控制.app"
    if [[ -e "$INSTALLED_APP" ]]; then
        EXISTING_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$INSTALLED_APP/Contents/Info.plist")
        [[ "$EXISTING_ID" == "$BUNDLE_ID" ]] || { echo "安装位置存在其他应用，停止覆盖。" >&2; exit 1; }
    fi
    INSTALL_STAGE=$(mktemp -d /Applications/.desktop-control.XXXXXX)
    trap 'rm -rf "$ICON_TMP" "$INSTALL_STAGE"' EXIT
    ditto "$APP" "$INSTALL_STAGE/桌面控制.app"
    codesign --verify --strict "$INSTALL_STAGE/桌面控制.app"
    if [[ -e "$INSTALLED_APP" ]]; then
        mv "$INSTALLED_APP" "$INSTALL_STAGE/previous.app"
    fi
    if ! mv "$INSTALL_STAGE/桌面控制.app" "$INSTALLED_APP"; then
        if [[ -e "$INSTALL_STAGE/previous.app" ]]; then
            mv "$INSTALL_STAGE/previous.app" "$INSTALLED_APP"
        fi
        exit 1
    fi
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$INSTALLED_APP"
    /usr/bin/mdimport "$INSTALLED_APP"
    /usr/bin/tccutil reset Accessibility "$BUNDLE_ID"
    echo "已清除桌面控制的旧辅助功能授权；新版启动后请开启权限。"
    open "$INSTALLED_APP"
fi
