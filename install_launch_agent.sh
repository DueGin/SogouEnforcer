#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_APP="$ROOT_DIR/out/搜狗锁.app"
LABEL="local.sogou.enforcer"
PLIST="$HOME/Library/LaunchAgents/${LABEL}.plist"

if [[ ! -d "$OUT_APP" ]]; then
  echo "未找到 $OUT_APP，请先运行 ./build_app.sh" >&2
  exit 1
fi

mkdir -p "$HOME/Library/LaunchAgents"

cat > "$PLIST" <<PLISTXML
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${LABEL}</string>

  <key>ProgramArguments</key>
  <array>
    <string>${OUT_APP}/Contents/MacOS/SogouEnforcer</string>
  </array>

  <key>RunAtLoad</key>
  <true/>

  <key>KeepAlive</key>
  <true/>

  <key>StandardOutPath</key>
  <string>${HOME}/Library/Logs/${LABEL}.out.log</string>

  <key>StandardErrorPath</key>
  <string>${HOME}/Library/Logs/${LABEL}.err.log</string>
</dict>
</plist>
PLISTXML

launchctl bootout gui/$(id -u) "$PLIST" >/dev/null 2>&1 || true
launchctl bootstrap gui/$(id -u) "$PLIST"
launchctl enable gui/$(id -u)/"$LABEL" >/dev/null 2>&1 || true
launchctl kickstart -k gui/$(id -u)/"$LABEL" || true

echo "已安装并启动：$LABEL"
echo "LaunchAgent: $PLIST"
echo "日志：~/Library/Logs/${LABEL}.out.log  和  ~/Library/Logs/${LABEL}.err.log"
