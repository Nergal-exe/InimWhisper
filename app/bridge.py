"""Reads the coloured block strip the InimWhisper addon draws in the corner of
the WoW window, and turns it back into chat lines (protocol IWB1).

The layout must match addon/InimWhisper/Encoder.lua. This only takes
screenshots: it never reads the game's files or memory and never sends keys
or clicks to the game.
"""

from __future__ import annotations

import re
import threading
import time
from dataclasses import dataclass

import numpy as np

VERSION = 1
COLS = 64
ROWS = 8
BLOCKS = COLS * ROWS
HEADER_BLOCKS = 25
MAX_BYTES = ((BLOCKS - HEADER_BLOCKS - 2) * 3) // 2
CHECK_MOD = 4093

_cols = np.arange(BLOCKS) % COLS
_rows = np.arange(BLOCKS) // COLS

MAGENTA = (255, 0, 255)
GREEN = (0, 255, 0)


# ---------------------------------------------------------------------------
# Python twin of the Lua encoder (used by tests and the demo)
# ---------------------------------------------------------------------------

def checksum(data: bytes) -> tuple[int, int]:
    a = b = 0
    for byte in data:
        a = (a + byte) % CHECK_MOD
        b = (b + a) % CHECK_MOD
    return a, b


def truncate_utf8(data: bytes, max_bytes: int) -> bytes:
    if len(data) <= max_bytes:
        return data
    cut = max_bytes
    while cut > 0 and 128 <= data[cut] < 192:
        cut -= 1
    return data[:cut]


def encode(seq: int, payload: str) -> list[tuple[int, int, int]]:
    data = truncate_utf8(payload.encode("utf-8"), MAX_BYTES)
    blocks: list[tuple[int, int, int]] = [MAGENTA, GREEN, MAGENTA, GREEN]
    blocks += [(k * 17,) * 3 for k in range(16)]

    def put12(v):
        v %= 4096
        blocks.append(((v >> 8) * 17, ((v >> 4) & 15) * 17, (v & 15) * 17))

    a, b = checksum(data)
    for v in (VERSION, seq, len(data), a, b):
        put12(v)
    nib = []
    for byte in data:
        nib += [byte >> 4, byte & 15]
    n = 0
    while len(blocks) < BLOCKS - 2:
        r, g, bl = (nib[n] if n < len(nib) else 0, nib[n + 1] if n + 1 < len(nib) else 0,
                    nib[n + 2] if n + 2 < len(nib) else 0)
        blocks.append((r * 17, g * 17, bl * 17))
        n += 3
    blocks += [GREEN, MAGENTA]
    return blocks


def render(blocks, block_px: float = 3.0, background=(30, 30, 40), pad: int = 20,
           size=None, origin=(0, 0)) -> np.ndarray:
    """Draw blocks into an RGB image (for tests and the demo)."""
    w = int(COLS * block_px) + 2 * pad
    h = int(ROWS * block_px) + 2 * pad
    if size:
        w, h = size
    img = np.empty((h, w, 3), np.uint8)
    img[:] = background
    ox, oy = origin[0] + pad, origin[1] + pad
    for i, colour in enumerate(blocks):
        x0 = int(round(ox + (i % COLS) * block_px))
        y0 = int(round(oy + (i // COLS) * block_px))
        x1 = int(round(ox + (i % COLS + 1) * block_px))
        y1 = int(round(oy + (i // COLS + 1) * block_px))
        img[y0:y1, x0:x1] = colour
    return img


# ---------------------------------------------------------------------------
# Finding and decoding the strip in a screenshot
# ---------------------------------------------------------------------------

def _runs(mask_row):
    padded = np.concatenate(([False], mask_row, [False]))
    edges = np.flatnonzero(padded[1:] != padded[:-1])
    starts, ends = edges[0::2], edges[1::2]
    return starts, ends - starts


def _masks(img):
    r = img[:, :, 0].astype(np.int16)
    g = img[:, :, 1].astype(np.int16)
    b = img[:, :, 2].astype(np.int16)
    # loose enough for a Mac's wide-gamut screen, where pure green comes out as
    # about (117, 251, 63) and magenta as (234, 51, 246)
    magenta = (r > 180) & (b > 180) & (g < 110) & (np.minimum(r, b) - g > 110)
    green = (g > 180) & (r < 150) & (b < 130) & (g - np.maximum(r, b) > 90)
    return magenta, green


def _gap(size):
    """How many mixed pixels may lie between two blocks: when the game's
    picture is scaled up (a 3840-pixel game on a 6016-pixel Mac screen) the
    edge between magenta and green comes out greyish, neither of the two."""
    return max(1, min(4, int(round(size * 0.35))))


def _measure(magenta, green, x, y, size):
    """Use the green+magenta end marker (bottom-right) to get the exact block
    width and height (blocks can be e.g. 3.4 pixels wide)."""
    h, w = magenta.shape
    yc = int(y + (ROWS - 0.5) * size)
    if yc >= h:
        return None
    lo = int(x + (COLS - 2) * size * 0.85)
    hi = min(w, int(x + COLS * size * 1.15) + 2)
    starts, lengths = _runs(magenta[yc, lo:hi])
    for start, length in zip(starts, lengths):
        start += lo
        if start > 0 and green[yc, max(0, start - 1 - _gap(size)):start].any() and size * 0.5 - 1 <= length <= size * 1.5 + 1:
            end_x = start + length
            break
    else:
        return None
    sx = (end_x - x) / COLS
    xc = int(start + length / 2)
    end_y = yc
    while end_y < h and magenta[end_y, xc]:
        end_y += 1
    sy = (end_y - y) / ROWS
    return sx, sy


def find_grid(img, notes=None):
    """Find the strip in an H x W x 3 RGB image -> (x0, y0, bw, bh) or None.
    notes: a list to get, for the connection check, why places that looked
    like the strip's start weren't it."""
    magenta, green = _masks(img)
    rows = np.flatnonzero(magenta.any(axis=1))
    width = img.shape[1]
    for y in rows[:4000]:
        starts, lengths = _runs(magenta[y])
        for x, w in zip(starts, lengths):
            if w < 2 or w > 60:
                continue
            pos = x + w
            ok = True
            for want_green in (True, False, True):
                row = green[y] if want_green else magenta[y]
                for _ in range(_gap(w)):
                    if pos < width and not row[pos]:
                        pos += 1
                if pos >= width or not row[pos]:
                    ok = False
                    break
                end = pos
                while end < width and row[end]:
                    end += 1
                if not (w * 0.5 - 1 <= end - pos <= w * 1.5 + 1):
                    ok = False
                    break
                pos = end
            if not ok:
                continue
            size = (pos - x) / 4.0
            if size < 2:
                continue
            measured = _measure(magenta, green, x, y, size)
            if not measured:
                if notes is not None and len(notes) < 5:
                    notes.append({"start": [int(x), int(y)], "block": round(size, 2), "why": "no end marker"})
                continue
            sx, sy = measured
            values = _sample(img, x, y, sx, sy)
            if not _calibration_ok(values):
                if notes is not None and len(notes) < 5:
                    notes.append({"start": [int(x), int(y)], "block": [round(sx, 2), round(sy, 2)],
                                  "why": "grey blocks unreadable",
                                  "greys": None if values is None else values[4:20].tolist()})
                continue
            return float(x), float(y), sx, sy
    return None


def _sample(img, x0, y0, sx, sy):
    """The colour of every block: its middle pixel, or for blocks of 5 pixels
    and more the average of a few pixels around the middle (a Mac may scale
    the game's picture up, which blurs and speckles the edges)."""
    xs = (x0 + (_cols + 0.5) * sx).astype(int)
    ys = (y0 + (_rows + 0.5) * sy).astype(int)
    if xs.max() >= img.shape[1] or ys.max() >= img.shape[0] or xs.min() < 0 or ys.min() < 0:
        return None
    if min(sx, sy) < 5:
        return img[ys, xs, :3].astype(np.int16)
    dx, dy = max(1, int(sx * 0.2)), max(1, int(sy * 0.2))
    total = np.zeros((BLOCKS, 3), dtype=np.int32)
    for oy in (-dy, 0, dy):
        for ox in (-dx, 0, dx):
            total += img[np.clip(ys + oy, 0, img.shape[0] - 1), np.clip(xs + ox, 0, img.shape[1] - 1), :3]
    return np.rint(total / 9).astype(np.int16)


def _calibration_ok(values):
    if values is None:
        return False
    cal = values[4:20].mean(axis=1)
    return cal[15] - cal[0] > 100 and bool(np.all(np.diff(cal) >= -6))


# Colour spaces. A Mac with a wide-gamut screen may hand over the WoW window's
# pixels converted between sRGB and Display P3; grey stays grey, but the
# coloured data blocks move a little. The checksum tells which one is right.
_P3_TO_SRGB = np.array([[1.2249, -0.2247, 0.0], [-0.0420, 1.0419, 0.0], [-0.0197, -0.0786, 1.0979]])
_SRGB_TO_P3 = np.linalg.inv(_P3_TO_SRGB)
_SPACES = [None, _P3_TO_SRGB, _SRGB_TO_P3]
_last_space = [0]


def _to_linear(v):
    v = np.clip(v / 255.0, 0, 1)
    return np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


def _from_linear(v):
    v = np.clip(v, 0, 1)
    return 255.0 * np.where(v <= 0.0031308, v * 12.92, 1.055 * v ** (1 / 2.4) - 0.055)


def convert(values, matrix):
    """Block colours moved from one colour space to another (see _SPACES)."""
    if matrix is None:
        return values
    return np.rint(_from_linear(_to_linear(values.astype(float)) @ matrix.T)).astype(np.int16)


def decode_values(values):
    """Decode sampled block colours -> (seq, text) or None."""
    if values is None:
        return None
    f = values[0:4]
    mag, grn = _masks(f[None])
    if not (mag[0, 0] and grn[0, 1] and mag[0, 2] and grn[0, 3]):
        return None
    if not _calibration_ok(values):
        return None
    first = _last_space[0]
    for i in [first] + [k for k in range(len(_SPACES)) if k != first]:
        result = _decode(convert(values, _SPACES[i]))
        if result:
            _last_space[0] = i
            return result
    return None


def _decode(values):
    cal = values[4:20]
    diff = np.abs(values[:, :, None] - cal.T[None, :, :])
    nib = diff.argmin(axis=2)

    def read12(i):
        return int(nib[i, 0]) * 256 + int(nib[i, 1]) * 16 + int(nib[i, 2])

    version, seq, length, sum_a, sum_b = (read12(i) for i in range(20, 25))
    if version != VERSION or length > MAX_BYTES:
        return None
    stream = nib[HEADER_BLOCKS:BLOCKS - 2].reshape(-1)
    pairs = stream[: length * 2].reshape(-1, 2)
    data = bytes((pairs[:, 0] * 16 + pairs[:, 1]).astype(np.uint8).tolist())
    if checksum(data) != (sum_a, sum_b):
        return None
    return seq, data.decode("utf-8", errors="replace")


def decode(img, x0, y0, sx, sy):
    return decode_values(_sample(img, x0, y0, sx, sy))


# ---------------------------------------------------------------------------
# Payloads
# ---------------------------------------------------------------------------

@dataclass
class Hello:
    version: str
    locale: str
    player: str
    realm: str


@dataclass
class ChatLine:
    chat_type: str      # say, yell, whisper, party, raid, guild, officer, instance, channel
    label: str          # "Whisper", "Trade", "General"...
    channel_number: str  # "2" for /2 channels, else ""
    sender: str         # the other player (for outgoing whispers: who it went to)
    player_class: str   # "MAGE"... or ""
    flags: str          # O outgoing, B battle.net, L leader, W raid warning, M mentions me
    text: str

    @property
    def outgoing(self) -> bool:
        return "O" in self.flags

    @property
    def bnet(self) -> bool:
        return "B" in self.flags

    @property
    def mentions_me(self) -> bool:
        return "M" in self.flags


@dataclass
class ChooseEngine:
    """The addon asked for another translation engine: an engine id, or
    "next" / "prev" (the next one in the list), and maybe a model."""
    engine: str
    model: str = ""


@dataclass
class DeleteConversation:
    """The addon window deleted a conversation: forget its history here too."""
    conv: str


@dataclass
class TranslateRequest:
    """Text I typed in the addon window, to translate and put on the clipboard."""
    id: int
    conv: str       # "w:Name"
    lang: str       # language code, or "auto": the language this person writes in
    text: str


@dataclass
class WindowPlace:
    """Where the addon window is, as parts of the game area (0..1 from the top-left)."""
    shown: bool
    x: float
    y: float
    w: float
    h: float
    conv: str
    box: float = 0.0   # width of the translation box, as a part of the game area (0 = default)
    text: int = 100    # text size of the box, in percent


CHAT_TYPES = {"say", "yell", "whisper", "party", "raid", "guild", "officer", "instance",
              "channel"}


def parse_payload(text: str):
    """Turn a decoded payload into Hello, ChatLine or None (unknown/invalid)."""
    parts = text.split("\t")
    kind = parts[0] if parts else ""
    if kind == "H" and len(parts) >= 5:
        return Hello(*parts[1:5])
    if kind == "M" and len(parts) >= 8:
        chat_type = parts[1]
        if chat_type not in CHAT_TYPES:
            return None
        # the message text is the last field and may (in theory) hold tabs
        return ChatLine(chat_type, parts[2], parts[3] if parts[3].isdigit() else "",
                        parts[4], parts[5].upper() if parts[5].isalpha() else "",
                        "".join(c for c in parts[6] if c in "OBLWM"), "\t".join(parts[7:]))
    if kind == "T" and len(parts) >= 5:
        req_id, conv, lang = parts[1], parts[2], parts[3]
        text = "\t".join(parts[4:]).strip()
        if not (req_id.isdigit() and len(req_id) <= 4 and _conv_ok(conv) and text):
            return None
        if lang != "auto" and not LANG_CODE.match(lang):
            return None
        return TranslateRequest(int(req_id), conv, lang, text[:600])
    if kind == "E" and len(parts) >= 2:
        engine = parts[1].strip().lower()
        model = parts[2].strip() if len(parts) > 2 else ""
        if not re.fullmatch(r"[a-z]{2,20}", engine) or len(model) > 100 or not model.isprintable():
            return None
        return ChooseEngine(engine, model)
    if kind == "D" and len(parts) >= 2:
        return DeleteConversation(parts[1]) if _conv_ok(parts[1]) else None
    if kind == "P" and len(parts) >= 6:
        try:
            x, y, w, h = (min(max(float(v), 0.0), 1.0) for v in parts[2:6])
        except ValueError:
            return None
        conv = parts[6] if len(parts) > 6 and _conv_ok(parts[6]) else ""
        box, size = 0.0, 100
        try:
            if len(parts) > 7 and parts[7]:
                box = min(max(float(parts[7]), 0.0), 0.6)
            if len(parts) > 8 and parts[8].isdigit():
                size = min(max(int(parts[8]), 70), 180)
        except ValueError:
            pass
        return WindowPlace(parts[1] == "1", x, y, w, h, conv, box, size)
    return None


LANG_CODE = re.compile(r"^[a-z]{2}(-[A-Z]{2})?$")


def _conv_ok(conv: str) -> bool:
    return conv[:2] in ("w:", "g:", "c:") and 2 < len(conv) <= 64 and conv.isprintable()


class BridgeReader(threading.Thread):
    """Watches the screen; calls on_payload(obj) for each new line and
    on_status(str) when the connection changes:
    "searching" - the strip hasn't been found yet (or WoW was closed),
    "nowow"     - no WoW window for a while (closed, or not recognised: the
                  WoW folder can be set in Settings),
    "connected" - the strip is on screen,
    "idle"      - the strip was found and is now hidden (the addon hides it
                  when there is nothing to send); we keep watching that spot,
    "nostrip"   - WoW is open but no strip has been seen for a while (the
                  addon is off, or WoW runs in exclusive fullscreen),
    "lost"      - the strip was there before and can't be found now (the UI
                  scale or resolution changed, or something covers it).

    game_area() tells where the WoW window is: a (left, top, right, bottom)
    rectangle, None when WoW isn't open, or "any" when we can't tell. Only
    the WoW window is captured, and a strip outside it is ignored, so another
    window (a web page, a video) can't feed the app fake chat lines."""

    POLL_SECONDS = 1 / 50
    SEARCH_SECONDS = 1.0
    CHECK_SECONDS = 3.0
    LOST_AFTER_SECONDS = 2.5
    HINT_AFTER_SECONDS = 20.0   # WoW open but no strip: say why it might be
    MAX_LINES_PER_SECOND = 10   # the addon sends at most ~7

    def __init__(self, on_payload, on_status, game_area=None, capture=None):
        super().__init__(daemon=True, name="bridge")
        self.on_payload = on_payload
        self.on_status = on_status
        self.game_area = game_area or (lambda: "any")
        self.capture = capture   # None: mss (the screen); a Mac passes its WoW window capture
        self.stop_flag = threading.Event()

    def stop(self):
        self.stop_flag.set()

    @staticmethod
    def _regions(sct, area):
        if area == "any":
            return list(sct.monitors[1:])
        whole = sct.monitors[0]
        left, top = max(area[0], whole["left"]), max(area[1], whole["top"])
        right = min(area[2], whole["left"] + whole["width"])
        bottom = min(area[3], whole["top"] + whole["height"])
        if right - left < 8 or bottom - top < 8:
            return []
        return [{"left": left, "top": top, "width": right - left, "height": bottom - top}]

    def _search(self, sct, area):
        for region in self._regions(sct, area):
            try:
                shot = np.asarray(sct.grab(region))[:, :, [2, 1, 0]]
            except Exception:
                continue
            found = find_grid(shot)
            if found:
                x, y, sx, sy = found
                return (region["left"] + x, region["top"] + y, sx, sy)
        return None

    @staticmethod
    def inside(lock, area, slack=2):
        if area == "any":
            return True
        x, y, sx, sy = lock
        return (x >= area[0] - slack and y >= area[1] - slack
                and x + COLS * sx <= area[2] + slack and y + ROWS * sy <= area[3] + slack)

    def run(self):
        if self.capture is not None:
            source = self.capture() if callable(self.capture) else self.capture
        else:
            import mss
            source = mss.mss()

        lock = None
        last_seq = None
        last_good = 0.0
        last_check = 0.0
        recent: list[float] = []
        status = None
        search_since = None
        missing_since = None
        ever_found = False

        def set_status(s):
            nonlocal status
            if s != status:
                status = s
                self.on_status(s)

        with source as sct:
            while not self.stop_flag.is_set():
                if lock is None:
                    area = self.game_area()
                    if area is None:
                        search_since = None
                        missing_since = missing_since or time.time()
                    else:
                        missing_since = None
                        if search_since is None:
                            search_since = time.time()
                    if search_since and time.time() - search_since > self.HINT_AFTER_SECONDS:
                        set_status("lost" if ever_found else "nostrip")
                    elif missing_since and time.time() - missing_since > self.HINT_AFTER_SECONDS:
                        set_status("nowow")   # no WoW window: closed, or not recognised
                    elif status not in ("lost", "nostrip") or area is None:
                        set_status("searching")
                    lock = self._search(sct, area) if area is not None else None
                    if lock is None:
                        self.stop_flag.wait(self.SEARCH_SECONDS)
                        continue
                    search_since = None
                    ever_found = True
                    last_good = last_check = time.time()
                    set_status("connected")

                now = time.time()
                if now - last_check > self.CHECK_SECONDS:
                    # WoW closed, moved or resized? Find the strip again.
                    last_check = now
                    area = self.game_area()
                    if area is None or not self.inside(lock, area):
                        lock = None
                        continue
                    if now - last_good > self.LOST_AFTER_SECONDS:
                        moved = self._search(sct, area)   # e.g. the resolution changed
                        if moved:
                            lock = moved

                ax, ay, sx, sy = lock
                margin = 2
                region = {
                    "left": int(ax) - margin,
                    "top": int(ay) - margin,
                    "width": int(COLS * sx) + 2 * margin + 2,
                    "height": int(ROWS * sy) + 2 * margin + 2,
                }
                try:
                    shot = np.asarray(sct.grab(region))[:, :, [2, 1, 0]]
                    result = decode(shot, ax - region["left"], ay - region["top"], sx, sy)
                except Exception:
                    result = None
                now = time.time()
                if result:
                    last_good = now
                    set_status("connected")
                    seq, payload = result
                    if seq != last_seq:
                        last_seq = seq
                        recent = [t for t in recent if now - t < 1.0]
                        if len(recent) >= self.MAX_LINES_PER_SECOND:
                            continue   # faster than the addon can send: not ours
                        recent.append(now)
                        obj = parse_payload(payload)
                        if obj is not None:
                            try:
                                self.on_payload(obj)
                            except Exception as exc:  # never let the UI kill the reader
                                print("bridge callback failed:", exc)
                elif now - last_good > self.LOST_AFTER_SECONDS:
                    set_status("idle")
                self.stop_flag.wait(self.POLL_SECONDS)
