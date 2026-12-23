#!/usr/bin/env bash
# 安装 / 检查 Python 依赖：numpy 1.24.4 + sherpa-onnx 2.0.4。
# 在银河麒麟 V10 SP1 aarch64（Python 3.8）上测试通过；其他环境请按 README 手动安装。
set -euo pipefail

PY="${PYTHON:-python3}"

if "$PY" -c "import numpy, sherpa_onnx" >/dev/null 2>&1; then
    echo "Python 依赖已就绪：$("$PY" -c 'import numpy, sherpa_onnx; print("numpy", numpy.__version__, "/ sherpa-onnx ok")')"
    exit 0
fi

echo "安装 numpy==1.24.4 与 sherpa-onnx==2.0.4 到用户目录（~/.local）..."
"$PY" -m pip install --user --no-cache-dir "numpy==1.24.4" "sherpa-onnx==2.0.4"

if "$PY" -c "import numpy, sherpa_onnx" >/dev/null 2>&1; then
    echo "Python 依赖已就绪。"
    exit 0
fi

# 部分系统自带旧版 /usr/lib/libonnxruntime.so，会与 sherpa-onnx 2.0.4 冲突。
# 下载官方匹配的 libonnxruntime.so 放进 sherpa_onnx.libs（仅当前用户）。
echo "尝试安装匹配的私有 libonnxruntime.so ..."
ARCH="$(uname -m)"
if [ "$ARCH" != "aarch64" ]; then
    echo "自动修复仅针对 aarch64 测试环境；当前架构 $ARCH，请参考 README 手动安装。" >&2
    exit 1
fi
TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT
URL="https://github.com/k2-fsa/sherpa-onnx/releases/download/v2.0.4/sherpa-onnx-v2.0.4-linux-aarch64-shared-cpu-lib.tar.bz2"
curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$TMPD/lib.tar.bz2" "$URL"
tar -xjf "$TMPD/lib.tar.bz2" -C "$TMPD"
FOUND="$(find "$TMPD" -name libonnxruntime.so | head -n 1)"
SITE="$("$PY" -c 'import site; print(site.getusersitepackages())')"
mkdir -p "$SITE/sherpa_onnx.libs"
if [ -n "$FOUND" ]; then
    cp -f "$FOUND" "$SITE/sherpa_onnx.libs/libonnxruntime.so"
else
    echo "未在压缩包中找到 libonnxruntime.so" >&2
    exit 1
fi
"$PY" -c "import numpy, sherpa_onnx; print('依赖检查通过')"
