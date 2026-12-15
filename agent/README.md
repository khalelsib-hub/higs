# Shorts content agent (nature Shorts + Higgsfield)

An adaptation of [BitsLogicReelAutomation](https://github.com/Amanshakya-code/BitsLogicReelAutomation)
for this channel's faceless, realistic nature Shorts. Its original video step built code-drawn
videos in a separate `tech-shorts` project that isn't published. Here, Claude Code makes each
video with the **Higgsfield CLI** (one narrated `veo3_1` clip per script block, like
`scripts/mantis-shrimp-short.md`), and **ffmpeg** joins the clips.

## What one run does

| # | Agent | What it does |
|---|-------|--------------|
| 1 | Research | Opens YouTube in Chrome and finds nature Shorts with at least 3× their channel's usual views |
| 2 | Hooks | Saves how those Shorts open to `data/hook-bank.json` |
| 3 | Strategy | Picks a topic that has done well but that we haven't made yet |
| 4 | Script | Writes 5 blocks × 8 s: a narration line and a shot description per block |
| 5 | Fact check | Web-searches every claim; a major flag sends it back for a rewrite (up to 2 times) |
| 6 | Style | Rotates the looks `macro`, `documentary` and `slow-motion` so analytics can compare them |
| 7 | Video | Claude runs `higgsfield generate create veo3_1 ... --wait` per block, then ffmpeg makes `final.mp4` (1080×1920) |
| 8 | Frame check | A fresh Claude session checks a contact sheet plus audio and regenerates bad blocks |
| 9 | Cover + caption | Writes the title, description, tags and pinned comment, and grabs a cover frame |
| 10 | Approval | Telegram with Approve and Edit (an edit regenerates only the affected blocks), or `node agent.mjs approve eNN` |
| 11 | Publish | Scheduled YouTube upload; without a YouTube login, a hand-upload pack in `data/upload-queue/` |
| 12–14 | Reply / Analytics / Lesson-Remix | Drafts comment replies; on day 3 a hit queues a remake and a flop saves a lesson |

Each episode's files are in `data/videos/eNN/`: `script.json`, `clips/bNN.mp4`, `clips/jobs.json`
(the Higgsfield prompts and job ids), `review/sheet.jpg`, `final.mp4` and `cover.jpg`.

## Setup

1. Node 18+ and ffmpeg/ffprobe on PATH.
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
   `video.model`, `video.narrator`, `publish.postTime`.
6. Optional: copy `.env.example` to `.env`, then add YouTube keys (`node agent.mjs login`) and Telegram
   (`node agent.mjs telegram-id`).

## Commands

```bash
node agent.mjs plan        # research → fact-checked script only (cheap test, no Higgsfield credits)
node agent.mjs run         # full pipeline (resumes a failed run; --new starts another one today)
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
