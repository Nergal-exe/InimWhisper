"""The translation box on a Mac.

macOS lets only the main thread draw windows, and the main thread belongs to
the app's own window (pywebview). So on a Mac the box is a second, small
pywebview window instead of the Tk one in overlay.py. It behaves the same:
always on top, next to the addon's window, shown only while WoW is in front,
never takes the keyboard (focus=False), the wheel scrolls it, and it never
touches the game.
"""

from __future__ import annotations

import html
import json
import subprocess
import sys
import threading
import time

import winutil
import overlay
from overlay import ACCENT, BG, BORDER, DIM, STATES, TEXT, WIDTH, WORDS, place_box

PAGE = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>
html,body{margin:0;height:100%%;background:%(bg)s;color:%(text)s;overflow:hidden;
  font:13px -apple-system,BlinkMacSystemFont,"Helvetica Neue",sans-serif;-webkit-user-select:none;cursor:default}
#box{position:absolute;inset:0;border:1px solid %(border)s;display:flex;flex-direction:column}
#head{display:flex;justify-content:space-between;align-items:baseline;padding:8px 10px 4px;
  border-bottom:1px solid %(border)s;margin:0 0 2px}
#title{font-weight:600;font-size:1.08em;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
#lang{color:%(dim)s;font-size:.85em;margin-left:8px;white-space:nowrap}
#log{flex:1;overflow-y:auto;padding:6px 10px}
.row{margin:0 0 5px;padding-left:40px;text-indent:-40px;line-height:1.35}
.t{color:%(dim)s;font-size:.78em;display:inline-block;width:40px;text-indent:0}
.me{color:%(accent)s}.plain{color:%(dim)s}.who{font-weight:600}
.dim{color:%(dim)s;font-size:.85em}
#banner{padding:8px 10px}
#btitle{font-weight:600}#btext{margin-top:2px}#bback{color:%(dim)s;font-size:.85em;margin-top:2px}
</style></head><body><div id="box"><div id="head"><span id="title">InimWhisper</span><span id="lang"></span></div>
<div id="log"></div><div id="banner"><div id="btitle"></div><div id="btext"></div><div id="bback"></div></div></div>
<script>
function render(d){
  document.body.style.fontSize=(13*d.size/100)+'px';
  var t=document.getElementById('title');t.textContent=d.title;t.style.color=d.color||'%(text)s';
  document.getElementById('lang').textContent=d.lang||'';
  var log=document.getElementById('log');var atEnd=log.scrollTop+log.clientHeight>=log.scrollHeight-4;
  log.innerHTML=d.log;if(atEnd)log.scrollTop=log.scrollHeight;
  var b=document.getElementById('banner');b.style.background=d.bg;
  var bt=document.getElementById('btitle');bt.textContent=d.btitle;bt.style.color=d.fg;
  bt.style.fontSize=d.big?'1.25em':'1em';
  document.getElementById('btext').textContent=d.btext;
  document.getElementById('bback').textContent=d.bback;
}
</script></body></html>""" % {"bg": BG, "text": TEXT, "border": BORDER, "dim": DIM, "accent": ACCENT}


class WebOverlay(threading.Thread):
    """Same methods as overlay.Overlay; create_window() must be called before
    webview.start()."""

    def __init__(self, ui_language="tr", area=winutil.wow_screen_area, in_front=winutil.wow_in_front,
                 sound=True):
        super().__init__(daemon=True, name="overlay")
        words = dict(WORDS.get(ui_language, WORDS["en"]))
        for k, v in words.items():   # on a Mac you paste with Cmd+V
            words[k] = v.replace("Ctrl+V", "⌘V")
        self.words = words
        self.area_fn = area
        self.in_front = in_front
        self.sound = sound
        self.enabled = True
        self.lock = threading.Lock()
        self.place = None
        self.conv = None
        self.state = ("hint", "", "")
        self.state_until = 0.0
        self.text_size = 100
        self.window = None
        self.loaded = threading.Event()
        self.ready = threading.Event()
        self.stopped = threading.Event()
        self.dirty = True
        self.visible = False
        self.rect = None

    def create_window(self, webview):
        self.window = webview.create_window(
            # no x/y: on a Mac a window placed off every screen has no screen,
            # and pywebview's "moved" handler fails on that at start-up. It
            # starts hidden anyway and is moved next to WoW before it shows.
            "InimWhisper ·", html=PAGE, width=WIDTH, height=300,
            frameless=True, on_top=True, focus=False, hidden=True, resizable=False,
            background_color=BG, easy_drag=False)
        self.window.events.loaded += lambda: self.loaded.set()

    # ---- called from other threads -------------------------------------

    def set_place(self, place):
        with self.lock:
            self.place = place
            size = getattr(place, "text", 100) or 100
            if size != self.text_size:
                self.text_size = size
                self.dirty = True

    def set_conversation(self, conv):
        with self.lock:
            self.conv = conv
            self.dirty = True

    def set_state(self, kind, text="", back=""):
        with self.lock:
            if kind == "ready":
                self.state = ("flash", text or "", back or "")
                self.state_until = time.time() + 0.35
                self._beep()
            else:
                self.state = (kind, text or "", back or "")
                self.state_until = (0.0 if kind == "hint" else time.time() + (
                    overlay.WAIT_SECONDS if kind == "wait" else 2.5 if kind == "sent" else 4 if kind == "engine" else 8))
            self.dirty = True

    def set_enabled(self, on):
        self.enabled = bool(on)

    def stop(self):
        self.stopped.set()
        # with the app's window closing, this one must go too, or the app
        # keeps running with only a hidden window left
        if self.window is not None:
            try:
                self.window.destroy()
            except Exception:
                pass

    # ---- the box's own thread -----------------------------------------

    def run(self):
        try:
            self._run()
        except Exception as exc:   # the box is optional: never take the app down
            print("overlay stopped:", repr(exc), file=sys.stderr)

    def _run(self):
        if not self.window:
            return
        self.loaded.wait(30)
        self.ready.set()
        while not self.stopped.is_set():
            with self.lock:
                if self.state_until and time.time() >= self.state_until:
                    kind = self.state[0]
                    self.state_until = 0.0
                    if kind == "flash":   # a reply never pasted doesn't hold the box forever
                        self.state = ("ready",) + self.state[1:]
                        self.state_until = time.time() + overlay.READY_SECONDS
                    else:
                        self.state = ("hint", "", "")
                    self.dirty = True
                data = self._data() if self.dirty else None
                self.dirty = False
            if data is not None:
                try:
                    self.window.evaluate_js("render(%s)" % json.dumps(data))
                except Exception:
                    pass
            self._position()
            self.stopped.wait(0.15)

    def _position(self):
        rect = None
        place = self.place
        if self.enabled and place and place.shown:
            try:
                if self.in_front():
                    rect = place_box(self.area_fn(), place, WIDTH)
            except Exception:
                rect = None
        try:
            if rect is None:
                if self.visible:
                    self.window.hide()
                    self.visible = False
                return
            if rect != self.rect:
                x, y, w, h = rect
                self.window.resize(w, h)
                self.window.move(x, y)
                self.rect = rect
            if not self.visible:
                self.window.show()
                self.visible = True
        except Exception:
            pass

    def _beep(self):
        if not self.sound:
            return
        try:
            subprocess.Popen(["afplay", "/System/Library/Sounds/Glass.aiff"],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except Exception:
            pass

    def _data(self):
        kind, text, back = self.state
        bg, fg = STATES.get(kind, STATES["hint"])
        btitle = self.words["ready"] if kind == "flash" else self.words.get(kind, "")
        if kind == "wait" and text:
            btitle, text = f"{btitle}  → {text}", ""
        conv = self.conv
        esc = html.escape
        if not conv:
            title, color, lang = "InimWhisper", ACCENT, ""
            log = f'<div class="dim">{esc(self.words["pick"])}</div>'
        else:
            title, color, lang = conv.get("title", ""), conv.get("color") or TEXT, conv.get("lang", "")
            rows = []
            for line in conv.get("lines") or []:
                k, txt, stamp = line[0], line[1], line[2]
                who = line[3] if len(line) > 3 else ""
                colour = line[4] if len(line) > 4 else ""
                if k == "me":
                    body = f'<span class="me">{esc(self.words["you"])}: {esc(txt)}</span>'
                else:
                    name = (f'<span class="who" style="color:{esc(colour or ACCENT)}">{esc(who)}:</span> '
                            if who else "")
                    body = name + f'<span class="{"plain" if k == "plain" else ""}">{esc(txt)}</span>'
                rows.append(f'<div class="row"><span class="t">{esc(stamp)}</span>{body}</div>')
            log = "".join(rows) or f'<div class="dim">{esc(self.words["none"])}</div>'
        return {"size": self.text_size, "title": title, "color": color, "lang": lang, "log": log,
                "bg": bg, "fg": fg, "btitle": btitle, "big": kind in ("ready", "flash"),
                "btext": text, "bback": ("↺ " + back) if back else ""}
