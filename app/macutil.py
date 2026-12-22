"""macOS versions of the helpers in winutil.py.

The rules are the same as on Windows:

- the app looks only at the pixels of the World of Warcraft window (macOS asks
  once for "Screen Recording" permission for that), finds the addon's strip
  in them, and reads it;
- your reply goes to the clipboard, and you press Cmd+V yourself;
- bringing WoW to the front is the same as clicking it in the Dock.

Nothing here reads game files or memory, and nothing sends keys or clicks to
the game. The app never asks for "Accessibility" (input control) permission.

Uses PyObjC (Quartz, AppKit), which the Mac build installs.
"""

from __future__ import annotations

import hashlib
import subprocess

import posixpath

WOW_OWNERS = ("World of Warcraft", "WoW")
WOW_BUNDLES = ("com.blizzard.worldofwarcraft",)
NOT_WOW = ("Battle.net", "Blizzard")   # the launcher and its helpers
DEFAULT_FOLDER = "/Applications/World of Warcraft"
TITLE_BAR = 28   # points

_folder = [""]          # the WoW folder from Settings ("" = the usual place)
_apps: dict = {}        # process id -> is it WoW? (asked once per process)


def set_wow_folder(path: str) -> None:
    """The folder WoW is installed in (Settings > Connection)."""
    path = (path or "").strip().rstrip("/")
    if path != _folder[0]:
        _folder[0] = path
        _apps.clear()


def _folders():
    out = [p for p in (_folder[0], DEFAULT_FOLDER) if p]
    return [posixpath.normpath(posixpath.expanduser(p)).lower() + "/" for p in out]


def _app_is_wow(pid: int, owner: str) -> bool:
    """Is this process WoW? By its name, its bundle id, or where it was started
    from (an app inside the WoW folder: works for every game version, whatever
    its app is called). Only the information macOS gives every app."""
    if pid in _apps:
        return _apps[pid]
    found = False
    if not any(owner.startswith(n) for n in NOT_WOW):
        if any(owner.startswith(n) for n in WOW_OWNERS):
            found = True
        else:
            try:
                from AppKit import NSRunningApplication
                app = NSRunningApplication.runningApplicationWithProcessIdentifier_(pid)
                bundle = str(app.bundleIdentifier() or "").lower() if app else ""
                where = str(app.bundleURL().path() or "") if app and app.bundleURL() else ""
                found = (any(bundle.startswith(b) for b in WOW_BUNDLES)
                         or (where != "" and any(posixpath.normpath(where).lower().startswith(f) for f in _folders())))
            except Exception:
                found = False
    if len(_apps) > 500:
        _apps.clear()
    _apps[pid] = found
    return found


# ---------------------------------------------------------------------------
# Finding the WoW window
# ---------------------------------------------------------------------------

def _wow_window_info():
    """(window id, (x, y, w, h) in screen points) of WoW's main window, or None.
    Uses only the window list macOS gives every app (owner and bounds)."""
    try:
        import Quartz
    except ImportError:
        return None
    # every window, not only the ones on this screen: WoW may be full screen in its own Space
    options = Quartz.kCGWindowListOptionAll | Quartz.kCGWindowListExcludeDesktopElements
    windows = Quartz.CGWindowListCopyWindowInfo(options, Quartz.kCGNullWindowID) or []
    best, best_rank = None, None
    for w in windows:
        owner = str(w.get(Quartz.kCGWindowOwnerName, "") or "")
        pid = int(w.get(Quartz.kCGWindowOwnerPID, 0) or 0)
        if not _app_is_wow(pid, owner):
            continue
        b = w.get(Quartz.kCGWindowBounds) or {}
        rect = (float(b.get("X", 0)), float(b.get("Y", 0)), float(b.get("Width", 0)), float(b.get("Height", 0)))
        if rect[2] < 200 or rect[3] < 150:
            continue   # a splash or a small helper window
        on_screen = bool(w.get(Quartz.kCGWindowIsOnscreen, False))
        rank = (on_screen, int(w.get(Quartz.kCGWindowLayer, 0) or 0) == 0, rect[2] * rect[3])
        if best_rank is None or rank > best_rank:
            best, best_rank = (int(w.get(Quartz.kCGWindowNumber, 0)), rect), rank
    return best


def screen_access() -> bool:
    """May this app see other windows' pixels (Screen Recording permission)?"""
    try:
        import Quartz
        return bool(Quartz.CGPreflightScreenCaptureAccess())
    except Exception:
        return True   # older macOS: no such check


_asked = [False]


def ask_screen_access() -> None:
    """Show macOS's own Screen Recording prompt once (it also adds the app to
    the list in System Settings, so the user only has to switch it on)."""
    if _asked[0]:
        return
    _asked[0] = True
    try:
        import Quartz
        Quartz.CGRequestScreenCaptureAccess()
    except Exception:
        pass


def open_screen_settings() -> bool:
    """Open System Settings at Privacy > Screen Recording."""
    try:
        subprocess.Popen(["open", "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"])
        return True
    except Exception:
        return False


def wow_screen_area():
    """WoW's window on the screen, (left, top, right, bottom) in points: where
    the translation box goes. None when WoW isn't open or is minimised."""
    info = _wow_window_info()
    if not info:
        return None
    x, y, w, h = info[1]
    # a normal (not full-screen) window has a title bar above the game
    try:
        from AppKit import NSScreen
        if h < _screen_height(NSScreen.screens(), x + w / 2, y + h / 2) - 1:
            y, h = y + TITLE_BAR, h - TITLE_BAR
    except Exception:
        pass
    return (int(x), int(y), int(x + w), int(y + h))


def _screen_height(screens, x, y):
    """Height of the screen that holds the point (x, y), counted from the top
    left of the first screen. (Not NSScreen.mainScreen(): that is the screen
    with the keyboard, which can be another one than WoW's.)"""
    top = screens[0].frame().size.height
    for s in screens:
        f = s.frame()
        up = top - f.origin.y - f.size.height
        if f.origin.x <= x < f.origin.x + f.size.width and up <= y < up + f.size.height:
            return f.size.height
    return top


class BoxPanel:
    """The translation box's window: a panel that never makes this app the
    active one, so the keyboard stays in the game whatever happens to it.

    A pywebview window can't be used for it: its show() activates the app. With
    WoW full screen in its own Space that threw you out of the game each time
    the box appeared. A non-activating panel may also be shown over another
    app's full-screen Space, and a click on it doesn't leave the game either.

    Every method can be called from any thread; the work happens on the main one."""

    def __init__(self, page, width, height):
        self.page, self.size = page, (width, height)
        self.panel = self.view = None
        self._later(self._build)

    @staticmethod
    def _later(fn, *args):
        from PyObjCTools import AppHelper

        def safely():
            try:
                fn(*args)
            except Exception as exc:   # the box is optional: never take the app down
                print("translation box:", repr(exc))
        AppHelper.callAfter(safely)

    def _build(self):
        import AppKit
        import WebKit
        rect = AppKit.NSMakeRect(0, 0, *self.size)
        panel = AppKit.NSPanel.alloc().initWithContentRect_styleMask_backing_defer_(
            rect, AppKit.NSWindowStyleMaskBorderless | AppKit.NSWindowStyleMaskNonactivatingPanel,
            AppKit.NSBackingStoreBuffered, False)
        panel.setReleasedWhenClosed_(False)
        panel.setHidesOnDeactivate_(False)      # a panel's default is to hide while another app is in front
        panel.setBecomesKeyOnlyIfNeeded_(True)
        panel.setFloatingPanel_(True)
        panel.setLevel_(AppKit.NSStatusWindowLevel)
        panel.setCollectionBehavior_(
            AppKit.NSWindowCollectionBehaviorCanJoinAllSpaces
            | AppKit.NSWindowCollectionBehaviorFullScreenAuxiliary
            | AppKit.NSWindowCollectionBehaviorStationary
            | AppKit.NSWindowCollectionBehaviorIgnoresCycle)
        panel.setAnimationBehavior_(AppKit.NSWindowAnimationBehaviorNone)
        view = WebKit.WKWebView.alloc().initWithFrame_configuration_(
            rect, WebKit.WKWebViewConfiguration.alloc().init())
        view.setAutoresizingMask_(AppKit.NSViewWidthSizable | AppKit.NSViewHeightSizable)
        panel.setContentView_(view)
        view.loadHTMLString_baseURL_(self.page, None)
        self.panel, self.view = panel, view

    def run_js(self, script, done):
        """Run a script in the page; done(result) gets None when it failed."""
        def run():
            if self.view is None:
                done(None)
                return
            self.view.evaluateJavaScript_completionHandler_(
                script, lambda result, error: done(None if error is not None else result))
        self._later(run)

    def place(self, x, y, w, h):
        """Move it: screen points from the top left of the first screen."""
        def move():
            import AppKit
            top = AppKit.NSScreen.screens()[0].frame().size.height   # AppKit counts from the bottom
            if self.panel is not None:
                self.panel.setFrame_display_(AppKit.NSMakeRect(x, top - y - h, w, h), True)
        self._later(move)

    def show(self):
        # orderFrontRegardless shows it without activating the app
        self._later(lambda: self.panel is not None and self.panel.orderFrontRegardless())

    def hide(self):
        self._later(lambda: self.panel is not None and self.panel.orderOut_(None))

    def close(self):
        def shut():
            panel, self.panel, self.view = self.panel, None, None
            if panel is not None:
                panel.orderOut_(None)
                panel.close()
        self._later(shut)

    def visible(self):
        return bool(self.panel is not None and self.panel.isVisible())


class WindowCapture:
    """Captures only the WoW window, like OBS's "window capture". It offers
    the same small part of the mss interface the strip reader uses:
    monitors[0] is the whole WoW window and grab() takes a region of it, in
    the window's own pixels (Retina: real pixels, not points)."""

    def __init__(self):
        self.window_id = None
        self.bounds = None       # (x, y, w, h) in points
        self.scale = 1.0
        self.monitors = [{"left": 0, "top": 0, "width": 0, "height": 0}]
        self.last_format = {}

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def refresh(self):
        """Find the WoW window again. Its area in window pixels, or None."""
        info = _wow_window_info()
        if not info:
            self.window_id = None
            return None
        self.window_id, self.bounds = info
        self.scale = self._measure_scale() or self.scale
        w, h = int(self.bounds[2] * self.scale), int(self.bounds[3] * self.scale)
        whole = {"left": 0, "top": 0, "width": w, "height": h}
        self.monitors = [whole, whole]
        return (0, 0, w, h)

    def _image(self, rect_points):
        import Quartz
        rect = Quartz.CGRectMake(*rect_points)
        return Quartz.CGWindowListCreateImage(
            rect, Quartz.kCGWindowListOptionIncludingWindow, self.window_id,
            Quartz.kCGWindowImageBoundsIgnoreFraming | Quartz.kCGWindowImageBestResolution)

    def _measure_scale(self):
        try:
            import Quartz
            x, y, w, h = self.bounds
            img = self._image((x, y, min(w, 64), min(h, 64)))
            if img is None:
                return None
            return max(1.0, Quartz.CGImageGetWidth(img) / max(1.0, min(w, 64)))
        except Exception:
            return None

    def grab(self, region):
        """BGRA pixels of a region of the WoW window (like mss.grab)."""
        import numpy as np
        import Quartz
        if self.window_id is None or not self.bounds:
            raise OSError("WoW window not found")
        x, y = self.bounds[0], self.bounds[1]
        s = self.scale
        img = self._image((x + region["left"] / s, y + region["top"] / s, region["width"] / s, region["height"] / s))
        if img is None:
            raise OSError("no picture (Screen Recording permission?)")
        self.last_format = _describe(img)
        img = _as_srgb_bgra(img)
        width, height = Quartz.CGImageGetWidth(img), Quartz.CGImageGetHeight(img)
        row = Quartz.CGImageGetBytesPerRow(img)
        data = Quartz.CGDataProviderCopyData(Quartz.CGImageGetDataProvider(img))
        arr = np.frombuffer(bytes(data), dtype=np.uint8).reshape(height, row // 4, 4)[:, :width]
        return arr   # 32-bit little-endian premultiplied-first pixels: B, G, R, A


def _describe(img):
    """The picture's pixel format and colour space, for the connection check."""
    try:
        import Quartz
        space = Quartz.CGImageGetColorSpace(img)
        name = Quartz.CGColorSpaceCopyName(space) if space is not None else None
        return {"bits_per_pixel": int(Quartz.CGImageGetBitsPerPixel(img)),
                "bits_per_component": int(Quartz.CGImageGetBitsPerComponent(img)),
                "bitmap_info": int(Quartz.CGImageGetBitmapInfo(img)),
                "color_space": str(name or "")}
    except Exception:
        return {}


def _as_srgb_bgra(img):
    """The picture redrawn as plain 8-bit BGRA sRGB pixels. Screens with
    wide colour (P3) or extra brightness (XDR) can hand over 16-bit or float
    pixels in another colour space; this turns them into what WoW drew."""
    try:
        import Quartz
        w, h = Quartz.CGImageGetWidth(img), Quartz.CGImageGetHeight(img)
        space = Quartz.CGColorSpaceCreateWithName(Quartz.kCGColorSpaceSRGB)
        ctx = Quartz.CGBitmapContextCreate(
            None, w, h, 8, w * 4, space,
            Quartz.kCGImageAlphaPremultipliedFirst | Quartz.kCGBitmapByteOrder32Little)
        if ctx is None:
            return img
        Quartz.CGContextSetInterpolationQuality(ctx, Quartz.kCGInterpolationNone)
        Quartz.CGContextDrawImage(ctx, Quartz.CGRectMake(0, 0, w, h), img)
        return Quartz.CGBitmapContextCreateImage(ctx) or img
    except Exception:
        return img


_capture = None


def capture():
    """The window capture the strip reader uses on a Mac."""
    global _capture
    if _capture is None:
        _capture = WindowCapture()
    return _capture


def wow_area():
    """Where to look for the strip: the WoW window in its own pixels."""
    return capture().refresh()


def _frontmost():
    try:
        from AppKit import NSWorkspace
        return NSWorkspace.sharedWorkspace().frontmostApplication()
    except Exception:
        return None


def _is_wow(app):
    if app is None:
        return False
    try:
        return _app_is_wow(int(app.processIdentifier()), str(app.localizedName() or ""))
    except Exception:
        return False


def wow_in_front() -> bool:
    """True when WoW is the app in front."""
    return _is_wow(_frontmost())


def focus_wow() -> bool:
    """Bring WoW to the front, like clicking it in the Dock."""
    try:
        from AppKit import NSApplicationActivateIgnoringOtherApps, NSWorkspace
        for app in NSWorkspace.sharedWorkspace().runningApplications():
            if _is_wow(app):
                return bool(app.activateWithOptions_(NSApplicationActivateIgnoringOtherApps))
    except Exception:
        pass
    return False


def copy_text(text: str) -> bool:
    """Put text on the clipboard."""
    try:
        from AppKit import NSPasteboard, NSPasteboardTypeString
        board = NSPasteboard.generalPasteboard()
        board.clearContents()
        return bool(board.setString_forType_(text, NSPasteboardTypeString))
    except Exception:
        try:
            subprocess.run(["pbcopy"], input=text.encode("utf-8"), check=True, timeout=5)
            return True
        except Exception:
            return False


def flash_window(title: str) -> None:
    """Bounce the Dock icon once (the Mac way of saying "new message")."""
    try:
        from AppKit import NSApplication, NSInformationalRequest
        NSApplication.sharedApplication().requestUserAttention_(NSInformationalRequest)
    except Exception:
        pass


def windows_language() -> str | None:
    """Two-letter code of the macOS display language, e.g. 'tr'."""
    try:
        from Foundation import NSLocale
        first = str(NSLocale.preferredLanguages()[0])
    except Exception:
        return None
    if first.startswith("zh"):
        return "zh-TW" if ("Hant" in first or "TW" in first or "HK" in first) else "zh-CN"
    return first.split("-")[0].lower() or None


# ---------------------------------------------------------------------------
# API keys at rest: the macOS Keychain
# ---------------------------------------------------------------------------

PROTECTED_PREFIX = "keychain:"
_SERVICE = "InimWhisper"


def protect(text: str) -> str:
    """Keep a secret in the Keychain; config.json gets only a reference."""
    if not text or text.startswith(PROTECTED_PREFIX) or text.startswith("dpapi:"):
        return text
    try:
        import keyring
        account = "key-" + hashlib.sha256(text.encode("utf-8")).hexdigest()[:20]
        keyring.set_password(_SERVICE, account, text)
        return PROTECTED_PREFIX + account
    except Exception:
        return text


def unprotect(text: str) -> str:
    """The secret behind a reference from protect(), or "" if it's gone."""
    if not isinstance(text, str):
        return text
    if text.startswith("dpapi:"):
        return ""   # saved on Windows: can't be read here
    if not text.startswith(PROTECTED_PREFIX):
        return text
    try:
        import keyring
        return keyring.get_password(_SERVICE, text[len(PROTECTED_PREFIX):]) or ""
    except Exception:
        return ""
