"""Text to speech. Sentences are synthesised ahead while earlier ones play."""
import asyncio
import io
import os
import queue
import re
import subprocess
import sys
import tempfile
import threading
import wave

import numpy as np

RATE = 24000


def speakable(text):
    text = re.sub(r"```.*?```", " ", text, flags=re.S)
    text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", text)
    text = re.sub(r"https?://\S+", "the link", text)
    return re.sub(r"\s+", " ", re.sub(r"[*_`#|]+", "", text)).strip()


def split_sentences(buffer):
    """Return (finished sentences, unfinished rest)."""
    parts = re.split(r"(?<=[.!?:])\s+|\n+", buffer)
    return [p for p in parts[:-1] if p.strip()], parts[-1]


def chime():
    t = np.linspace(0, 0.12, int(RATE * 0.12), False)
    return (0.12 * np.sin(2 * np.pi * 880 * t) * np.hanning(t.size) * 32767).astype(np.int16)


class Voice:
    def __init__(self, settings):
        self._name = settings["voice"]
        self._texts, self._clips = queue.Queue(), queue.Queue()
        self._generation = 0
        self._pending = 0
        self._state = threading.Condition()
        threading.Thread(target=self._synthesise_loop, daemon=True).start()
        threading.Thread(target=self._play_loop, daemon=True).start()

    def say(self, text):
        text = speakable(text)
        if re.search(r"\w", text):
            self._put(self._texts, text)

    def chime(self):
        self._put(self._clips, chime())

    def stop(self):
        with self._state:
            self._generation += 1

    def wait(self):
        with self._state:
            self._state.wait_for(lambda: self._pending == 0)

    def _put(self, target, item):
        with self._state:
            self._pending += 1
            target.put((self._generation, item))

    def _done(self):
        with self._state:
            self._pending -= 1
            self._state.notify_all()

    def _synthesise_loop(self):
        while True:
            generation, text = self._texts.get()
            clip = None
            if generation == self._generation:
                try:
                    clip = self._synthesise(text)
                except Exception as error:
                    print(f"  (voice unavailable: {error})")
            if clip is None:
                self._done()
            else:
                self._clips.put((generation, clip))

    def _synthesise(self, text):
        try:
            return asyncio.run(asyncio.wait_for(self._online(text), 12))
        except Exception:
            return offline(text)

    async def _online(self, text):
        import edge_tts
        import miniaudio

        mp3 = b""
        async for chunk in edge_tts.Communicate(text, self._name).stream():
            if chunk["type"] == "audio":
                mp3 += chunk["data"]
        sound = miniaudio.decode(mp3, nchannels=1, sample_rate=RATE)
        return np.asarray(sound.samples, dtype=np.int16)

    def _play_loop(self):
        while True:
            generation, clip = self._clips.get()
            try:
                self._play(generation, clip)
            except Exception as error:
                print(f"  (speaker problem: {error})")
            self._done()

    def _play(self, generation, clip):
        import sounddevice as sd

        with sd.OutputStream(samplerate=RATE, channels=1, dtype="int16") as out:
            for i in range(0, len(clip), 1200):
                if generation != self._generation:
                    out.abort()
                    return
                out.write(clip[i:i + 1200].reshape(-1, 1))


def offline(text):
    """The computer's own voice, for when the online one can't be reached."""
    path = os.path.join(tempfile.mkdtemp(), "speech.wav")
    try:
        if sys.platform == "win32":
            script = (
                "Add-Type -AssemblyName System.Speech;"
                "$s=New-Object System.Speech.Synthesis.SpeechSynthesizer;"
                "$s.SetOutputToWaveFile($env:JARVIS_WAV);$s.Speak($env:JARVIS_TEXT);$s.Dispose()"
            )
            subprocess.run(
                ["powershell", "-NoProfile", "-Command", script], check=True, timeout=30,
                env={**os.environ, "JARVIS_WAV": path, "JARVIS_TEXT": text},
                creationflags=subprocess.CREATE_NO_WINDOW,
            )
        elif sys.platform == "darwin":
            subprocess.run(["say", "-o", path, "--data-format=LEI16@22050", "--", text], check=True, timeout=30)
        else:
            subprocess.run(["espeak-ng", "-w", path, "--", text], check=True, timeout=30)
        with open(path, "rb") as f:
            return read_wav(f.read())
    finally:
        if os.path.exists(path):
            os.remove(path)
        os.rmdir(os.path.dirname(path))


def read_wav(data):
    with wave.open(io.BytesIO(data)) as w:
        rate, channels = w.getframerate(), w.getnchannels()
        samples = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16)[::channels]
    at = np.arange(0, len(samples), rate / RATE)
    return np.interp(at, np.arange(len(samples)), samples).astype(np.int16)
