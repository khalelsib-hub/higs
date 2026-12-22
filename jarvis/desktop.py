"""Claude's eyes and hands: screenshots, mouse and keyboard on the main monitor."""
import base64
import io
import sys
import time

if sys.platform == "win32":
    import ctypes

    # Without this, display scaling (125%, 150%...) makes clicks land in the wrong place.
    ctypes.windll.shcore.SetProcessDpiAwareness(2)

import mss
from anthropic.tools import ToolError
from anthropic.tools.computer import (
    BetaAbstractComputerToolset20260801,
    BetaComputerCursorPositionResult,
    BetaScreenshotResult,
)
from PIL import Image
from pynput.keyboard import Controller as Keyboard
from pynput.keyboard import Key, KeyCode
from pynput.mouse import Button
from pynput.mouse import Controller as Mouse

LONG_SIDE = 1280
SETTLE = 0.4  # let the screen react before the next look

KEYS = {
    "return": Key.enter, "enter": Key.enter, "tab": Key.tab, "space": Key.space,
    "escape": Key.esc, "esc": Key.esc, "backspace": Key.backspace, "delete": Key.delete,
    "up": Key.up, "down": Key.down, "left": Key.left, "right": Key.right,
    "home": Key.home, "end": Key.end, "page_up": Key.page_up, "pageup": Key.page_up,
    "prior": Key.page_up, "page_down": Key.page_down, "pagedown": Key.page_down,
    "next": Key.page_down, "caps_lock": Key.caps_lock,
    "ctrl": Key.ctrl, "control": Key.ctrl, "control_l": Key.ctrl, "shift": Key.shift, "shift_l": Key.shift,
    "alt": Key.alt, "alt_l": Key.alt, "option": Key.alt,
    "super": Key.cmd, "super_l": Key.cmd, "win": Key.cmd, "cmd": Key.cmd, "command": Key.cmd, "meta": Key.cmd,
    "minus": "-", "plus": "+", "equal": "=", "comma": ",", "period": ".", "slash": "/",
    "backslash": "\\", "semicolon": ";", "apostrophe": "'", "grave": "`",
    "bracketleft": "[", "bracketright": "]",
    **{f"f{n}": getattr(Key, f"f{n}") for n in range(1, 13)},
}
for _name in ("insert", "print_screen", "menu"):  # not on every system
    if hasattr(Key, _name):
        KEYS[_name] = getattr(Key, _name)


def parse_keys(text):
    names = ["+"] if text == "+" else text.split("+")
    keys = []
    for name in names:
        key = KEYS.get(name.strip().lower())
        if key is None:
            if len(name) != 1:
                raise ToolError(f"Unknown key '{name}'")
            key = name.lower() if len(names) > 1 else name
        keys.append(KeyCode.from_char(key) if isinstance(key, str) else key)
    return keys


def limited(value, most, what):
    if not 0 <= value <= most:
        raise ToolError(f"{what} must be between 0 and {most}")
    return value


def in_command_window():
    """True when typing would go to a place that runs commands."""
    if sys.platform != "win32":
        return False
    user32 = ctypes.windll.user32
    window = user32.GetForegroundWindow()
    kind, title = ctypes.create_unicode_buffer(256), ctypes.create_unicode_buffer(256)
    user32.GetClassNameW(window, kind, 256)
    user32.GetWindowTextW(window, title, 256)
    return (
        kind.value in ("ConsoleWindowClass", "CASCADIA_HOSTING_WINDOW_CLASS")
        or (kind.value == "#32770" and title.value == "Run")
        or (kind.value == "Windows.UI.Core.CoreWindow" and title.value in ("Search", "Start"))
    )


class Desktop(BetaAbstractComputerToolset20260801):
    def __init__(self, cancel, **options):
        super().__init__(**options)
        self._cancel = cancel
        self._mouse, self._keyboard = Mouse(), Keyboard()
        with mss.MSS() as screen:
            monitor = self._monitor(screen)
        self._origin = monitor["left"], monitor["top"]
        self._real = monitor["width"], monitor["height"]
        scale = min(1, LONG_SIDE / max(self._real))
        self._shown = round(self._real[0] * scale), round(self._real[1] * scale)

    @staticmethod
    def _monitor(screen):
        # The main monitor is the one that starts at 0,0.
        return next((m for m in screen.monitors[1:] if m["left"] == m["top"] == 0), screen.monitors[1])

    def _to_real(self, point):
        x, y = point
        if not (0 <= x < self._shown[0] and 0 <= y < self._shown[1]):
            raise ToolError(f"[{x}, {y}] is outside the {self._shown[0]}x{self._shown[1]} screenshot")
        return (
            self._origin[0] + int((x + 0.5) * self._real[0] / self._shown[0]),
            self._origin[1] + int((y + 0.5) * self._real[1] / self._shown[1]),
        )

    def _grab(self):
        with mss.MSS() as screen:
            shot = screen.grab(self._monitor(screen))
        return Image.frombytes("RGB", shot.size, shot.rgb)

    @staticmethod
    def _encode(image):
        out = io.BytesIO()
        image.save(out, "JPEG", quality=85)
        return BetaScreenshotResult(data=base64.b64encode(out.getvalue()).decode(), media_type="image/jpeg")

    def _hold(self, keys):
        class Held:
            def __enter__(_):
                for k in keys:
                    self._keyboard.press(k)

            def __exit__(_, *exc):
                for k in reversed(keys):
                    self._keyboard.release(k)
        return Held()

    def _sleep(self, seconds):
        if self._cancel.wait(seconds):
            raise ToolError("The user interrupted.")

    def _click(self, input, button=Button.left, count=1):
        if input.coordinate:
            self._mouse.position = self._to_real(input.coordinate)
            time.sleep(0.05)
        with self._hold(parse_keys(input.text) if input.text else []):
            self._mouse.click(button, count)
        self._sleep(SETTLE)

    # --- looking ---
    def screenshot(self, context, input):
        return self._encode(self._grab().resize(self._shown, Image.LANCZOS))

    def zoom(self, context, input):
        x0, y0, x1, y1 = input.region
        width, height = self._shown
        if not (0 <= x0 < x1 <= width and 0 <= y0 < y1 <= height):
            raise ToolError(f"The region must be inside the {width}x{height} screenshot")
        image = self._grab()
        sx, sy = image.width / width, image.height / height
        crop = image.crop((int(x0 * sx), int(y0 * sy), max(int(x1 * sx), int(x0 * sx) + 1),
                           max(int(y1 * sy), int(y0 * sy) + 1)))
        scale = min(width / crop.width, height / crop.height)
        return self._encode(crop.resize(
            (max(1, int(crop.width * scale)), max(1, int(crop.height * scale))), Image.LANCZOS))

    def cursor_position(self, context, input):
        x, y = self._mouse.position
        return BetaComputerCursorPositionResult(
            x=int((x - self._origin[0]) * self._shown[0] / self._real[0]),
            y=int((y - self._origin[1]) * self._shown[1] / self._real[1]),
        )

    # --- mouse ---
    def left_click(self, context, input):
        self._click(input)

    def right_click(self, context, input):
        self._click(input, Button.right)

    def middle_click(self, context, input):
        self._click(input, Button.middle)

    def double_click(self, context, input):
        self._click(input, count=2)

    def triple_click(self, context, input):
        self._click(input, count=3)

    def mouse_move(self, context, input):
        self._mouse.position = self._to_real(input.coordinate)
        self._sleep(0.2)

    def left_mouse_down(self, context, input):
        self._mouse.press(Button.left)

    def left_mouse_up(self, context, input):
        self._mouse.release(Button.left)

    def left_click_drag(self, context, input):
        start, end = self._to_real(input.start_coordinate), self._to_real(input.coordinate)
        with self._hold(parse_keys(input.text) if input.text else []):
            self._mouse.position = start
            time.sleep(0.05)
            self._mouse.press(Button.left)
            try:
                for i in range(1, 11):
                    self._mouse.position = tuple(int(a + (b - a) * i / 10) for a, b in zip(start, end))
                    time.sleep(0.02)
            finally:
                self._mouse.release(Button.left)
        self._sleep(SETTLE)

    def scroll(self, context, input):
        amount = int(limited(input.scroll_amount, 50, "scroll_amount"))
        if input.coordinate:
            self._mouse.position = self._to_real(input.coordinate)
        dx, dy = {"up": (0, 1), "down": (0, -1), "left": (-1, 0), "right": (1, 0)}[input.scroll_direction]
        with self._hold(parse_keys(input.text) if input.text else []):
            self._mouse.scroll(dx * amount, dy * amount)
        self._sleep(SETTLE)

    # --- keyboard ---
    def type(self, context, input):
        for char in input.text.replace("\r\n", "\n"):
            if self._cancel.is_set():
                raise ToolError("The user interrupted.")
            self._keyboard.type(char)
            time.sleep(0.004)
        self._sleep(SETTLE)

    def key(self, context, input):
        keys = parse_keys(input.text)
        for _ in range(int(limited(input.repeat or 1, 100, "repeat"))):
            with self._hold(keys):
                pass
            self._sleep(0.03)
        self._sleep(SETTLE)

    def hold_key(self, context, input):
        with self._hold(parse_keys(input.text)):
            self._sleep(limited(input.duration, 30, "duration"))

    def wait(self, context, input):
        self._sleep(limited(input.duration, 60, "duration"))
