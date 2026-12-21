"""The small translation box that sits next to the addon's InimWhisper window.

It shows the translations of the open conversation and, after you press
Enter in the addon window, a big "Translation ready - Ctrl+V" sign so you know
when to paste.

It is an ordinary always-on-top window of this app. It never takes the
keyboard or the focus (WoW stays the window in front); the mouse wheel over it
scrolls back through the conversation. It is only shown while WoW is the
window in front, and it never touches the game.
"""

from __future__ import annotations

import queue
import sys
import threading
import time

import winutil

BG = "#11141b"
BORDER = "#2a3242"
TEXT = "#e3e7ee"
DIM = "#7d8696"
ACCENT = "#8fd3ff"
WIDTH = 300            # at 100% Windows scaling, unless the addon asks for another width
MIN_WIDTH, MAX_WIDTH = 200, 900
MIN_HEIGHT = 160
READY_SECONDS = 180     # a translation nobody pasted goes back to the hint after this
WAIT_SECONDS = 90       # longer than any engine takes: stop showing "Translating…"

STATES = {   # background, title colour
    "wait": ("#33290f", "#ffd166"),
    "ready": ("#12351f", "#7ee2a0"),
    "flash": ("#1f6b3c", "#ffffff"),
    "error": ("#3a1616", "#ff8a80"),
    "sent": ("#152a1c", "#7ee2a0"),
    "engine": ("#16243a", "#8ab4ff"),
    "hint": (BG, DIM),
}

WORDS = {
    "tr": {"wait": "Çevriliyor…", "ready": "✓ Çeviri hazır — Ctrl+V", "error": "Çevrilemedi",
           "sent": "Gönderildi ✓", "engine": "Çeviri motoru", "hint": "Enter: çevir · Ctrl+V: gönder",
           "pick": "Soldan bir konuşma seç.", "none": "Henüz çeviri yok.",
           "you": "Sen", "auto": "oto"},
    "en": {"wait": "Translating…", "ready": "✓ Translation ready — Ctrl+V", "error": "Couldn't translate",
           "sent": "Sent ✓", "engine": "Translation engine", "hint": "Enter: translate · Ctrl+V: send",
           "pick": "Pick a conversation on the left.", "none": "No translations yet.",
           "you": "You", "auto": "auto"},
}

GWL_EXSTYLE = -20
WS_EX_TOPMOST, WS_EX_TRANSPARENT, WS_EX_TOOLWINDOW = 0x8, 0x20, 0x80
WS_EX_LAYERED, WS_EX_NOACTIVATE = 0x80000, 0x08000000
SW_HIDE, SW_SHOWNOACTIVATE = 0, 4
SWP_NOSIZE, SWP_NOMOVE, SWP_NOACTIVATE = 0x1, 0x2, 0x10


def place_box(area, place, box_width):
    """Screen rectangle (x, y, w, h) for the box: right of the addon window,
    or left of it when there is no room. The box is as tall as the window, and
    as wide as the addon's settings ask (box_width otherwise). None when it
    can't be shown."""
    if not area or area == "any" or not place or not place.shown:
        return None
    left, top, right, bottom = area
    gw, gh = right - left, bottom - top
    if gw <= 0 or gh <= 0:
        return None
    if getattr(place, "box", 0):
        box_width = min(max(int(place.box * gw), MIN_WIDTH), MAX_WIDTH)
    wx, wy = left + place.x * gw, top + place.y * gh
    ww, wh = place.w * gw, place.h * gh
    h = int(max(wh, MIN_HEIGHT))
    x = wx + ww + 8
    if x + box_width > right:
        x = wx - box_width - 8
    x = min(max(x, left), right - box_width)
    y = min(max(wy, top), max(top, bottom - h))
    return int(x), int(y), int(box_width), h


class Overlay(threading.Thread):
    """Runs its own Tk loop on its own thread; every method here is safe to
    call from any thread."""

    def __init__(self, ui_language="tr", area=winutil.wow_screen_area, in_front=winutil.wow_in_front,
                 sound=True):
        super().__init__(daemon=True, name="overlay")
        self.words = WORDS.get(ui_language, WORDS["en"])
        self.area_fn = area
        self.in_front = in_front
        self.sound = sound
        self.enabled = True
        self.inbox: queue.Queue = queue.Queue()
        self.place = None
        self.conv = None        # {"title", "color", "lang", "lines": [(kind, text, time, who, colour)]}
        self.state = ("hint", "", "")
        self.state_until = 0.0
        self.hwnd = None
        self.visible = False
        self.text_size = 100     # percent, from the addon's settings
        self.ready = threading.Event()

    # ---- called from other threads -------------------------------------

    def set_place(self, place):
        self.inbox.put(("place", place))

    def set_conversation(self, conv):
        self.inbox.put(("conv", conv))

    def set_state(self, kind, text="", back=""):
        self.inbox.put(("state", (kind, text or "", back or "")))

    def set_enabled(self, on):
        self.inbox.put(("enabled", bool(on)))

    def stop(self):
        self.inbox.put(("stop", None))

    # ---- the Tk thread -------------------------------------------------

    def run(self):
        try:
            self._run()
        except Exception as exc:   # the box is optional: never take the app down
            print("overlay stopped:", repr(exc), file=sys.stderr)

    def _run(self):
        import tkinter as tk

        if sys.platform == "win32":
            import ctypes
            try:   # real pixels, the same units as the game area
                ctypes.windll.user32.SetThreadDpiAwarenessContext(ctypes.c_void_p(-4))
            except (AttributeError, OSError):
                pass
        root = self.root = tk.Tk()
        root.withdraw()
        root.overrideredirect(True)
        root.attributes("-topmost", True)
        root.configure(bg=BORDER)
        root.geometry("10x10+-20000+-20000")
        root.deiconify()
        root.update_idletasks()
        self.hwnd = self._hwnd()
        self.scale = self._dpi_scale()
        root.tk.call("tk", "scaling", self.scale * 96 / 72)
        self._make_click_through()
        self._show(False)

        inner = tk.Frame(root, bg=BG)
        inner.pack(fill="both", expand=True, padx=1, pady=1)
        head = tk.Frame(inner, bg=BG)
        head.pack(side="top", fill="x", padx=10, pady=(8, 4))
        self.title = tk.Label(head, bg=BG, fg=TEXT, font=self._font(11, True), anchor="w")
        self.title.pack(side="left")
        self.lang = tk.Label(head, bg=BG, fg=DIM, font=self._font(9), anchor="e")
        self.lang.pack(side="right")
        tk.Frame(inner, bg=BORDER, height=1).pack(side="top", fill="x", padx=10)

        self.banner = tk.Frame(inner, bg=BG)
        self.banner.pack(side="bottom", fill="x")
        self.b_title = tk.Label(self.banner, bg=BG, font=self._font(12, True), anchor="w")
        self.b_title.pack(side="top", fill="x", padx=10, pady=(8, 0))
        self.b_text = tk.Label(self.banner, bg=BG, fg=TEXT, font=self._font(10), anchor="w",
                               justify="left")
        self.b_text.pack(side="top", fill="x", padx=10)
        self.b_back = tk.Label(self.banner, bg=BG, fg=DIM, font=self._font(9), anchor="w",
                               justify="left")
        self.b_back.pack(side="top", fill="x", padx=10, pady=(0, 8))

        self.lines = tk.Frame(inner, bg=BG)
        self.lines.pack(side="top", fill="both", expand=True, padx=10, pady=6)
        self.log = tk.Text(self.lines, bg=BG, fg=TEXT, bd=0, highlightthickness=0, wrap="word",
                           cursor="arrow", takefocus=0, padx=0, pady=0, font=self._font(10),
                           spacing3=int(5 * self.scale), insertwidth=0, exportselection=0)
        self.log.pack(side="top", fill="both", expand=True)
        self.log.bind("<MouseWheel>", self._wheel)
        for w in (root, inner, self.lines):
            w.bind("<MouseWheel>", self._wheel)
        self.at_end = True
        self.tk = tk
        self._render_conv()
        self._render_state()
        self.ready.set()
        root.after(50, self._tick)
        root.mainloop()

    def _wheel(self, event):
        self.log.yview_scroll(-1 if event.delta > 0 else 1, "units")
        self.at_end = self.log.yview()[1] >= 0.999
        return "break"

    def _font(self, size, bold=False):
        size = max(7, round(size * self.text_size / 100))
        return ("Segoe UI Semibold", size) if bold else ("Segoe UI", size)

    def _restyle(self):
        self.title.configure(font=self._font(11, True))
        self.lang.configure(font=self._font(9))
        self.b_text.configure(font=self._font(10))
        self.b_back.configure(font=self._font(9))
        self.log.configure(font=self._font(10))
        self._render_state()
        self._render_conv()

    def _hwnd(self):
        if sys.platform != "win32":
            return None
        try:
            return int(self.root.wm_frame(), 16)
        except Exception:
            return None

    def _dpi_scale(self):
        if sys.platform == "win32" and self.hwnd:
            import ctypes
            try:
                dpi = ctypes.windll.user32.GetDpiForWindow(self.hwnd)
                if dpi:
                    return dpi / 96
            except (AttributeError, OSError):
                pass
        return 1.0

    def _make_click_through(self):
        if sys.platform != "win32" or not self.hwnd:
            return
        import ctypes
        user32 = ctypes.windll.user32
        style = user32.GetWindowLongW(self.hwnd, GWL_EXSTYLE)
        # not WS_EX_TRANSPARENT: the wheel has to reach the box to scroll it
        style |= WS_EX_LAYERED | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | WS_EX_TOPMOST
        user32.SetWindowLongW(self.hwnd, GWL_EXSTYLE, style)
        user32.SetLayeredWindowAttributes(self.hwnd, 0, 242, 2)   # LWA_ALPHA

    def _show(self, on):
        self.visible = on
        if sys.platform == "win32" and self.hwnd:
            import ctypes
            user32 = ctypes.windll.user32
            user32.ShowWindow(self.hwnd, SW_SHOWNOACTIVATE if on else SW_HIDE)
            if on:
                user32.SetWindowPos(ctypes.c_void_p(self.hwnd), ctypes.c_void_p(-1),   # HWND_TOPMOST
                                    0, 0, 0, 0, SWP_NOSIZE | SWP_NOMOVE | SWP_NOACTIVATE)
        elif on:
            self.root.deiconify()
        else:
            self.root.withdraw()

    def _tick(self):
        try:
            while True:
                kind, value = self.inbox.get_nowait()
                if kind == "stop":
                    self.root.destroy()
                    return
                if kind == "place":
                    self.place = value
                    size = getattr(value, "text", 100) or 100
                    if size != self.text_size:
                        self.text_size = size
                        self._restyle()
                elif kind == "conv":
                    self.conv = value
                    self._render_conv()
                elif kind == "state":
                    self._new_state(*value)
                elif kind == "enabled":
                    self.enabled = value
        except queue.Empty:
            pass
        now = time.time()
        if self.state_until and now >= self.state_until:
            kind = self.state[0]
            self.state_until = 0.0
            if kind == "flash":
                self.state = ("ready",) + self.state[1:]
                # a reply that never got pasted (the message didn't go out,
                # say) shouldn't hold the box forever
                self.state_until = now + READY_SECONDS
            else:
                self.state = ("hint", "", "")
            self._render_state()
        self._update_position()
        self.root.after(150, self._tick)

    def _update_position(self):
        rect = None
        if self.enabled and self.place and self.place.shown:
            try:
                if self.in_front():
                    rect = place_box(self.area_fn(), self.place, int(WIDTH * self.scale))
            except Exception:
                rect = None
        if rect is None:
            if self.visible:
                self._show(False)
            return
        x, y, w, h = rect
        geometry = f"{w}x{h}+{x}+{y}"
        if self.root.geometry() != geometry:
            self.root.geometry(geometry)
            wrap = w - int(24 * self.scale)
            for label in (self.b_text, self.b_back):
                label.configure(wraplength=wrap)
            self._render_conv()
        if not self.visible:
            self._show(True)

    def _new_state(self, kind, text, back):
        if kind == "ready":
            self.state = ("flash", text, back)
            self.state_until = time.time() + 0.35
            self._beep()
        else:
            self.state = (kind, text, back)
            self.state_until = time.time() + (2.5 if kind == "sent" else 4 if kind == "engine" else 8 if kind == "error" else 0)
            if kind == "hint":
                self.state_until = 0.0
            elif kind == "wait":
                self.state_until = time.time() + WAIT_SECONDS
        self._render_state()

    def _beep(self):
        if not self.sound or sys.platform != "win32":
            return
        try:
            import winsound
            winsound.PlaySound("SystemAsterisk", winsound.SND_ALIAS | winsound.SND_ASYNC)
        except Exception:
            pass

    def _render_state(self):
        kind, text, back = self.state
        bg, fg = STATES.get(kind, STATES["hint"])
        title = self.words["ready"] if kind == "flash" else self.words.get(kind, "")
        if kind == "wait" and text:
            title = f"{title}  → {text}"
            text = ""
        for w in (self.banner, self.b_title, self.b_text, self.b_back):
            w.configure(bg=bg)
        self.b_title.configure(text=title, fg=fg,
                               font=self._font(13 if kind in ("ready", "flash") else 10, True))
        self.b_text.configure(text=text)
        self.b_back.configure(text=("↺ " + back) if back else "")

    def _render_conv(self):
        log = self.log
        top = log.index("@0,0")     # keep the place when scrolled back
        log.configure(state="normal")
        log.delete("1.0", "end")
        conv = self.conv
        log.tag_configure("dim", foreground=DIM, font=self._font(8))
        log.tag_configure("me", foreground=ACCENT)
        log.tag_configure("plain", foreground=DIM)
        log.tag_configure("text", foreground=TEXT)
        if not conv:
            self.title.configure(text="InimWhisper", fg=ACCENT)
            self.lang.configure(text="")
            log.insert("end", self.words["pick"], "dim")
            log.configure(state="disabled")
            return
        self.title.configure(text=conv.get("title", ""), fg=conv.get("color") or TEXT)
        self.lang.configure(text=conv.get("lang", ""))
        lines = conv.get("lines") or []
        if not lines:
            log.insert("end", self.words["none"], "dim")
            log.configure(state="disabled")
            return
        indent = int(40 * self.scale)
        log.tag_configure("row", lmargin1=0, lmargin2=indent)
        for n, line in enumerate(lines):
            kind, text, stamp = line[0], line[1], line[2]
            who = line[3] if len(line) > 3 else ""
            colour = line[4] if len(line) > 4 else ""
            if n:
                log.insert("end", "\n")
            log.insert("end", stamp + "  ", ("dim", "row"))
            if kind == "me":
                log.insert("end", self.words["you"] + ": " + text, ("me", "row"))
                continue
            if who:
                tag = "who_" + (colour or "plain").lstrip("#")
                log.tag_configure(tag, foreground=colour or ACCENT, font=self._font(10, True))
                log.insert("end", who + ": ", (tag, "row"))
            log.insert("end", text, ("plain" if kind == "plain" else "text", "row"))
        log.configure(state="disabled")
        if self.at_end:
            log.see("end")
        else:
            log.yview(top)
