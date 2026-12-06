#!/usr/bin/env bash
set -euo pipefail

# NOIP 2025-2026 Narrative MV — 1080p 60fps Lossless-to-MP4 Export Script
# Uses Godot 4 Movie Maker (--write-movie --fixed-fps 60) + FFmpeg (H.264 BT.709 + AAC 320k)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR"
OUT_PATH="$PROJECT_DIR/output/NOIP_2025_2026_MV_1080p60.mp4"
MODE="png"          # png (lossless frames, sharpest MSDF text) | avi (faster, smaller temp disk)
CRF="15"
PRESET="slow"
USE_WESTON="1"      # 1 = headless Wayland Vulkan compositor locked to 1920x1080; 0 = current desktop window
KEEP_TEMP="0"
TEST_FRAMES="0"     # 0 = full MV (~250s / ~15000 frames); >0 = pass --quit-after N for quick test

usage() {
	cat <<'EOF'
用法: ./export_mv.sh [选项]

选项:
  -o, --output <path>       输出 MP4 路径 (默认: ./output/NOIP_2025_2026_MV_1080p60.mp4)
  -m, --mode <png|avi>      中间录制格式:
                              png = 无损 PNG 序列 (文字与锐度最高, 临时约需 12~18GB 磁盘, 默认)
                              avi = Godot MJPEG AVI (编码极快, 临时约需 2~4GB 磁盘)
      --crf <num>           x264 画质系数 (默认: 15, 越小画质越高)
      --preset <name>       x264 编码预设 (默认: slow)
      --windowed            不使用 headless weston，直接在当前桌面窗口渲染
      --keep-temp           保留中间 PNG/AVI 临时文件
      --test-frames <N>     仅导出前 N 帧用于快速测试流程 (例如 --test-frames 60)
  -h, --help                显示帮助
EOF
}

while [[ $# -gt 0 ]]; do
	case "$1" in
		-o|--output) OUT_PATH="$2"; shift 2 ;;
		-m|--mode) MODE="$2"; shift 2 ;;
		--crf) CRF="$2"; shift 2 ;;
		--preset) PRESET="$2"; shift 2 ;;
		--windowed) USE_WESTON="0"; shift ;;
		--keep-temp) KEEP_TEMP="1"; shift ;;
		--test-frames) TEST_FRAMES="$2"; shift 2 ;;
		-h|--help) usage; exit 0 ;;
		*) echo "未知参数: $1" >&2; usage; exit 1 ;;
	esac
done

if [[ "$MODE" != "png" && "$MODE" != "avi" ]]; then
	echo "错误: --mode 必须是 png 或 avi" >&2
	exit 1
fi

for bin in godot ffmpeg; do
	if ! command -v "$bin" >/dev/null 2>&1; then
		echo "错误: 未找到命令 $bin" >&2
		exit 1
	fi
done
if [[ "$USE_WESTON" == "1" ]] && ! command -v weston >/dev/null 2>&1; then
	echo "警告: 未检测到 weston，自动切换为 --windowed 模式" >&2
	USE_WESTON="0"
fi

OUT_DIR="$(dirname "$OUT_PATH")"
mkdir -p "$OUT_DIR"
TMP_DIR="$(mktemp -d "$OUT_DIR/.tmp_export_XXXXXX")"
RUN_DIR=""
WESTON_PID=""

cleanup() {
	if [[ -n "$WESTON_PID" ]] && kill -0 "$WESTON_PID" >/dev/null 2>&1; then
		kill "$WESTON_PID" >/dev/null 2>&1 || true
		wait "$WESTON_PID" >/dev/null 2>&1 || true
	fi
	if [[ -n "$RUN_DIR" && -d "$RUN_DIR" ]]; then
		rm -rf "$RUN_DIR"
	fi
	if [[ "$KEEP_TEMP" == "0" && -d "$TMP_DIR" ]]; then
		rm -rf "$TMP_DIR"
	fi
}
trap cleanup EXIT

MOVIE_EXT="$MODE"
MOVIE_TARGET="$TMP_DIR/mv.$MOVIE_EXT"

GODOT_ARGS=(
	--path "$PROJECT_DIR"
	--audio-driver Dummy
	--write-movie "$MOVIE_TARGET"
	--fixed-fps 60
	--disable-vsync
)
if [[ "$TEST_FRAMES" -gt 0 ]]; then
	GODOT_ARGS+=(--quit-after "$TEST_FRAMES")
fi

run_godot_with_watchdog() {
	local log_file="$TMP_DIR/godot.log"
	: > "$log_file"
	"$@" >"$log_file" 2>&1 &
	local gpid=$!
	tail -n +1 -F "$log_file" 2>/dev/null &
	local tpid=$!
	local done_ts=0

	while kill -0 "$gpid" >/dev/null 2>&1; do
		if grep -q "Done recording movie at path:" "$log_file" 2>/dev/null && grep -q "Encoding time:" "$log_file" 2>/dev/null; then
			if [[ "$done_ts" -eq 0 ]]; then
				done_ts=$(date +%s)
			elif (( $(date +%s) - done_ts >= 3 )); then
				echo "[提示] 所有帧已保存完毕，结束阻塞在显示驱动退出阶段的 Godot 进程..."
				kill -TERM "$gpid" >/dev/null 2>&1 || true
				sleep 1
				kill -KILL "$gpid" >/dev/null 2>&1 || true
				break
			fi
		fi
		sleep 0.5
	done

	wait "$gpid" >/dev/null 2>&1 || true
	kill "$tpid" >/dev/null 2>&1 || true
	wait "$tpid" >/dev/null 2>&1 || true

	if ! grep -q "Done recording movie at path:" "$log_file" 2>/dev/null; then
		echo "错误: Godot 导出异常中止，请检查上述日志。" >&2
		exit 1
	fi
}

echo "============================================================"
echo "  NOIP 2025-2026 Narrative MV 导出 (1920x1080 @ 60fps)"
echo "  模式: $MODE | CRF: $CRF | Preset: $PRESET"
echo "  输出: $OUT_PATH"
echo "============================================================"

if [[ "$USE_WESTON" == "1" ]]; then
	RUN_DIR="$(mktemp -d /tmp/mv_weston_XXXXXX)"
	chmod 700 "$RUN_DIR"
	WL_SOCK="mv_wl_$$"
	echo "[1/2] 正在通过 headless Weston (Vulkan 1920x1080) 渲染帧序列..."
	XDG_RUNTIME_DIR="$RUN_DIR" weston --no-config -B headless --width=1920 --height=1080 \
		--renderer=vulkan -i 0 --shell=kiosk --socket="$WL_SOCK" >/dev/null 2>&1 &
	WESTON_PID=$!

	# 等待 Wayland socket 就绪 (最多 10 秒)
	for _i in $(seq 1 100); do
		if [[ -S "$RUN_DIR/$WL_SOCK" ]]; then
			break
		fi
		sleep 0.1
	done
	if [[ ! -S "$RUN_DIR/$WL_SOCK" ]]; then
		echo "错误: Weston Wayland socket 启动超时" >&2
		exit 1
	fi

	# 在前台受看门狗监管运行 Godot；渲染完毕后立即回收 Weston，确保 100% 不会卡死
	XDG_RUNTIME_DIR="$RUN_DIR" WAYLAND_DISPLAY="$WL_SOCK" \
		run_godot_with_watchdog godot --display-driver wayland "${GODOT_ARGS[@]}"

	kill "$WESTON_PID" >/dev/null 2>&1 || true
	wait "$WESTON_PID" >/dev/null 2>&1 || true
	WESTON_PID=""
else
	echo "[1/2] 正在桌面窗口渲染帧序列 (1920x1080)..."
	run_godot_with_watchdog godot --resolution 1920x1080 "${GODOT_ARGS[@]}"
fi

echo "[2/2] 正在封装 1080p 60fps MP4 并混入原声 assets/song.mp3..."
FFMPEG_INPUT=()
VID_DUR=""
if [[ "$MODE" == "png" ]]; then
	FFMPEG_INPUT=(-framerate 60 -i "$TMP_DIR/mv%08d.png")
	FRAME_COUNT=$(find "$TMP_DIR" -maxdepth 1 -name 'mv*.png' | wc -l)
	VID_DUR=$(awk -v n="$FRAME_COUNT" 'BEGIN { printf "%.6f", n / 60.0 }')
else
	FFMPEG_INPUT=(-i "$MOVIE_TARGET")
	VID_DUR=$(ffprobe -v error -select_streams v:0 -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$MOVIE_TARGET" || true)
fi

DUR_ARGS=(-shortest)
if [[ -n "$VID_DUR" ]]; then
	DUR_ARGS=(-t "$VID_DUR")
fi

# Note: -af apad pads silence past 245.16s song end so the Ending Credits (~249.4s) are preserved in full
ffmpeg -y \
	"${FFMPEG_INPUT[@]}" \
	-i "$PROJECT_DIR/assets/song.mp3" \
	-map 0:v:0 -map 1:a:0 \
	-c:v libx264 -preset "$PRESET" -crf "$CRF" \
	-pix_fmt yuv420p -r 60 \
	-colorspace bt709 -color_primaries bt709 -color_trc bt709 \
	-c:a aac -b:a 320k -ar 48000 \
	-af "apad" "${DUR_ARGS[@]}" \
	-movflags +faststart \
	"$OUT_PATH"

echo "============================================================"
echo "导出完成: $OUT_PATH"
ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_name,width,height,r_frame_rate -of default=noprint_wrappers=1 "$OUT_PATH" || true
echo "============================================================"
