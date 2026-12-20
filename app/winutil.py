"""Small Windows helpers (macutil.py has the Mac versions): switch to the WoW window, find where it is on the
screen, copy text, flash our own taskbar button, read the Windows display
language, and lock API keys with Windows' own per-user encryption (DPAPI).

Switching windows is the same as clicking WoW on the taskbar. Nothing here
sends keys or clicks to the game.
"""

from __future__ import annotations

import sys

import os

WOW_TITLES = ("World of Warcraft",)
WOW_EXES = ("wow.exe", "wowclassic.exe", "wowt.exe", "wowb.exe")
_folder = [""]      # the WoW folder from Settings ("" = find by title only)
_pids: dict = {}    # process id -> started from inside the WoW folder?


def set_wow_folder(path: str) -> None:
    """The folder WoW is installed in (Settings > Connection)."""
    path = (path or "").strip().rstrip("\\/")
    if path != _folder[0]:
        _folder[0] = path
        _pids.clear()


def _user32():
    import ctypes
    return ctypes.windll.user32


def _exe_path(pid):
    """Full path of a process's program (what Task Manager shows), or ""."""
    import ctypes
    from ctypes import wintypes
    kernel32 = ctypes.windll.kernel32
    kernel32.OpenProcess.restype = wintypes.HANDLE
    handle = kernel32.OpenProcess(0x1000, False, pid)   # PROCESS_QUERY_LIMITED_INFORMATION
    if not handle:
        return ""
    try:
        size = wintypes.DWORD(1024)
        buf = ctypes.create_unicode_buffer(size.value)
        if kernel32.QueryFullProcessImageNameW(handle, 0, buf, ctypes.byref(size)):
            return buf.value
        return ""
    finally:
        kernel32.CloseHandle(handle)


def _in_folder(user32, hwnd):
    """Was this window's program started from the WoW folder chosen in Settings?"""
    import ctypes
    from ctypes import wintypes
    if not _folder[0]:
        return False
    pid = wintypes.DWORD(0)
    user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
    pid = pid.value
    if pid not in _pids:
        path = os.path.normcase(os.path.realpath(_exe_path(pid))) if pid else ""
        root = os.path.normcase(os.path.realpath(_folder[0])) + os.sep
        if len(_pids) > 500:
            _pids.clear()
        _pids[pid] = bool(path) and path.startswith(root) and os.path.basename(path) in WOW_EXES
    return _pids[pid]


def _wow_window():
    """Handle of the visible WoW window: found by its title, or (when a WoW
    folder is set in Settings) by its program being in that folder."""
    if sys.platform != "win32":
        return None
    import ctypes
    from ctypes import wintypes

    user32 = _user32()
    found = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def callback(hwnd, _):
        if not user32.IsWindowVisible(hwnd):
            return True
        length = user32.GetWindowTextLengthW(hwnd)
        buf = ctypes.create_unicode_buffer(length + 1)
        user32.GetWindowTextW(hwnd, buf, length + 1)
        if buf.value in WOW_TITLES or (_folder[0] and _in_folder(user32, hwnd)):
            found.append(hwnd)
            return False
        return True

    user32.EnumWindows(callback, 0)
    return found[0] if found else None


def wow_area():
    """Screen rectangle (left, top, right, bottom) of the WoW window's game
    area, or None if WoW isn't open or is minimised. Off Windows: "any"."""
    if sys.platform != "win32":
        return "any"
    import ctypes
    from ctypes import wintypes

    hwnd = _wow_window()
    if not hwnd:
        return None
    user32 = _user32()
    if user32.IsIconic(hwnd):
        return None
    # measure in real pixels, the same units the screen capture uses
    try:
        old_ctx = user32.SetThreadDpiAwarenessContext(ctypes.c_void_p(-4))
    except AttributeError:
        old_ctx = None
    try:
        return _client_rect(user32, hwnd)
    finally:
        if old_ctx:
            user32.SetThreadDpiAwarenessContext(ctypes.c_void_p(old_ctx))


def _client_rect(user32, hwnd):
    import ctypes
    from ctypes import wintypes

    rect = wintypes.RECT()
    if not user32.GetClientRect(hwnd, ctypes.byref(rect)):
        return None
    origin = wintypes.POINT(0, 0)
    user32.ClientToScreen(hwnd, ctypes.byref(origin))
    if rect.right <= 0 or rect.bottom <= 0:
        return None
    return (origin.x, origin.y, origin.x + rect.right, origin.y + rect.bottom)


_front_cache = {"hwnd": None}


def wow_in_front() -> bool:
    """True when the WoW window is the one in front (has the keyboard)."""
    if sys.platform != "win32":
        return True
    user32 = _user32()
    hwnd = _front_cache["hwnd"]
    if not hwnd or not user32.IsWindow(hwnd):
        hwnd = _front_cache["hwnd"] = _wow_window()
    return bool(hwnd) and user32.GetForegroundWindow() == hwnd


def focus_wow() -> bool:
    """Bring the WoW window to the front. True if it was found."""
    hwnd = _wow_window()
    if not hwnd:
        return False
    user32 = _user32()
    if user32.IsIconic(hwnd):
        user32.ShowWindow(hwnd, 9)  # SW_RESTORE
    return bool(user32.SetForegroundWindow(hwnd))


def copy_text(text: str) -> bool:
    """Put text on the Windows clipboard."""
    if sys.platform != "win32":
        return False
    import ctypes
    from ctypes import wintypes

    kernel32 = ctypes.windll.kernel32
    user32 = _user32()
    kernel32.GlobalAlloc.restype = wintypes.HGLOBAL
    kernel32.GlobalAlloc.argtypes = [wintypes.UINT, ctypes.c_size_t]
    kernel32.GlobalLock.restype = wintypes.LPVOID
    kernel32.GlobalLock.argtypes = [wintypes.HGLOBAL]
    kernel32.GlobalUnlock.argtypes = [wintypes.HGLOBAL]
    user32.SetClipboardData.argtypes = [wintypes.UINT, wintypes.HANDLE]
    user32.SetClipboardData.restype = wintypes.HANDLE

    data = (text + "\0").encode("utf-16-le")
    for _ in range(5):
        if user32.OpenClipboard(None):
            break
        kernel32.Sleep(20)
    else:
        return False
    try:
        user32.EmptyClipboard()
        handle = kernel32.GlobalAlloc(0x0002, len(data))  # GMEM_MOVEABLE
        if not handle:
            return False
        ptr = kernel32.GlobalLock(handle)
        ctypes.memmove(ptr, data, len(data))
        kernel32.GlobalUnlock(handle)
        return bool(user32.SetClipboardData(13, handle))  # CF_UNICODETEXT
    finally:
        user32.CloseClipboard()


def flash_window(title: str) -> None:
    """Flash our own taskbar button until the window is focused."""
    if sys.platform != "win32":
        return
    import ctypes
    from ctypes import wintypes

    class FLASHWINFO(ctypes.Structure):
        _fields_ = [("cbSize", wintypes.UINT), ("hwnd", wintypes.HWND),
                    ("dwFlags", wintypes.DWORD), ("uCount", wintypes.UINT),
                    ("dwTimeout", wintypes.DWORD)]

    user32 = _user32()
    hwnd = user32.FindWindowW(None, title)
    if not hwnd or user32.GetForegroundWindow() == hwnd:
        return
    info = FLASHWINFO(ctypes.sizeof(FLASHWINFO), hwnd, 0x2 | 0xC, 0, 0)  # TRAY | TIMERNOFG
    user32.FlashWindowEx(ctypes.byref(info))


def windows_language() -> str | None:
    """Two-letter code of the Windows display language, e.g. 'tr'."""
    if sys.platform != "win32":
        return None
    try:
        import ctypes
        langid = ctypes.windll.kernel32.GetUserDefaultUILanguage()
    except Exception:
        return None
    primary = langid & 0x3FF
    sub = langid >> 10
    table = {0x1F: "tr", 0x09: "en", 0x0A: "es", 0x16: "pt", 0x0C: "fr", 0x07: "de",
             0x10: "it", 0x19: "ru", 0x22: "uk", 0x15: "pl", 0x13: "nl", 0x1D: "sv",
             0x18: "ro", 0x05: "cs", 0x0E: "hu", 0x08: "el", 0x01: "ar", 0x12: "ko",
             0x11: "ja"}
    if primary == 0x04:
        return "zh-TW" if sub in (0x01, 0x03, 0x05) else "zh-CN"
    return table.get(primary)


# ---------------------------------------------------------------------------
# API keys at rest: Windows DPAPI, tied to the current Windows user
# ---------------------------------------------------------------------------

_ENTROPY = b"InimWhisper/keys/v1"
PROTECTED_PREFIX = "dpapi:"


def _blob(data: bytes):
    import ctypes
    from ctypes import wintypes

    class BLOB(ctypes.Structure):
        _fields_ = [("cbData", wintypes.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]

    buf = ctypes.create_string_buffer(data, len(data))
    return BLOB(len(data), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char))), buf, BLOB


def _dpapi(data: bytes, protect: bool) -> bytes:
    import ctypes

    crypt32 = ctypes.windll.crypt32
    kernel32 = ctypes.windll.kernel32
    inp, _keep1, BLOB = _blob(data)
    ent, _keep2, _ = _blob(_ENTROPY)
    out = BLOB()
    fn = crypt32.CryptProtectData if protect else crypt32.CryptUnprotectData
    ok = fn(ctypes.byref(inp), None, ctypes.byref(ent), None, None, 0x1, ctypes.byref(out))
    if not ok:
        raise OSError("DPAPI call failed")
    try:
        return ctypes.string_at(out.pbData, out.cbData)
    finally:
        kernel32.LocalFree(out.pbData)


def protect(text: str) -> str:
    """Encrypt a secret for this Windows user. Off Windows it is kept as is."""
    if not text or sys.platform != "win32" or text.startswith(PROTECTED_PREFIX):
        return text
    import base64
    try:
        return PROTECTED_PREFIX + base64.b64encode(_dpapi(text.encode("utf-8"), True)).decode()
    except OSError:
        return text


def unprotect(text: str) -> str:
    """Decrypt a secret saved by protect(). Returns "" if it can't (for
    example config.json was copied from another PC or user)."""
    if not isinstance(text, str) or not text.startswith(PROTECTED_PREFIX):
        return text
    if sys.platform != "win32":
        return ""
    import base64
    try:
        return _dpapi(base64.b64decode(text[len(PROTECTED_PREFIX):]), False).decode("utf-8")
    except (OSError, ValueError):
        return ""


# ---------------------------------------------------------------------------
# Where the translation box goes, and how the strip reader captures
# ---------------------------------------------------------------------------

def wow_screen_area():
    """WoW's window on the screen, for placing the translation box."""
    return wow_area()


capture = None   # Windows: the reader uses mss on the WoW window's rectangle


def screen_access() -> bool:
    return True   # Windows has no screen-capture permission


def ask_screen_access() -> None:
    pass


def open_screen_settings() -> bool:
    return False


# On a Mac the same names come from macutil.py.
if sys.platform == "darwin":
    from macutil import (PROTECTED_PREFIX, ask_screen_access, capture, copy_text,  # noqa: F401,E402
                         flash_window, focus_wow, open_screen_settings, protect, screen_access,
                         set_wow_folder, unprotect, windows_language, wow_area, wow_in_front,
                         wow_screen_area)
