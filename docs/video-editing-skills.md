# Claude Code 影片剪輯 Skills 工具箱

> 目的:讓 Claude Code 能「剪片、上字幕、做動態圖像、把新聞變短影音」。
> 安裝腳本:[`install-video-skills.sh`](../install-video-skills.sh)

## 1. 結論:先裝哪些

| 優先 | 組合 | 理由 |
|---|---|---|
| ★ 必裝 | **FFmpeg Skill + Motion Skills(4 包)+ yt-dlp** | 跨平台、免 API key、免費,涵蓋 80% 剪輯需求 |
| ★ VeNews 主線 | **HyperFrames**(或既有的 Remotion) | 新聞文字 → HTML 動畫 → MP4,最適合「新聞短影音」 |
| 選裝 | Whisper | 有口說素材(訪談、Podcast)才需要,約 2 GB |
| 選裝 | Claude Shorts | 長影片切短影音;Mac/Linux |
| 選裝 | Ghost Editor | 自拍口播成品;**僅 Apple silicon Mac** |
| 不建議 | MotionClone | 僅 Windows、需 ChatGPT/Codex 帳號,依賴鏈最長 |
| 參考 | Awesome Claude Video Skills | 清單,不是工具;裝新東西前先看安全評級 |

```bash
bash install-video-skills.sh               # 環境檢查 + 必裝組
bash install-video-skills.sh --hyperframes # VeNews 主線
```

## 2. 工具總表

| # | 工具 | 做什麼 | 平台 | 需求 / 成本 | 本 repo 狀態 |
|---|---|---|---|---|---|
| 1 | [Ghost Editor](https://github.com/kurbaitaev/ghost-editor) | 口播原始檔 → 完整直式 Reel(剪停頓、字幕、B-roll、音效、7 種風格、可模仿範例 Reel) | Apple silicon Mac | Gemini API key(免費)、約 4 GB | `--ghost` 只 clone |
| 2 | [FFmpeg Skill](https://github.com/kajisho5/ffmpeg-skill) | 42 個本機剪輯工具:裁切、合併、橫轉直、去停頓、字幕、防手震、變速、響度、各平台輸出 | 全平台 | 無 | ✅ 已驗證安裝(裝在 `~/.claude/skills/`,使用者層級) |
| 3 | [Claude Shorts](https://github.com/AgriciDaniel/claude-shorts) | 長影片 → 挑 8–12 個精華 → 1080×1920 短片 + 動態字幕 | Mac / Linux(Win 需 WSL 2) | NVIDIA GPU 可加速 | `--shorts` 只 clone |
| 4 | [MotionClone](https://github.com/taha-yasin-saad/MotionClone) | 動態圖像影片 → 可編輯 HyperFrames 專案 | Windows | Python 3.11+、Node 22+、Chrome、Codex 登入 | 未納入腳本 |
| 5 | [Motion Skills](https://github.com/iart-ai/motion-skills) | 56 個 skill / 19 包:動態文字、動態圖表、解說影片、Lower third | 全平台 | Remotion 或 Manim | ✅ 已裝 4 包(見下) |
| 6 | [yt-dlp](https://github.com/yt-dlp/yt-dlp) | 下載影片、音訊、字幕、縮圖 | 全平台 | 無 | `--core` |
| 7 | [Whisper](https://github.com/openai/whisper) | 語音 → 帶時間碼逐字稿(用文字剪片) | 全平台 | PyTorch 約 2 GB | `--whisper` |
| 8 | [Three.js Skills](https://github.com/CloudAI-X/threejs-skills) | 新版 three.js 3D 知識(場景、光影、Shader、效能) | 全平台 | 無 | ✅ 已裝 13 個 |
| 9 | [HyperFrames](https://github.com/heygen-com/hyperframes) | HTML → MP4 的 AI 影片框架(Ghost Editor / MotionClone 的底層) | 全平台 | Node ≥ 22.19、FFmpeg;框架免費 | `--hyperframes` |
| 10 | [Awesome Claude Video Skills](https://github.com/zhuyansen/awesome-claude-video-skills) | 427 個影片 repo 清單,附 SAFE / CAUTION 評級 | — | — | 參考用 |

**已 commit 進 `.claude/skills/` 的 Motion Skills 包**:

| 包 | 包含的 skill | VeNews 用途 |
|---|---|---|
| `tiktok-video-skills` | short-form-video、caption-animation、countdown-video、lower-thirds | 新聞短影音骨架、字幕、記者名牌 |
| `data-animation-skills` | chart-animation、animated-infographic、wrapped-video | 財經數據動態圖表 |
| `kinetic-typography-skills` | kinetic-typography | 標題動態文字 |
| `explainer-video-skills` | explainer-video、diagram-animation、whiteboard-animation、isometric-animation、presentation-video | 新聞背景解說 |

## 3. 依情境選工具

| 我手上有… | 想要… | 用 |
|---|---|---|
| 一段自拍口播,很多 NG | 完整 Reel | Ghost Editor(Mac)/ FFmpeg Skill + Whisper(其他平台) |
| 一小時 Podcast / 講座 | 5 支短影音 | Claude Shorts |
| 一篇新聞文字 | 60 秒直式新聞影片 | HyperFrames 或 Remotion + Motion Skills |
| 一組財報數字 | 動態長條圖影片 | `data-animation-skills` |
| 一支喜歡的動畫廣告 | 換成自己的文字顏色 | MotionClone(Win)/ Ghost Editor「模仿風格」(Mac) |
| 一個網址 | 素材下載 | yt-dlp(只限有權使用的內容) |

> 原清單作者的實測:**簡單的宣傳影片可能不需要任何 skill**,Claude Code 直接寫就能過同樣的檢查。先試無 skill 版本,不夠再加。

## 4. VeNews 應用:新聞 → 60 秒直式短影音

### 流程

```
Supabase articles (published)
  → ① 腳本:Claude 把文章改寫成 6 段、每段 ≤ 20 字的旁白
  → ② 版面:HyperFrames / Remotion 產生 1080×1920 場景(標題、數據圖、Lower third)
  → ③ 字幕:caption-animation(有配音時用 Whisper 取詞級時間碼)
  → ④ 輸出:FFmpeg Skill 做響度標準化(-14 LUFS)與平台規格
  → ⑤ 人工確認 → 發布
```

### 可直接貼給 Claude Code 的 Prompt

```text
Role:你是 VeNews 的短影音編輯。
Objective:把一篇已發布新聞做成 60 秒、1080x1920 的直式影片。

Input:
- 文章:<貼上標題、摘要、內文,或 slug>
- 品牌:報紙風、黑白為主、單一強調色 #C8102E、思源宋體標題 / 思源黑體內文

Workflow:
1. 讀 .claude/skills/short-form-video、caption-animation、chart-animation 的 SKILL.md。
2. 先輸出分鏡表(場景、秒數、畫面文字、旁白),等我確認後再實作。
3. 前 3 秒必須是新聞最強的一句事實,不是頻道 Logo。
4. 文章有數字時,至少一個場景用動態圖表呈現,並在畫面角落標示資料來源。
5. 用 Remotion(專案已有 remotion-best-practices)或 /hyperframes 實作並渲染 MP4。
6. 用 ffprobe 確認:解析度 1080x1920、長度 55–60 秒、有音軌。
7. 抽第 1、15、30、45 秒的影格截圖檢查字幕不壓到畫面重點。

Constraints:
- 只使用文章中有的事實,不得新增數字或引述。
- 字幕全部繁體中文,單行 ≤ 16 字,位於安全區內(上下各留 250px)。
- 不使用未授權的影像素材;需要 B-roll 時用抽象圖形或文字動畫代替。

Output:
- out/<slug>.mp4
- out/<slug>-storyboard.md(分鏡表 + 來源)
- 回報:ffprobe 結果、4 張檢查影格、任何偏離分鏡的地方。

Failure handling:
- 渲染失敗:回報錯誤原文與已嘗試的修正,不要改成較低規格偷偷交付。
- 文章事實不足 60 秒:縮短影片,不要灌水。
```

## 5. 每個工具的試用指令

| 工具 | 在 Claude Code 輸入 |
|---|---|
| Ghost Editor | `Edit ~/Downloads/my-video.mov into a reel in the pop style.` / `Make my video look like this reel: ~/Downloads/reel-i-love.mp4` |
| FFmpeg Skill | `Take interview.mp4, keep 0:45–3:10 and 5:00–6:30, and make it exactly 60 seconds for Reels.` |
| Claude Shorts | `/shorts ~/Videos/my-talk.mp4` → 看完候選後回覆 `1 and 3, bounce style, youtube` |
| Motion Skills | `做一支 20 秒直式影片,動態呈現「台積電 Q3 營收年增 36%」,用 kinetic text 加動態長條圖。` |
| yt-dlp | `Use yt-dlp to download <url> in the best quality up to 1080p, plus its subtitles.` |
| Whisper | `用 Whisper 轉錄 my-video.mp4 並存帶時間碼逐字稿,刪掉所有重複句與「嗯」,輸出剪好的影片。` |
| Three.js | `建一個 3D 場景,加燈光與陰影,載入 glTF 模型。` |
| HyperFrames | `Using /hyperframes, create a 10-second product intro with a fade-in title, a background video, and subtle background music.` |

## 6. 安裝細節

| 參數 | 動作 | 安裝位置 |
|---|---|---|
| `--doctor` | 檢查 git / ffmpeg / node(≥ 22.19)/ python / pip / claude CLI / 磁碟 / 晶片 | — |
| `--core` | ffmpeg-skill、threejs-skills、4 個 Motion Skills 包、yt-dlp | `./.claude/skills/`(ffmpeg-skill 在 `~/.claude/skills/`) |
| `--whisper` | `pip install -U openai-whisper` | Python site-packages |
| `--hyperframes` | `claude plugin marketplace add` + `plugin install` | Claude Code plugins |
| `--shorts` | clone 到 `$VIDEO_TOOLS_DIR`(預設 `~/tools`)/claude-shorts,**不自動執行 setup** | `~/tools/claude-shorts` |
| `--ghost` | clone 到 `~/.claude/skills/ghost-editor`,**不自動執行 INSTALL** | `~/.claude/skills/ghost-editor` |

MotionClone(Windows,PowerShell):

```powershell
git clone https://github.com/taha-yasin-saad/MotionClone.git
cd MotionClone
codex login
.\start.ps1     # 開啟 http://127.0.0.1:4319;之後可雙擊 Start MotionClone.vbs
```

## 7. 風險與排除

| 風險 / 錯誤 | 原因 | 處理 |
|---|---|---|
| 第三方 skill 有完整 agent 權限 | Skill 可指示 Claude 執行任意指令 | 腳本只 clone 不執行;裝前看 Awesome 清單的 SAFE/CAUTION 評級並讀過 `SKILL.md` 與安裝腳本 |
| 下載影片的著作權 | yt-dlp 能下載任何公開影片 | 只下載自己的或已取得授權的內容;新聞影片禁止直接搬運他台畫面 |
| `skills add` 改寫 `skills-lock.json` 舊雜湊為空字串 | 新版 `skills` CLI 格式不同 | 安裝後 `git diff skills-lock.json`,只保留新增項目(本次已手動合併) |
| HyperFrames `compose` / `render_video` MCP 工具被拒 | MCP 版在 CLI 環境停用 | 改用本機 plugin 的 `/hyperframes` 指令 |
| `Node < 22.19` | HyperFrames 需求 | 升級 Node(`nvm install 22`) |
| Whisper 安裝很久或失敗 | 需下載 PyTorch | 用 venv 隔離;沒有口說素材就不要裝 |
| ffmpeg-skill 在雲端 session 消失 | 裝在使用者家目錄,容器回收即消失 | 本機重跑 `npx ffmpeg-skill`;`npx ffmpeg-skill doctor` 檢查 |
| Motion Skills 包名 | 原作者以 `iart-ai/<pack>` 形式發布 | 4 包已實測可裝;其他包名以 repo README 為準 |

## 8. 完成檢查清單

- [ ] `bash install-video-skills.sh --doctor` 全部 ✔
- [ ] `ls .claude/skills | grep -E 'short-form|caption|chart|threejs'` 有結果
- [ ] `npx ffmpeg-skill doctor` 通過
- [ ] 用第 4 節 Prompt 產出 1 支測試影片,`ffprobe` 確認 1080×1920、≤ 60 秒
- [ ] 影片中所有數字可追溯回原文章
