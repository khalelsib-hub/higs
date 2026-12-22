"""Quick actions that don't need the mouse: apps, websites, volume, commands."""
import difflib
import json
import os
import re
import subprocess
import sys
import time
import webbrowser
from pathlib import Path
from urllib.parse import quote

from pynput.keyboard import Controller, Key

NO_WINDOW = {"creationflags": subprocess.CREATE_NO_WINDOW} if sys.platform == "win32" else {}
SHELL = "PowerShell" if sys.platform == "win32" else "bash"

# Opening any other kind of file could run a program, so that goes through run_command.
DOCUMENTS = {
    ".txt", ".md", ".pdf", ".doc", ".docx", ".xls", ".xlsx", ".csv", ".ppt", ".pptx", ".rtf",
    ".png", ".jpg", ".jpeg", ".gif", ".webp", ".bmp", ".heic",
    ".mp3", ".wav", ".m4a", ".flac", ".mp4", ".mov", ".mkv", ".avi", ".webm",
}
CLAUDE_PROJECTS = "https://claude.ai/projects"
PROJECTS = Path(__file__).resolve().parent / "projects.json"
SKIP_FOLDERS = {"appdata", "library", "node_modules", "venv", "site-packages", "__pycache__"}
MEDIA = {
    "volume_up": Key.media_volume_up, "volume_down": Key.media_volume_down, "mute": Key.media_volume_mute,
    "play_pause": Key.media_play_pause, "next_track": Key.media_next, "previous_track": Key.media_previous,
}

TOOLS = [
    {
        "name": "open",
        "description": "Open an installed app by name, a website by its full https:// address, or a folder or "
                       "document by its full path. Much faster than clicking, so use it first.",
        "input_schema": {
            "type": "object",
            "properties": {"target": {"type": "string"}},
            "required": ["target"], "additionalProperties": False,
        },
    },
    {
        "name": "go_to_project",
        "description": "Open one of the user's projects by name, such as 'go to my Kalshi project'. Opens saved "
                       "projects at once. For any other, it tells you how to find it in Claude, where the user keeps "
                       "their projects. Speech recognition often misspells names, so look for a match by sound.",
        "input_schema": {
            "type": "object",
            "properties": {"name": {"type": "string"}},
            "required": ["name"], "additionalProperties": False,
        },
    },
    {
        "name": "save_project",
        "description": "Remember what to open for a project, replacing what was saved under that name. Use it when "
                       "the user says where a project lives. An empty places list forgets the project.",
        "input_schema": {
            "type": "object",
            "properties": {
                "name": {"type": "string", "description": "Short spoken name, such as Kalshi"},
                "places": {
                    "type": "array", "items": {"type": "string"},
                    "description": "Everything to open: full folder or document paths, https:// addresses, or app names",
                },
            },
            "required": ["name", "places"], "additionalProperties": False,
        },
    },
    {
        "name": "media",
        "description": "Volume and music keys. Each volume press changes it by about 2 percent.",
        "input_schema": {
            "type": "object",
            "properties": {
                "action": {"type": "string", "enum": list(MEDIA)},
                "times": {"type": "integer", "description": "How many presses, 1 to 50. Default 1."},
            },
            "required": ["action"], "additionalProperties": False,
        },
    },
    {
        "name": "run_command",
        "description": f"Run a {SHELL} command on the user's computer and get its output. Good for files, settings "
                       "and system information. The user is asked out loud to approve it first.",
        "input_schema": {
            "type": "object",
            "properties": {
                "command": {"type": "string"},
                "spoken_summary": {
                    "type": "string",
                    "description": "Honest, plain description of the effect, to finish the question 'May I ...?' "
                                   "For example: delete the 12 files in your Downloads folder",
                },
            },
            "required": ["command", "spoken_summary"], "additionalProperties": False,
        },
    },
    {
        "name": "ask_permission",
        "description": "Ask the user a yes or no question out loud and get their answer. Required right before "
                       "anything hard to undo: sending, posting, buying, deleting, or changing an account or password.",
        "input_schema": {
            "type": "object",
            "properties": {"question": {"type": "string"}},
            "required": ["question"], "additionalProperties": False,
        },
    },
]


class ActionError(Exception):
    pass


class Actions:
    def __init__(self, settings, cancel, ask):
        self._confirm = settings["confirm_commands"]
        self._cancel = cancel
        self._ask = ask  # question -> (approved, what the user said)
        self._apps = None
        self._folders_in = settings["open_folders_in"]

    def run(self, name, given):
        handler = {"open": self._open, "media": self._media, "run_command": self._command,
                   "ask_permission": self._permission, "go_to_project": self._go_to_project,
                   "save_project": self._save_project}.get(name)
        if handler is None:
            raise ActionError(f"There is no tool called {name}")
        return handler(**given)

    def _permission(self, question):
        approved, heard = self._ask(question)
        return f"{'APPROVED' if approved else 'NOT APPROVED'}. The user said: {heard or '(nothing)'}"

    def _media(self, action, times=1):
        if not 1 <= times <= 50:
            raise ActionError("times must be 1 to 50")
        keyboard = Controller()
        for _ in range(times):
            keyboard.tap(MEDIA[action])
            time.sleep(0.02)
        return "Done"

    def _command(self, command, spoken_summary):
        print(f"\n  Command: {command}\n")
        if self._confirm:
            approved, heard = self._ask(f"May I {spoken_summary.rstrip('.?')}?")
            if not approved:
                raise ActionError(f"The user did not approve. They said: {heard or '(nothing)'}")
        return self._shell(command)

    def _shell(self, command, timeout=120):
        if sys.platform == "win32":
            line = ["powershell", "-NoProfile", "-NonInteractive", "-Command",
                    "[Console]::OutputEncoding=[Text.Encoding]::UTF8; " + command]
        else:
            line = ["bash", "-c", command]
        process = subprocess.Popen(line, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                   stderr=subprocess.STDOUT, cwd=Path.home(), **NO_WINDOW)
        deadline = time.monotonic() + timeout
        while True:
            try:
                output = process.communicate(timeout=0.2)[0].decode("utf-8", "replace").strip()
                break
            except subprocess.TimeoutExpired:
                if self._cancel.is_set() or time.monotonic() > deadline:
                    kill_tree(process)
                    raise ActionError("Stopped: " + ("the user interrupted" if self._cancel.is_set() else "it took too long"))
        if len(output) > 8000:
            output = output[:4000] + "\n[... middle left out ...]\n" + output[-4000:]
        return f"Exit code {process.returncode}\n{output or '(no output)'}"

    def _go_to_project(self, name):
        projects = load_projects()
        saved = find_project(name, projects)
        if saved:
            problems = []
            for place in projects[saved]:
                try:
                    self._open_place(place)
                except ActionError as error:
                    problems.append(str(error))
            if problems:
                raise ActionError(f"Some of {saved} didn't open: {'; '.join(problems)}")
            return f"Opened {saved}: {', '.join(projects[saved])}"
        webbrowser.open(CLAUDE_PROJECTS)
        folders = ", ".join(map(str, search_folders(name)[:8])) or "none"
        return (f"No project called {name} is saved yet. Saved: {', '.join(projects) or 'none'}. "
                f"The user's projects are pinned in Claude, so {CLAUDE_PROJECTS} is now opening in their browser. "
                "Take a screenshot, find the project there or in the sidebar, and click it. Once it is open, read the "
                "full address from the address bar and save it with save_project, so next time is instant. If it "
                "isn't there, open the Claude app and look in its sidebar. If Claude asks for a login, ask the user "
                f"to do that. Folders on this computer with a similar name, in case they meant one: {folders}.")

    def _save_project(self, name, places):
        projects = load_projects()
        projects.pop(find_project(name, projects), None)
        if places:
            projects[name] = places
        PROJECTS.write_text(json.dumps(projects, indent=2, ensure_ascii=False), encoding="utf-8")
        return f"Saved. Projects: {', '.join(projects) or 'none'}"

    def _open_place(self, place):
        if self._folders_in == "vscode" and Path(place).is_absolute() and Path(place).is_dir():
            webbrowser.open("vscode://file/" + quote(Path(place).as_posix().lstrip("/")))
        else:
            self._open(place)

    def _open(self, target):
        if target.lower().startswith(("http://", "https://")):
            webbrowser.open(target)
            return f"Opened {target}"
        path = Path(os.path.expandvars(target)).expanduser()
        if path.is_absolute():
            if not path.exists():
                raise ActionError(f"{path} does not exist")
            if not path.is_dir() and path.suffix.lower() not in DOCUMENTS:
                raise ActionError("That kind of file can run code. Use run_command so the user can approve it.")
            launch(path)
            return f"Opened {path}"
        return self._open_app(target)

    def _open_app(self, name):
        if sys.platform == "darwin":
            if subprocess.run(["open", "-a", name], capture_output=True).returncode:
                raise ActionError(f"No app called {name}")
            return f"Opened {name}"
        if sys.platform != "win32":
            raise ActionError("Opening apps by name works on Windows and Mac only")
        if self._apps is None:
            raw = subprocess.run(
                ["powershell", "-NoProfile", "-Command",
                 "[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-StartApps | ConvertTo-Json -Compress"],
                capture_output=True, timeout=30, **NO_WINDOW).stdout
            found = json.loads(raw.decode("utf-8", "replace") or "[]")
            self._apps = {a["Name"]: a["AppID"] for a in (found if isinstance(found, list) else [found])}
        match, similar = find_app(name, self._apps)
        if not match:
            self._apps = None  # it may be installed later
            raise ActionError(f"No installed app called {name}. Similar: {', '.join(similar) or 'none'}")
        subprocess.Popen(["explorer.exe", "shell:AppsFolder\\" + self._apps[match]])
        return f"Opened {match}. It may take a few seconds to appear."


def load_projects():
    return json.loads(PROJECTS.read_text(encoding="utf-8")) if PROJECTS.exists() else {}


def plain(name):
    name = re.sub(r"\b(my|the|project)\b", " ", name.lower())
    return re.sub(r"[^a-z0-9]+", "", name)


def find_project(name, projects):
    names = {plain(p): p for p in projects}
    close = difflib.get_close_matches(plain(name), names, 1, 0.7)
    return names[close[0]] if close else None


def search_folders(name, seconds=5):
    """Folders whose name contains the project name, nearest the home folder first."""
    wanted, found, deadline = plain(name), [], time.monotonic() + seconds
    level = [Path.home()]
    for _ in range(4):
        below = []
        for folder in level:
            if time.monotonic() > deadline:
                return found
            try:
                children = [c for c in folder.iterdir() if c.name[0] not in ".$" and c.name.lower() not in SKIP_FOLDERS
                            and c.is_dir() and not c.is_symlink()]
            except OSError:
                continue
            for child in children:
                # Don't look inside a match: its subfolders aren't separate projects.
                (found if wanted and wanted in plain(child.name) else below).append(child)
        level = below
    return found


def find_app(name, apps):
    lower = {a.lower(): a for a in apps}
    wanted = name.lower().strip()
    if wanted in lower:
        return lower[wanted], []
    for test in (str.startswith, str.__contains__):
        hits = [a for a in lower if test(a, wanted) and "uninstall" not in a]
        if hits:
            return lower[min(hits, key=len)], []
    return None, [lower[a] for a in difflib.get_close_matches(wanted, lower, 5, 0.5)]


def launch(path):
    if sys.platform == "win32":
        os.startfile(path)
    else:
        subprocess.Popen(["open" if sys.platform == "darwin" else "xdg-open", str(path)])


def kill_tree(process):
    if sys.platform == "win32":
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(process.pid)], capture_output=True, **NO_WINDOW)
    process.kill()
