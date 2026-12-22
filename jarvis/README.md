# Jarvis

A voice assistant that controls your Windows PC. Say **"Bot"** (or "Hey Jarvis"), then what you want.

- "Bot, go to my Kalshi project."
- "Bot, open Spotify and turn it up."
- "Bot, what's on my screen?"
- "Bot, find the newest PDF in my downloads and open it."

## Set up (once)

1. Get a Claude key at https://platform.claude.com/settings/keys. It is billed by use, separately from a Claude subscription.
2. Double-click `setup.bat` and follow the questions.
3. Double-click `start.bat`. Leave that window open or minimised.

## Using it

- Say it in one breath, or say "Bot", wait for the beep, then talk.
- After it answers, just keep talking. The wake word isn't needed again for 6 seconds.
- `Ctrl+Alt+J` starts listening without the wake word.
- **`Esc` stops it immediately**, talking or clicking. Saying "Bot" usually interrupts it too.
- "Stop", "never mind" or "that's all" ends the conversation.

## Projects

"Bot, go to my Kalshi project" opens that project in Claude. The first time, it finds the project on your Claude
projects page and saves its address, so after that it opens straight away. You need to be logged in to claude.ai in
your browser. A project can also be a website, folder or app: "Bot, my Kalshi project is kalshi.com." Saved projects
are in `projects.json`.

## What it asks about first

It always asks out loud before running a system command, or typing into a command window. It is also told to ask
before sending, posting, buying or deleting with the mouse and keyboard, but that part relies on Claude's judgement,
so keep an eye on it. It can click anything you can, so don't leave it working on something important unattended.

## Privacy

Listening and speech recognition happen on this computer. What you ask it, and screenshots while it is working,
go to Claude. The words it speaks go to Microsoft's online voice service; if that fails, Windows' own voice is used.

## Changing things

Wake word, voice, model and safety options are in `settings.toml`. If "Bot" goes off too often, use a longer word.
It sees and controls the main monitor only.

| Problem | Try |
|---|---|
| It doesn't hear you | Check the default microphone in Windows sound settings, or set `microphone` |
| "Bot" goes off by accident | Remove `"but,"` and `"but."` from `sounds_like`, or pick a longer word |
| No microphone handy | Run `start.bat --text` and type |
| It can't click in some windows | Apps run as administrator block it |
