#!/bin/bash
set -e
command -v xcodegen >/dev/null || { echo "brew install xcodegen"; exit 1; }
xcodegen generate
rm -rf build
xcodebuild -project FFExternal.xcodeproj -scheme FFExternal \
  -configuration Release -sdk iphoneos -arch arm64 \
  CODE_SIGNING_ALLOWED=NO CONFIGURATION_BUILD_DIR=build build
mkdir -p Payload
cp -R build/FFExternal.app Payload/
# TrollStore assina sozinho; ldid só para os entitlements no bundle
command -v ldid >/dev/null && ldid -Sffexternal.entitlements Payload/FFExternal.app/FFExternal || true
zip -qr FFExternal.tipa Payload
rm -rf Payload
echo "→ FFExternal.tipa"
