"""Microphone, wake word and speech-to-text. All of it runs on this computer."""
import collections
import re
import threading
import time

import numpy as np

RATE = 16000
FRAME = 1280  # 80 ms, what the wake word model expects


class Ears:
    def __init__(self, settings, on_wake, project_names=()):
        import openwakeword
        from faster_whisper import WhisperModel
        from openwakeword.model import Model
        from openwakeword.utils import download_models
        from openwakeword.vad import VAD

        download_models(["hey_jarvis_v0.1"])
        path = openwakeword.MODELS["hey_jarvis"]["model_path"].replace(".tflite", ".onnx")
        self._wake_model = Model(wakeword_models=[path], inference_framework="onnx")
        self._vad, self._watch_vad = VAD(), VAD()
        self._whisper = WhisperModel(settings["speech_model"], device="cpu", compute_type="int8")
        self._threshold = settings["jarvis_sensitivity"]
        self._wake_word = settings["wake_word"].strip()
        self._wake_pattern = wake_pattern(self._wake_word, settings["sounds_like"])
        # Whisper leans towards words it has just "seen", so show it the ones we expect.
        name = self._wake_word.capitalize() or "Jarvis"
        self._hint = f"{name}, open Spotify. Hey {name}, go to my {', '.join(project_names) or 'work'} project."
        self._device = settings["microphone"] or None
        self._on_wake = on_wake
        self._raw = collections.deque()
        self._frames = collections.deque(maxlen=int(35 * RATE / FRAME))
        self._ready = threading.Semaphore(0)
        self._cooldown = 0.0
        self._recording = False  # someone is already being listened to
        self._stream = None

    def start(self):
        import sounddevice as sd

        def callback(data, _frames, _time, _status):
            self.feed(data[:, 0].copy())

        self._stream = sd.InputStream(
            samplerate=RATE, blocksize=FRAME, channels=1, dtype="int16",
            device=self._device, callback=callback,
        )
        self.start_worker()
        self._stream.start()

    def start_worker(self):
        threading.Thread(target=self._watch, daemon=True).start()

    def feed(self, frame):
        self._raw.append(frame)
        self._ready.release()

    def _watch(self):
        """Two detectors: a trained one for "Hey Jarvis", and speech recognition for any other word."""
        self._reset_phrase()
        while True:
            self._ready.acquire()
            frame = self._raw.popleft()
            score = max(self._wake_model.predict(frame).values())
            if score >= self._threshold and time.monotonic() > self._cooldown:
                self._cooldown = time.monotonic() + 2
                # Keep only what is said after the wake word, so that
                # "Hey Jarvis, open Spotify" works in one breath.
                self._frames.clear()
                self._recording = True
                self._reset_phrase()
                self._on_wake("")
                continue
            self._frames.append(frame)
            if self._recording or not self._wake_pattern:
                if self._phrase:
                    self._reset_phrase()
                continue
            phrase = self._next_phrase(frame)
            if phrase is None:
                continue
            words = after_wake(self._wake_pattern, self.transcribe(phrase, keep_name=True))
            if words is not None:
                self._cooldown = time.monotonic() + 2
                self._recording = not words  # only the wake word: the request comes next
                self._on_wake(words)

    def _reset_phrase(self):
        self._watch_vad.reset_states()
        self._lead_in = collections.deque(maxlen=5)
        self._phrase, self._quiet, self._voiced, self._checked, self._ignore = [], 0.0, 0, False, False

    def _next_phrase(self, frame):
        """Collect one spoken phrase. Returns it once finished, if it may start with the wake word."""
        step = FRAME / RATE
        talking = self._watch_vad.predict(frame, frame_size=640) > 0.5
        if not self._phrase:
            if not talking:
                self._lead_in.append(frame)
                return None
            self._phrase.extend(self._lead_in)
        self._quiet = 0 if talking else self._quiet + step
        self._voiced += talking
        if not self._ignore:
            self._phrase.append(frame)
            if not self._checked and len(self._phrase) * step >= 2:
                # Most talk in the room isn't for us. Decide early and skip the rest.
                self._checked = True
                start = self.transcribe(to_float(self._phrase), keep_name=True)
                self._ignore = after_wake(self._wake_pattern, start) is None
        if self._quiet < 0.7 and len(self._phrase) * step < 30:
            return None
        phrase = to_float(self._phrase) if self._voiced >= 2 and not self._ignore else None
        self._frames.clear()
        self._reset_phrase()
        return phrase

    def clear(self):
        self._frames.clear()

    def record(self, start_timeout, cancel, silence=0.9, longest=30):
        """Return speech as float32 audio, or None if nobody spoke."""
        self._recording = True
        try:
            return self._record(start_timeout, cancel, silence, longest)
        finally:
            self._recording = False

    def _record(self, start_timeout, cancel, silence, longest):
        self._vad.reset_states()
        lead_in = collections.deque(maxlen=5)
        speech, voiced, quiet, waited = [], 0, 0, 0
        step = FRAME / RATE
        while not cancel.is_set():
            try:
                frame = self._frames.popleft()
            except IndexError:
                time.sleep(0.02)
                continue
            talking = self._vad.predict(frame, frame_size=640) > 0.5
            if not speech and not talking:
                lead_in.append(frame)
                waited += step
                if waited >= start_timeout:
                    return None
                continue
            if not speech:
                speech.extend(lead_in)
            speech.append(frame)
            voiced += talking
            quiet = 0 if talking else quiet + step
            if quiet >= silence or len(speech) * step >= longest:
                if voiced < 3:  # a click or a cough
                    speech, voiced, quiet = [], 0, 0
                    continue
                return to_float(speech)
        return None

    def transcribe(self, audio, keep_name=False):
        segments, _ = self._whisper.transcribe(
            audio, beam_size=1, condition_on_previous_text=False,
            initial_prompt=self._hint,
        )
        words = " ".join(s.text.strip() for s in segments)
        if keep_name:
            return words
        words = strip_name(words)
        after = after_wake(self._wake_pattern, words) if self._wake_pattern else None
        return after or words


def to_float(frames):
    return np.concatenate(frames).astype(np.float32) / 32768


def wake_pattern(word, sounds_like):
    """Match the wake word at the start of a phrase. "but," matches only with that pause after it."""
    if not word:
        return None
    options = [re.escape(w.strip()) + (r"\b" if w.strip()[-1].isalnum() else "") for w in [word, *sounds_like] if w.strip()]
    return re.compile(rf"^\W*(?:(?:hey|hi|ok|okay|yo)\W+)?(?:{'|'.join(options)})\W*", re.I)


def after_wake(pattern, text):
    """What was said after the wake word, or None if the phrase doesn't start with it."""
    match = pattern.match(text)
    return text[match.end():].strip() if match else None


def strip_name(text):
    return re.sub(r"^\W*((hey|ok|okay)\W+)?jarvis\b\W*", "", text.strip(), flags=re.I).strip()
