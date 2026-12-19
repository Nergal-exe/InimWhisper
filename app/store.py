"""Settings and conversation history.

Settings live in config.json next to the app. API keys in it are encrypted
with Windows' per-user encryption (DPAPI): only your Windows account on this
PC can read them. Whisper history (if you keep
"Save whisper history" on) lives in history.json next to it; group and
channel chat is never written to disk. Both stay on your PC.
"""

from __future__ import annotations

import copy
import json
import os
import sys
import threading
import time

import winutil
from engines import DEFAULT_CHAIN

SECRET_FIELDS = ("key",)

if getattr(sys, "frozen", False):
    USER_DIR = os.path.dirname(os.path.abspath(sys.executable))
    RESOURCES = getattr(sys, "_MEIPASS", USER_DIR)
else:
    USER_DIR = os.path.dirname(os.path.abspath(__file__))
    RESOURCES = USER_DIR

CONFIG_PATH = os.path.join(USER_DIR, "config.json")
HISTORY_PATH = os.path.join(USER_DIR, "history.json")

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
    "save_history": True,
    "history_days": 30,
    "always_on_top": False,
    "opacity": 1.0,
    "font_scale": 1.0,
    "theme": "midnight",
    "sound": "chime",
    "sound_groups": False,
    "flash_window": True,
    "channels_tab": True,
    "translate": {"whisper": True, "party": True, "raid": True, "instance": True, "guild": True,
                  "officer": True, "say": True, "yell": True, "channel": True},
    "quick_replies": None,   # filled in on first start, in the interface language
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


# ---------------------------------------------------------------------------
# Validation: every value that reaches config.json is checked here
# ---------------------------------------------------------------------------

RANGES = {"history_days": (1, 3650), "opacity": (0.3, 1.0), "font_scale": (0.7, 1.6)}
CHOICES = {"theme": ("midnight", "daylight"), "sound": ("none", "chime", "ping", "bell", "whisper"),
           "ui_language": ("auto", "tr", "en")}
URL_FIELDS = ("url",)
MAX_TEXT = 500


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
    if key == "quick_replies":
        if value is None:
            return None
        return [t[:200] for t in value if isinstance(t, str) and t.strip()][:30] \
            if isinstance(value, list) else None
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
        if key == "quick_replies" and value is None:
            out[key] = None
            continue
        cleaned = clean_value(key, value)
        out[key] = cleaned if cleaned is not None else copy.deepcopy(DEFAULT_CONFIG[key])
    return out


# ---------------------------------------------------------------------------
# Conversations
# ---------------------------------------------------------------------------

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
