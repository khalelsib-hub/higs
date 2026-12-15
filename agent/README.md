# Shorts content agent (Higgsfield story Shorts, two formats)

An adaptation of [BitsLogicReelAutomation](https://github.com/Amanshakya-code/BitsLogicReelAutomation).
Its original video step built code-drawn videos in a separate `tech-shorts` project that isn't
published. Here, Claude Code makes each video with the **Higgsfield CLI**: one reference still of the
main character (`nano_banana_2`) so they stay the same, then one narrated `veo3_1` clip per script
block. **ffmpeg** joins the clips and burns in big one-word captions.

## Formats (`config.json` → `formats`)

| Format | What it makes | Fact check | Looks |
|---|---|---|---|
| `in-this-town` | "In this town, everyone ___ except me" first-person stories with blocky, toy-like 3D avatar characters (Roblox-animation style); short titles with one emoji | off (fiction) | `blocky-cinematic`, `blocky-night`, `blocky-bright` |
| `explainer` | "Why…/How…/The … Who…" stories about strange true history, science and loopholes, with simple round-headed cartoon characters on 3D backgrounds | on | `cartoon-3d-bg`, `cartoon-flat`, `cartoon-3d-bg-dramatic` |

Runs take turns between formats (`formatRotation`). Force one with `--format explainer`. Each format
has its own hook bank, topic list and lessons in `data/<format>/`. The posted list and channel stats
are shared. To add a format, copy a block under `formats`, change the niche, searches, prompts and
styles, and add it to `formatRotation`.

## What one run does

| # | Agent | What it does |
|---|-------|--------------|
| 1 | Research | Opens YouTube in Chrome and finds Shorts in the format with at least 3× their channel's usual views |
| 2 | Hooks | Saves how those Shorts open to `data/hook-bank.json` |
| 3 | Strategy | Picks today's premise or story: one that has done well but that we haven't made yet |
| 4 | Script | Writes 6–7 blocks × 8 s (about 21–22 words max each): narration + shot per block, plus fixed descriptions of the character and setting |
| 5 | Fact check | `explainer` only: web-searches every claim; a major flag sends it back for a rewrite |
| 6 | Style | Rotates the format's looks so analytics can compare them |
| 7 | Video | Claude runs `higgsfield generate create veo3_1 ... --wait` per block, then ffmpeg makes `final.mp4` (1080×1920) |
| 8 | Frame check + captions | A fresh Claude session checks a contact sheet, character consistency and audio, and regenerates bad blocks; then one-word captions are burned in |
| 9 | Cover + caption | Writes the title, description, tags and pinned comment, and grabs a cover frame |
| 10 | Approval | Telegram with Approve and Edit (an edit regenerates only the affected blocks), or `node agent.mjs approve eNN` |
| 11 | Publish | Scheduled YouTube upload; without a YouTube login, a hand-upload pack in `data/upload-queue/` |
| 12–14 | Reply / Analytics / Lesson-Remix | Drafts comment replies; on day 3 a hit queues a remake and a flop saves a lesson |

Each episode's files are in `data/videos/eNN/`: `script.json`, `clips/character.png`, `clips/bNN.mp4`, `clips/jobs.json`
(the Higgsfield prompts and job ids), `review/sheet.jpg`, `final.mp4`, `captions.ass`, `final-captioned.mp4` and `cover.jpg`.

## Setup

1. Node 18+ and ffmpeg/ffprobe on PATH (with libass, for the captions). Caption font: `video.captionFont`, default Arial Black.
2. The Claude Code CLI (`claude`), installed and signed in. The agents run it headless.
3. The Higgsfield CLI, signed in (credits are used for every clip):
   ```bash
   curl -fsSL https://raw.githubusercontent.com/higgsfield-ai/cli/main/install.sh | sh
   ```
   ```bash
   higgsfield auth login
   ```
4. Google Chrome, for the research agent (`npm install` brings in `@playwright/mcp`):
   ```bash
   cd agent && npm install
   ```
5. Edit `config.json`: set `channel` and `myChannel` (your @handle), and optionally `research.channels`,
   `video.model`, `video.narrator`, `video.voiceDescription`, `styles`, `publish.postTime`.
6. Optional: copy `.env.example` to `.env`, then add YouTube keys (`node agent.mjs login`) and Telegram
   (`node agent.mjs telegram-id`).

## Commands

```bash
node agent.mjs plan                      # research → script only (cheap test, no Higgsfield credits)
node agent.mjs run                       # full pipeline in the next format (resumes a failed run)
node agent.mjs run --new --format explainer   # another run today, in a chosen format
node agent.mjs step video  # re-run one agent on today's run
node agent.mjs approve e01 # approve without Telegram
node agent.mjs tick        # publish approved videos, replies, analytics
node agent.mjs dashboard   # live view at http://127.0.0.1:4777
node agent.mjs status
node agent.mjs schedule    # Windows: creates the tasks; macOS/Linux: prints the crontab lines
```

## Limits

- A YouTube upload from an unverified Google Cloud project stays Private until the project passes the free
  API audit. Until then, set each video to Public or Scheduled in YouTube Studio yourself.
- Instagram Reels and TikTok publishing aren't built.
- AI clips can come out glitchy. The frame checker catches most problems, but you approve every video before it posts.
