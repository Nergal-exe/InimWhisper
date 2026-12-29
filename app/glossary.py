"""The game glossary: which words stay as they are when a line is translated.

It is the built-in list (gameterms.py) plus what the player changed: terms
added, edited, switched off or deleted. Only those changes are saved, in
glossary.json, so a newer built-in list still reaches a player who edited it.

Before a line goes to an engine, protect() swaps the terms for [1], [2]...,
which engines leave alone; restore() puts them back in the game's spelling.
Nothing here reads the game: the list is part of the app, or a file the
player picked with "Import".
"""

from __future__ import annotations

import csv
import io
import json
import os
import re

from gameterms import AS_WRITTEN, GAME_TERMS, NOTES, OFF

CUSTOM = "custom"              # category of the player's own terms
CATEGORIES = (*GAME_TERMS, CUSTOM)
MAX_TERM = 60                  # characters in one term
MAX_NOTE = 80
MAX_CATEGORY = 30
MAX_TERMS = 20000              # the player's own terms
MAX_FILE = 8 * 1024 * 1024     # bytes in an imported file
MAX_KEPT = 20                  # terms protected in one line

_QUOTES = str.maketrans({"’": "'", "‘": "'", "`": "'", "´": "'", "İ": "i", "ı": "i"})


def norm(text: str) -> str:
    """The form terms are compared in: no capitals, plain apostrophes, "-" and
    ": " as spaces ("Power Word: Shield" = "power word shield")."""
    text = text.translate(_QUOTES).lower().replace("-", " ")
    if ":" in text:
        text = re.sub(r":(?=\s|$)", " ", text)
    return " ".join(text.split())


# ---------------------------------------------------------------------------
# Terms
# ---------------------------------------------------------------------------

def clean_text(value, limit):
    """One line of printable text without the characters that mean something
    else to WoW or to protect(); "" if nothing is left."""
    if not isinstance(value, str):
        return ""
    value = "".join(ch if ch.isprintable() else " " for ch in value)
    return " ".join(re.sub(r"[\[\]|]", " ", value).split())[:limit].strip()


def make_term(term, category=CUSTOM, on=True, cased=False, note="", key=None) -> dict | None:
    """A checked term, or None. `cased`: protect it only when it is written
    the way it is here (for words that are also everyday words)."""
    term = clean_text(term, MAX_TERM)
    if not norm(term):
        return None
    out = {"term": term, "category": clean_text(category, MAX_CATEGORY) or CUSTOM,
           "on": bool(on), "cased": bool(cased), "note": clean_text(note, MAX_NOTE)}
    if key:
        out["key"] = key       # a built-in term, whatever it is called now
    return out


def builtin() -> list[dict]:
    """A fresh copy of the built-in list."""
    return [{"term": t, "category": cat, "on": t not in OFF, "cased": t in AS_WRITTEN,
             "note": NOTES.get(t, ""), "key": norm(t)}
            for cat, words in GAME_TERMS.items() for t in words]


FIELDS = ("term", "category", "on", "cased", "note")


class Glossary:
    def __init__(self, data=None):
        self.on = True
        self.terms: list[dict] = builtin()
        self._index = None
        if data is not None:
            self.load(data)

    # ---- the whole list, as the settings page shows it -------------------

    def view(self) -> dict:
        return {"on": self.on, "terms": [dict(t) for t in self.terms], "categories": list(CATEGORIES)}

    def replace(self, data) -> bool:
        """Take over a list from the settings page. False if it isn't one."""
        if not isinstance(data, dict) or not isinstance(data.get("terms"), list):
            return False
        known = {t["key"] for t in builtin()}
        out, seen, keys, own = [], set(), set(), 0
        for raw in data["terms"]:
            if not isinstance(raw, dict):
                continue
            key = raw.get("key") if isinstance(raw.get("key"), str) else None
            if key not in known or key in keys:
                key = None
            t = make_term(raw.get("term"), raw.get("category"), raw.get("on", True) is not False,
                          raw.get("cased") is True, raw.get("note"), key)
            if not t or norm(t["term"]) in seen:
                continue
            if not key:
                own += 1
                if own > MAX_TERMS:
                    continue
            seen.add(norm(t["term"]))
            if key:
                keys.add(key)
            out.append(t)
        self.on = data.get("on", True) is not False
        self.terms = out
        self._index = None
        return True

    # ---- what is saved: only the player's changes ------------------------

    def dump(self) -> dict:
        changed, own, now = {}, [], {t["key"]: t for t in self.terms if "key" in t}
        deleted = []
        for old in builtin():
            t = now.get(old["key"])
            if t is None:
                deleted.append(old["key"])
                continue
            diff = {f: t[f] for f in FIELDS if t[f] != old[f]}
            if diff:
                changed[old["key"]] = diff
        for t in self.terms:
            if "key" not in t:
                own.append({f: t[f] for f in FIELDS})
        return {"version": 1, "on": self.on, "own": own, "changed": changed, "deleted": deleted}

    def load(self, data):
        """The opposite of dump(). Anything odd in the file is left out."""
        if not isinstance(data, dict):
            return
        changed = data.get("changed") if isinstance(data.get("changed"), dict) else {}
        deleted = {d for d in data.get("deleted") or [] if isinstance(d, str)} \
            if isinstance(data.get("deleted"), list) else set()
        own = [t for t in data.get("own") or [] if isinstance(t, dict)] if isinstance(data.get("own"), list) else []
        terms = []
        for t in builtin():
            if t["key"] in deleted:
                continue
            diff = changed.get(t["key"])
            if isinstance(diff, dict):
                t.update({f: diff[f] for f in FIELDS if f in diff})
            terms.append(t)
        # my own first: if a later version adds a term I already had, mine stays
        self.replace({"on": data.get("on", True), "terms": own + terms})

    def merge(self, terms) -> dict:
        """Add imported terms; one that is already here takes over the
        imported settings. Returns how many were added, changed and the same."""
        at = {norm(t["term"]): t for t in self.terms}
        own = sum("key" not in t for t in self.terms)
        count = {"added": 0, "changed": 0, "same": 0, "skipped": 0}
        for raw in terms:
            t = make_term(raw.get("term"), raw.get("category") or CUSTOM, raw.get("on", True),
                          raw.get("cased", False), raw.get("note", ""))
            if not t:
                count["skipped"] += 1
                continue
            have = at.get(norm(t["term"]))
            if have is None:
                if own >= MAX_TERMS:
                    count["skipped"] += 1
                    continue
                own += 1
                self.terms.append(t)
                at[norm(t["term"])] = t
                count["added"] += 1
                continue
            new = {f: t[f] for f in FIELDS if f in raw or f == "on"}
            if t["term"] == t["term"].lower():
                new.pop("term", None)       # "tank" in a plain list: keep the game's "Tank"
            if all(have[f] == v for f, v in new.items()):
                count["same"] += 1
            else:
                have.update(new)
                count["changed"] += 1
        self._index = None
        return count

    # ---- finding terms in a line -----------------------------------------

    def index(self):
        if self._index is None:
            self._index = Index(self.terms if self.on else ())
        return self._index


class Index:
    """Looks terms up by their first word, so a list of thousands costs no
    more per chat line than a short one."""

    def __init__(self, terms):
        self.terms = {}
        self.longest: dict[str, int] = {}      # first word -> longest term starting with it
        for t in terms:
            if isinstance(t, str):
                t = {"term": t.strip(), "cased": False, "on": True}
            key = norm(t["term"])
            if t["on"] and key and key not in self.terms:
                self.terms[key] = (t["term"], t["cased"])
                first = _first(key)
                self.longest[first] = max(self.longest.get(first, 0), len(key))

    def at(self, text, start, shouting):
        """The longest term that starts here: (end, the game's spelling)."""
        room = self.longest.get(norm(_first(text, start)))
        if room is None:
            return None
        # spaces and ":" may take more room in the text than in the key
        limit = min(len(text), start + room + 8)
        for end in range(limit, start, -1):
            if text[end - 1] in " \t\n:-" or (end < len(text) and (_is_word(text[end]) or text[end] == "]")):
                continue
            found = self.terms.get(norm(text[start:end]))
            if found and (not found[1] or (not shouting and _as_written(text, start, end, found[0]))):
                return end, found[0]
        return None


_WORD = re.compile(r"\w+")
_SENTENCE_END = tuple(".!?…:;¡¿\n")


def _first(text, start=0):
    """The first word of a term, or its first sign ("+1")."""
    word = _WORD.match(text, start)
    return word.group() if word else text[start]


def _is_word(ch):
    return ch.isalnum() or ch == "_"


def _as_written(text, start, end, term):
    """Is an everyday word meant as the game's word here? Yes if it has the
    game's capitals, and they aren't just the start of a sentence."""
    typed = " ".join(text[start:end].translate(_QUOTES_ONLY).split())
    if sum(ch.isupper() for ch in term) > 1:
        return typed == term or (" " not in term and typed == term.upper())
    if typed != term or term == term.lower():
        return typed == term
    before = text[:start].rstrip(" \t\"'“”«»()*-")
    return bool(before) and not before.endswith(_SENTENCE_END)


_QUOTES_ONLY = str.maketrans({"’": "'", "‘": "'", "`": "'", "´": "'"})
_PLACEHOLDER = re.compile(r"\[\s*(\d{1,2})\s*\]")
_BRACKETED = re.compile(r"\[(?!\s*\d{1,2}\s*\])[^\[\]\n]{1,80}\]")


def protect(text: str, terms) -> tuple[str, list[str]]:
    """Swap the glossary's words for [1], [2]... which engines leave alone.
    `terms` is a Glossary or a plain list of words. Returns the new text and
    the words in the game's spelling, in placeholder order."""
    if _PLACEHOLDER.search(text):
        return text, []
    found: list[str] = []

    def link(m):
        if len(found) >= MAX_KEPT:
            return m.group(0)
        found.append(m.group(0))
        return f"[{len(found)}]"
    # item, spell and quest names in [brackets] are links in the game
    text = _BRACKETED.sub(link, text)
    index = terms.index() if isinstance(terms, Glossary) else Index(terms or ())
    if not index.terms:
        return text, found
    letters = [ch for ch in text if ch.isalpha()]
    shouting = len(letters) >= 12 and not any(ch.islower() for ch in letters)
    out, i, n = [], 0, len(text)
    joined = False     # is there only a space between the last term and here?
    while i < n:
        ch = text[i]
        if ch.isspace() or (i and (_is_word(text[i - 1]) or text[i - 1] == "[")):
            out.append(ch)
            i += 1
            joined = joined and ch in " \t"
            continue
        hit = index.at(text, i, shouting)
        if hit and (joined or len(found) < MAX_KEPT):
            end, name = hit
            if joined:       # names next to each other ("Restoration Shaman") stay together
                while out[-1] in " \t":
                    out.pop()
                found[-1] += " " + name
            else:
                found.append(name)
                out.append(f"[{len(found)}]")
            i, joined = end, True
            continue
        out.append(ch)
        i += 1
        joined = False
    return "".join(out), found


def restore(text: str, found: list[str]) -> str | None:
    """Put the glossary's words back; None if an engine lost one."""
    if not found:
        return text
    seen = set()

    def back(m):
        i = int(m.group(1))
        if 1 <= i <= len(found):
            seen.add(i)
            return found[i - 1]
        return m.group(0)
    out = _PLACEHOLDER.sub(back, text)
    return out if len(seen) == len(found) else None


def only_terms(text: str) -> bool:
    """Is there nothing left to translate next to the placeholders?"""
    return not any(ch.isalpha() for ch in _PLACEHOLDER.sub("", text))


# ---------------------------------------------------------------------------
# Import and export
# ---------------------------------------------------------------------------

COLUMNS = ("term", "category", "enabled", "as_written", "note")
_NAMES = {      # column names, as _column() makes them
    "term": ("term", "terim", "word", "kelime", "name", "ad"),
    "category": ("category", "kategori"),
    "on": ("enabled", "on", "active", "protected", "açik", "acik", "etkin", "aktif", "korunuyor"),
    "cased": ("as_written", "cased", "case_sensitive", "match_case"),
    "note": ("note", "not", "notes", "açıklama"),
}
# Excel writes TRUE and FALSE in its own language
_YES = {"true", "1", "yes", "y", "on", "x", "evet", "açik", "acik", "doğru", "dogru", "wahr", "vrai", "verdadero"}
_NO = {"false", "0", "no", "n", "off", "hayir", "kapali", "yanliş", "yanlis", "falsch", "faux", "falso"}


class ImportProblem(Exception):
    """The file can't be used; the message is a key for the interface text."""


def export_terms(terms, fmt: str, separator: str = ",") -> str:
    rows = [make_term(t.get("term"), t.get("category"), t.get("on", True), t.get("cased"), t.get("note"))
            for t in terms if isinstance(t, dict)]
    rows = [t for t in rows if t]
    if fmt == "json":
        return json.dumps({"format": "InimWhisper glossary", "version": 1, "terms": [
            dict(zip(COLUMNS, (t["term"], t["category"], t["on"], t["cased"], t["note"]))) for t in rows]},
            ensure_ascii=False, indent=1) + "\n"
    out = io.StringIO()
    writer = csv.writer(out, delimiter=separator, lineterminator="\r\n")
    writer.writerow(COLUMNS)
    for t in rows:
        writer.writerow([_cell(t["term"]), _cell(t["category"]), str(t["on"]).lower(), str(t["cased"]).lower(),
                         _cell(t["note"])])
    return out.getvalue()


def _cell(text):
    # a spreadsheet would run "=..." as a formula and turn "+1" into 1
    return "'" + text if text[:1] in "=+-@" and text else text


def _uncell(text):
    return text[1:] if len(text) > 1 and text[0] == "'" and text[1] in "=+-@" else text


def _flag(value, default):
    if isinstance(value, bool):
        return value
    word = norm(str(value if value is not None else ""))     # "YANLIŞ" too
    return True if word in _YES else False if word in _NO else default


def _column(name):
    return norm(str(name)).replace(" ", "_")


def _row(fields: dict) -> dict:
    """One term from a file, with only the settings the file really has."""
    out = {}
    lower = {_column(k): v for k, v in fields.items() if k is not None}
    for name, aliases in _NAMES.items():
        for alias in aliases:
            if alias in lower and lower[alias] is not None:
                value = lower[alias]
                if name in ("on", "cased"):
                    if str(value).strip() != "":
                        out[name] = _flag(value, name == "on")
                elif isinstance(value, (str, int, float)) and str(value).strip():
                    out[name] = _uncell(str(value).strip())
                break
    return out


def read_file(path: str) -> list[dict]:
    """The terms in a JSON or CSV file the player picked."""
    try:
        if os.path.getsize(path) > MAX_FILE:
            raise ImportProblem("glImportTooBig")
        with open(path, "rb") as f:
            raw = f.read()
    except OSError:
        raise ImportProblem("glImportUnreadable") from None
    if raw[:2] in (b"\xff\xfe", b"\xfe\xff"):
        text = raw.decode("utf-16", "replace")
    else:
        try:
            text = raw.decode("utf-8-sig")
        except UnicodeDecodeError:       # saved by an older Excel on a Turkish Windows
            text = raw.decode("cp1254", "replace")
    json_like = path.lower().endswith(".json") or text.lstrip()[:1] in ("{", "[")
    rows = _read_json(text) if json_like else _read_csv(text)
    rows = [r for r in rows if r.get("term")]
    if not rows:
        raise ImportProblem("glImportEmpty")
    return rows


def _read_json(text):
    try:
        data = json.loads(text)
    except (ValueError, RecursionError):
        raise ImportProblem("glImportBadJson") from None
    if isinstance(data, dict):
        if isinstance(data.get("terms"), list):
            data = data["terms"]
        else:                            # {"Category": ["term", ...], ...}
            data = [{"term": t, "category": cat} for cat, words in data.items() if isinstance(words, list)
                    for t in words if isinstance(t, str)]
    if not isinstance(data, list):
        raise ImportProblem("glImportBadJson")
    return [_row({"term": t} if isinstance(t, str) else t) for t in data if isinstance(t, (str, dict))]


def _read_csv(text):
    lines = [ln for ln in text.splitlines() if ln.strip()]
    if not lines:
        return []
    separator = ","
    if lines[0].lower().startswith("sep=") and len(lines[0]) == 5:
        separator, lines = lines[0][4], lines[1:]
    elif lines:
        separator = max(";\t,", key=lines[0].count) if any(c in lines[0] for c in ";\t,") else ","
    try:
        rows = list(csv.reader(lines, delimiter=separator))
    except csv.Error:
        raise ImportProblem("glImportBadCsv") from None
    if not rows:
        return []
    head = [_column(c) for c in rows[0]]
    if any(c in _NAMES["term"] for c in head):
        return [_row(dict(zip(head, r))) for r in rows[1:]]
    if len(rows) == 1 or any(len(r) > 1 and len(r) != 2 for r in rows):
        # no header: every cell is a term ("tank, healer, ZG")
        return [_row({"term": c}) for r in rows for c in r]
    return [_row(dict(zip(("term", "category"), r))) for r in rows]
