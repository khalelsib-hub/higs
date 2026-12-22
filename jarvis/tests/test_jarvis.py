"""Run with: python -m unittest discover tests   (Linux: xvfb-run -a -s "-noreset -screen 0 1280x800x24" python ...)"""
import json
import sys
import threading
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from types import SimpleNamespace as NS

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import anthropic
from anthropic.tools import ToolError

import actions
import brain
import desktop
import jarvis
from ears import after_wake, strip_name, wake_pattern
from voice import speakable, split_sentences

SETTINGS = {"model": "claude-opus-5-6", "effort": "low", "max_steps": 5, "confirm_commands": True,
            "open_folders_in": "explorer"}


class FakeVoice:
    def __init__(self):
        self.said = []

    def say(self, text):
        self.said.append(text.strip())


def text(words):
    return {"type": "text", "text": words}


def tool(id, name, given, toolset=None):
    block = {"type": "tool_use", "id": id, "name": name, "input": given}
    return {**block, "toolset_name": toolset} if toolset else block


class FakeClaude:
    """A local server that streams scripted replies, so the real SDK is exercised."""

    def __init__(self, replies):
        self.requests, outer = [], self

        class Handler(BaseHTTPRequestHandler):
            def log_message(self, *a):
                pass

            def do_POST(self):
                outer.requests.append(json.loads(self.rfile.read(int(self.headers["content-length"]))))
                stop, blocks = replies.pop(0)
                self.send_response(200)
                self.send_header("content-type", "text/event-stream")
                self.end_headers()

                def send(kind, **data):
                    self.wfile.write(f"event: {kind}\ndata: {json.dumps({'type': kind, **data})}\n\n".encode())

                send("message_start", message={
                    "id": "msg_1", "type": "message", "role": "assistant", "model": "m", "content": [],
                    "stop_reason": None, "stop_sequence": None, "usage": {"input_tokens": 1, "output_tokens": 1}})
                for i, block in enumerate(blocks):
                    if block["type"] == "text":
                        send("content_block_start", index=i, content_block={"type": "text", "text": ""})
                        for j in range(0, len(block["text"]), 7):
                            send("content_block_delta", index=i,
                                 delta={"type": "text_delta", "text": block["text"][j:j + 7]})
                    else:
                        send("content_block_start", index=i, content_block={**block, "input": {}})
                        send("content_block_delta", index=i,
                             delta={"type": "input_json_delta", "partial_json": json.dumps(block["input"])})
                    send("content_block_stop", index=i)
                send("message_delta", delta={"stop_reason": stop, "stop_sequence": None}, usage={"output_tokens": 5})
                send("message_stop")

        self.server = HTTPServer(("127.0.0.1", 0), Handler)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.client = anthropic.Anthropic(
            api_key="test", base_url=f"http://127.0.0.1:{self.server.server_port}", max_retries=0)


class BrainTest(unittest.TestCase):
    def make(self, replies, answer=(True, "yes"), allow=lambda c: True):
        self.cancel, self.voice, self.asked = threading.Event(), FakeVoice(), []

        def ask(question):
            self.asked.append(question)
            return answer

        self.claude = FakeClaude(replies)
        self.addCleanup(self.claude.server.server_close)
        self.addCleanup(self.claude.server.shutdown)
        return brain.Brain(SETTINGS, self.voice, self.cancel, desktop.Desktop(self.cancel, confirm=allow),
                           actions.Actions(SETTINGS, self.cancel, ask), client=self.claude.client)

    def results(self, request=-1):
        return self.claude.requests[request]["messages"][-1]["content"]

    def test_speaks_sentence_by_sentence(self):
        self.make([("end_turn", [text("Hello there. How are you?")])]).turn("hi")
        self.assertEqual(self.voice.said, ["Hello there.", "How are you?"])
        request = self.claude.requests[0]
        self.assertIn("computer_toolset_20260801", [t["type"] for t in request["tools"] if "type" in t])
        self.assertEqual(request["fallbacks"], "default")

    def test_screenshot_then_click(self):
        b = self.make([
            ("tool_use", [text("Let me look."), tool("a", "screenshot", {}, "computer"),
                          tool("b", "left_click", {"coordinate": [40, 50]}, "computer")]),
            ("end_turn", [text("Done.")])])
        b.turn("click it")
        shot, click = self.results()
        self.assertEqual(shot["content"][0]["type"], "image")
        self.assertEqual((click["toolset_name"], click["tool_use_id"]), ("computer", "b"))
        self.assertFalse(click.get("is_error"))
        self.assertEqual(self.voice.said, ["Let me look.", "Done."])

    def test_failed_click_skips_the_rest(self):
        self.make([("tool_use", [tool("a", "left_click", {"coordinate": [99999, 1]}, "computer"),
                                 tool("b", "type", {"text": "x"}, "computer")]),
                   ("end_turn", [text("Oops.")])]).turn("go")
        first, second = self.results()
        self.assertTrue(first["is_error"])
        self.assertEqual(second["content"], brain.SKIPPED)

    def test_command_needs_a_yes(self):
        call = ("tool_use", [tool("a", "run_command", {"command": "echo ran-it", "spoken_summary": "say hi"})])
        self.make([call, ("end_turn", [text("Ok.")])], answer=(False, "no")).turn("go")
        self.assertEqual(self.asked, ["May I say hi?"])
        self.assertTrue(self.results()[0]["is_error"])
        self.assertNotIn("ran-it", self.results()[0]["content"])
        self.make([call, ("end_turn", [text("Ok.")])]).turn("go")
        self.assertIn("ran-it", self.results()[0]["content"])

    def test_refused_typing(self):
        self.make([("tool_use", [tool("a", "type", {"text": "x"}, "computer")]), ("end_turn", [text("Ok.")])],
                  allow=lambda c: False).turn("go")
        self.assertTrue(self.results()[0]["is_error"])

    def test_interrupt_leaves_a_valid_conversation(self):
        b = self.make([("tool_use", [tool("a", "ask_permission", {"question": "Send it?"}), tool("b", "screenshot", {}, "computer")]),
                       ("end_turn", [text("Sure.")])])
        b._actions._ask = lambda q: (self.cancel.set(), (False, ""))[1]
        b.turn("go")
        self.assertEqual(len(self.claude.requests), 1)
        self.cancel.clear()
        b.turn("something else")
        answered = {r["tool_use_id"] for m in self.claude.requests[1]["messages"] if m["role"] == "user"
                    and isinstance(m["content"], list) for r in m["content"] if r.get("type") == "tool_result"}
        self.assertEqual(answered, {"a", "b"})

    def test_heavy_conversation_restarts_with_recap(self):
        b = self.make([("end_turn", [text("Noted.")]), ("end_turn", [text("Blue.")])])
        b.turn("my favourite colour is blue")
        b._images = brain.MOST_IMAGES + 1
        b.turn("what is it?")
        messages = self.claude.requests[1]["messages"]
        self.assertEqual(len(messages), 1)
        self.assertIn("favourite colour is blue", json.dumps(messages))


class DesktopTest(unittest.TestCase):
    def setUp(self):
        self.desk = desktop.Desktop(threading.Event(), confirm=lambda c: True)

    def test_scaled_screen_clicks_the_right_place(self):
        self.desk._real, self.desk._shown, self.desk._origin = (2560, 1440), (1280, 720), (0, 0)
        self.assertEqual(self.desk._to_real([640, 360]), (1281, 721))
        with self.assertRaises(ToolError):
            self.desk._to_real([1280, 0])

    def test_mouse_really_moves_and_reports_back(self):
        self.desk.mouse_move(None, NS(coordinate=[100, 200]))
        at = self.desk.cursor_position(None, None)
        self.assertEqual((at.x, at.y), (100, 200))

    def test_keys(self):
        self.assertEqual(desktop.parse_keys("ctrl+S")[1].char, "s")
        self.assertEqual(desktop.parse_keys("+")[0].char, "+")
        self.assertEqual(desktop.parse_keys("alt+Tab"), [desktop.Key.alt, desktop.Key.tab])
        with self.assertRaises(ToolError):
            desktop.parse_keys("ctrl+banana")


class ConversationTest(unittest.TestCase):
    def talk(self, request, heard, during=None):
        j = jarvis.Jarvis.__new__(jarvis.Jarvis)
        j.settings, j.typed = {"follow_up_seconds": 6}, False
        j.cancel, j.wake, j.request = threading.Event(), threading.Event(), ""
        j.voice = NS(chime=lambda: None, stop=lambda: None, wait=lambda: None)
        turns = []

        def turn(words):
            turns.append(words)
            if during and len(turns) == 1:
                during(j)
        j.brain = NS(turn=turn)
        j.listen = lambda timeout, fresh: heard.pop(0) if heard else ""
        j.interrupt(request)
        j.converse()
        return turns

    def test_one_breath_then_follow_up(self):
        self.assertEqual(self.talk("open Spotify", ["louder", ""]), ["open Spotify", "louder"])

    def test_wake_word_then_request(self):
        self.assertEqual(self.talk("", ["open Spotify", "that's all"]), ["open Spotify"])

    def test_interrupted_with_a_new_request(self):
        self.assertEqual(self.talk("long task", [], lambda j: j.interrupt("do this instead")),
                         ["long task", "do this instead"])

    def test_escape_ends_it(self):
        self.assertEqual(self.talk("long task", ["ignored"], lambda j: j.halt()), ["long task"])


class WordsTest(unittest.TestCase):
    def test_yes_and_no(self):
        for words in ("Yes.", "yeah go ahead", "Sure, do it.", "Okay"):
            self.assertTrue(jarvis.is_yes(words), words)
        for words in ("", "No.", "yes, no wait", "don't do it", "Not okay", "what?", "yesterday"):
            self.assertFalse(jarvis.is_yes(words), words)

    def test_goodbye(self):
        for words in ("Stop.", "Never mind.", "Thats all, thanks.", "go to sleep Jarvis"):
            self.assertTrue(jarvis.GOODBYE.match(words), words)
        for words in ("Stop the music", "Cancel my two o'clock"):
            self.assertFalse(jarvis.GOODBYE.match(words), words)

    def test_speech_text(self):
        self.assertEqual(strip_name("Hey Jarvis, open Spotify."), "open Spotify.")
        self.assertEqual(speakable("**Hi** see [this](https://a.b)"), "Hi see this")
        self.assertEqual(split_sentences("One. Two! Thr"), (["One.", "Two!"], "Thr"))
        self.assertEqual(split_sentences("Pi is 3.14 ok")[0], [])

    def test_find_app(self):
        apps = {"Spotify": 1, "Google Chrome": 2, "Uninstall Spotify": 3, "Notepad": 4}
        self.assertEqual(actions.find_app("spotify", apps)[0], "Spotify")
        self.assertEqual(actions.find_app("chrome", apps)[0], "Google Chrome")
        self.assertEqual(actions.find_app("notpad", apps), (None, ["Notepad"]))

    def test_wake_word(self):
        pattern = wake_pattern("bot", ["bott", "but,", "but."])
        for said, words in {"Bot.": "", "Hey bot, open Spotify.": "open Spotify.", "But, stop.": "stop.",
                            "Bot go to my Kalshi project": "go to my Kalshi project"}.items():
            self.assertEqual(after_wake(pattern, said), words, said)
        for said in ("But what about it?", "Both of them", "I like that bot", "Bottom line", ""):
            self.assertIsNone(after_wake(pattern, said), said)
        self.assertIsNone(wake_pattern("", []))

    def test_projects(self):
        import tempfile
        from unittest import mock
        opened = []
        with tempfile.TemporaryDirectory() as home:
            home = Path(home)
            (home / "Documents" / "kalshi-bot" / "kalshi-data").mkdir(parents=True)
            (home / "Desktop" / "Shop One").mkdir(parents=True)
            (home / "Desktop" / "Shop Two").mkdir()
            with mock.patch.object(actions, "PROJECTS", home / "projects.json"), \
                    mock.patch.object(actions.Path, "home", lambda: home), \
                    mock.patch.object(actions, "launch", opened.append), \
                    mock.patch.object(actions.webbrowser, "open", opened.append):
                a = actions.Actions(SETTINGS, threading.Event(), None)
                a.run("go_to_project", {"name": "my Kalshi project"})  # found by searching
                self.assertEqual(opened, [home / "Documents" / "kalshi-bot"])
                with self.assertRaisesRegex(actions.ActionError, "Shop One.*Shop Two|Shop Two.*Shop One"):
                    a.run("go_to_project", {"name": "shop"})
                a.run("save_project", {"name": "Kalshi", "places": ["https://kalshi.com", str(home / "Desktop")]})
                opened.clear()
                a.run("go_to_project", {"name": "Calshi"})  # misheard
                self.assertEqual(opened, ["https://kalshi.com", home / "Desktop"])
                a.run("save_project", {"name": "kalshi", "places": []})
                self.assertEqual(actions.load_projects(), {})

    def test_open_refuses_programs(self):
        import tempfile
        a = actions.Actions(SETTINGS, threading.Event(), None)
        with tempfile.NamedTemporaryFile(suffix=".bat") as f, self.assertRaises(actions.ActionError):
            a.run("open", {"target": f.name})


if __name__ == "__main__":
    unittest.main()
