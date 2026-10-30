#!/bin/bash
# Builds Control.app into ./build using Swift Package Manager.
# Usage: ./build.sh            (release build)
#        ./build.sh --open     (build, then launch)
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Control.app"

swift build -c release

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp ".build/release/Control" "$APP/Contents/MacOS/Control"
cp "Resources/Info.plist" "$APP/Contents/Info.plist"
echo -n "APPL????" > "$APP/Contents/PkgInfo"

# Ad-hoc signing with a stable identifier keeps the Accessibility permission
# across rebuilds; an unsigned binary has to be re-approved every time.
codesign --force --sign - --identifier com.smartin.control "$APP"

# Zip for distribution (keeps the bundle's resource forks / permissions).
rm -f build/Control.zip
ditto -c -k --keepParent "$APP" build/Control.zip

echo "Built $APP"

if [[ "${1:-}" == "--open" ]]; then
    open "$APP"
fi
