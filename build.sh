#!/bin/bash
# 릴리스 빌드 후 build.noindex/렛잇스노우맥.app 번들을 만든다.
set -euo pipefail
# 폴더 이름이 .noindex로 끝나면 Spotlight가 색인하지 않아, 설치한 앱과 검색 결과에 두 번 나오지 않는다
cd "$(dirname "$0")"

swift build -c release

APP="build.noindex/렛잇스노우맥.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/LetItSnowMac "$APP/Contents/MacOS/"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>LetItSnowMac</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>local.letitsnowmac</string>
    <key>CFBundleName</key><string>렛잇스노우맥</string>
    <key>CFBundleDisplayName</key><string>렛잇스노우맥</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "완료: $APP"
