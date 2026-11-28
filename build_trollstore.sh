#!/bin/bash
# 本地一键出巨魔(TrollStore) ipa：在 macOS 上运行 ./build_trollstore.sh
set -e
cd "$(dirname "$0")"

command -v xcodegen >/dev/null || brew install xcodegen
xcodegen generate

xcodebuild \
  -project ProxyApp.xcodeproj \
  -target ProxyApp \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  build

APP=$(ls -d build/Build/Products/Release-iphoneos/*.app | head -1)
APPEX="$APP/PlugIns/Tunnel.appex"

if [ -d "$APPEX" ]; then
  codesign -f -s - --timestamp=none --entitlements Sources/Tunnel/Tunnel.entitlements "$APPEX"
fi
codesign -f -s - --timestamp=none --entitlements Sources/App/App.entitlements "$APP"

rm -rf out && mkdir -p out/Payload
cp -R "$APP" out/Payload/
cd out && zip -qr ProxyApp-trollstore.ipa Payload
echo "✅ 生成：$(pwd)/ProxyApp-trollstore.ipa"
