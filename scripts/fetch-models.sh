#!/usr/bin/env bash
# 下载离线语音输入所需的模型文件（约 290 MB），带 SHA256 校验。
# 默认使用 hf-mirror.com 加速，可用 HF_ENDPOINT=https://huggingface.co 覆盖。
set -euo pipefail

MODELS="$HOME/.local/share/voice-input/models"
HF="${HF_ENDPOINT:-https://hf-mirror.com}"
HF="${HF%/}"

fetch_url() {
    local url="$1" dest="$2" sha="$3"
    mkdir -p "$(dirname "$dest")"
    if [ -f "$dest" ] && printf '%s  %s\n' "$sha" "$dest" | sha256sum -c - >/dev/null 2>&1; then
        echo "已存在且校验通过：$dest"
        return 0
    fi
    local tmp="${dest}.part"
    echo "下载：$url"
    if ! curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$tmp" "$url"; then
        rm -f "$tmp"
        echo "下载失败：$url" >&2
        return 1
    fi
    if ! printf '%s  %s\n' "$sha" "$tmp" | sha256sum -c -; then
        rm -f "$tmp"
        echo "校验失败：$dest" >&2
        return 1
    fi
    mv -f "$tmp" "$dest"
}

fetch_hf() {
    local repo="$1" path="$2" dest="$3" sha="$4"
    if [ -f "$dest" ] && printf '%s  %s\n' "$sha" "$dest" | sha256sum -c - >/dev/null 2>&1; then
        echo "已存在且校验通过：$dest"
        return 0
    fi
    local path_enc="$path"
    if fetch_url "$HF/$repo/resolve/main/$path_enc" "$dest" "$sha"; then
        return 0
    fi
    echo "镜像下载失败，尝试 huggingface.co ..."
    fetch_url "https://huggingface.co/$repo/resolve/main/$path_enc" "$dest" "$sha"
}

# 1) SenseVoice Small int8（高精度定稿，带标点）
SV_REPO="csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17"
fetch_hf "$SV_REPO" "model.int8.onnx" "$MODELS/sense-voice/model.int8.onnx" \
    "c71f0ce00bec95b07744e116345e33d8cbbe08cef896382cf907bf4b51a2cd51"
fetch_hf "$SV_REPO" "tokens.txt" "$MODELS/sense-voice/tokens.txt" \
    "f449eb28dc567533d7fa59be34e2abca8784f771850c78a47fb731a31429a1dc"

# 2) Silero VAD（检测是否在说话）
fetch_url "https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/silero_vad.onnx" \
    "$MODELS/vad/silero_vad.onnx" \
    "9e2449e1087496d8d4caba907f23e0bd3f78d91fa552479bb9c23ac09cbb1fd6"

# 3) 流式 Zipformer2-CTC 中文小模型（实时灰字字幕）
ST_REPO="csukuangfj/sherpa-onnx-streaming-zipformer-small-ctc-zh-int8-2025-04-01"
fetch_hf "$ST_REPO" "model.int8.onnx" "$MODELS/streaming-zipformer-small-ctc/model.int8.onnx" \
    "68c9c943840f7d9cf3e8a4970ba50f404feb5277f611fa82b7e72267786fa84a"
fetch_hf "$ST_REPO" "tokens.txt" "$MODELS/streaming-zipformer-small-ctc/tokens.txt" \
    "6fed8c6c248516f38e7faa19404b57413e8ce259f1cbc1fa4aebc86eac32fdfd"

echo "全部模型已就绪：$MODELS"
