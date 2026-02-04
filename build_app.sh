#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="SogouEnforcer"
PRODUCT_NAME="搜狗锁"
BUILD_DIR="$ROOT_DIR/.build/release"
OUT_DIR="$ROOT_DIR/out"
APP_DIR="$OUT_DIR/$PRODUCT_NAME.app"

mkdir -p "$OUT_DIR"

pushd "$ROOT_DIR" >/dev/null
swift build -c release
popd >/dev/null

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

cp "$ROOT_DIR/App/Info.plist" "$APP_DIR/Contents/Info.plist"
cp "$BUILD_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/$APP_NAME"

# 复制 logo 到 Resources 目录
if [ -f "$ROOT_DIR/logo.png" ]; then
    cp "$ROOT_DIR/logo.png" "$APP_DIR/Contents/Resources/logo.png"
fi

# 复制应用图标到 Resources 目录
if [ -f "$ROOT_DIR/AppIcon.icns" ]; then
    cp "$ROOT_DIR/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
fi

chmod +x "$APP_DIR/Contents/MacOS/$APP_NAME"

echo "Built: $APP_DIR"
