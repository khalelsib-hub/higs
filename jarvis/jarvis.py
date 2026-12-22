"""Jarvis: say "Bot" or "Hey Jarvis" and talk to your computer.

  python jarvis.py           run it
  python jarvis.py --setup   first-time setup
  python jarvis.py --text    type instead of talking
"""
import os
import re
import socket
import sys
import threading
import tomllib
from pathlib import Path

HERE = Path(__file__).resolve().parent
ENV = HERE / ".env"

YES = re.compile(r"\b(yes|yeah|yep|yup|sure|okay|ok|go ahead|go for it|do it|please do|confirm|approved?|absolutely)\b", re.I)
NO = re.compile(r"\b(no|nope|nah|not|don'?t|do not|stop|wait|cancel|never ?mind|hold on)\b", re.I)
GOODBYE = re.compile(
    r"^\W*(stop|cancel|never ?mind|go to sleep|goodbye|bye|be quiet|shut up|that'?s all|that will be all)"
    r"(\W+(jarvis|bot|thanks|thank you|please))*\W*$", re.I)


def is_yes(words):
    return bool(YES.search(words)) and not NO.search(words)


def load():
    if ENV.exists():
        for line in ENV.read_text(encoding="utf-8").splitlines():
            name, found, value = line.partition("=")
            if found and value.strip():
                os.environ.setdefault(name.strip(), value.strip())
    return tomllib.loads((HERE / "settings.toml").read_text(encoding="utf-8"))


class Jarvis:
    def __init__(self, settings, typed=False):
        from actions import Actions, load_projects
        from brain import Brain
        from desktop import Desktop, in_command_window
        from voice import Voice

        self.settings, self.typed = settings, typed
        self.cancel = threading.Event()  # stop talking and acting, now
        self.wake = threading.Event()    # the user wants to speak
        self.busy = False
        self.request = ""
        self.voice = Voice(settings)
        self._in_command_window = in_command_window
        self.desktop = Desktop(self.cancel, confirm=self.allow)
        self.brain = Brain(settings, self.voice, self.cancel, self.desktop,
                           Actions(settings, self.cancel, self.ask))
        self.ears = None
        if not typed:
            from ears import Ears
            self.ears = Ears(settings, self.interrupt, list(load_projects()))

    # --- called from the microphone and keyboard threads ---
    def interrupt(self, words=""):
        self.request = words  # said in the same breath as the wake word
        self.wake.set()
        self.halt()

    def halt(self):
        self.cancel.set()
        self.voice.stop()

    def talk_key(self):
        if self.ears:
            self.ears.clear()
        self.interrupt()

    # --- permission ---
    def allow(self, context):
        """Mouse and most typing are free, but typing where commands run needs a yes."""
        if context.member not in ("type", "key", "hold_key") or not self._in_command_window():
            return True
        text = context.input.text
        print(f"\n  Wants to type into a command window: {text!r}\n")
        return self.ask("May I type into the command window? It's on your screen in my log.")[0]

    def ask(self, question):
        print(f"Jarvis: {question}")
        self.voice.say(question)
        self.voice.wait()
        words = self.listen(8, fresh=True)
        return is_yes(words), words

    # --- conversation ---
    def listen(self, timeout, fresh):
        if self.typed:
            return input("You: ").strip()
        if fresh:
            self.ears.clear()
        audio = self.ears.record(timeout, self.cancel)
        words = self.ears.transcribe(audio) if audio is not None else ""
        if words:
            print(f"You: {words}")
        return words

    def converse(self):
        """Runs from the wake word until the user has nothing more to say."""
        fresh, timeout = False, 7
        while True:
            self.wake.clear()
            self.cancel.clear()
            words, self.request = self.request, ""
            if words:
                print(f"You: {words}")
            else:
                self.voice.chime()
                words = self.listen(timeout, fresh)
            if self.wake.is_set():  # called again while listening: start over
                fresh, timeout = False, 7
                continue
            if self.cancel.is_set() or not words or GOODBYE.match(words):
                return
            self.brain.turn(words)
            self.voice.wait()
            if self.wake.is_set():
                fresh, timeout = False, 7
            elif self.cancel.is_set() or not self.settings["follow_up_seconds"]:
                return
            else:
                fresh, timeout = True, self.settings["follow_up_seconds"]

    def run(self):
        self.watch_keys()
        if self.typed:
            print("Type to Jarvis. Press Ctrl+C to quit.")
            while True:
                self.cancel.clear()
                words = self.listen(0, False)
                if words:
                    self.brain.turn(words)
                    self.voice.wait()
        self.ears.start()
        word = self.settings["wake_word"].strip().capitalize()
        names = f'"{word}" or "Hey Jarvis"' if word else '"Hey Jarvis"'
        print(f'\nReady. Say {names}, or press {self.settings["talk_hotkey"]}. Esc stops me.\n')
        self.voice.say("Jarvis online.")
        while True:
            # A short timeout keeps Ctrl+C working on Windows.
            if self.wake.wait(0.5):
                self.busy = True
                self.converse()
                self.busy = False
                print("(waiting for the wake word)")

    def watch_keys(self):
        from pynput import keyboard

        talk = keyboard.HotKey(keyboard.HotKey.parse(self.settings["talk_hotkey"]), self.talk_key)

        def pressed(key, injected):
            if injected:  # Jarvis's own typing
                return
            if key == keyboard.Key.esc and (self.busy or self.typed):
                self.halt()
            talk.press(listener.canonical(key))

        def released(key, injected):
            if not injected:
                talk.release(listener.canonical(key))

        listener = keyboard.Listener(on_press=pressed, on_release=released)
        listener.start()


def check_key():
    """Return a problem to show the user, or None if Claude can be reached."""
    import anthropic
    try:
        anthropic.Anthropic().models.list(limit=1)
    except (anthropic.AuthenticationError, anthropic.PermissionDeniedError):
        return "Claude didn't accept that key."
    except anthropic.APIConnectionError:
        return "Couldn't reach Claude. Check your internet connection."
    except anthropic.APIStatusError as error:
        return f"Claude returned an error: {error}"
    except anthropic.AnthropicError:
        return "No Claude key is set."
    return None


def setup(settings):
    print("\n1. Claude key")
    problem = check_key()
    while problem:
        print(f"   {problem}")
        print("   Get a key at https://platform.claude.com/settings/keys (needs a little credit on the account).")
        key = input("   Paste it here: ").strip()
        os.environ["ANTHROPIC_API_KEY"] = key
        problem = check_key() if key else "No key entered."
        if not problem:
            ENV.write_text(f"ANTHROPIC_API_KEY={key}\n", encoding="utf-8")
            ENV.chmod(0o600)
    print("   Works.")
    print("\n2. Downloading the wake word and speech models (about 150 MB)")
    from ears import Ears
    Ears(settings, lambda words: None)
    print("   Done.")
    print("\n3. Voice test")
    from voice import Voice
    voice = Voice(settings)
    voice.say("Good to meet you. I'm Jarvis.")
    voice.wait()
    if sys.platform == "win32":
        shortcut = Path(os.environ["APPDATA"]) / "Microsoft/Windows/Start Menu/Programs/Startup/Jarvis.bat"
        if input("\n4. Start Jarvis whenever you log in? (y/n) ").strip().lower().startswith("y"):
            shortcut.write_text(f'@start "Jarvis" /min "{HERE / "start.bat"}"\n', encoding="mbcs")
        else:
            shortcut.unlink(missing_ok=True)
    print("\nAll set. Open start.bat to run Jarvis.")


def main():
    settings = load()
    if "--setup" in sys.argv:
        return setup(settings)
    lock = socket.socket()  # held while running, so two copies never answer at once
    try:
        lock.bind(("127.0.0.1", 47813))
    except OSError:
        raise SystemExit("Jarvis is already running.")
    problem = check_key()
    if problem and "internet" not in problem:
        raise SystemExit(f"{problem} Run setup first.")
    print("Waking up...")
    try:
        Jarvis(settings, typed="--text" in sys.argv).run()
    except (KeyboardInterrupt, EOFError):
        print("\nGoodbye.")


if __name__ == "__main__":
    main()
