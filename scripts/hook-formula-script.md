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

## Turning this into an actual video

The Higgsfield `video-explainer` workflow (bundled in this repo via
`.agents/skills/higgsfield-generate`) can render this script end-to-end:
one narrator, stylized non-photoreal clips, per-block voice takes,
assembled into a final MP4. It needs a short interactive setup first
(visual style, duration, mascot/faceless, aspect ratio, subtitles, voice) —
say the word and it can be kicked off from this script.
