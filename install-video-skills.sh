#!/usr/bin/env bash
# =============================================================================
# install-video-skills.sh — Claude Code 影片剪輯 / 動態圖像 Skills 安裝器
#
# 用法(在專案根目錄執行):
#   bash install-video-skills.sh               # = --doctor --core
#   bash install-video-skills.sh --doctor      # 只檢查環境,不安裝
#   bash install-video-skills.sh --core        # 跨平台輕量組:ffmpeg-skill / threejs / motion-skills / yt-dlp
#   bash install-video-skills.sh --whisper     # OpenAI Whisper(會裝 PyTorch,約 2 GB)
#   bash install-video-skills.sh --hyperframes # HyperFrames plugin(需 claude CLI、Node >= 22.19)
#   bash install-video-skills.sh --shorts      # Claude Shorts(Mac/Linux,只 clone,不自動執行 setup)
#   bash install-video-skills.sh --ghost       # Ghost Editor(僅 Apple silicon,只 clone,不自動執行安裝)
#   bash install-video-skills.sh --all         # 以上全部(平台不符者自動略過)
#
# 說明文件:docs/video-editing-skills.md
# 安全原則:第三方 repo 只 clone、不自動執行其安裝腳本;請先讀過再跑。
# =============================================================================
set -euo pipefail

SKILL_FLAGS="-a claude-code --copy -y"   # 與 install-skills.sh 一致:複製到 ./.claude/skills/
TOOLS_DIR="${VIDEO_TOOLS_DIR:-$HOME/tools}"
OS="$(uname -s)"
ARCH="$(uname -m)"
FAILED=()

log()  { printf '\033[1;36m[video-skills]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; }
has()  { command -v "$1" >/dev/null 2>&1; }

# 單一步驟失敗不中斷整體,最後統一回報
run_step() {
  local name="$1"; shift
  log "▶ $name"
  if "$@"; then
    log "✔ $name"
  else
    err "✘ $name 失敗(繼續下一步)"
    FAILED+=("$name")
  fi
}

# Node 版本比較:node_at_least 22 19
node_at_least() {
  has node || return 1
  local v; v="$(node -v | sed 's/^v//')"
  local major minor
  major="${v%%.*}"; minor="$(echo "$v" | cut -d. -f2)"
  (( major > $1 || (major == $1 && minor >= $2) ))
}

doctor() {
  log "環境檢查:OS=$OS ARCH=$ARCH"
  local ok=1
  for bin in git ffmpeg ffprobe node npx python3; do
    if has "$bin"; then log "  ✔ $bin"; else warn "  ✘ 缺少 $bin"; ok=0; fi
  done
  if node_at_least 22 19; then log "  ✔ Node $(node -v)(HyperFrames 需 >= 22.19)"
  else warn "  ✘ Node 版本不足 22.19(HyperFrames / MotionClone 需要)"; fi
  if has claude; then log "  ✔ claude CLI"; else warn "  ✘ 無 claude CLI(--hyperframes 需要)"; fi
  if has pip3 || has pip; then log "  ✔ pip"; else warn "  ✘ 無 pip(yt-dlp / whisper 需要)"; fi
  local free_gb
  free_gb="$(df -Pk "$HOME" | awk 'NR==2{printf "%d", $4/1024/1024}')"
  log "  磁碟可用:約 ${free_gb} GB(Ghost Editor 約需 4 GB,Whisper 約 2 GB)"
  if [[ "$OS" == "Darwin" && "$ARCH" == "arm64" ]]; then log "  ✔ Apple silicon(可用 Ghost Editor)"
  else warn "  - 非 Apple silicon:Ghost Editor 不支援"; fi
  if [[ "$OS" =~ MINGW|MSYS|CYGWIN ]]; then warn "  - Windows:Claude Shorts 需 WSL 2;MotionClone 請用 start.ps1"; fi
  (( ok == 1 )) || warn "有缺少的基本工具,先安裝 ffmpeg / node / python3 再繼續較保險"
}

pip_install() {
  if has pip3; then pip3 install -U "$@"; elif has pip; then pip install -U "$@"; else err "找不到 pip"; return 1; fi
}

clone_or_update() {  # clone_or_update <repo-url> <dest>
  local url="$1" dest="$2"
  if [[ -d "$dest/.git" ]]; then git -C "$dest" pull --ff-only
  else mkdir -p "$(dirname "$dest")" && git clone --depth 1 "$url" "$dest"; fi
}

install_core() {
  # 2. FFmpeg Skill:42 個本機剪輯工具,不需雲端/API key
  run_step "ffmpeg-skill" npx -y ffmpeg-skill
  # 8. Three.js Skills:13 個新版 three.js 知識 skill
  run_step "threejs-skills" npx -y skills add cloudai-x/threejs-skills $SKILL_FLAGS
  # 5. Motion Skills:依需要的 pack 安裝(指令依原作者說明)
  local pack
  for pack in tiktok-video-skills data-animation-skills kinetic-typography-skills explainer-video-skills; do
    run_step "motion-skills/$pack" npx -y skills add "iart-ai/$pack" $SKILL_FLAGS
  done
  # 6. yt-dlp:下載素材(僅限有權使用的影片)
  run_step "yt-dlp" pip_install yt-dlp
}

install_whisper() {
  run_step "openai-whisper" pip_install openai-whisper
}

install_hyperframes() {
  if ! has claude; then err "需要 claude CLI,略過 HyperFrames"; FAILED+=("hyperframes"); return; fi
  node_at_least 22 19 || warn "Node < 22.19,HyperFrames 渲染可能失敗"
  run_step "hyperframes marketplace" claude plugin marketplace add heygen-com/hyperframes
  run_step "hyperframes plugin"      claude plugin install hyperframes@hyperframes
}

install_shorts() {
  if [[ "$OS" != "Darwin" && "$OS" != "Linux" ]]; then warn "Claude Shorts 僅支援 Mac/Linux(Windows 請在 WSL 2 執行),略過"; return; fi
  run_step "claude-shorts clone" clone_or_update https://github.com/AgriciDaniel/claude-shorts.git "$TOOLS_DIR/claude-shorts"
  log "下一步(請先閱讀腳本內容再執行):"
  log "  cd $TOOLS_DIR/claude-shorts && less setup.sh install.sh && bash setup.sh && bash install.sh"
}

install_ghost() {
  if [[ "$OS" != "Darwin" || "$ARCH" != "arm64" ]]; then warn "Ghost Editor 僅支援 Apple silicon Mac,略過"; return; fi
  run_step "ghost-editor clone" clone_or_update https://github.com/kurbaitaev/ghost-editor "$HOME/.claude/skills/ghost-editor"
  log "下一步:在 Claude Code 輸入「Follow ~/.claude/skills/ghost-editor/docs/INSTALL.md」"
  log "  需要免費 Gemini API key(B-roll 檢查用)與約 4 GB 磁碟"
}

# ---------- 參數解析 ----------
DO_DOCTOR=0 DO_CORE=0 DO_WHISPER=0 DO_HF=0 DO_SHORTS=0 DO_GHOST=0
if [[ $# -eq 0 ]]; then DO_DOCTOR=1; DO_CORE=1; fi
for arg in "$@"; do
  case "$arg" in
    --doctor) DO_DOCTOR=1 ;;
    --core) DO_CORE=1 ;;
    --whisper) DO_WHISPER=1 ;;
    --hyperframes) DO_HF=1 ;;
    --shorts) DO_SHORTS=1 ;;
    --ghost) DO_GHOST=1 ;;
    --all) DO_DOCTOR=1 DO_CORE=1 DO_WHISPER=1 DO_HF=1 DO_SHORTS=1 DO_GHOST=1 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) err "未知參數:$arg(用 --help 查看)"; exit 2 ;;
  esac
done

if (( DO_DOCTOR ));  then doctor; fi
if (( DO_CORE ));    then install_core; fi
if (( DO_WHISPER )); then install_whisper; fi
if (( DO_HF ));      then install_hyperframes; fi
if (( DO_SHORTS ));  then install_shorts; fi
if (( DO_GHOST ));   then install_ghost; fi

if (( ${#FAILED[@]} > 0 )); then
  err "以下步驟失敗:${FAILED[*]}"
  err "排除方式見 docs/video-editing-skills.md 第 7 節"
  exit 1
fi
log "完成。Skills 位於 ./.claude/skills/;說明見 docs/video-editing-skills.md"
