#!/usr/bin/env bash
# 离线语音输入（Kylin V10 SP1 / UKUI Wayland）用户级安装脚本。
# 用法：在解压后的源码目录中运行 ./install.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
AUTO="$HOME/.config/autostart"
DATA="$HOME/.local/share/voice-input"
CFG="$HOME/.config/voice-input"

echo "== 离线语音输入 安装 =="
echo "安装目录：$HOME"
mkdir -p "$BIN" "$APPS" "$AUTO" "$DATA" "$CFG"

install -m 755 "$ROOT"/src/voice-input "$ROOT"/src/voice-input-holdd \
    "$ROOT"/src/voice-input-streamd "$ROOT"/src/voice-input-overlay \
    "$ROOT"/src/voice-input-settings "$BIN/"

for name in voice-input.desktop voice-input-settings.desktop; do
    sed "s|__HOME__|$HOME|g" "$ROOT/templates/$name.in" > "$APPS/$name"
    chmod 644 "$APPS/$name"
done
for name in voice-input-holdd.desktop voice-input-streamd.desktop; do
    sed "s|__HOME__|$HOME|g" "$ROOT/templates/$name.in" > "$AUTO/$name"
    chmod 644 "$AUTO/$name"
done

sed -e "s|__USER__|$USER|g" "$ROOT/templates/setup-input-permission.sh.in" > "$DATA/setup-input-permission.sh"
chmod 755 "$DATA/setup-input-permission.sh"

if [ ! -f "$CFG/config.ini" ]; then
    install -m 644 "$ROOT/config.example.ini" "$CFG/config.ini"
    echo "已写入默认配置：$CFG/config.ini"
else
    echo "保留已有配置：$CFG/config.ini"
fi

echo
bash "$ROOT/scripts/setup-python.sh"
echo
bash "$ROOT/scripts/fetch-models.sh"

echo
if command -v gsettings >/dev/null 2>&1; then
    if "$BIN/voice-input" hotkey Ctrl+Alt+V >/dev/null 2>&1; then
        echo "已注册切换式全局快捷键：Ctrl+Alt+V"
    else
        echo "提示：未能自动注册快捷键（可能不是 UKUI 或已有冲突），可稍后在设置窗口修改。"
    fi
fi

echo
echo "安装完成。"
echo "下一步："
echo "  1. 打开「离线语音输入设置」（命令：voice-input-settings）"
echo "  2. 在「按住说话」里点击按键按钮，按下你想用的按键（如右 Alt、右 Ctrl、F9）"
echo "  3. 点击「保存并应用」；首次会弹出系统授权窗口，输入一次登录密码即可"
echo "  4. 之后按住该键说话（屏幕底部显示灰字→松开变白字），文字会自动粘贴到当前光标处"
echo
echo "说明：本工具针对银河麒麟 V10 SP1（UKUI Wayland，ukui-kwin_wayland）开发测试，"
echo "      依赖 KWin 的 org_kde_kwin_fake_input 协议与 UKUI 自定义快捷键。"
