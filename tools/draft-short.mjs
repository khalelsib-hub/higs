#!/usr/bin/env node
// Draft a faceless nature Short in this repo's block format, using any
// OpenAI-compatible endpoint (built for a self-hosted FreeLLMAPI router).
//
//   FREELLMAPI_KEY=... node tools/draft-short.mjs "mantis shrimp"
//
// Options:
//   --blocks N      number of 8-second blocks (default 5)
//   --model NAME    model to ask for (default "auto": the router picks)
//   --out PATH      output file (default scripts/<topic>-short.md)
//   --print         print to stdout instead of writing a file
//
// Environment:
//   FREELLMAPI_KEY       the router's unified API key (Keys page in its dashboard)
//   FREELLMAPI_BASE_URL  default http://localhost:3001/v1

import { writeFileSync, existsSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const repoRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');

function parseArgs(argv) {
  const opts = { blocks: 5, model: 'auto', out: null, print: false, topic: [] };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--blocks') opts.blocks = Number(argv[++i]);
    else if (a === '--model') opts.model = argv[++i];
    else if (a === '--out') opts.out = argv[++i];
    else if (a === '--print') opts.print = true;
    else if (a === '-h' || a === '--help') opts.help = true;
    else opts.topic.push(a);
  }
  opts.topic = opts.topic.join(' ').trim();
  return opts;
}

const opts = parseArgs(process.argv.slice(2));
if (opts.help || !opts.topic) {
  console.error('Usage: node tools/draft-short.mjs "<topic>" [--blocks 5] [--model auto] [--out path] [--print]');
  process.exit(opts.help ? 0 : 1);
}
if (!Number.isInteger(opts.blocks) || opts.blocks < 2 || opts.blocks > 20) {
  console.error('--blocks must be a whole number from 2 to 20');
  process.exit(1);
}

const baseUrl = (process.env.FREELLMAPI_BASE_URL || 'http://localhost:3001/v1').replace(/\/+$/, '');
const apiKey = process.env.FREELLMAPI_KEY;
if (!apiKey) {
  console.error('Set FREELLMAPI_KEY to the unified API key from the FreeLLMAPI dashboard (Keys page).');
  process.exit(1);
}

const n = opts.blocks;
const system = `You write narration for faceless YouTube nature Shorts.
Rules:
- Exactly ${n} blocks. Each block is spoken over an 8-second clip: 1 or 2 short sentences, at most 30 words.
- Block 1 is the hook: a bold, surprising claim that opens a curiosity gap.
- Short, blunt, concrete sentences. Real facts only, no made-up numbers.
- Middle blocks escalate with the most striking facts. The last block lands the payoff in one punchy line.
- No emojis, hashtags, stage directions, or quotation marks around lines.
Output ONLY this format, nothing before or after:
TITLE: <clickable title, under 70 characters>
Block 1
<narration>

Block 2
<narration>
...and so on up to Block ${n}.`;

const user = `Topic: ${opts.topic}`;

// Strip reasoning that some free models put before the answer.
function cleanReply(text) {
  return text
    .replace(/<think>[\s\S]*?<\/think>/gi, '')
    .replace(/^[\s\S]*?(?=TITLE:)/i, '')
    .trim();
}

function parse(text) {
  const title = (text.match(/^TITLE:\s*(.+)$/im) || [])[1]?.trim();
  const blocks = [];
  const re = /^Block\s+(\d+)\s*\n([\s\S]*?)(?=^Block\s+\d+\s*$|(?![\s\S]))/gim;
  let m;
  while ((m = re.exec(text))) blocks.push({ n: Number(m[1]), text: m[2].trim().replace(/\s*\n\s*/g, ' ') });
  const ok = title && blocks.length === n && blocks.every((b, i) => b.n === i + 1 && b.text);
  return ok ? { title, blocks } : null;
}

async function ask() {
  const res = await fetch(`${baseUrl}/chat/completions`, {
    method: 'POST',
    headers: { authorization: `Bearer ${apiKey}`, 'content-type': 'application/json' },
    body: JSON.stringify({
      model: opts.model,
      messages: [{ role: 'system', content: system }, { role: 'user', content: user }],
      temperature: 0.8,
      max_tokens: 1500,
    }),
    signal: AbortSignal.timeout(180_000),
  });
  const body = await res.text();
  if (!res.ok) throw new Error(`HTTP ${res.status}: ${body.slice(0, 300)}`);
  const json = JSON.parse(body);
  return {
    text: json.choices?.[0]?.message?.content ?? '',
    via: res.headers.get('x-routed-via') || json.model || 'unknown',
  };
}

let result = null;
let via = '';
let lastText = '';
for (let attempt = 1; attempt <= 3 && !result; attempt++) {
  try {
    const r = await ask();
    via = r.via;
    lastText = r.text;
    result = parse(cleanReply(r.text));
    if (!result) console.error(`Attempt ${attempt}: reply (via ${via}) was not in block format, retrying...`);
  } catch (err) {
    console.error(`Attempt ${attempt} failed: ${err.message}`);
  }
}
if (!result) {
  console.error('Could not get a script in block format after 3 attempts.');
  if (lastText) console.error('Last reply:\n' + lastText.slice(0, 1000));
  process.exit(1);
}

const md = `# ${result.title} — Nature Short

Format: 9:16 vertical, realistic, faceless narration, no subtitles.
${n} blocks x 8s = ~${n * 8}s.
Drafted with FreeLLMAPI (routed via ${via}). Fact-check before rendering.

${result.blocks.map(b => `Block ${b.n}\n${b.text}`).join('\n\n')}
`;

if (opts.print) {
  process.stdout.write(md);
} else {
  const slug = opts.topic.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'short';
  const out = resolve(repoRoot, opts.out || `scripts/${slug}-short.md`);
  if (existsSync(out)) {
    console.error(`${out} already exists. Pass --out to choose another file.`);
    process.exit(1);
  }
  writeFileSync(out, md);
  console.log(`Wrote ${out} (via ${via})`);
}
