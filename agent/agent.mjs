#!/usr/bin/env node
// Shorts content agent (narrated story Shorts in several formats, videos made with Higgsfield). Usage:
//   node agent.mjs run [--new] [--format <name>]   daily pipeline (6 AM task): research -> ... -> asks you to approve
//                                   formats take turns (config.json formatRotation) unless --format is given
//   node agent.mjs tick             every 30 min: approval -> publish, replies, analytics
//   node agent.mjs step <name>      run one agent on today's run (research hooks strategy script factcheck style video framecheck cover approval publish)
//   node agent.mjs plan             only research -> fact-checked script, no video (cheap test)
//   node agent.mjs approve <eNN>    approve without Telegram
//   node agent.mjs replies | analytics | seed | status | login | telegram-id | schedule
import { execFileSync } from "node:child_process";
import { resolve, dirname } from "node:path";
import * as A from "./agents.mjs";
import { runState, cfg, setFormat, formatNames, ROOT, contentMap, hookBank, lessons, posted, allRuns, currentRunId, newRunId } from "./lib/store.mjs";
import { work, costSoFar } from "./lib/llm.mjs";
import * as yt from "./lib/youtube.mjs";
import * as tg from "./lib/telegram.mjs";

const PIPE = ["research", "hooks", "strategy", "script", "factcheck", "style", "video", "framecheck", "cover", "approval", "publish"];
const PLAN = PIPE.slice(0, 6);

// Which format a new run makes: --format wins, else the next one in formatRotation after the last run's.
function pickFormat(forced) {
  if (forced) return forced;
  const rot = cfg().formatRotation?.length ? cfg().formatRotation : formatNames();
  const last = allRuns().map((f) => runState(f.replace(".json", "")).format).filter(Boolean).at(-1);
  return rot[(rot.indexOf(last) + 1) % rot.length];
}

async function pipeline(steps, id = currentRunId(), forced) {
  const s = runState(id);
  if (!s.format) { s.format = pickFormat(forced); s.save(); }
  else if (forced && forced !== s.format && !s.done.length) { s.format = forced; s.save(); }
  else if (forced && forced !== s.format) console.log(`Today's run is already "${s.format}"; use --new to start a "${forced}" run.`);
  setFormat(s.format);
  if (!contentMap.get().length) A.seed();
  console.log(`Run ${s.date} [${s.format}]${s.done.length ? " (resuming after " + s.done.at(-1) + ")" : ""}`);
  console.log(`Run ${s.date}${s.done.length ? " (resuming after " + s.done.at(-1) + ")" : ""}`);
  for (const step of steps) {
    if (s.done.includes(step)) continue;
    console.log(`> ${step}`);
    s.current = step; s.failed = null; s.save();
    try {
      await A[step](s);
      s.current = null;
    } catch (e) {
      s.current = null; s.failed = step;
      s.note(`${step} FAILED: ${e.message}`);
      await tg.notify(`Content agent stopped at "${step}": ${e.message.slice(0, 300)}`).catch(() => {});
      process.exitCode = 1;
      return s;
    }
    if (step === "approval" && !s.approved) {
      s.save();
      if (s.editRequest) await applyEdit(s);
      return s; // the 30-min tick picks it up again
    }
    s.mark(step);
  }
  console.log(`Done. Claude usage this run: ~$${costSoFar().toFixed(2)} at API list price (covered by your Claude plan when using Claude Code login).`);
  return s;
}

async function applyEdit(s) {
  const note = s.editRequest;
  s.editRequest = null; s.asked = false; s.save();
  await work(`The creator asked for this change to Short ${s.episode}: "${note}".
You are in its folder: script.json (narration + shots), clips/bNN.mp4 (one clip per block), clips/jobs.json (the Higgsfield prompt used for each), final.mp4.
Work out which blocks the change affects and regenerate ONLY those with Higgsfield (read ${A.SKILL_PATH} first; reuse the prompt from clips/jobs.json with the change applied; same model, aspect ratio, duration and narrator as before).
If they asked to change words, update script.json too. Then rebuild final.mp4 by joining the clips in order with ffmpeg exactly as before (clips/list.txt + concat, 1080x1920, 30 fps, libx264 crf 18, aac). Do not add captions (they are added afterwards).`,
  { cwd: A.epDir(s.episode), tools: A.VIDEO_TOOLS, addDirs: [dirname(A.SKILL_PATH)] });
  const ep = (await import("./lib/store.mjs")).readJSON(resolve(A.epDir(s.episode), "script.json"), {});
  if (ep.lines) s.script.lines = ep.lines;
  s.videoFile = A.captions(s);
  s.note("edit applied and rebuilt, asking again");
  await A.approval(s);
}

const argv = process.argv.slice(2), [cmd, arg] = argv;
const fi = argv.indexOf("--format"), forced = fi > -1 ? argv[fi + 1] : undefined;
if (forced) setFormat(forced); // validates the name
const runId = () => (argv.includes("--new") ? newRunId() : currentRunId());
switch (cmd) {
  case "run": await pipeline(PIPE, runId(), forced); break;
  case "plan": { const s = await pipeline(PLAN, runId(), forced); if (s.script) console.log("\n" + s.script.title + "\n" + s.script.lines.map((l, i) => `${i}: ${l}`).join("\n")); break; }
  case "tick": {
    // Any run from the last 3 days that is waiting for approval or publish.
    for (const f of allRuns().slice(-6)) {
      const id = f.replace(".json", ""), s = runState(id);
      if (Date.now() - new Date(s.date.slice(0, 10)) < 3 * 864e5 && s.done.includes("cover") && !s.done.includes("publish")) await pipeline(PIPE, id);
    }
    await A.replies().catch((e) => console.log("  reply failed: " + e.message));
    await A.analytics().catch((e) => console.log("  analytics failed: " + e.message));
    break;
  }
  case "step": {
    const s = runState(currentRunId());
    if (!s.format) s.format = pickFormat(forced);
    setFormat(s.format); s.current = arg; s.failed = null; s.save();
    try { await A[arg](s); s.current = null; s.mark(arg); }
    catch (e) { s.current = null; s.failed = arg; s.note(`${arg} FAILED: ${e.message}`); process.exitCode = 1; }
    break;
  }
  case "dashboard": (await import("./lib/dashboard.mjs")).serve(Number(arg) || 4777); break;
  case "approve": tg.approveLocal(arg); console.log(`Approved ${arg}. The next tick (or: node agent.mjs tick) will publish it.`); break;
  case "replies": await A.replies(); break;
  case "analytics": await A.analytics(); break;
  case "seed": for (const f of formatNames()) { setFormat(f); process.stdout.write(f + ": "); A.seed(); } break;
  case "login": await yt.login(); break;
  case "telegram-id": {
    const r = await (await fetch(`https://api.telegram.org/bot${process.env.TELEGRAM_BOT_TOKEN}/getUpdates`)).json();
    const ids = [...new Set((r.result || []).map((u) => u.message?.chat?.id).filter(Boolean))];
    console.log(ids.length ? "Put this in .env as TELEGRAM_CHAT_ID=" + ids[0] : "Send your bot any message on Telegram first, then run this again.");
    break;
  }
  case "status": {
    for (const f of formatNames()) {
      setFormat(f);
      const m = contentMap.get();
      console.log(`[${f}] Hook bank: ${hookBank.get().length} | Content map: ${m.length} (${m.filter((x) => x.status === "proven").length} proven, ${m.filter((x) => x.status === "made").length} made) | Lessons: ${lessons.get().length} | Posted: ${posted.get().filter((p) => (p.format || f) === f).length}`);
    }
    console.log(`Keys: YouTube API ${yt.hasKey() ? "yes" : "NO"} | YouTube login ${yt.hasOAuth() ? "yes" : "NO"} | Telegram ${tg.hasTelegram() ? "yes" : "NO"}`);
    const last = allRuns().at(-1);
    if (last) { const s = runState(last.replace(".json", "")); console.log(`Last run ${s.date} [${s.format || "-"}]: done ${s.done.join(" > ") || "-"}\n` + s.log.slice(-8).join("\n")); }
    break;
  }
  case "schedule": {
    const node = process.execPath, here = resolve(ROOT, "agent.mjs");
    if (process.platform === "win32") {
      const mk = (name, sched, sub) => execFileSync("schtasks", ["/Create", "/F", "/TN", name, "/TR", `cmd /c cd /d "${ROOT}" && "${node}" "${here}" ${sub} >> "${ROOT}\\data\\agent.log" 2>&1`, ...sched], { stdio: "inherit" });
      mk("Shorts Agent Daily", ["/SC", "DAILY", "/ST", "06:00"], "run");
      mk("Shorts Agent Tick", ["/SC", "MINUTE", "/MO", "30"], "tick");
      console.log("Scheduled: daily run at 06:00, tick every 30 min. Log: data/agent.log. Remove with: schtasks /Delete /TN \"Shorts Agent Daily\" /F");
    } else {
      // macOS / Linux: print crontab lines instead of editing the user's crontab for them.
      const line = (when, sub) => `${when} cd "${ROOT}" && PATH="${process.env.PATH}" "${node}" "${here}" ${sub} >> "${ROOT}/data/agent.log" 2>&1`;
      console.log("Add these two lines with: crontab -e\n\n" + line("0 6 * * *", "run") + "\n" + line("*/30 * * * *", "tick") + "\n\nThe computer has to be on (and signed in to claude and higgsfield) at those times.");
    }
    break;
  }
  default: console.log(readFileSyncHelp());
}
function readFileSyncHelp() { return "Commands: run [--new] [--format <name>] | plan [--new] [--format <name>] | tick | dashboard | step <name> | approve <eNN> | replies | analytics | seed | status | login | telegram-id | schedule"; }
