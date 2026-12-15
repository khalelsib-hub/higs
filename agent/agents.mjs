// The 14 agents of the pipeline, for narrated story Shorts made with Higgsfield. What a video is like
// (niche, script prompt, looks, captions) comes from the active format in config.json.
// Each agent reads/writes the shared JSON store, so any step can be re-run on its own.
import { readFileSync, existsSync, writeFileSync, statSync, mkdirSync, readdirSync, copyFileSync } from "node:fs";
import { join, resolve, dirname } from "node:path";
import { execFileSync } from "node:child_process";
import { ask, work } from "./lib/llm.mjs";
import { cfg, setFormat, ROOT, DATA, hookBank, contentMap, lessons, posted, readJSON, writeJSON } from "./lib/store.mjs";
import * as yt from "./lib/youtube.mjs";
import * as tg from "./lib/telegram.mjs";

const prompt = (name, vars) =>
  readFileSync(join(ROOT, "prompts", (cfg().prompts?.[name] || name) + ".md"), "utf8").replace(/\{\{(\w+)\}\}/g, (_, k) => vars[k] ?? "");
const median = (a) => { const s = [...a].sort((x, y) => x - y); return s.length ? s[Math.floor(s.length / 2)] : 0; };
const REPO = resolve(ROOT, ".."); // the higs repo (holds the Higgsfield skill)
const SKILL = join(REPO, ".agents/skills/higgsfield-generate/SKILL.md");
export const SKILL_PATH = SKILL;
export const epDir = (ep) => join(DATA, "videos", ep); // one folder per episode: clips/, review/, final.mp4, cover.jpg
const scriptsPath = () => join(DATA, "episodes.json"); // { eNN: { slug, title, lines, visuals, style } }
export const VIDEO_TOOLS = "Read,Write,Edit,Glob,Grep,Bash(higgsfield:*),Bash(curl:*),Bash(ffmpeg:*),Bash(ffprobe:*),Bash(mkdir:*),Bash(ls:*),Bash(cp:*),Bash(mv:*),Bash(jq:*)";
const ff = (args, cwd) => execFileSync("ffmpeg", ["-hide_banner", "-loglevel", "error", "-y", ...args], { cwd, stdio: "inherit" });
const blockSec = () => cfg().script.blockSeconds;
const words = (lines) => lines.join(" ").replace(/\[([^|\]]+)\|[^\]]+\]/g, "$1").split(/\s+/).filter(Boolean).length;
const shown = (lines) => lines.map((l, i) => `${i}: ${l}`).join("\n");

// 1. RESEARCH: last N uploads of each niche channel -> outliers (views >= multiple x that channel's median)
// mode "browser": Claude opens YouTube in Chrome and reads the numbers off the pages (no API key needed).
// mode "api": YouTube Data API (needs YT_API_KEY).
export async function research(s) {
  const c = cfg().research;
  if ((c.mode || "browser") === "browser") return researchBrowser(s);
  if (!yt.hasKey()) { s.note("research: no YT_API_KEY, skipped (strategy will use the content map only)"); s.outliers = []; return; }
  const found = [];
  for (const h of c.channels.filter((x) => !x.includes("REPLACE"))) {
    try {
      const ch = await yt.channelByHandle(h);
      let vids = await yt.lastUploads(ch.uploads, c.lastN);
      if (c.shortsOnly) vids = vids.filter((v) => v.seconds <= c.maxSeconds);
      const norm = median(vids.map((v) => v.views)) || 1;
      for (const v of vids) if (v.views >= norm * c.outlierMultiple) found.push({ ...v, channel: ch.title, multiple: +(v.views / norm).toFixed(1) });
      s.note(`research: ${ch.title}: ${vids.length} videos, normal ${norm.toLocaleString()} views`);
    } catch (e) { s.note(`research: ${h} failed: ${e.message}`); }
  }
  s.outliers = found.sort((a, b) => b.multiple - a.multiple).slice(0, 12);
  s.note(`research: ${s.outliers.length} outliers: ` + s.outliers.slice(0, 4).map((o) => `"${o.title}" ${o.multiple}x`).join(", "));
}

const discoveredPath = () => join(DATA, "discovered-channels.json");
const channelStatsPath = () => join(DATA, "channel-stats.json");
const ourPerformance = () => {
  const st = readJSON(channelStatsPath(), null);
  if (!st) return "(unknown yet)";
  const s = [...st.shorts].sort((a, b) => b.views - a.views);
  return `Our normal is ${st.median} views. Best: ` + s.slice(0, 5).map((v) => `"${v.title}" ${v.multiple}x`).join("; ") +
    ". Worst: " + s.slice(-3).map((v) => `"${v.title}" ${v.multiple}x`).join("; ");
};
async function researchBrowser(s) {
  const c = cfg().research;
  const shots = join(DATA, "research-shots", s.date);
  mkdirSync(shots, { recursive: true });
  const mcp = join(DATA, "mcp-browser.json");
  const args = [join(ROOT, "node_modules/@playwright/mcp/cli.js"), "--browser", "chrome", "--isolated", "--viewport-size", "1280,1000",
    "--output-dir", shots, "--image-responses", "omit"];
  if (!c.showBrowser) args.push("--headless");
  writeJSON(mcp, { mcpServers: { playwright: { command: process.execPath, args } } });
  const known = c.channels.filter((x) => !x.includes("REPLACE"));
  const discovered = readJSON(discoveredPath(), []);
  const channels = [...new Set([...known, ...discovered.filter((d) => d.keep !== false).map((d) => d.handle)])];
  s.note(`research: opening YouTube in Chrome (${channels.length} channels, ${c.searches.length} searches)...`);
  const r = await ask(prompt("research", { onTopic: c.onTopic || cfg().niche, channel: cfg().channel, myChannel: cfg().myChannel, niche: cfg().niche, multiple: c.outlierMultiple, lastN: c.lastN,
    channels: channels.join(", ") || "(none yet, skip step 1)", searches: c.searches.map((x) => `"${x}"`).join(", "),
    maxDiscover: c.maxDiscover, maxPages: c.maxPages,
    made: contentMap.get().filter((m) => m.status === "made").map((m) => m.topic).join("; ") }), {
    model: cfg().models.research || cfg().models.text, mcpConfig: mcp, allow: "mcp__playwright", cwd: shots,
    system: "You are a careful YouTube research analyst operating a real web browser. Report only numbers you actually saw on the page.",
    schema: { type: "object", required: ["ownShorts", "outliers", "channelsChecked", "discovered"], properties: {
      ownShorts: { type: "array", items: { type: "object", required: ["title", "views"], properties: { title: { type: "string" }, views: { type: "integer" }, url: { type: "string" } } } },
      outliers: { type: "array", items: { type: "object", required: ["title", "url", "channel", "views", "channelNormal"], properties: {
        title: { type: "string", description: "exact title as shown, nothing added" }, url: { type: "string" }, channel: { type: "string" }, views: { type: "integer" },
        channelNormal: { type: "integer", description: "median views of that channel's recent Shorts" },
        onTopic: { type: "boolean", description: "true only if it is " + (c.onTopic || cfg().niche) },
        note: { type: "string", description: "your remarks, e.g. why it worked; never put remarks in title" } } } },
      channelsChecked: { type: "array", items: { type: "object", required: ["handle", "shortsSeen", "median"], properties: { handle: { type: "string" }, shortsSeen: { type: "integer" }, median: { type: "integer" } } } },
      discovered: { type: "array", items: { type: "object", required: ["handle", "why"], properties: { handle: { type: "string" }, why: { type: "string" } } } } } } });
  const off = r.outliers.filter((o) => o.onTopic === false).length;
  if (off) s.note(`research: dropped ${off} off-topic outliers`);
  // Trust the channel medians it measured over a per-outlier number (guards against a misread like "1.7" for 1,700).
  const h = (x) => (String(x).match(/@[\w.-]+/) || [String(x)])[0].toLowerCase();
  for (const o of r.outliers) { const ch = r.channelsChecked.find((c) => h(c.handle) === h(o.channel) || String(o.channel).toLowerCase().includes(h(c.handle))); if (ch?.median) o.channelNormal = ch.median; }
  s.outliers = r.outliers.filter((o) => o.views && o.channelNormal >= 50 && o.onTopic !== false).map((o) => ({ ...o, id: (o.url.match(/shorts\/([\w-]{6,})|v=([\w-]{6,})/) || [])
    .slice(1).find(Boolean), multiple: +(o.views / o.channelNormal).toFixed(1) })).filter((o) => o.multiple >= c.outlierMultiple)
    .sort((a, b) => b.multiple - a.multiple).slice(0, 15);
  s.channelsChecked = r.channelsChecked;
  s.shots = readdirSync(shots).filter((f) => /\.(png|jpe?g)$/i.test(f)).map((f) => join(shots, f));
  for (const d of r.discovered) if (!discovered.some((x) => x.handle.toLowerCase() === d.handle.toLowerCase())) discovered.push({ ...d, found: s.date });
  writeJSON(discoveredPath(), discovered);
  if (r.ownShorts?.length) {
    const med = median(r.ownShorts.map((v) => v.views)) || 1;
    writeJSON(channelStatsPath(), { date: s.date, median: med, shorts: r.ownShorts.map((v) => ({ ...v, multiple: +(v.views / med).toFixed(2) })) });
    s.note(`research: our channel: ${r.ownShorts.length} Shorts, normal ${med.toLocaleString()} views, best "${[...r.ownShorts].sort((a, b) => b.views - a.views)[0].title}"`);
  }
  for (const ch of r.channelsChecked) s.note(`research: ${ch.handle}: ${ch.shortsSeen} Shorts, normal ${ch.median.toLocaleString()} views`);
  s.note(`research: ${s.outliers.length} outliers, ${s.shots.length} screenshots, ${r.discovered.length} channels discovered. Top: ` +
    s.outliers.slice(0, 3).map((o) => `"${o.title}" ${o.multiple}x`).join(", "));
}

// 2. HOOK: how each outlier starts -> hook bank
export async function hooks(s) {
  if (!s.outliers?.length) return s.note("hooks: no outliers today, bank unchanged");
  const bank = hookBank.get();
  const r = await ask(prompt("hooks", { niche: cfg().niche,
    outliers: s.outliers.map((o) => `- "${o.title}" (${o.channel}, ${o.views.toLocaleString()} views, ${o.multiple}x normal) ${o.description?.slice(0, 160) || ""}`).join("\n"),
    bank: bank.slice(-40).map((b) => "- " + b.hook).join("\n") || "(empty)" }), {
    schema: { type: "object", required: ["hooks"], properties: { hooks: { type: "array", items: { type: "object", required: ["hook", "type", "sourceTitle", "topic"],
      properties: { hook: { type: "string" }, type: { type: "string" }, sourceTitle: { type: "string" }, topic: { type: "string", description: "the underlying topic, 2-6 words" } } } } } } });
  const add = r.hooks.map((h) => { const o = s.outliers.find((x) => x.title === h.sourceTitle) || {}; return { ...h, views: o.views, multiple: o.multiple, added: s.date }; });
  hookBank.set([...bank, ...add]);
  const map = contentMap.get();
  for (const h of add) if (!map.some((m) => m.topic.toLowerCase() === h.topic.toLowerCase()))
    map.push({ topic: h.topic, status: "proven", proof: `${h.sourceTitle} (${h.multiple}x)`, added: s.date });
  contentMap.set(map);
  s.note(`hooks: +${add.length} hooks in the bank (${bank.length + add.length} total)`);
}

// 3. STRATEGY: content map + lessons + outliers -> today's topic
export async function strategy(s) {
  const map = contentMap.get();
  const r = await ask(prompt("strategy", { topicRule: cfg().topicRule || "", channel: cfg().channel, niche: cfg().niche, audience: cfg().audience,
    map: map.map((m) => `- [${m.status}] ${m.topic}${m.proof ? " | proof: " + m.proof : ""}`).join("\n"),
    lessons: lessons.get().map((l) => "- " + l.lesson).join("\n") || "(none yet)",
    outliers: (s.outliers || []).map((o) => `- ${o.title} (${o.multiple}x)`).join("\n") || "(no research today)", ours: ourPerformance() }), {
    schema: { type: "object", required: ["topic", "angle", "twist", "why"], properties: { topic: { type: "string" }, angle: { type: "string" }, twist: { type: "string" }, why: { type: "string" } } } });
  s.topic = r;
  const m = map.find((x) => x.topic.toLowerCase() === r.topic.toLowerCase());
  if (m) m.status = "today"; else map.push({ topic: r.topic, status: "today", added: s.date });
  contentMap.set(map);
  s.note(`strategy: "${r.topic}" because ${r.why}`);
}

// 4 + 5. SCRIPT -> FACT CHECK loop (a flagged claim sends it back for a rewrite)
export async function script(s, feedback = "") {
  const bank = hookBank.get();
  const hook = feedback && s.script ? { hook: s.script.hook, type: s.script.hookType }
    : bank.length ? [...bank].sort((a, b) => (b.multiple || 0) - (a.multiple || 0))[Math.floor(Math.random() * Math.min(5, bank.length))]
    : cfg().defaultHook;
  const c = cfg().script;
  const r = await ask(prompt("script", { channel: cfg().channel, topic: s.topic.topic, angle: s.topic.angle, twist: s.topic.twist,
    hook: hook.hook, hookType: hook.type, niche: cfg().niche, ...c, lessons: lessons.get().map((l) => "- " + l.lesson).join("\n") || "(none yet)",
    feedback: feedback ? `\nREVISION. Here is the last draft:\n${shown(s.script.lines)}\n\nThese lines were flagged. Change ONLY the flagged lines, as asked below (for fact flags: use the suggested wording, softer wording the source supports, or cut the claim). Keep every other line, the visuals, the slug and the title exactly the same (change a visual only if its line's meaning changed). Do not add new facts. The whole script must stay within ${c.maxWords} words (it is ${words(s.script.lines)} now), so make fixed lines shorter, not longer.\n${feedback}` : "" }), {
    schema: { type: "object", properties: { slug: { type: "string", description: "kebab-case, 2-3 words" },
      title: { type: "string", description: "the claim or question the video answers" },
      lines: { type: "array", minItems: c.blocks, maxItems: c.blocks, items: { type: "string" } },
      visuals: { type: "array", minItems: c.blocks, maxItems: c.blocks, items: { type: "string" } },
      character: { type: "string", description: "how the main character looks, in one fixed description reused for every shot" },
      setting: { type: "string", description: "how the main place looks, in one fixed description reused for every shot" } },
      required: ["slug", "title", "lines", "visuals", "character", "setting"] } });
  s.script = { ...r, hook: hook.hook, hookType: hook.type };
  // Each block is spoken over one fixed-length clip, so a long line gets cut off: send long blocks back once.
  const long = r.lines.map((l, i) => [i, words([l])]).filter(([, n]) => n > c.maxWordsPerBlock);
  if (long.length && !feedback.startsWith("LENGTH")) {
    s.note(`script: block(s) ${long.map(([i, n]) => `${i} (${n} words)`).join(", ")} too long for ${c.blockSeconds} s, shortening`);
    return script(s, "LENGTH: " + long.map(([i, n]) => `- block ${i} has ${n} words: "${r.lines[i]}". Cut it to at most ${c.maxWordsPerBlock} words, same meaning.`).join("\n"));
  }
  s.note(`script: "${r.title}", ${r.lines.length} blocks, ${words(r.lines)} words (hook type ${hook.type})`);
}

export async function factcheck(s) {
  if (cfg().script.factcheck === false) return s.note("factcheck: skipped (fiction format, script.factcheck is false)");
  for (let round = 0; ; round++) {
    const r = await ask(prompt("factcheck", { script: shown(s.script.lines) }), { tools: "WebSearch,WebFetch",
      system: "You are a meticulous fact checker. Search the web before judging any claim.",
      schema: { type: "object", required: ["pass", "flags", "sources"], properties: { pass: { type: "boolean" },
        flags: { type: "array", items: { type: "object", required: ["line", "problem", "fix", "severity"], properties: { line: { type: "string" }, problem: { type: "string" }, fix: { type: "string" },
          severity: { type: "string", enum: ["major", "minor"], description: "major = false, unsupported, or would mislead a viewer, AND any number, measurement, date or statistic that does not match the sources; minor = wording nitpick that is still basically true and has no wrong numbers" } } } },
        sources: { type: "array", items: { type: "string" } } } } });
    s.factcheck = r;
    const major = r.flags.filter((f) => f.severity === "major");
    if (r.flags.length && !major.length) s.note(`factcheck: ${r.flags.length} minor nitpick(s) only: ${r.flags.map((f) => f.problem).join(" | ").slice(0, 200)}`);
    if (!major.length) return s.note(`factcheck: passed (${r.sources.length} sources)`);
    r.flags = major;
    s.note(`factcheck: ${r.flags.length} claim(s) flagged: ${r.flags.map((f) => f.problem).join(" | ").slice(0, 300)}`);
    if (round >= cfg().script.maxRewrites) throw new Error("factcheck still failing after rewrites; check data/runs/" + s.date + ".json");
    await script(s, r.flags.map((f) => `- "${f.line}": ${f.problem} -> use: ${f.fix}`).join("\n"));
  }
}

// 6. STYLE: rotate the looks so the analytics agent can compare them later
export function style(s) {
  const st = cfg().styles, used = posted.get().filter((p) => (p.format || cfg().format) === cfg().format).slice(-st.length).map((p) => p.style);
  s.style = st.find((x) => !used.includes(x.name)) || st[0];
  s.note(`style: ${s.style.name}`);
}

// 7. VIDEO: Claude Code drives the Higgsfield CLI: one realistic narrated clip per block, then ffmpeg joins them.
export function nextEpisode() {
  const S = readJSON(scriptsPath(), {});
  const n = Math.max(0, ...Object.keys(S).map((k) => +k.slice(1) || 0)) + 1;
  return "e" + String(n).padStart(2, "0");
}
const blockList = (s) => s.script.lines.map((l, i) => `Block ${i} (${String(i).padStart(2, "0")})\n  narration: ${l.replace(/\[([^|\]]+)\|[^\]]+\]/g, "$1")}\n  shot: ${s.script.visuals?.[i] || "(match the narration)"}`).join("\n");
const videoRules = (s) => {
  const v = cfg().video;
  return `Rules for every clip:
- Read ${SKILL} first and follow it (bootstrap/auth check, --wait, model lookup). Run "higgsfield model get ${v.model} --json" once to see its params.
- Model ${v.model}, aspect ratio ${v.aspectRatio}, duration ${blockSec()} s, quality ${v.quality} (or the closest values the model accepts).
- Look: ${s.style.look}. No on-screen text, no captions or subtitles (they are added afterwards), no logos, no watermark, no background music (ambient sound of the scene is fine).
- The main character: ${s.script.character || "see script.json"}. The setting: ${s.script.setting || "see script.json"}. Describe both the same way in every prompt.
- Character reference: before the first clip, make ONE still of the main character in the setting, in the same look, with ${v.characterModel} (aspect ${v.aspectRatio}) and save it as clips/character.png (skip if it exists). Pass it to every clip as the model's reference/start image (whichever of --image / --start-image "higgsfield model get" shows it accepts) so the character looks the same in every block.
- Narration: the block's narration line spoken word for word as a voiceover by the narrator "${v.narrator}". If the model has a voice/narrator param, use it; otherwise describe the voice in the prompt (${v.voiceDescription}) and give the exact line. Every block must use the same voice. Characters on screen do not lip-sync the narration.
- Download each result with curl to clips/bNN.mp4 (NN = block number, two digits).
- Keep clips/jobs.json up to date: [{ "block": 0, "jobId": "...", "url": "...", "prompt": "..." }, ...].`;
};
const joinCmd = `Then join them: write clips/list.txt (file 'b00.mp4' ... in order), and run
ffmpeg -y -f concat -safe 0 -i clips/list.txt -vf "scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,fps=30" -c:v libx264 -preset medium -crf 18 -c:a aac -ar 48000 -ac 2 final.mp4
(if concat fails because clips differ, re-encode each clip to the same format first).`;

export async function video(s) {
  const S = readJSON(scriptsPath(), {});
  if (!s.episode) s.episode = nextEpisode();
  S[s.episode] = { slug: s.script.slug, title: s.script.title, lines: s.script.lines, visuals: s.script.visuals, character: s.script.character, setting: s.script.setting, format: cfg().format, style: s.style.name };
  writeJSON(scriptsPath(), S);
  const dir = epDir(s.episode);
  mkdirSync(join(dir, "clips"), { recursive: true }); mkdirSync(join(dir, "review"), { recursive: true });
  writeJSON(join(dir, "script.json"), S[s.episode]);
  s.note(`video: ${s.episode} generating ${s.script.lines.length} clips with Higgsfield ${cfg().video.model} (this takes a while)...`);
  await work(`Make the video for episode ${s.episode} ("${s.script.title}") in this folder. The script is in script.json. Do NOT change its words.

${blockList(s)}

${videoRules(s)}

Steps: 1) generate every block's clip (skip blocks whose clips/bNN.mp4 already exists and plays: a resumed run); 2) check each with ffprobe (has video AND audio, about ${blockSec()} s); regenerate any that failed; 3) ${joinCmd}
Finish with one line: DONE ${s.episode}.`, { cwd: dir, tools: VIDEO_TOOLS, addDirs: [dirname(SKILL)] });
  if (!existsSync(join(dir, "final.mp4"))) throw new Error(`video: ${dir}/final.mp4 was not made`);
  s.note(`video: ${s.episode} built`);
}

// A contact sheet: 1 frame per second, so a reviewer sees every block at a glance.
function sheet(ep) {
  const dir = epDir(ep);
  ff(["-i", "final.mp4", "-vf", "fps=1,scale=216:384,tile=8x6:padding=4:color=white", "-frames:v", "1", "review/sheet.jpg"], dir);
  return join(dir, "review/sheet.jpg");
}

// 8. FRAME CHECK: a second, fresh pair of eyes on the contact sheet; it regenerates bad blocks.
export async function framecheck(s) {
  const dir = epDir(s.episode);
  for (let round = 0; !s.frameChecked && round < cfg().video.maxFixRounds; round++) {
    sheet(s.episode);
    const verdict = await work(`You are the frame checker for Short ${s.episode}. Open review/sheet.jpg (a contact sheet, 1 frame per second, ${blockSec()} frames per block, left to right, top to bottom) and script.json.
Also listen-check: run ffprobe on final.mp4 and each clips/bNN.mp4 (every clip must have an audio stream and be about ${blockSec()} s).
Look for: a shot that doesn't match its narration, the main character looking different from clips/character.png, deformed hands/faces/bodies or obvious AI glitches, any on-screen text, subtitles, logos or watermarks, black or frozen frames, missing audio or a different narrator voice.
If a block is bad, regenerate ONLY that block following these rules, then rebuild final.mp4:
${videoRules(s)}
${joinCmd}
Answer FIXED: <what> if you changed anything, or CLEAN if it was fine.`, { cwd: dir, tools: VIDEO_TOOLS, addDirs: [dirname(SKILL)] });
    s.note(`framecheck round ${round + 1}: ${verdict.slice(0, 200)}`);
    if (/CLEAN/.test(verdict) && !/FIXED/.test(verdict)) break;
  }
  s.frameChecked = true;
  s.videoFile = captions(s);
  s.save();
  s.note(`final: ${s.videoFile} (${(statSync(s.videoFile).size / 1e6).toFixed(1)} MB)`);
}

// Burned-in captions, one word at a time (big white text, black outline), timed per block:
// each block's words are spread over its clip, weighted by word length. Needs ffmpeg with libass.
export function captions(s) {
  const dir = epDir(s.episode), v = cfg().video;
  if (!v.captions) return join(dir, "final.mp4");
  const dur = (f) => +execFileSync("ffprobe", ["-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f]).toString().trim();
  const t = (x) => { const h = Math.floor(x / 3600), m = Math.floor(x / 60) % 60, sec = (x % 60).toFixed(2).padStart(5, "0"); return `${h}:${String(m).padStart(2, "0")}:${sec}`; };
  const ev = [];
  let at = 0;
  s.script.lines.forEach((line, i) => {
    const clip = join(dir, "clips", `b${String(i).padStart(2, "0")}.mp4`);
    const d = existsSync(clip) ? dur(clip) : blockSec();
    const w = line.replace(/\[([^|\]]+)\|[^\]]+\]/g, "$1").split(/\s+/).filter(Boolean);
    // ~0.07 s per letter (about 150 words a minute); squeezed if the line is longer than the clip allows.
    const start = at + 0.3, span = Math.max(1, d - 0.6), need = w.reduce((n, x) => n + (x.length + 2) * 0.07, 0), k = Math.min(1, span / need);
    let c = start;
    for (const word of w) { const len = (word.length + 2) * 0.07 * k; ev.push([c, c + len, word.replace(/[{}\\]/g, "")]); c += len; }
    at += d;
  });
  const ass = `[Script Info]
ScriptType: v4.00+
PlayResX: 1080
PlayResY: 1920

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Word,${v.captionFont || "Arial Black"},110,&H00FFFFFF,&H00FFFFFF,&H00000000,&H64000000,-1,0,0,0,100,100,0,0,1,7,3,2,60,60,${v.captionMarginV || 620},1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
` + ev.map(([a, b, w]) => `Dialogue: 0,${t(a)},${t(b)},Word,,0,0,0,,${w}`).join("\n") + "\n";
  writeFileSync(join(dir, "captions.ass"), ass);
  ff(["-i", "final.mp4", "-vf", "ass=captions.ass", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-c:a", "copy", "final-captioned.mp4"], dir);
  s.note(`captions: ${ev.length} words burned in`);
  return join(dir, "final-captioned.mp4");
}

// 9. COVER + CAPTION: title, description, tags, pinned comment, best frame as cover
export async function cover(s) {
  const r = await ask(prompt("caption", { titleStyle: cfg().titleStyle || "under 60 characters, curiosity gap, no clickbait lies", channel: cfg().channel, script: shown(s.script.lines),
    pastTitles: posted.get().slice(-6).map((p) => p.title).join(" / ") || "(none)",
    guide: cfg().reply.guideLink ? `. End it with: Comment "${cfg().reply.guideKeyword}" and I'll send you the guide.` : "" }), {
    schema: { type: "object", required: ["title", "description", "tags", "coverLine", "pinnedComment"], properties: { title: { type: "string" }, description: { type: "string" },
      tags: { type: "array", items: { type: "string" } }, coverLine: { type: "integer", description: "0-based block number" }, pinnedComment: { type: "string" } } } });
  s.meta = r;
  try {
    const b = Math.max(0, Math.min(r.coverLine, s.script.lines.length - 1));
    s.coverFile = join(epDir(s.episode), "cover.jpg");
    ff(["-ss", String((b + 0.5) * blockSec()), "-i", s.videoFile || "final.mp4", "-frames:v", "1", "-q:v", "2", "cover.jpg"], epDir(s.episode));
  } catch (e) { s.note("cover: frame grab failed (" + e.message.slice(0, 80) + "), continuing without"); }
  s.note(`cover+caption: "${r.title}"`);
}

// 10. APPROVAL: "Today's reel is ready. Post it at 7pm?" -> you tap yes
export async function approval(s) {
  if (!cfg().publish.requireApproval) return (s.approved = true);
  if (!s.asked) {
    await tg.askApproval(s.episode, { video: s.videoFile, cover: s.coverFile,
      text: `Today's Short is ready: ${s.meta.title}\nPosts at ${cfg().publish.postTime}. Approve?\n\nHook: ${s.script.lines[0]}\nFact check: ${s.factcheck && !s.factcheck.flags.some((f) => f.severity === "major") ? `passed (${s.factcheck.sources.length} sources)` : "see log"}` });
    s.asked = true; s.save();
  }
  const v = await tg.checkApproval(s.episode);
  if (v === "ok") { s.approved = true; s.note("approval: approved"); }
  else if (v?.startsWith("edit:")) { s.editRequest = v.slice(5); s.note("approval: edit requested: " + s.editRequest); }
  else s.note("approval: still waiting");
}

// 11. PUBLISH: scheduled upload at postTime (YouTube publishes it for us, no 7pm job needed)
// One video per day: the first free day after the last scheduled one, never before publish.notBefore.
export function nextPostTime() {
  const [h, m] = cfg().publish.postTime.split(":").map(Number), d = new Date();
  d.setHours(h, m, 0, 0);
  if (d - Date.now() < 30 * 60000) d.setDate(d.getDate() + 1);
  const nb = cfg().publish.notBefore;
  if (nb) { const x = new Date(nb + "T00:00:00"); x.setHours(h, m, 0, 0); if (x > d) d.setTime(x); }
  const taken = new Set(posted.get().map((p) => new Date(p.postAt).toDateString()));
  while (taken.has(d.toDateString())) d.setDate(d.getDate() + 1);
  return d.toISOString();
}
export async function publish(s) {
  const at = nextPostTime();
  if (cfg().publish.platforms.includes("youtube") && !yt.hasOAuth()) {
    // No YouTube login yet: hand-upload pack (video + paste-ready metadata) instead of failing.
    const q = join(DATA, "upload-queue"); mkdirSync(q, { recursive: true });
    const base = `${s.episode}-${s.script.slug}`;
    copyFileSync(s.videoFile, join(q, base + ".mp4"));
    writeFileSync(join(q, base + ".txt"), `TITLE\n${s.meta.title}\n\nDESCRIPTION\n${s.meta.description}\n\nTAGS\n${s.meta.tags.join(", ")}\n\nPINNED COMMENT\n${s.meta.pinnedComment}\n\nSCHEDULE FOR\n${new Date(at).toLocaleString()}\nMade for kids: ${cfg().publish.madeForKids ? "Yes" : "No"}\n`);
    s.manualUpload = join(q, base + ".mp4");
    s.note(`publish: no YouTube login, so upload by hand: ${s.manualUpload} (title, description and tags in ${base}.txt). Schedule for ${new Date(at).toLocaleString()}`);
  } else if (cfg().publish.platforms.includes("youtube")) {
    const id = await yt.upload(s.videoFile, { title: s.meta.title, description: s.meta.description, tags: s.meta.tags, publishAt: at, madeForKids: cfg().publish.madeForKids });
    if (s.coverFile && existsSync(s.coverFile)) await yt.setThumbnail(id, s.coverFile).catch(() => {});
    s.youtubeId = id;
    s.note(`publish: youtube.com/shorts/${id} scheduled for ${new Date(at).toLocaleString()}`);
  }
  for (const p of cfg().publish.platforms.filter((x) => x !== "youtube")) s.note(`publish: ${p} not connected yet (see SETUP.md), post ${s.videoFile} by hand`);
  posted.set([...posted.get(), { episode: s.episode, format: cfg().format, title: s.meta.title, topic: s.topic.topic, hook: s.script.lines[0], hookType: s.script.hookType,
    style: s.style.name, youtubeId: s.youtubeId, postAt: at, pinnedComment: s.meta.pinnedComment }]);
  const map = contentMap.get(), m = map.find((x) => x.status === "today" && x.topic.toLowerCase() === s.topic.topic.toLowerCase()) || map.find((x) => x.status === "today");
  if (m) { m.status = "made"; m.episode = s.episode; contentMap.set(map); }
  await tg.notify(s.manualUpload ? `Ready to upload by hand: ${s.meta.title}\n${s.manualUpload}` : `Scheduled: ${s.meta.title} (${new Date(at).toLocaleString()})`);
}

// 12. REPLY: answer comments in your voice; keyword comments get the guide link
export async function replies() {
  if (!yt.hasOAuth()) return console.log("  reply: not signed in to YouTube, skipped");
  const r = cfg().reply, drafts = readJSON(join(DATA, "reply-drafts.json"), []);
  for (const p of posted.get().filter((x) => x.youtubeId && new Date(x.postAt) < new Date()).slice(-7)) {
    const fresh = (await yt.commentThreads(p.youtubeId)).filter((c) => !c.myReply && !drafts.some((d) => d.id === c.id));
    if (!fresh.length) continue;
    const out = await ask(prompt("reply", { channel: cfg().channel, voice: r.voiceSample, title: p.title,
      guideRule: r.guideLink ? `If a comment contains "${r.guideKeyword}", thank them and give this link: ${r.guideLink}` : "",
      comments: fresh.map((c) => `[${c.id}] ${c.author}: ${c.text}`).join("\n") }), {
      schema: { type: "object", required: ["replies"], properties: { replies: { type: "array", items: { type: "object", required: ["id", "skip", "reply"],
        properties: { id: { type: "string" }, skip: { type: "boolean" }, reply: { type: "string" } } } } } } });
    for (const x of out.replies.filter((y) => !y.skip)) {
      const c = fresh.find((f) => f.id === x.id); if (!c) continue;
      if (r.autoPost) await yt.reply(x.id, x.reply);
      drafts.push({ id: x.id, video: p.title, comment: c.text, reply: x.reply, posted: r.autoPost, at: new Date().toISOString() });
    }
    console.log(`  reply: ${p.title}: ${out.replies.filter((y) => !y.skip).length} replies ${r.autoPost ? "posted" : "drafted"}`);
  }
  writeJSON(join(DATA, "reply-drafts.json"), drafts);
}

// 13 + 14. ANALYTICS after N days -> hit: 3 new hooks to remake it / flop: one lesson -> content map
export async function analytics() {
  const a = cfg().analytics, list = posted.get(), login = yt.hasOAuth();
  const due = list.filter((p) => !p.checked && Date.now() - new Date(p.postAt) > a.checkAfterDays * 864e5);
  if (!due.length) return console.log("  analytics: nothing due");
  // With login: YouTube Analytics API. Without: public view counts the research agent read off our Shorts tab today.
  const pub = readJSON(channelStatsPath(), null);
  const recent = login ? await yt.lastUploads((await yt.myChannel()).uploads, a.normalOverLast + 5, true) : null;
  const norm = (t) => t.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
  for (const p of due) {
    let views, normal, st = null;
    if (login && p.youtubeId) {
      normal = median(recent.filter((v) => v.id !== p.youtubeId).slice(0, a.normalOverLast).map((v) => v.views)) || 1;
      st = await yt.videoAnalytics(p.youtubeId, p.postAt.slice(0, 10)).catch(() => null);
      views = st?.views ?? recent.find((v) => v.id === p.youtubeId)?.views;
    } else {
      const v = pub?.shorts.find((x) => norm(x.title) === norm(p.title) || norm(x.title).includes(norm(p.title)));
      if (!v) { console.log(`  analytics: "${p.title}" not found on the channel yet (uploaded?)`); continue; }
      views = v.views;
      normal = median(pub.shorts.filter((x) => x !== v).slice(0, a.normalOverLast).map((x) => x.views)) || 1;
    }
    if (views == null) continue;
    p.stats = st || { views, source: login ? "api" : "public page" }; p.multiple = +(views / normal).toFixed(2); p.checked = new Date().toISOString();
    console.log(`  analytics: "${p.title}" ${views} views = ${p.multiple}x normal`);
    if (p.format) setFormat(p.format); // hooks, remakes and lessons go to that video's format
    if (p.multiple >= a.hitMultiple) {
      p.result = "hit";
      const S = readJSON(scriptsPath(), {});
      const r = await ask(prompt("remix", { multiple: p.multiple, title: p.title, script: (S[p.episode]?.lines || []).join("\n") }), {
        schema: { type: "object", required: ["hooks"], properties: { hooks: { type: "array", items: { type: "object", required: ["hook", "type"], properties: { hook: { type: "string" }, type: { type: "string" } } } } } } });
      hookBank.set([...hookBank.get(), ...r.hooks.map((h) => ({ ...h, sourceTitle: "OUR HIT: " + p.title, multiple: p.multiple, added: new Date().toISOString().slice(0, 10) }))]);
      contentMap.set([...contentMap.get(), { topic: p.topic + " (remake)", status: "remix", proof: `our ${p.episode} did ${p.multiple}x`, hooks: r.hooks }]);
      await tg.notify(`HIT: ${p.title} = ${p.multiple}x your normal. Queued a remake with 3 new hooks.`);
    } else if (p.multiple <= a.flopMultiple) {
      p.result = "flop";
      const r = await ask(prompt("lesson", { multiple: p.multiple, flop: `${p.title} | hook: ${p.hook} (${p.hookType}) | style: ${p.style}`,
        others: list.filter((x) => x.checked && x !== p).slice(-12).map((x) => `${x.title} | ${x.hook} (${x.hookType}) | ${x.multiple}x`).join("\n") || "(no history yet)",
        lessons: lessons.get().map((l) => "- " + l.lesson).join("\n") || "(none)" }), {
        schema: { type: "object", required: ["lesson"], properties: { lesson: { type: "string" } } } });
      lessons.set([...lessons.get(), { lesson: r.lesson, from: p.episode, date: new Date().toISOString().slice(0, 10) }]);
      await tg.notify(`Flop: ${p.title} = ${p.multiple}x. Lesson saved: ${r.lesson}`);
    } else p.result = "normal";
  }
  posted.set(list);
}

// Seed the content map with what is already made (so the strategy agent never repeats it).
export function seed() {
  const map = contentMap.get();
  const S = readJSON(scriptsPath(), {});
  for (const [ep, v] of Object.entries(S)) if (!map.some((m) => m.episode === ep)) map.push({ topic: v.title, status: "made", episode: ep });
  const made = cfg().made || []; // made by hand before the agent
  for (const t of made) if (!map.some((m) => m.topic === t)) map.push({ topic: t, status: "made", episode: "manual" });
  contentMap.set(map);
  console.log(`content map: ${map.length} topics (${map.filter((m) => m.status === "made").length} made, ${map.filter((m) => m.status === "proven").length} proven)`);
}
