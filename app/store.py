"""Settings and conversation history.

Settings live in config.json next to the app (on a Mac: in
~/Library/Application Support/InimWhisper). API keys in it are encrypted with
Windows' per-user encryption (DPAPI) or kept in the macOS Keychain: only your
user account on this computer can read them. Whisper history (if you keep
"Save whisper history" on) lives in history.json next to it; group and
channel chat is never written to disk. Both stay on your PC.
"""

from __future__ import annotations

import copy
import hashlib
import json
import os
import re
import sys
import threading
import time

import winutil
from engines import DEFAULT_CHAIN
from glossary import Glossary, norm

SECRET_FIELDS = ("key",)

if getattr(sys, "frozen", False) and sys.platform == "darwin":
    # a Mac app can't write inside its own bundle: ~/Library/Application Support
    USER_DIR = os.path.join(os.path.expanduser("~"), "Library", "Application Support", "InimWhisper")
    os.makedirs(USER_DIR, exist_ok=True)
    RESOURCES = getattr(sys, "_MEIPASS", os.path.dirname(os.path.abspath(sys.executable)))
elif getattr(sys, "frozen", False):
    USER_DIR = os.path.dirname(os.path.abspath(sys.executable))
    RESOURCES = getattr(sys, "_MEIPASS", USER_DIR)
else:
    USER_DIR = os.path.dirname(os.path.abspath(__file__))
    RESOURCES = USER_DIR

CONFIG_PATH = os.path.join(USER_DIR, "config.json")
HISTORY_PATH = os.path.join(USER_DIR, "history.json")
PHRASES_PATH = os.path.join(USER_DIR, "phrases.json")   # translations of short replies I reuse
MARKS_PATH = os.path.join(USER_DIR, "marks.json")       # pinned and tagged messages
STATS_PATH = os.path.join(USER_DIR, "stats.json")       # translation statistics
GLOSSARY_FILE = "glossary.json"                         # my changes to the game glossary

DEFAULT_CONFIG = {
    "my_language": "auto",
    "ui_language": "auto",
    "engines": list(DEFAULT_CHAIN),
    "engine_settings": {},
    "ai_context": True,
    "ai_channels": False,
    "favorite_languages": ["en", "de", "fr", "es", "ru"],
    "show_original": True,
    "show_untranslated": True,
    "back_translate": True,
    "chat_prefix": True,
    "jump_to_wow": False,
    "overlay": True,          # "translation ready" box next to the addon window
    "overlay_sound": True,
    "save_history": True,
    "history_days": 30,
    "always_on_top": False,
    "opacity": 1.0,
    "font_scale": 1.0,
    "chat_scale": 1.0,
    "theme": "midnight",
    "sound": "chime",
    "sound_groups": False,
    "flash_window": True,
    "channels_tab": True,
    "translate": {"whisper": True, "party": True, "raid": True, "instance": True, "guild": True,
                  "officer": True, "say": True, "yell": True, "channel": True},
    "quick_replies": None,   # filled in on first start, in the interface language
    "glossary": None,        # up to 1.4.4: my extra words; now in glossary.json
    "offline_only": False,
    "game_terms": True,      # up to 1.4.4: keep game names; now in glossary.json
    "wow_folder": "",        # where WoW is installed, to recognise its window ("" = find it alone)
    # optional features (Settings > Features)
    "feature_pins": True,     # pin messages
    "feature_tags": True,     # tag messages
    "feature_tone": True,     # guess the tone of incoming messages
    "feature_compare": True,  # compare engines on one message
    "feature_stats": True,    # translation statistics
    "custom_tags": [],        # my own tags: [{"name", "color"}]
    "contacts": {},   # conversation id -> {pinned, muted, nickname, note}
    "drafts": {},
    "window": {"width": 980, "height": 640},
}


def _merge(defaults, loaded):
    out = copy.deepcopy(defaults)
    for k, v in (loaded or {}).items():
        if k in defaults and isinstance(defaults[k], dict) and isinstance(v, dict) \
                and k not in ("engine_settings", "contacts", "drafts"):
            out[k] = {**defaults[k], **v}
        else:
            out[k] = v
    return out


def load_config() -> dict:
    loaded = {}
    if os.path.exists(CONFIG_PATH):
        try:
            with open(CONFIG_PATH, encoding="utf-8") as f:
                loaded = json.load(f)
        except Exception as exc:
            print("config.json could not be read:", exc)
    config = sanitize(_merge(DEFAULT_CONFIG, loaded))
    plain_keys = False
    for settings in config["engine_settings"].values():
        for field in SECRET_FIELDS:
            value = settings.get(field)
            if isinstance(value, str) and value:
                if not value.startswith(winutil.PROTECTED_PREFIX):
                    plain_keys = True
                settings[field] = winutil.unprotect(value)
    if not os.path.exists(CONFIG_PATH) or plain_keys:
        save_config(config)   # first start, or keys from an older version: lock them
    return config


def save_config(config: dict):
    disk = dict(config)
    disk["engine_settings"] = {
        eid: {k: (winutil.protect(v) if k in SECRET_FIELDS and isinstance(v, str) else v)
              for k, v in settings.items()}
        for eid, settings in (config.get("engine_settings") or {}).items()}
    tmp = CONFIG_PATH + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(disk, f, indent=2, ensure_ascii=False)
    os.replace(tmp, CONFIG_PATH)


def glossary_path():
    return os.path.join(os.path.dirname(CONFIG_PATH), GLOSSARY_FILE)


# the extra words every player had up to 1.4.4
OLD_EXTRA_WORDS = """tank healer dps pull aggro buff debuff AoE DoT HoT CC GG raid loot ZG MC BWL AQ Naxx Ony UBRS
    LBRS BRD RFC WC SFK BFD SM ZF ST DM Strat Scholo Mara""".split()


def load_glossary(config: dict) -> Glossary:
    """The game glossary with my changes. Before the first change is saved,
    the two settings it replaced (up to 1.4.4) are taken over."""
    try:
        with open(glossary_path(), encoding="utf-8") as f:
            return Glossary(json.load(f))
    except FileNotFoundError:
        pass
    except (OSError, ValueError) as exc:
        print("glossary.json could not be read:", exc)
        return Glossary()
    out = Glossary()
    mine = config.get("glossary")
    words = {norm(w): w for w in (OLD_EXTRA_WORDS if mine is None else mine)}
    if not config.get("game_terms", True):       # game names were off: only my words
        for t in out.terms:
            t["on"] = t["key"] in words
    if mine is not None:
        for w in OLD_EXTRA_WORDS:                # words I had taken out of the list
            if norm(w) not in words:
                for t in out.terms:
                    if t["key"] == norm(w):
                        t["on"] = False
        out.merge([{"term": w} for w in mine])
    return out


def save_glossary(glossary: Glossary):
    path = glossary_path()
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(glossary.dump(), f, indent=1, ensure_ascii=False)
    os.replace(tmp, path)


# ---------------------------------------------------------------------------
# Validation: every value that reaches config.json is checked here
# ---------------------------------------------------------------------------

RANGES = {"history_days": (1, 3650), "opacity": (0.3, 1.0), "font_scale": (0.7, 1.6), "chat_scale": (0.7, 2.0)}
CHOICES = {"theme": ("midnight", "daylight"), "sound": ("none", "chime", "ping", "bell", "whisper"),
           "ui_language": ("auto", "tr", "en")}
URL_FIELDS = ("url",)
MAX_TEXT = 500
MAX_CUSTOM_TAGS = 10
COLOR = re.compile(r"^#[0-9a-fA-F]{6}$")


def _text(v, limit=MAX_TEXT):
    return v[:limit] if isinstance(v, str) else None


def _valid_url(v):
    if not isinstance(v, str) or not v.strip():
        return v if isinstance(v, str) else None
    from urllib.parse import urlparse
    u = urlparse(v.strip())
    return v.strip()[:MAX_TEXT] if u.scheme in ("http", "https") and u.netloc else None


def clean_value(key, value):
    """The value to store for a setting, or None to keep the current one."""
    default = DEFAULT_CONFIG.get(key)
    if key == "engines":
        from engines import ENGINES
        return [e for e in value if isinstance(e, str) and e in ENGINES][:30] \
            if isinstance(value, list) else None
    if key == "engine_settings":
        if not isinstance(value, dict):
            return None
        from engines import ENGINES
        out = {}
        for eid, fields in value.items():
            if eid not in ENGINES or not isinstance(fields, dict):
                continue
            entry = {}
            for name, v in list(fields.items())[:12]:
                if not isinstance(name, str) or len(name) > 20:
                    continue
                v = _valid_url(v) if name in URL_FIELDS else _text(v)
                if v is not None:
                    entry[name] = v
            out[eid] = entry
        return out
    if key == "favorite_languages":
        import langdetect
        return [c for c in value if isinstance(c, str) and c in langdetect.LANGUAGES][:30] \
            if isinstance(value, list) else None
    if key == "my_language":
        import langdetect
        return value if value == "auto" or value in langdetect.LANGUAGES else None
    if key == "translate":
        return {k: bool(v) for k, v in value.items() if k in default} \
            if isinstance(value, dict) else None
    if key == "glossary":
        if not isinstance(value, list):
            return None
        out, seen = [], set()
        for t in value:
            if isinstance(t, str) and t.strip() and "[" not in t and "]" not in t:
                t = " ".join(t.split())[:40]
                if t.lower() not in seen:
                    seen.add(t.lower())
                    out.append(t)
        return out[:150]
    if key == "quick_replies":
        if value is None:
            return None
        return [t[:200] for t in value if isinstance(t, str) and t.strip()][:30] \
            if isinstance(value, list) else None
    if key == "custom_tags":
        if not isinstance(value, list):
            return None
        out, seen = [], set()
        for t in value:
            if not isinstance(t, dict) or not isinstance(t.get("name"), str):
                continue
            name = " ".join(t["name"].split())[:24]
            color = t.get("color") if isinstance(t.get("color"), str) and COLOR.match(t.get("color", "")) else "#9aa3b2"
            if name and name.lower() not in seen:
                seen.add(name.lower())
                out.append({"name": name, "color": color.lower()})
        return out[:MAX_CUSTOM_TAGS]
    if key == "wow_folder":
        if not isinstance(value, str):
            return None
        value = value.strip()
        absolute = value.startswith("/") or bool(re.match(r"^[A-Za-z]:[\\/]", value))
        return value[:400] if value == "" or (value.isprintable() and absolute) else None
    if key in CHOICES:
        return value if value in CHOICES[key] else None
    if isinstance(default, bool):
        return value if isinstance(value, bool) else None
    if isinstance(default, (int, float)):
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            return None
        lo, hi = RANGES.get(key, (float("-inf"), float("inf")))
        value = min(max(value, lo), hi)
        return int(value) if isinstance(default, int) else float(value)
    if isinstance(default, str):
        return _text(value, 200)
    return None


def sanitize(config: dict) -> dict:
    """Drop or repair anything in a loaded config.json that isn't valid."""
    out = copy.deepcopy(DEFAULT_CONFIG)
    for key, value in config.items():
        if key not in DEFAULT_CONFIG:
            continue
        if key in ("contacts", "drafts", "window"):
            out[key] = value if isinstance(value, dict) else copy.deepcopy(DEFAULT_CONFIG[key])
            continue
        if key in ("quick_replies", "glossary") and value is None:
            out[key] = None
            continue
        cleaned = clean_value(key, value)
        out[key] = cleaned if cleaned is not None else copy.deepcopy(DEFAULT_CONFIG[key])
    return out


# ---------------------------------------------------------------------------
# Conversations
# ---------------------------------------------------------------------------

def export_text(conv: dict, messages: list, fmt: str = "txt") -> str:
    """One conversation as a plain text or HTML file: time, who, the line,
    and its translation."""
    import datetime
    import html as _html
    title = conv.get("title") or conv.get("id") or ""
    rows = []
    for m in messages:
        stamp = datetime.datetime.fromtimestamp(m.get("ts") or 0).strftime("%Y-%m-%d %H:%M")
        who = "→" if m.get("out") else (m.get("who") or title)
        rows.append((stamp, who, m.get("text") or "", m.get("tr") or ""))
    if fmt == "html":
        e = _html.escape
        body = "\n".join(
            f"<tr><td class=t>{e(s)}</td><td class=w>{e(w)}</td><td>{e(x)}"
            + (f"<div class=tr>{e(tr)}</div>" if tr else "") + "</td></tr>"
            for s, w, x, tr in rows)
        return ("<!DOCTYPE html><html><head><meta charset=utf-8>"
                f"<title>{e(title)}</title><style>"
                "body{font:14px system-ui,sans-serif;background:#0e1016;color:#e6e8ee;margin:24px}"
                "h1{font-size:18px}td{padding:4px 10px;vertical-align:top;border-bottom:1px solid #222733}"
                ".t{color:#7d8595;white-space:nowrap}.w{color:#8fd3ff;white-space:nowrap}"
                ".tr{color:#9aa3b2;margin-top:2px}</style></head><body>"
                f"<h1>{e(title)}</h1><table>{body}</table></body></html>")
    lines = [title, "=" * len(title), ""]
    for s, w, x, tr in rows:
        lines.append(f"[{s}] {w}: {x}")
        if tr:
            lines.append(f"    ↳ {tr}")
    return "\n".join(lines) + "\n"


GROUP_LABELS = {"party": "Party", "raid": "Raid", "instance": "Instance", "guild": "Guild",
                "officer": "Officer"}


def conversation_for(line) -> tuple[str, str, str]:
    """(conversation id, title, section) for a ChatLine."""
    t = line.chat_type
    if t == "whisper":
        return "w:" + line.sender, line.sender, "whispers"
    if t in GROUP_LABELS:
        return "g:" + t, GROUP_LABELS[t], "groups"
    if t in ("say", "yell"):
        return "c:nearby", "Say / Yell", "channels"
    label = line.label or "Channel"
    return "c:" + label.lower(), label, "channels"


class History:
    MAX_PER_CONVERSATION = 400
    MAX_SAVED_PER_CONVERSATION = 300

    def __init__(self, config):
        self.config = config
        self.lock = threading.RLock()
        self.convs: dict[str, dict] = {}
        self.next_id = 1
        self._dirty = False
        self._load()

    # ---- persistence --------------------------------------------------

    def _load(self):
        if not self.config.get("save_history") or not os.path.exists(HISTORY_PATH):
            return
        try:
            with open(HISTORY_PATH, encoding="utf-8") as f:
                data = json.load(f)
        except Exception as exc:
            print("history.json could not be read:", exc)
            return
        cutoff = time.time() - 86400 * max(1, int(self.config.get("history_days", 30)))
        for conv in data.get("conversations", []):
            msgs = [m for m in conv.get("messages", []) if m.get("ts", 0) >= cutoff]
            if not msgs:
                continue
            for m in msgs:
                m["id"] = self.next_id
                self.next_id += 1
            conv["messages"] = msgs
            conv["unread"] = 0
            self.convs[conv["id"]] = conv

    def save(self, force=False):
        with self.lock:
            if not (self._dirty or force):
                return
            self._dirty = False
            if not self.config.get("save_history"):
                return
            keep = []
            for conv in self.convs.values():
                if conv["section"] != "whispers":
                    continue
                msgs = [{k: v for k, v in m.items() if k != "id"}
                        for m in conv["messages"][-self.MAX_SAVED_PER_CONVERSATION:]]
                keep.append({**{k: v for k, v in conv.items() if k != "messages"},
                             "messages": msgs})
        tmp = HISTORY_PATH + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump({"version": 1, "conversations": keep}, f, ensure_ascii=False)
        os.replace(tmp, HISTORY_PATH)

    def delete(self, conv_id) -> bool:
        """Forget one conversation and its saved messages."""
        with self.lock:
            if self.convs.pop(conv_id, None) is None:
                return False
            self._dirty = True
        self.save(force=True)
        return True

    def find_conv(self, conv_id, loose=False):
        """The conversation with this id; ids from the addon may differ in case.
        loose: the addon gives each group its own id ("g:party:1734600000");
        the app keeps one party conversation, so fall back to "g:party"."""
        with self.lock:
            conv = self.convs.get(conv_id)
            if conv is None and conv_id:
                low = conv_id.lower()
                conv = next((c for k, c in self.convs.items() if k.lower() == low), None)
            if conv is None and loose and conv_id and conv_id.startswith("g:") and conv_id.count(":") == 2:
                return self.find_conv(conv_id.rsplit(":", 1)[0])
            return conv

    def clear(self):
        with self.lock:
            self.convs.clear()
            self._dirty = False
        if os.path.exists(HISTORY_PATH):
            os.remove(HISTORY_PATH)

    # ---- updates ------------------------------------------------------

    def add(self, line, now=None) -> dict:
        conv_id, title, section = conversation_for(line)
        now = now or time.time()
        with self.lock:
            conv = self.convs.get(conv_id)
            if conv is None:
                conv = self.convs[conv_id] = {
                    "id": conv_id, "title": title, "section": section, "unread": 0,
                    "cls": "", "lang": "", "bnet": line.bnet, "number": "", "last": 0,
                    "messages": [],
                }
            if line.player_class and section == "whispers" and not line.outgoing:
                conv["cls"] = line.player_class
            if line.channel_number:
                conv["number"] = line.channel_number
            msg = {
                "id": self.next_id, "ts": now, "conv": conv_id,
                "who": line.sender, "cls": line.player_class, "out": line.outgoing,
                "type": line.chat_type, "label": line.label, "mention": line.mentions_me,
                "flags": line.flags, "text": line.text,
                "tr": None, "lang": "", "engine": "", "err": "", "state": "pending",
            }
            self.next_id += 1
            conv["messages"].append(msg)
            if len(conv["messages"]) > self.MAX_PER_CONVERSATION:
                del conv["messages"][: -self.MAX_PER_CONVERSATION]
            conv["last"] = now
            if section == "whispers":
                self._dirty = True
            return msg

    def update(self, msg, **fields):
        with self.lock:
            msg.update(fields)
            if msg["conv"].startswith("w:"):
                self._dirty = True

    def find(self, msg_id):
        with self.lock:
            for conv in self.convs.values():
                for m in conv["messages"]:
                    if m["id"] == msg_id:
                        return m
        return None

    def summary(self):
        with self.lock:
            out = []
            for conv in self.convs.values():
                last = conv["messages"][-1] if conv["messages"] else None
                out.append({
                    "id": conv["id"], "title": conv["title"], "section": conv["section"],
                    "unread": conv["unread"], "cls": conv["cls"], "lang": conv["lang"],
                    "bnet": conv.get("bnet", False), "number": conv.get("number", ""),
                    "last": conv["last"],
                    "preview": (last.get("tr") or last["text"]) if last else "",
                    "preview_out": bool(last and last["out"]),
                })
            return out

    def search(self, query, limit=200):
        """The newest line in each conversation that has `query` in what was
        said or in its translation: {conv_id: {"id", "text", "ts"}}."""
        q = (query or "").strip().lower()
        if len(q) < 2:
            return {}
        out = {}
        with self.lock:
            for conv in self.convs.values():
                for m in reversed(conv["messages"]):
                    said = m.get("text") or ""
                    tr = m.get("tr") or ""
                    if q in said.lower() or q in tr.lower():
                        out[conv["id"]] = {"id": m["id"], "text": tr if q in tr.lower() else said,
                                           "ts": m["ts"]}
                        break
                if len(out) >= limit:
                    break
        return out

    def messages(self, conv_id):
        with self.lock:
            conv = self.convs.get(conv_id)
            return [dict(m) for m in conv["messages"]] if conv else []

    def context(self, conv_id, before_id, n=4):
        """Recent lines before a message, for AI engines."""
        with self.lock:
            conv = self.convs.get(conv_id)
            if not conv:
                return []
            lines = [m for m in conv["messages"] if m["id"] < before_id][-n:]
            return [("me" if m["out"] else m["who"], m["text"]) for m in lines]


# ---------------------------------------------------------------------------
# Pinned and tagged messages
# ---------------------------------------------------------------------------

DEFAULT_TAGS = ("important", "friend", "guild", "trade", "dungeon", "raid", "quest", "pvp", "followup", "ignore")
MAX_MARKS = 1000


def mark_key(msg) -> str:
    """A name for a message that stays the same across restarts."""
    digest = hashlib.sha1((msg.get("text") or "").encode("utf-8")).hexdigest()[:10]
    return f"{msg.get('conv', '')}|{float(msg.get('ts') or 0):.3f}|{digest}"


def valid_tag(tag) -> bool:
    return isinstance(tag, str) and (tag in DEFAULT_TAGS or (
        tag.startswith("c:") and 2 < len(tag) <= 26 and "|" not in tag))


class Marks:
    """Pinned and tagged messages, kept in marks.json apart from the history:
    clearing or deleting a conversation leaves them alone. Each keeps the
    line, its translation, who wrote it and when."""

    def __init__(self, path=MARKS_PATH):
        self.path = path
        self.lock = threading.RLock()
        self.items: dict[str, dict] = {}
        self._load()

    def _load(self):
        if not self.path or not os.path.exists(self.path):
            return
        try:
            with open(self.path, encoding="utf-8") as f:
                data = json.load(f)
        except (OSError, ValueError):
            return
        for e in (data.get("marks") if isinstance(data, dict) else None) or []:
            if isinstance(e, dict) and isinstance(e.get("id"), str):
                e["tags"] = [t for t in e.get("tags") or [] if valid_tag(t)][:20]
                e["pinned"] = float(e.get("pinned") or 0)
                self.items[e["id"]] = e

    def save(self):
        if not self.path:
            return
        with self.lock:
            data = json.dumps({"version": 1, "marks": list(self.items.values())}, ensure_ascii=False)
        tmp = self.path + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            f.write(data)
        os.replace(tmp, self.path)

    def get(self, msg):
        with self.lock:
            return self.items.get(mark_key(msg))

    def _entry(self, msg, title):
        key = mark_key(msg)
        e = self.items.get(key)
        if e is None:
            e = self.items[key] = {"id": key, "pinned": 0.0, "tags": []}
            if len(self.items) > MAX_MARKS:   # forget the oldest that isn't pinned
                loose = [x for x in self.items.values() if not x["pinned"] and x is not e]
                if loose:
                    del self.items[min(loose, key=lambda x: x.get("ts") or 0)["id"]]
        e.update({"conv": msg.get("conv", ""), "title": title or msg.get("conv", ""),
                  "who": msg.get("who") or "", "cls": msg.get("cls") or "", "out": bool(msg.get("out")),
                  "text": msg.get("text") or "", "tr": msg.get("tr"), "lang": msg.get("lang") or "",
                  "engine": msg.get("engine") or "", "ts": msg.get("ts") or 0})
        return e

    def _tidy(self, e):
        if not e["pinned"] and not e["tags"]:
            self.items.pop(e["id"], None)
            return None
        return e

    def set_pin(self, msg, title, on):
        with self.lock:
            e = self._entry(msg, title)
            e["pinned"] = time.time() if on else 0.0
            e = self._tidy(e)
        self.save()
        return e

    def set_tags(self, msg, title, tags):
        tags = list(dict.fromkeys(t for t in tags or [] if valid_tag(t)))[:20]
        with self.lock:
            e = self._entry(msg, title)
            e["tags"] = tags
            e = self._tidy(e)
        self.save()
        return e

    def update_entry(self, mark_id, pinned=None, tags=None, remove=False):
        """Change a saved entry whose message may be gone from the history."""
        with self.lock:
            e = self.items.get(mark_id)
            if e is None:
                return None
            if remove:
                self.items.pop(mark_id, None)
                e = None
            else:
                if pinned is not None:
                    e["pinned"] = time.time() if pinned else 0.0
                if tags is not None:
                    e["tags"] = list(dict.fromkeys(t for t in tags if valid_tag(t)))[:20]
                e = self._tidy(e)
        self.save()
        return e

    def refresh(self, msg):
        """A marked message got a new translation: keep the copy up to date."""
        with self.lock:
            e = self.items.get(mark_key(msg))
            if e is None:
                return
            e.update({"tr": msg.get("tr"), "lang": msg.get("lang") or "", "engine": msg.get("engine") or ""})
        self.save()

    def all(self):
        with self.lock:
            out = [dict(e) for e in self.items.values()]
        out.sort(key=lambda e: (-(1 if e["pinned"] else 0), -(e.get("ts") or 0)))
        return out
