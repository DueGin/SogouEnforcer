#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"

# 显示使用说明
show_usage() {
    echo "使用方法："
    echo "  $0 [新logo文件路径]"
    echo ""
    echo "示例："
    echo "  $0                          # 使用当前目录的 logo.png"
    echo "  $0 ~/Downloads/new_logo.png # 使用指定的 logo 文件"
    echo ""
    echo "说明："
    echo "  - 如果不提供参数，默认使用脚本所在目录的 logo.png"
    echo "  - 新 logo 必须是 PNG 格式"
    echo "  - 建议尺寸至少 1024x1024 像素（方形）"
    echo "  - 脚本会自动生成所有需要的图标尺寸"
    echo "  - 完成后会自动重新构建应用"
}

# 确定要使用的 logo 文件
if [ $# -eq 0 ]; then
    # 没有参数，使用当前目录的 logo.png
    NEW_LOGO="$ROOT_DIR/logo.png"
    echo "使用默认 logo: $NEW_LOGO"
else
    # 有参数，使用指定的文件
    NEW_LOGO="$1"
fi

# 检查文件是否存在
if [ ! -f "$NEW_LOGO" ]; then
    echo "错误：文件不存在: $NEW_LOGO"
    echo ""
    show_usage
    exit 1
fi

# 检查文件格式
if [[ ! "$NEW_LOGO" =~ \.png$ ]]; then
    echo "错误：文件必须是 PNG 格式"
    exit 1
fi

echo "=========================================="
echo "开始更新 Logo"
echo "=========================================="
echo ""

# 如果提供了新文件路径，先复制到 logo.png
if [ "$NEW_LOGO" != "$ROOT_DIR/logo.png" ]; then
    # 1. 备份旧 logo
    if [ -f "$ROOT_DIR/logo.png" ]; then
        echo "📦 备份旧 logo..."
        cp "$ROOT_DIR/logo.png" "$ROOT_DIR/logo.png.backup.$(date +%Y%m%d_%H%M%S)"
        echo "   ✓ 已备份到: logo.png.backup.$(date +%Y%m%d_%H%M%S)"
    fi

    # 2. 复制新 logo
    echo ""
    echo "📥 复制新 logo..."
    cp "$NEW_LOGO" "$ROOT_DIR/logo.png"
    echo "   ✓ 已复制到: $ROOT_DIR/logo.png"
else
    echo "📥 使用现有的 logo.png"
fi

# 3. 清理旧的图标文件
echo ""
echo "🧹 清理旧的图标文件..."
rm -rf "$ROOT_DIR/AppIcon.iconset" "$ROOT_DIR/AppIcon.icns"
echo "   ✓ 已清理"

# 4. 生成新的图标
echo ""
echo "🎨 生成新的应用图标..."
mkdir -p "$ROOT_DIR/AppIcon.iconset"

echo "   - 生成 16x16..."
sips -z 16 16 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_16x16.png" >/dev/null 2>&1

echo "   - 生成 32x32..."
sips -z 32 32 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_16x16@2x.png" >/dev/null 2>&1
sips -z 32 32 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_32x32.png" >/dev/null 2>&1

echo "   - 生成 64x64..."
sips -z 64 64 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_32x32@2x.png" >/dev/null 2>&1

echo "   - 生成 128x128..."
sips -z 128 128 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_128x128.png" >/dev/null 2>&1

echo "   - 生成 256x256..."
sips -z 256 256 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_128x128@2x.png" >/dev/null 2>&1
sips -z 256 256 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_256x256.png" >/dev/null 2>&1

echo "   - 生成 512x512..."
sips -z 512 512 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_256x256@2x.png" >/dev/null 2>&1
sips -z 512 512 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_512x512.png" >/dev/null 2>&1

echo "   - 生成 1024x1024..."
sips -z 1024 1024 "$ROOT_DIR/logo.png" --out "$ROOT_DIR/AppIcon.iconset/icon_512x512@2x.png" >/dev/null 2>&1

echo "   - 转换为 .icns 格式..."
iconutil -c icns "$ROOT_DIR/AppIcon.iconset" -o "$ROOT_DIR/AppIcon.icns"

echo "   ✓ 图标生成完成"

# 5. 重新构建应用
echo ""
echo "🔨 重新构建应用..."
echo ""
"$ROOT_DIR/build_app.sh"

# 6. 完成
echo ""
echo "=========================================="
echo "✅ Logo 更新完成！"
echo "=========================================="
echo ""
echo "新应用位置: $ROOT_DIR/out/搜狗锁.app"
echo ""
echo "提示："
echo "  - 如果应用正在运行，请先退出再重新启动"
echo "  - 菜单栏图标会显示新的 logo"
echo "  - 应用图标（Dock、Finder）会显示新的 logo"
echo "  - 关于窗口也会显示新的 logo"
echo ""
