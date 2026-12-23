# 离线语音输入（Kylin UKUI Wayland）

面向 **银河麒麟 V10 SP1（UKUI Wayland / ukui-kwin_wayland / aarch64）** 的纯离线全局语音输入工具：

> 按住任意键说话 → 屏幕底部实时字幕（未定稿**灰字**、定稿**白字**）→ 松开后自动把定稿文字粘贴到当前光标处。

全程本机处理、不联网、不上传。

## 功能特性

- **按住说话，按键任意自定义**：在设置窗口点按键按钮后直接按下想用的键（右 Alt、右 Ctrl、F9、CapsLock、Insert、Menu……）；旁听键盘事件，不拦截按键原有功能。
- **实时字幕（灰字 → 白字）**：真流式 2-pass 方案
  - 说话过程中：sherpa-onnx 流式 Zipformer2-CTC 中文 int8 小模型按 0.15 秒增量解码，屏幕底部浮窗实时显示灰字；
  - 松开后：SenseVoice Small 对整段录音高精度定稿，浮窗变白字，并一次性粘贴到当前窗口。
- **浮窗不抢焦点**：不进任务栏、不接受焦点、鼠标点击穿透，不会打断你在其他软件中的输入。
- **切换式快捷键（备用）**：默认 `Ctrl+Alt+V`，按一次开始、再按一次或停顿约 0.9 秒自动结束；可在设置窗口录制修改。
- **可靠上屏**：通过 KWin Wayland 的 `org_kde_kwin_fake_input` 协议发送 `Ctrl+V`（终端自动用 `Ctrl+Shift+V`），中文输入法开启时也不会被拦截；粘贴完成后**恢复原剪贴板内容**。
- **原生 GTK 3 设置界面**：单实例、按键捕获、实时服务状态、恢复默认、首次授权引导。
- **资源友好**：定稿模型默认在按下按键时后台预加载，与开口说话重叠以消除短句等待（可关闭，退回「检测到说话才加载」）；实时字幕服务可一键关闭并释放约 130 MB 内存；关闭高精度定稿可直接用流式结果定稿（更快更省内存）。

## 运行要求（已验证环境）

| 项目 | 要求 |
|---|---|
| 系统 | 银河麒麟桌面操作系统 V10 SP1（UKUI Wayland，`ukui-kwin_wayland`，aarch64） |
| Python | 3.8（系统自带），`python3-gi`（GTK 3 设置界面） |
| 桌面 | 需要 KWin 的 `org_kde_kwin_fake_input` Wayland 协议（用于模拟粘贴按键） |
| 音频 | PulseAudio + `parecord`（`pulseaudio-utils`） |
| 剪贴板 | `wl-copy` / `wl-paste`（wl-clipboard） |
| 其他 | `notify-send`（libnotify-bin）、`xprop`、`xdotool`（用于识别当前窗口是否为终端） |
| 硬件 | 实测：12 核 ARM / 16 GB 内存；纯 CPU 推理，无需 NPU/GPU |

> 其他桌面环境（GNOME/KDE/X11）未适配：快捷键注册使用 UKUI 的 `org.ukui.control-center.keybinding`，文字注入依赖 KWin fake-input；非 KWin 环境仅能退回 xdotool，功能不完整。

## 安装

从 Release 下载 `voice-input-1.1.0.tar.gz` 并解压：

```bash
tar xzf voice-input-1.1.0.tar.gz
cd voice-input-1.1.0
./install.sh
```

`install.sh` 会：

1. 安装 5 个命令到 `~/.local/bin/`；
2. 生成应用菜单项与开机自启项（按键监听服务、实时字幕服务）；
3. 检查 / 安装 Python 依赖 `numpy==1.24.4`、`sherpa-onnx==2.0.4`（用户目录），必要时补齐私有 `libonnxruntime.so`；
4. 下载并 SHA256 校验 3 个模型（共约 290 MB，默认走 `hf-mirror.com`，可用 `HF_ENDPOINT` 覆盖）；
5. 注册切换式快捷键 `Ctrl+Alt+V`。

安装完成后：

1. 打开应用菜单 **离线语音输入设置**，或运行 `voice-input-settings`；
2. 在「按住说话」里点击按键按钮，按下想用的按键（例如右 Alt）；
3. 点击 **保存并应用**；首次会弹出系统授权窗口，输入一次登录密码即可
   （安装 `/etc/udev/rules.d/70-voice-input-events.rules`，允许当前用户只读访问键盘事件设备）；
4. 按住该键说话：屏幕底部出现字幕（灰字），松开后变白字并自动输入到当前光标处。

### 手动安装 / 依赖说明

如果自动安装依赖失败，可手动执行：

```bash
pip3 install --user numpy==1.24.4 sherpa-onnx==2.0.4
bash scripts/fetch-models.sh
```

若 `import sherpa_onnx` 报 `version VERS_1.28.2 not found`（系统 `/usr/lib/libonnxruntime.so` 过旧）：

```bash
curl -fLo /tmp/sherpa-lib.tar.bz2 \
  https://github.com/k2-fsa/sherpa-onnx/releases/download/v2.0.4/sherpa-onnx-v2.0.4-linux-aarch64-shared-cpu-lib.tar.bz2
mkdir -p /tmp/sherpa-lib && tar -xjf /tmp/sherpa-lib.tar.bz2 -C /tmp/sherpa-lib
SITE=$(python3 -c 'import site; print(site.getusersitepackages())')
cp "$(find /tmp/sherpa-lib -name libonnxruntime.so | head -1)" "$SITE/sherpa_onnx.libs/libonnxruntime.so"
```

## 使用

### 按住说话（推荐）

- 按住设定键 → 开始录音，屏幕底部显示字幕：
  - **灰字**：流式模型实时识别的未定稿结果，会随着说话不断修正；
  - **白字**：松开按键后 SenseVoice 定稿结果，同时自动粘贴到当前光标处。
- 轻按但没说话会自动丢弃，不输入文字。
- 浮窗不抢焦点、鼠标可穿透。

### 切换式快捷键（默认 `Ctrl+Alt+V`）

- 按一次开始说话；停顿约 0.9 秒自动结束，或再按一次立刻结束。
- 修改方式：设置窗口里点「录制按键」，或终端运行：

```bash
voice-input hotkey Ctrl+Alt+B
voice-input hotkey              # 查看当前快捷键
```

### 设置窗口

`voice-input-settings`（或应用菜单「离线语音输入设置」）可配置：

- 按住说话开关、说话按键（点击后按任意键捕获）；
- 切换式快捷键（录制或手动输入）；
- 识别语言、数字标点规整、提示气泡、停顿秒数、识别线程数；
- **实时字幕（灰字→白字）** 开关；
- **高精度二次定稿** 开关；
- **提前加载定稿模型** 开关（缩短短句定稿等待）；
- 恢复默认、保存并应用。

## 资源占用

| 模式 | 常驻内存 | 说话时临时占用 |
|---|---|---|
| 实时字幕开 + 高精度定稿开（默认） | 按键监听约 9~10 MB + 流式字幕服务约 130 MB | 再加约 350~500 MB（SenseVoice 定稿 + 浮窗，约 68 MB），说完即释放 |
| 实时字幕开 + 高精度定稿关 | 约 140 MB | 约 100 MB（不加载 SenseVoice；无标点、准确率略低） |
| 实时字幕关 | 仅按键监听约 9~10 MB（流式服务停止） | 约 500 MB（SenseVoice 定稿），说完即释放 |

- 默认按下按键即后台预加载 SenseVoice 模型，与开口说话重叠，短句松开后无需再等模型加载（约 2~5 秒的等待被消除）；录音结束即释放，不常驻。若误触较多，可在设置中关闭「提前加载定稿模型」，退回「检测到说话才加载」。
- 流式服务加载模型约 3 秒（登录自启后常驻，使用时无加载等待）。
- 所有耗时记录在 `~/.local/share/voice-input/*.log`，**不记录识别文字或音频**。

## 工作原理

```
┌────────────────┐  按下/松开（evdev 旁听）   ┌──────────────────────────────┐
│ voice-input-   │ ─────────────────────────▶ │ voice-input --hold            │
│ holdd (~10 MB) │                            │  · parecord 16k mono 录音      │
└────────────────┘                            │  · Silero VAD 检测说话          │
                                              └───────┬───────────────┬───────┘
                                每 0.15s 音频块        │               │ 松开(SIGUSR1)
                                                      ▼               ▼
                                     ┌──────────────────────┐   ┌────────────────────┐
                                     │ voice-input-streamd  │   │ SenseVoice Small   │
                                     │ 流式 Zipformer2-CTC  │   │ 离线高精度定稿      │
                                     │ (~130 MB 常驻)        │   │ (~230 MB 模型)     │
                                     └─────────┬────────────┘   └─────────┬──────────┘
                                               │ 未定稿灰字                  │ 定稿白字
                                               ▼                           ▼
                                     ┌──────────────────────┐   ┌────────────────────┐
                                     │ voice-input-overlay  │   │ 剪贴板 + KWin fake │
                                     │ 底部字幕浮窗          │   │ input Ctrl+V 粘贴  │
                                     └──────────────────────┘   └────────────────────┘
```

- **为什么不用“每 200ms 重算 SenseVoice”的伪流式**：计算量随说话时长近似平方增长，长句会卡顿、边界丢字；本工具用原生流式小模型出灰字，计算量与音频时长近似线性。
- **为什么用 KWin fake_input**：本机会话中 Qt/GTK 应用均运行在 XWayland，但 KWin Wayland 下 xdotool 的 XTEST 对窗口无效；`org_kde_kwin_fake_input` 由合成器直接处理，对 XWayland 与原生 Wayland 应用都有效。
- **灰字只在自有浮窗显示**：不向目标应用注入半成品文字，避免输入法候选态冲突和撤销栈污染；定稿后一次性粘贴。

## 配置项（`~/.config/voice-input/config.ini`）

一般用设置窗口即可；手动编辑保存后，下次使用生效。

```ini
[voice]
hotkey = Ctrl+Alt+V          # 切换式快捷键（显示用）
language = auto              # auto / zh / en / ja / ko / yue
num_threads = 4              # SenseVoice 定稿线程数
use_itn = true               # 数字、日期等规整
no_speech_timeout = 8        # 切换式：没听到说话自动取消（秒）
silence_timeout = 0.9        # 切换式：说完停顿自动结束（秒）
max_seconds = 60             # 单次最长录音（秒）
vad_threshold = 0.5          # 说话检测灵敏度
show_notifications = true    # 气泡提示
mic_device =                 # 留空默认麦克风；可填 pulse 源名
hold_enabled = true          # 按住说话开关
hold_key_code = 100          # 按住说话按键（Linux evdev 键码；100=右 Alt，97=右 Ctrl）
hold_key_label = 右 Alt      # 显示名
overlay_enabled = true       # 实时字幕浮窗
final_pass = true            # 高精度二次定稿（SenseVoice）
preload_model = true         # 按下即后台预加载定稿模型，缩短短句等待
stream_threads = 2           # 流式模型线程数
```

## 命令行诊断

```bash
voice-input status                     # 查看快捷键、模型、录音/输入组件状态
voice-input-holdd --status             # 按住说话服务：running / stopped / no_permission / disabled
voice-input-streamd --status           # 实时字幕服务：running / loading / stopped / disabled
voice-input hotkey                     # 查看当前切换式快捷键
voice-input transcribe ~/.local/share/voice-input/test_wavs/zh.wav   # 离线识别示例音频
voice-input --dry-run --no-notify      # 录音识别但不输入到窗口（仍显示实时浮窗）
voice-input --no-overlay --dry-run     # 临时关闭实时浮窗测试
```

## 文件位置

| 路径 | 说明 |
|---|---|
| `~/.local/bin/voice-input*` | 5 个可执行脚本 |
| `~/.config/voice-input/config.ini` | 配置文件 |
| `~/.local/share/voice-input/models/` | SenseVoice（定稿）、流式 Zipformer2-CTC（灰字）、Silero VAD |
| `~/.local/share/voice-input/*.log` | 运行日志（无识别内容） |
| `~/.local/share/applications/voice-input*.desktop` | 菜单项 |
| `~/.config/autostart/voice-input-*.desktop` | 开机自启（两个小服务） |
| `/etc/udev/rules.d/70-voice-input-events.rules` | 键盘只读授权规则（可卸载回滚） |

## 已知限制与后续可优化项

- **平台绑定**：仅实机测试银河麒麟 V10 SP1 aarch64 / UKUI Wayland；依赖 UKUI 快捷键 schema 与 KWin fake-input 协议。
- **实时字幕语言**：流式小模型为中文（中英混合可用），其他语种实时灰字效果差；定稿由 SenseVoice 负责。
- **首个灰字延迟**约 1.3 秒（流式模型感受野决定），不是逐字出现。
- **短句定稿延迟**：v1.1.0 起默认「提前加载定稿模型」，按下按键即后台加载 SenseVoice，与说话重叠，短句松开后的等待基本消除；若误触较多可在设置中关闭此项。关闭「高精度二次定稿」可直接使用流式结果（更快、无标点）。
- **权限权衡**：按住说话需要当前用户只读访问 `/dev/input/event*`（udev 规则）；仅监听，不拦截。若无此需求可关闭按住说话，仅用切换式快捷键（无需授权）。
- **暂无**：热词偏置（行业术语）、标点/数字规整的自定义、自定义浮窗位置与外观、托盘图标、低内存模式加标点。
- 本项目采用 MIT 许可证（见 `LICENSE`）；模型与第三方组件版权归各自上游所有（见下）。

## 模型与第三方组件

- [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx)（Apache-2.0）：推理运行时
- SenseVoice Small 模型（`csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17`）：定稿识别
- 流式 Zipformer2-CTC 中文小模型（`csukuangfj/sherpa-onnx-streaming-zipformer-small-ctc-zh-int8-2025-04-01`）：实时灰字
- [Silero VAD](https://github.com/snakers4/silero-vad)：语音活动检测
- xdotool、wl-clipboard、GTK 3、PyGObject、PulseAudio、KWin `org_kde_kwin_fake_input`

## 卸载

```bash
voice-input-holdd --stop
voice-input-streamd --stop
gsettings reset-recursively org.ukui.control-center.keybinding:/org/ukui/desktop/keybindings/custom1/
sudo rm -f /etc/udev/rules.d/70-voice-input-events.rules && sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=input
rm -f ~/.local/bin/voice-input ~/.local/bin/voice-input-holdd ~/.local/bin/voice-input-streamd ~/.local/bin/voice-input-overlay ~/.local/bin/voice-input-settings
rm -f ~/.local/share/applications/voice-input.desktop ~/.local/share/applications/voice-input-settings.desktop
rm -f ~/.config/autostart/voice-input-holdd.desktop ~/.config/autostart/voice-input-streamd.desktop
rm -rf ~/.config/voice-input ~/.local/share/voice-input
pip3 uninstall -y sherpa-onnx numpy        # 可选
```
