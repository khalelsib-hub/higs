# Tools

## draft-short.mjs: draft a Short with free LLMs

Drafts a faceless nature Short in the same block format as
`scripts/mantis-shrimp-short.md`, using
[FreeLLMAPI](https://github.com/tashfeenahmed/freellmapi), a self-hosted router
that sends each request to a free model and moves on to the next one when a
provider is rate-limited or down.

### 1. Run FreeLLMAPI on your computer (once)

Docker is the simplest way. It runs on http://localhost:3001:

```bash
curl -fsSL https://freellmapi.co/install.sh | bash
```

Or get the desktop app from the project's releases page. Then open
http://localhost:3001, create your account, and copy the **unified API key**
from the top of the **Keys** page.

Some providers work with no key (Kilo, OVH, AI Horde), so you can start right
away. Free keys from Groq, Google AI Studio and others make it faster and more
reliable: add them on the same Keys page.

### 2. Draft a script

Needs Node 18 or later. No packages to install.

```bash
export FREELLMAPI_KEY=paste-your-unified-key-here
node tools/draft-short.mjs "mantis shrimp"
```

This writes `scripts/mantis-shrimp-short.md`. Options:

| Option | Default | What it does |
| --- | --- | --- |
| `--blocks N` | 5 | Number of 8-second blocks (2 to 20) |
| `--model NAME` | `auto` | Model to request; `auto` lets the router choose |
| `--out PATH` | `scripts/<topic>-short.md` | Where to save it (it never overwrites a file) |
| `--print` | off | Print the script instead of saving it |

If FreeLLMAPI runs somewhere else, set `FREELLMAPI_BASE_URL`, for example
`http://192.168.1.20:3001/v1`.

Free models make mistakes, so fact-check every draft before you render it.
