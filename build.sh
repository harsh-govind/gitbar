#!/bin/sh
# ./build.sh            builds dist/GitBar.app for this Mac
# ./build.sh install    also copies it to /Applications and opens it
# ./build.sh release    builds for Apple silicon and Intel, and zips it
set -e
cd "$(dirname "$0")"
VERSION=1.0.0
APP=dist/GitBar.app

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"

if [ "$1" = release ]; then
  for arch in arm64 x86_64; do
    swift build -c release --product GitBar --triple "$arch-apple-macosx14.0" --scratch-path ".build/$arch"
  done
  lipo -create .build/arm64/release/GitBar .build/x86_64/release/GitBar -output "$APP/Contents/MacOS/GitBar"
else
  swift build -c release --product GitBar
  cp "$(swift build -c release --show-bin-path)/GitBar" "$APP/Contents/MacOS/GitBar"
fi
strip -S "$APP/Contents/MacOS/GitBar"

cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>app.gitbar.GitBar</string>
<key>CFBundleName</key><string>GitBar</string>
<key>CFBundleExecutable</key><string>GitBar</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>MIT License</string>
</dict></plist>
P
codesign --force --sign - "$APP"
echo "Built $APP $VERSION"

case "$1" in
  release)
    rm -f dist/GitBar.zip
    ditto -c -k --keepParent "$APP" dist/GitBar.zip
    echo "Zipped dist/GitBar.zip" ;;
  install)
    pkill -x GitBar || true
    rm -rf /Applications/GitBar.app
    cp -R "$APP" /Applications/
    open /Applications/GitBar.app
    echo "Installed in /Applications" ;;
esac
