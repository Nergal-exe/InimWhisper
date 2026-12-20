"""InimWhisper desktop app.

Run:  python inimwhisper.py            normal (reads the addon's strip from the screen)
      python inimwhisper.py --demo     sample chat, no WoW needed
      python inimwhisper.py --cli-demo translate sample chat in the console
      python inimwhisper.py --image shot.png   check a screenshot for the strip

The app only reads pixels from the screen and the clipboard you ask it to
fill. It never reads or changes game files or memory, never types or clicks
in the game, and never automates anything.
"""

from __future__ import annotations

import os
import queue
import re
import sys
import threading
import time
import webbrowser
from collections import ChainMap
from concurrent.futures import ThreadPoolExecutor

import bridge
import engines
import langdetect
import overlay
import store
import winutil

APP_TITLE = "InimWhisper"
VERSION = "1.3.0"

REPLY_PREFIX = {"party": "/p ", "raid": "/raid ", "instance": "/i ", "guild": "/g ",
                "officer": "/o "}
NAME_OK = re.compile(r"^[^\s\\/|\"';:,.!?<>()\[\]{}#@$%^&*=+~`]{2,24}$")

QUICK_REPLIES = {
    "tr": ["Geliyorum", "Bir dakika bekle", "Teşekkürler!", "Davet atar mısın?",
           "Dilini iyi bilmiyorum, çeviri kullanıyorum", "İyi oyunlar!"],
    "en": ["On my way", "One minute please", "Thanks!", "Can you invite me?",
           "I don't speak your language well, I'm using a translator", "Good game!"],
}

AI_FREE_TYPES = ("say", "yell", "channel")

CLASS_COLORS = {
    "WARRIOR": "#c69b6d", "PALADIN": "#f48cba", "HUNTER": "#aad372", "ROGUE": "#fff468",
    "PRIEST": "#ffffff", "SHAMAN": "#0070dd", "MAGE": "#3fc7eb", "WARLOCK": "#8788ee",
    "DRUID": "#ff7c0a", "DEATHKNIGHT": "#c41e3a", "MONK": "#00ff98", "DEMONHUNTER": "#a330c9",
    "EVOKER": "#33937f",
}
BNET_COLOR = "#82c5ff"   # busy public chat: classic engines only by default

DEMO_LINES = [
    "M\twhisper\tWhisper\t\tPedro\tPALADIN\t\thola! vienes a la mazmorra? nos falta tanque",
    "M\tparty\tParty\t\tLucas\tHUNTER\tL\tvcs sabem onde fica o treinador de pesca?",
    "M\tchannel\tTrade\t2\tIvan\tWARRIOR\t\tкто идёт в рейд сегодня? нужен хил",
    "M\tguild\tGuild\t\tKlaus\tMAGE\t\tHat jemand Lust auf Gnomeregan heute Abend?",
    "M\twhisper\tWhisper\t\tPedro\tPALADIN\t\tsoy pala, puedo tanquear si quieres jaja",
    "M\tsay\tSay\t\tMike\tROGUE\t\tanyone selling linen cloth?",
    "M\twhisper\tWhisper\t\tSophie\tDRUID\t\tsalut! tu peux m'aider pour la quête des loups stp?",
    "M\tchannel\tLookingForGroup\t4\tMarta\tPRIEST\tM\tYourName, vienes? falta dps para Ragefire",
]


class Core:
    """Everything except the window: bridge, translation, history, events."""

    def __init__(self, config, demo=False):
        self.config = config
        self.demo = demo
        self.runtime = {"my_language": "en", "player": "", "locale": "", "realm": ""}
        self.translator = engines.Translator(ChainMap(self.runtime, config))
        if not demo:
            self.translator.load_phrases(os.path.join(os.path.dirname(store.HISTORY_PATH), "phrases.json"))
        self.history = store.History(config)
        self.events: queue.Queue = queue.Queue()
        self.pool = ThreadPoolExecutor(max_workers=4, thread_name_prefix="translate")
        self.status = "starting"
        self.active_conv = None
        self.window_focused = True
        self.recent: dict = {}
        self.sent: dict[str, str] = {}   # translated reply -> what I typed
        self.reader = None
        self.overlay = None          # the "translation ready" box (overlay.Overlay)
        self.overlay_conv = ""       # conversation open in the addon window
        self.requests: dict = {}     # (id, text) -> time, so a request is answered once
        self.resolve_language()
        if config.get("quick_replies") is None:
            config["quick_replies"] = QUICK_REPLIES[self.ui_language()]
        self._saver = threading.Thread(target=self._save_loop, daemon=True)
        self._saver.start()

    # ---- languages ----------------------------------------------------

    def resolve_language(self, wow_locale=None):
        chosen = self.config.get("my_language") or "auto"
        if chosen != "auto" and chosen in langdetect.LANGUAGES:
            code = chosen
        else:
            code = winutil.windows_language() or langdetect.WOW_LOCALES.get(
                wow_locale or self.runtime.get("locale") or "", "en")
            if code not in langdetect.LANGUAGES:
                code = "tr"
        if code != self.runtime["my_language"]:
            self.runtime["my_language"] = code
            self.translator.cache.clear()
        return code

    def ui_language(self):
        chosen = self.config.get("ui_language") or "auto"
        if chosen in ("tr", "en"):
            return chosen
        return "tr" if winutil.windows_language() == "tr" else "en"

    # ---- start/stop ---------------------------------------------------

    def start(self):
        if self.demo:
            self.set_status("demo")
            threading.Thread(target=self._demo_feed, daemon=True).start()
        else:
            self.reader = bridge.BridgeReader(self.on_payload, self.set_status, winutil.wow_area,
                                             capture=winutil.capture)
            self.reader.start()

    def stop(self):
        if self.reader:
            self.reader.stop()
        if self.overlay:
            self.overlay.stop()
        self.pool.shutdown(wait=False, cancel_futures=True)
        try:
            self.history.save()
        except Exception as exc:
            print("history could not be saved:", exc)

    def _save_loop(self):
        while True:
            time.sleep(5)
            try:
                self.history.save()
            except Exception as exc:
                print("history could not be saved:", exc)

    def _demo_feed(self):
        time.sleep(0.8)
        self.on_payload(bridge.parse_payload("H\tdemo\tenUS\tYourName\tDemo Realm"))
        for i, payload in enumerate(DEMO_LINES):
            time.sleep(1.4)
            # run every sample through the real encoder and decoder
            img = bridge.render(bridge.encode(i + 1, payload), block_px=3.3)
            found = bridge.find_grid(img)
            decoded = bridge.decode(img, *found) if found else None
            if decoded:
                obj = bridge.parse_payload(decoded[1])
                if obj:
                    self.on_payload(obj)

    # ---- events to the UI ---------------------------------------------

    def emit(self, kind, **data):
        self.events.put({"t": kind, **data})
        m = data.get("m")
        if kind in ("msg", "upd") and m and m.get("conv") == self.overlay_conv:
            self.push_overlay()

    def set_status(self, status):
        self.status = status
        self.emit("status", status=status)

    def on_payload(self, obj):
        if isinstance(obj, bridge.Hello):
            changed = obj.locale != self.runtime.get("locale")
            self.runtime.update(locale=obj.locale, player=obj.player, realm=obj.realm)
            self.resolve_language(obj.locale)
            if changed:
                self.emit("hello", player=obj.player, realm=obj.realm, locale=obj.locale,
                          my_language=self.runtime["my_language"])
            return
        if isinstance(obj, bridge.ChatLine):
            self.on_line(obj)
        elif isinstance(obj, bridge.TranslateRequest):
            self.on_request(obj)
        elif isinstance(obj, bridge.WindowPlace):
            self.on_place(obj)
        elif isinstance(obj, bridge.DeleteConversation):
            conv = self.history.find_conv(obj.conv)
            if conv:
                self.delete_conversation(conv["id"])

    def contact(self, conv_id):
        return (self.config.get("contacts") or {}).get(conv_id, {})

    def on_line(self, line: bridge.ChatLine):
        now = time.time()
        if not line.outgoing and line.chat_type in ("channel", "say", "yell"):
            key = (line.sender, line.text)
            if now - self.recent.get(key, 0) < 60:
                return
            self.recent[key] = now
            if len(self.recent) > 800:
                self.recent = {k: t for k, t in self.recent.items() if now - t < 60}

        msg = self.history.add(line, now)
        conv_id = msg["conv"]
        muted = bool(self.contact(conv_id).get("muted"))
        if line.outgoing:
            mine = self.sent.pop(line.text, None)
            self.history.update(msg, state="own", tr=mine)
            if mine is not None and self.overlay and conv_id == self.overlay_conv:
                self.overlay.set_state("sent")
        else:
            conv = self.history.convs[conv_id]
            if conv_id != self.active_conv or not self.window_focused:
                conv["unread"] += 1
            wants = (self.config.get("translate") or {}).get(line.chat_type, True)
            if wants:
                self.pool.submit(self._translate, msg)
            else:
                self.history.update(msg, state="off")
            if not muted:
                self._maybe_notify(line, conv_id)
        self.emit("msg", m=dict(msg), conv=self._conv_summary(conv_id))

    def _maybe_notify(self, line, conv_id):
        loud = line.chat_type == "whisper" or line.mentions_me or (
            self.config.get("sound_groups") and line.chat_type in store.GROUP_LABELS)
        if not loud:
            return
        if conv_id == self.active_conv and self.window_focused:
            return
        self.emit("notify", conv=conv_id, who=line.sender, mention=line.mentions_me)
        if self.config.get("flash_window", True):
            try:
                winutil.flash_window(APP_TITLE)
            except Exception:
                pass

    def _conv_summary(self, conv_id):
        for c in self.history.summary():
            if c["id"] == conv_id:
                return c
        return None

    def _translate(self, msg, force_engine=None):
        context = None
        if self.config.get("ai_context", True):
            context = self.history.context(msg["conv"], msg["id"])
        allow_ai = msg.get("type") not in AI_FREE_TYPES or bool(self.config.get("ai_channels"))
        try:
            result = self.translator.incoming(msg["text"], context, force_engine,
                                              allow_ai=allow_ai or bool(force_engine))
        except engines.EngineError as exc:
            self.history.update(msg, state="error", err=str(exc)[:240])
        except Exception as exc:
            self.history.update(msg, state="error", err=f"unexpected error: {exc!r}"[:240])
        else:
            state = "done" if result.text else "same"
            self.history.update(msg, state=state, tr=result.text, lang=result.source,
                                engine=result.engine, err="")
            if result.text and result.source not in ("?", ""):
                conv = self.history.convs.get(msg["conv"])
                if conv is not None:
                    conv["lang"] = result.source
        self.emit("upd", m=dict(msg), conv=self._conv_summary(msg["conv"]))

    # ---- replies --------------------------------------------------------

    def reply_prefix(self, conv_id):
        if not self.config.get("chat_prefix", True):
            return ""
        conv = self.history.convs.get(conv_id)
        if conv_id.startswith("w:"):
            name = conv_id[2:]
            if conv and conv.get("bnet"):
                return ""   # Battle.net friends: press R in game instead
            return f"/w {name} " if NAME_OK.match(name) else ""
        if conv_id.startswith("g:"):
            return REPLY_PREFIX.get(conv_id[2:], "")
        if conv_id == "c:nearby":
            return "/s "
        if conv and conv.get("number", "").isdigit():
            return f"/{conv['number']} "
        return ""

    def translate_reply(self, text, target):
        """One target language -> {lang, text, back, engine} or {lang, error}."""
        mine = self.runtime["my_language"]
        if not target or langdetect.same_language(target, mine):
            return {"lang": "", "text": engines.safe_for_chat(text), "back": None, "engine": ""}
        try:
            out, engine_id = self.translator.outgoing(text, target)
        except engines.EngineError as exc:
            return {"lang": target, "error": str(exc)[:240]}
        back = None
        if self.config.get("back_translate", True):
            try:
                back = self.translator.back(out, target)
            except engines.EngineError:
                back = None
        return {"lang": target, "text": out, "back": back, "engine": engine_id}

    def preview_reply(self, text, targets):
        """Translate my reply into several languages at once (in parallel)."""
        text = (text or "").strip()
        targets = [t for t in dict.fromkeys(targets or [""])
                   if t == "" or t in langdetect.LANGUAGES][:8]
        if not text:
            return []
        return list(self.pool.map(lambda t: self.translate_reply(text, t), targets))

    def copy_reply(self, conv_id, translated, original=""):
        """Put a chosen translation (with the chat command) on the clipboard."""
        out = engines.safe_for_chat(translated)
        if not out:
            return {"ok": False, "error": "empty"}
        prefix = self.reply_prefix(conv_id)
        out = out[: 255 - len(prefix)]
        full = prefix + out
        if original:
            self.sent[out] = original
            if len(self.sent) > 50:
                self.sent.pop(next(iter(self.sent)))
        copied = winutil.copy_text(full)
        focused = False
        if copied and self.config.get("jump_to_wow", False):
            focused = winutil.focus_wow()
        self.config.setdefault("drafts", {}).pop(conv_id, None)
        return {"ok": True, "text": out, "full": full, "copied": copied, "focused": focused}

    # ---- the addon window ----------------------------------------------

    def on_place(self, place: bridge.WindowPlace):
        if self.overlay:
            self.overlay.set_place(place)
        conv = place.conv if place.shown else ""
        if conv.startswith("g:") and conv.count(":") == 2:
            conv = conv.rsplit(":", 1)[0]   # one group of the addon's -> the app's party chat
        if conv != self.overlay_conv:
            self.overlay_conv = conv
            self.push_overlay()

    def delete_conversation(self, conv_id):
        if not self.history.delete(conv_id):
            return False
        self.emit("del", conv=conv_id)
        if self.overlay_conv and self.overlay_conv.lower() == conv_id.lower():
            self.push_overlay()
        return True

    def request_target(self, conv_id, lang):
        """The language to translate a reply into: the one chosen in the addon
        window, or (auto) the one this person writes in."""
        if lang != "auto":
            return lang if lang in langdetect.LANGUAGES else "en"
        conv = self.history.find_conv(conv_id, loose=True)
        code = conv.get("lang") if conv else ""
        if code in langdetect.LANGUAGES:
            return code
        favs = self.config.get("favorite_languages") or []
        return favs[0] if favs else "en"

    def push_overlay(self):
        if not self.overlay:
            return
        conv_id = self.overlay_conv
        if not conv_id:
            self.overlay.set_conversation(None)
            return
        conv = self.history.find_conv(conv_id, loose=True) or {}
        target = self.request_target(conv_id, "auto")
        lines = []
        group = not conv_id.startswith("w:")   # group chats and channels: say who wrote it
        for m in self.history.messages(conv_id)[-200:]:
            stamp = time.strftime("%H:%M", time.localtime(m["ts"]))
            who = (m.get("who") or "") if group else ""
            colour = CLASS_COLORS.get(m.get("cls") or "", "") if who else ""
            if m.get("out"):
                lines.append(("me", m.get("tr") or m["text"], stamp, "", ""))
            elif m.get("state") == "done" and m.get("tr"):
                lines.append(("tr", m["tr"], stamp, who, colour))
            elif m.get("state") in ("same", "off", "error"):
                lines.append(("plain", m["text"], stamp, who, colour))
        auto = "oto" if self.ui_language() == "tr" else "auto"
        self.overlay.set_conversation({
            "title": conv.get("title") or conv_id[2:],
            "color": BNET_COLOR if conv.get("bnet") else CLASS_COLORS.get(conv.get("cls", ""), ""),
            "lang": f"{auto}: {target.upper()}",
            "lines": lines,
        })

    def on_request(self, req: bridge.TranslateRequest):
        now = time.time()
        key = (req.id, req.text)
        if now - self.requests.get(key, 0) < 120:
            return            # the same frame read twice
        self.requests = {k: t for k, t in self.requests.items() if now - t < 120}
        self.requests[key] = now
        target = self.request_target(req.conv, req.lang)
        if self.overlay:
            self.overlay.set_state("wait", target.upper())
        self.pool.submit(self._answer_request, req, target)

    def _answer_request(self, req, target):
        result = self.translate_reply(req.text, target)
        out = engines.safe_for_chat(result.get("text", "")) if "error" not in result else ""
        if not out:
            if self.overlay:
                self.overlay.set_state("error", result.get("error", ""))
            return {"ok": False, "error": result.get("error", "empty")}
        self.sent[out] = req.text
        if len(self.sent) > 50:
            self.sent.pop(next(iter(self.sent)))
        copied = winutil.copy_text(f"[iw:{req.id}] {out}")
        if self.overlay:
            self.overlay.set_state("ready", out, result.get("back") or "")
        return {"ok": copied, "text": out, "back": result.get("back")}

    def send_reply(self, conv_id, text, target):
        """Translate into one language and copy it right away."""
        text = (text or "").strip()
        if not text:
            return {"ok": False, "error": "empty"}
        result = self.translate_reply(text, target)
        if "error" in result:
            return {"ok": False, "error": result["error"]}
        copied = self.copy_reply(conv_id, result["text"], text)
        return {**copied, "back": result["back"], "engine": result["engine"]}


class Api:
    """Methods the web page can call (window.pywebview.api.*)."""

    def __init__(self, core: Core):
        self._core = core
        self._window = None
        self._ui_url = None
        self._trusted = True   # no window: called from tests or the console

    def __getattribute__(self, name):
        # Every page that loads in the window gets this API. Only our own page
        # may use it: if anything else ends up in the window (a link dropped on
        # it, say), the API looks empty to that page.
        if not name.startswith("_") and not object.__getattribute__(self, "_trusted"):
            raise AttributeError(name)
        return object.__getattribute__(self, name)

    def _attach(self, window):
        self._window = window
        self._trusted = False
        window.events.before_load += self._check_page

    @staticmethod
    def _page_url(win):
        """The address of the page now loading in the window."""
        gui = getattr(win, "gui", None)
        if gui is None:
            return win.get_current_url()
        if sys.platform == "darwin":
            # On a Mac this check runs on the main thread, and the backend's
            # get_current_url() waits for the main thread: it would never
            # return, and the page would never load. Read it here instead.
            view = gui.BrowserView.instances.get(win.uid)
            return str(view.webview.URL()) if view else ""
        # ask the backend directly: window.get_current_url() waits for the
        # "loaded" event, which only comes after this check
        return gui.get_current_url(win.uid)

    def _check_page(self):
        """Runs before pywebview hands the API to a newly loaded page."""
        win = self._window
        try:
            url = self._page_url(win)
        except Exception:
            url = ""
        url = (url or "").split("#")[0].split("?")[0]
        if self._ui_url is None:
            self._ui_url = url          # the first page is always our own UI
        self._trusted = bool(url) and url == self._ui_url
        if not self._trusted:
            print("blocked the app API for a page that isn't InimWhisper:", url[:120])

    # state ---------------------------------------------------------------

    def get_state(self):
        c = self._core
        return {
            "version": VERSION,
            "config": c.config,
            "my_language": c.runtime["my_language"],
            "ui_language": c.ui_language(),
            "player": c.runtime.get("player", ""),
            "status": c.status,
            "languages": (langdetect.LANGUAGES_TR if c.ui_language() == "tr"
                          else langdetect.LANGUAGES),
            "engines": engines.describe_engines(),
            "glossary_default": list(engines.DEFAULT_GLOSSARY),
            "local_engines": list(engines.LOCAL_ENGINES),
            "conversations": c.history.summary(),
            "translator": c.translator.status(),
            "demo": c.demo,
        }

    def poll(self):
        out = []
        try:
            while len(out) < 200:
                out.append(self._core.events.get_nowait())
        except queue.Empty:
            pass
        return out

    def messages(self, conv_id):
        return self._core.history.messages(conv_id)

    def search(self, query):
        return self._core.history.search(str(query or "")[:80])

    def set_active(self, conv_id, focused=True):
        core = self._core
        core.active_conv = conv_id
        core.window_focused = bool(focused)
        conv = core.history.convs.get(conv_id) if conv_id else None
        if conv is not None and focused:
            conv["unread"] = 0
        return True

    def translator_status(self):
        return self._core.translator.status()

    # actions ---------------------------------------------------------------

    def send_reply(self, conv_id, text, target):
        try:
            return self._core.send_reply(conv_id, text, target)
        except engines.EngineError as exc:
            return {"ok": False, "error": str(exc)}

    def preview_reply(self, text, targets):
        return self._core.preview_reply(text, targets)

    def copy_reply(self, conv_id, translated, original=""):
        return self._core.copy_reply(conv_id, translated, original)

    def copy(self, text):
        return winutil.copy_text(str(text)[:2000])

    def retranslate(self, msg_id, engine_id):
        core = self._core
        msg = core.history.find(int(msg_id))
        if not msg:
            return False
        core.history.update(msg, state="pending", err="")
        core.emit("upd", m=dict(msg), conv=core._conv_summary(msg["conv"]))
        core.pool.submit(core._translate, msg, engine_id or None)
        return True

    def test_engine(self, engine_id, settings):
        cls = engines.ENGINES.get(engine_id)
        if not cls:
            return {"ok": False, "error": "unknown engine"}
        engine = cls(settings or {})
        if not engine.ready():
            return {"ok": False, "error": "fill in: " + ", ".join(cls.needs)}
        mine = self._core.runtime["my_language"]
        sample = "hola! alguien para la mazmorra? nos falta tanque"
        if langdetect.same_language(mine, "es"):
            sample = "hi! anyone up for the dungeon? we need a tank"
        start = time.time()
        try:
            text = sample if engine.kind == "ai" else __import__("slang").expand(sample, "es")
            lang, out = engine.translate(text, mine, None, None)
        except engines.EngineError as exc:
            return {"ok": False, "error": str(exc)}
        except Exception as exc:
            return {"ok": False, "error": repr(exc)[:200]}
        return {"ok": True, "sample": sample, "text": out, "lang": lang,
                "ms": int((time.time() - start) * 1000)}

    def save_settings(self, new_config):
        core = self._core
        allowed = set(store.DEFAULT_CONFIG) - {"contacts", "drafts", "window"}
        if not isinstance(new_config, dict):
            return self.get_state()
        for key, value in new_config.items():
            if key == "glossary" and value is None:
                core.config["glossary"] = None   # back to the built-in list
                continue
            if key in allowed:
                cleaned = store.clean_value(key, value)
                if cleaned is not None:
                    core.config[key] = cleaned
        store.save_config(core.config)
        core.resolve_language()
        core.translator.resting.clear()
        if core.overlay:
            core.overlay.set_enabled(core.config.get("overlay", True))
            core.overlay.sound = bool(core.config.get("overlay_sound", True))
        if self._window is not None:
            try:
                self._window.on_top = bool(core.config.get("always_on_top"))
            except Exception:
                pass
        return self.get_state()

    def set_contact(self, conv_id, field, value):
        if field not in ("pinned", "muted", "nickname", "note", "langs"):
            return False
        if field == "langs" and not (isinstance(value, list) and len(value) <= 8 and all(
                isinstance(v, str) and (v in langdetect.LANGUAGES or v in ("", "none")) for v in value)):
            return False
        contacts = self._core.config.setdefault("contacts", {})
        entry = contacts.setdefault(conv_id, {})
        if value in (None, "", False):
            entry.pop(field, None)
        else:
            entry[field] = value
        if not entry:
            contacts.pop(conv_id, None)
        store.save_config(self._core.config)
        return True

    def save_draft(self, conv_id, text):
        drafts = self._core.config.setdefault("drafts", {})
        if text:
            drafts[conv_id] = str(text)[:500]
        else:
            drafts.pop(conv_id, None)
        return True

    def flush(self):
        store.save_config(self._core.config)
        self._core.history.save(force=True)
        return True

    def delete_conversation(self, conv_id):
        if not isinstance(conv_id, str):
            return False
        return self._core.delete_conversation(conv_id)

    def export_conversation(self, conv_id, fmt="txt"):
        """Save one conversation, with its translations, to a file the user picks."""
        core = self._core
        conv = core.history.find_conv(conv_id) if isinstance(conv_id, str) else None
        if not conv or fmt not in ("txt", "html"):
            return {"ok": False}
        text = store.export_text(conv, core.history.messages(conv["id"]), fmt)
        safe = "".join(ch if ch.isalnum() or ch in "-_" else "_" for ch in conv.get("title") or "chat")[:40]
        name = f"InimWhisper-{safe}.{fmt}"
        path = None
        win = self._window
        if win is not None:
            try:
                import webview
                kind = webview.FileDialog.SAVE if hasattr(webview, "FileDialog") else webview.SAVE_DIALOG
                chosen = win.create_file_dialog(kind, save_filename=name,
                                                file_types=(f"{fmt.upper()} (*.{fmt})",))
                if not chosen:
                    return {"ok": False, "cancelled": True}
                path = chosen if isinstance(chosen, str) else chosen[0]
            except Exception as exc:
                print("save dialog failed:", exc)
        if not path:
            folder = os.path.join(os.path.expanduser("~"), "Documents", "InimWhisper")
            os.makedirs(folder, exist_ok=True)
            path = os.path.join(folder, name)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        return {"ok": True, "path": path}

    def clear_history(self):
        self._core.history.clear()
        self._core.translator.forget_phrases()
        return self.get_state()

    def open_link(self, url):
        # only the sign-up pages listed by the engines themselves
        known = {e.signup for e in engines.ENGINES.values() if e.signup}
        known.add("https://github.com/")
        if url in known:
            webbrowser.open(url)
            return True
        return False

    def focus_wow(self):
        return winutil.focus_wow()


def check_image(path):
    import numpy as np
    from PIL import Image

    img = np.asarray(Image.open(path).convert("RGB"))
    found = bridge.find_grid(img)
    if not found:
        print("No strip found in that image.")
        return
    x, y, sx, sy = found
    print(f"Strip found at x={x:.0f}, y={y:.0f}, block size {sx:.2f} x {sy:.2f}px")
    result = bridge.decode(img, x, y, sx, sy)
    if result:
        print(f"Line #{result[0]}:", bridge.parse_payload(result[1]))
    else:
        print("Strip found, but the line could not be read (it may have been mid-change).")


def cli_demo():
    """Translate the sample chat in the console (tests the engines you set up)."""
    config = store.load_config()
    core = Core(config, demo=True)
    print("My language:", core.runtime["my_language"], "| chain:",
          core.translator.status()["chain"])
    for payload in DEMO_LINES:
        line = bridge.parse_payload(payload)
        try:
            r = core.translator.incoming(line.text)
            print(f"[{line.label}] {line.sender}: {line.text}\n   -> ({r.source}, {r.engine or '-'}) "
                  f"{r.text if r.text else '(already in your language)'}")
        except engines.EngineError as exc:
            print(f"[{line.label}] {line.sender}: {line.text}\n   !! {exc}")


def take_shots(window, folder):
    """Save pictures of the main views (for the README)."""
    import ctypes
    import ctypes.wintypes
    import mss
    from PIL import Image

    os.makedirs(folder, exist_ok=True)
    time.sleep(16)
    user32 = ctypes.windll.user32
    hwnd = user32.FindWindowW(None, APP_TITLE)

    def grab(name):
        time.sleep(1.2)
        rect = ctypes.wintypes.RECT()
        ctypes.windll.dwmapi.DwmGetWindowAttribute(hwnd, 9, ctypes.byref(rect), ctypes.sizeof(rect))
        box = {"left": rect.left, "top": rect.top, "width": rect.right - rect.left, "height": rect.bottom - rect.top}
        with mss.MSS() as sct:
            shot = sct.grab(box)
        Image.frombytes("RGB", shot.size, shot.rgb).save(os.path.join(folder, name))

    user32.SetForegroundWindow(hwnd)
    grab("app-reply.png")
    window.evaluate_js("S.section='groups'; renderAll(); const g=sortedConvs('groups')[0]; if (g) openConv(g.id);")
    grab("app-groups.png")
    window.evaluate_js("const q=document.getElementById('search'); q.value='tank';"
                       " q.dispatchEvent(new Event('input')); S.section='whispers'; renderAll();")
    time.sleep(0.6)
    window.evaluate_js("const c=sortedConvs(S.section)[0]; if (c) openConv(c.id);")
    grab("app-search.png")
    window.evaluate_js("const q=document.getElementById('search'); q.value=''; q.dispatchEvent(new Event('input'));"
                       " openSettings('engines');")
    grab("app-engines.png")
    window.evaluate_js("openSettings('general');")
    grab("app-settings.png")


def overlay_demo():
    """Show the translation box next to a pretend addon window (no WoW needed)
    and save screenshots of each step: --overlay-demo <folder>."""
    import mss
    from PIL import Image

    out = sys.argv[sys.argv.index("--overlay-demo") + 1] if len(sys.argv) > sys.argv.index("--overlay-demo") + 1 else "."
    area = (100, 100, 1380, 820)
    box = overlay.Overlay("tr", area=lambda: area, in_front=lambda: True, sound=False)
    box.start()
    box.ready.wait(10)
    box.set_place(bridge.WindowPlace(True, 0.18, 0.2, 0.47, 0.53, "w:Pedro"))
    box.set_conversation({"title": "Pedro", "color": CLASS_COLORS["PALADIN"], "lang": "oto: ES", "lines": [
        ("tr", "selam! zindana geliyor musun? tankımız eksik", "21:04"),
        ("me", "geliyorum 2 dk", "21:05"),
        ("tr", "harika, girişte bekliyoruz", "21:05"),
        ("tr", "paladinim, istersen tank olabilirim haha", "21:06")]})
    steps = [("hint", "", ""), ("wait", "ES", ""), ("ready", "voy, dame 2 minutos", "geliyorum, bana 2 dakika ver"),
             ("sent", "", "")]
    with mss.MSS() as sct:
        for i, (kind, text, back) in enumerate(steps):
            box.set_state(kind, text, back)
            time.sleep(1.2)
            shot = sct.grab({"left": area[0], "top": area[1], "width": area[2] - area[0], "height": area[3] - area[1]})
            Image.frombytes("RGB", shot.size, shot.rgb).save(os.path.join(out, f"overlay-{i}-{kind}.png"))
    box.stop()


def main():
    if getattr(sys, "frozen", False):
        log = open(os.path.join(store.USER_DIR, "inimwhisper.log"), "a", encoding="utf-8")
        sys.stderr = sys.stdout = log
    if "--image" in sys.argv:
        check_image(sys.argv[sys.argv.index("--image") + 1])
        return
    if "--cli-demo" in sys.argv:
        cli_demo()
        return

    if "--overlay-demo" in sys.argv:
        overlay_demo()
        return

    import webview

    config = store.load_config()
    core = Core(config, demo="--demo" in sys.argv)
    api = Api(core)
    size = config.get("window") or {}
    # the app's own window first: pywebview treats the first window as the main one
    window = webview.create_window(
        APP_TITLE, url=os.path.join(store.RESOURCES, "ui", "index.html"), js_api=api,
        width=int(size.get("width", 980)), height=int(size.get("height", 640)),
        min_size=(560, 380), on_top=bool(config.get("always_on_top")),
        background_color="#0e1016", text_select=True,
    )
    api._attach(window)
    if sys.platform == "darwin":   # Tk can't run beside the app's window there: a second web window
        import overlay_web
        core.overlay = overlay_web.WebOverlay(core.ui_language(), sound=bool(config.get("overlay_sound", True)))
        core.overlay.create_window(webview)
    else:
        core.overlay = overlay.Overlay(core.ui_language(), sound=bool(config.get("overlay_sound", True)))
    core.overlay.enabled = bool(config.get("overlay", True))
    core.overlay.start()

    def on_resized(width, height):
        config["window"] = {"width": int(width), "height": int(height)}

    def on_closing():
        core.stop()
        store.save_config(config)

    window.events.resized += on_resized
    window.events.closing += on_closing

    def started():
        core.start()
        if "--selfcheck" in sys.argv:   # used by the test run: report what the page shows
            time.sleep(14)
            js = ("JSON.stringify({contacts: document.querySelectorAll('.contact').length,"
                  " messages: document.querySelectorAll('.msg').length,"
                  " translated: document.querySelectorAll('.msg.done').length,"
                  " status: document.getElementById('status-text').textContent,"
                  " title: document.getElementById('chat-title').textContent})")
            # run_js runs the code as it is; evaluate_js wraps it in eval(),
            # which the page's security policy refuses on a Mac
            try:
                result = window.run_js(js)
            except Exception:
                result = None
            if not isinstance(result, str) or not result.startswith("{"):
                result = window.evaluate_js(js)
            print("SELFCHECK", result, flush=True)
            window.destroy()
        if "--shots" in sys.argv:       # README pictures from the demo: --demo --shots <folder>
            take_shots(window, sys.argv[sys.argv.index("--shots") + 1])
            window.destroy()

    webview.start(started, debug="--debug" in sys.argv, private_mode=True)


if __name__ == "__main__":
    main()
