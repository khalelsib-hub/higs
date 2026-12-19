# Hook Formula — @Zenn0009 style

## What the channel's hooks do

Looking at @Zenn0009's titles/format (e.g. *"How Ancient Humans Spent Their
Nights (Before Electricity)"*, *"They Do Everything. Nobody Says Thank
You."*, *"Why You Stop Enjoying Everything You Worked For"*), the hook
formula breaks down into five repeatable moves:

1. **Universal claim or question** — a bold, broad statement about human
   nature/history/behavior. Either declarative ("They do everything, nobody
   says thank you") or curiosity-driven ("What did ancient humans do at
   night?").
2. **Parenthetical payoff tag** on the title — a short tease of the twist or
   stakes: "(Before Electricity)", "(It Changes Everything)". Opens a
   curiosity gap before the video even starts.
3. **Second-person pivot** — narration turns "they"/history into "you"
   within the first few lines, making an abstract claim feel personal.
4. **Short, blunt sentences** — subject-verb-object, period-separated, few
   subordinate clauses. Built for narration pacing and punch.
5. **Escalate → reveal → resolve** — state the claim, explain the
   root cause (often evolutionary/historical), deliver a reframe ("here's
   what nobody tells you"), then a closing line that lands back on "you."

## Script written with the same formula

**Title:** *Why Rest Feels Like a Crime (And It's Not Your Fault)*

```
Block 1
You sit down to rest. Ten seconds later, guilt creeps in. You start
making a mental list of things you should be doing instead.

Block 2
This isn't laziness. It's programming. For most of human history,
stillness meant danger, and danger meant death.

Block 3
Your ancestors who kept moving, kept scanning, kept working — they
survived. The ones who relaxed too soon often didn't.

Block 4
That instinct never left. It just changed targets. Now it's not lions.
It's emails, deadlines, and the fear of falling behind.

Block 5
But here's what nobody tells you: rest isn't the opposite of
productivity. It's the maintenance that makes productivity possible.

Block 6
So next time you sit still and feel that guilt, remember — you're not
being lazy. You're overriding code that's fifty thousand years old.
```

Each block is sized to ~8–9 seconds of spoken narration (one 10-second
video clip per block), matching the pacing this genre of faceless
narrated short uses.

## Rendered version — "What Did Ancient Humans Really Do at Night?"

The user asked to model this after `youtu.be/st_Ah6Ykbh4` ("What Did Ancient
Humans Do at Night?", ~8 minutes / 48 blocks). Real cost check: each 10s
`gemini_omni` clip is 30 credits (audio/subtitles are near-free), so 110
available credits only covered 3 blocks (~30 seconds), not the originally
estimated 6. This pass renders those first 3 blocks (the hook + the
first/second-sleep reveal); blocks 4-6 and the full 48-block/8-minute
version stay written above for a future render once credits are topped up.

**Title:** *What Did Ancient Humans Really Do at Night? (It Wasn't Sleep)*

Facts used (A. Roger Ekirch's segmented-sleep research): pre-industrial
people slept in two bouts — "first sleep" and "second sleep" — with an hour
or two awake between them used for prayer, sex, reflection, or talk;
documented from Homer's *Odyssey* through early modern diaries and medical
texts; the pattern disappeared once gas and electric lighting synced
everyone to a single 8-hour block.

```
Block 1
You think eight hours of straight sleep is normal. For most of human
history, it wasn't even a thing.

Block 2
Before electricity, people didn't sleep once. They slept twice — first
sleep, then an hour or two awake in the dark, then second sleep.

Block 3
That gap in the middle wasn't wasted. It was sacred. People prayed,
talked, made love, or just lay there thinking.

Block 4
Historians found this pattern in diaries, court records, even Homer's
Odyssey — written before wristwatches, before clocks, before us.

Block 5
Then gas lamps came. Then electric light. Factories needed workers awake
on one schedule, not two. The second sleep quietly disappeared.

Block 6
So if you ever wake at three a.m. for no reason — you're not broken.
You're remembering something your ancestors never forgot.
```

Render settings: Whiteboard Doodle style preset (`gemini_omni` rendered it
landscape 1280×720 rather than the preset's 9:16 — fine here, since the
reference video is a regular landscape YouTube upload, not a vertical
Short), faceless, Cillian (male) narrator voice, subtitles on (Patrick
font). Blocks 1-3 only, ~30 seconds, final MP4 in
`scripts/ancient-humans-night.mp4`.

## Turning this into an actual video

There is no one-shot "explainer" workflow in this repo's Higgsfield skills
(`.agents/skills/higgsfield-generate` offers only `draw_to_video` and
`reframe` as workflows). The video is built block by block with the
`higgsfield-generate` skill instead:

1. Render one 10-second clip per block in the Whiteboard Doodle style, with
   the block's narration as the voice track. Blocks 1-3 above used
   `gemini_omni` (30 credits per clip, Cillian voice, subtitles on).
   For a cheaper long render, `seedance_2_0` in fast mode at 480p is the
   setup used for the 48-block script in `dangerous-creature-blocks.md`.
2. Join the clips in block order into the final MP4.

Rendering the remaining blocks only needs more credits; the scripts and
style choices are already fixed above.

## Channel name & video metadata

**Video title:** *What Did Ancient Humans Really Do at Night? (It Wasn't
Sleep)*

**Video description:**
> You've been told 8 hours of straight sleep is "natural." It's not — for
> most of human history, people slept in two shifts, with a quiet hour of
> prayer, conversation, or intimacy in between. Historians call it
> segmented sleep, and it disappeared the moment gas lamps and electric
> light showed up. If you've ever woken up at 3am for no reason, this is
> why.
>
> #history #sleep #psychology #didyouknow #ancienthistory

**Channel description:**
> History and psychology, without the fluff. Every video digs up something
> about how humans actually lived, thought, and survived — the habits,
> instincts, and quiet truths that got erased somewhere between candlelight
> and notifications. If you've ever wondered why you feel a certain way at
> 3am, why rest feels like guilt, or why silence feels loud — you're in the
> right place. New videos regularly. Subscribe if you like being a little
> unsettled by facts about yourself.

## Channel branding assets

Generated in the same Whiteboard Doodle style as the video (`nano_banana_pro`,
using the style key as an image reference):

- `scripts/profile-picture.png` — 1:1 stick-figure avatar, sitting cross-legged
  under a doodled moon and star.
- `scripts/channel-banner.png` — 21:9 (1584×672) wide banner, several doodled
  stick figures + night motifs (moon, candle, hourglass, book), center third
  kept clean for a channel-name overlay. YouTube's actual banner crop is
  narrower than 21:9 (upload spec 2048×1152, safe area ~1235×338 centered),
  so crop/pad before uploading.
