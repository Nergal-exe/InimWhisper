"""Translation statistics, kept on this PC in stats.json.

Counts per day: messages received, translations done and failed, languages
seen, language pairs, and per engine the calls, failures and time taken.
Nothing here calls an engine: the numbers come from translations the app
makes anyway. Error texts are cleaned of anything that looks like a key.
"""

from __future__ import annotations

import collections
import datetime
import json
import os
import re
import threading
import time

KEEP_DAYS = 400
RECENT_ERRORS = 12
_SECRETISH = re.compile(r"(?i)(key|token|secret|auth[a-z]*|bearer|password)([=:\s]+)\S+|\b[A-Za-z0-9_\-]{24,}\b")


def clean_error(text) -> str:
    """An error message without anything that could be a key or token."""
    text = str(text or "")[:200]
    return _SECRETISH.sub(lambda m: (m.group(1) + m.group(2) + "…") if m.group(1) else "…", text)


def _day(ts=None) -> str:
    return datetime.date.fromtimestamp(ts if ts is not None else time.time()).isoformat()


def _empty_day():
    return {"recv": 0, "ok": 0, "fail": 0, "out": 0, "langs": {}, "pairs": {}, "engines": {}, "chosen": {}}


class Stats:
    def __init__(self, path: str | None):
        self.path = path
        self.lock = threading.RLock()
        self.days: dict[str, dict] = {}
        self.errors: collections.deque = collections.deque(maxlen=RECENT_ERRORS)
        self.last_translation = 0.0
        self.enabled = True
        self._dirty = False
        self._load()

    # ---- disk ---------------------------------------------------------

    def _load(self):
        if not self.path or not os.path.exists(self.path):
            return
        try:
            with open(self.path, encoding="utf-8") as f:
                data = json.load(f)
        except (OSError, ValueError):
            return
        days = data.get("days") if isinstance(data, dict) else None
        if not isinstance(days, dict):
            return
        for day, d in days.items():
            if isinstance(day, str) and len(day) == 10 and isinstance(d, dict):
                entry = _empty_day()
                for k in ("recv", "ok", "fail", "out"):
                    entry[k] = int(d.get(k) or 0) if isinstance(d.get(k), (int, float)) else 0
                for k in ("langs", "pairs", "chosen"):
                    if isinstance(d.get(k), dict):
                        entry[k] = {str(a)[:20]: int(b) for a, b in d[k].items() if isinstance(b, (int, float))}
                if isinstance(d.get("engines"), dict):
                    for eid, e in d["engines"].items():
                        if isinstance(e, dict):
                            entry["engines"][str(eid)[:30]] = {
                                k: float(e.get(k) or 0) if k == "ms" else int(e.get(k) or 0)
                                for k in ("n", "err", "ms")}
                self.days[day] = entry
        self._trim()

    def save(self, force=False):
        if not self.path:
            return
        with self.lock:
            if not (self._dirty or force):
                return
            self._dirty = False
            data = json.dumps({"version": 1, "days": self.days}, ensure_ascii=False)
        tmp = self.path + ".tmp"
        try:
            with open(tmp, "w", encoding="utf-8") as f:
                f.write(data)
            os.replace(tmp, self.path)
        except OSError:
            pass

    def _trim(self):
        cutoff = _day(time.time() - KEEP_DAYS * 86400)
        for day in [d for d in self.days if d < cutoff]:
            del self.days[day]

    def reset(self):
        with self.lock:
            self.days.clear()
            self.errors.clear()
            self.last_translation = 0.0
            self._dirty = True
        self.save(force=True)

    # ---- recording ------------------------------------------------------

    def _today(self):
        day = _day()
        entry = self.days.get(day)
        if entry is None:
            entry = self.days[day] = _empty_day()
            self._trim()
        self._dirty = True
        return entry

    def received(self):
        if not self.enabled:
            return
        with self.lock:
            self._today()["recv"] += 1

    def translation(self, source, target, ok, outgoing=False):
        """One finished translation of a message (incoming) or reply (outgoing)."""
        if not self.enabled:
            return
        with self.lock:
            d = self._today()
            d["ok" if ok else "fail"] += 1
            if outgoing and ok:
                d["out"] += 1
            if ok:
                self.last_translation = time.time()
                source, target = (source or "?")[:12], (target or "?")[:12]
                if not outgoing and source not in ("?", ""):
                    d["langs"][source] = d["langs"].get(source, 0) + 1
                pair = f"{source}>{target}"
                d["pairs"][pair] = d["pairs"].get(pair, 0) + 1

    def engine_call(self, engine_id, ok, ms, error=""):
        """One call to one engine (the translator reports each try)."""
        if not self.enabled:
            return
        with self.lock:
            e = self._today()["engines"].setdefault(str(engine_id)[:30], {"n": 0, "err": 0, "ms": 0.0})
            e["n"] += 1
            if ok:
                e["ms"] += float(ms)
            else:
                e["err"] += 1
                self.errors.append({"ts": time.time(), "engine": str(engine_id)[:30], "text": clean_error(error)})

    def failure(self, error):
        """A message no engine could translate."""
        if not self.enabled:
            return
        with self.lock:
            self.errors.append({"ts": time.time(), "engine": "", "text": clean_error(error)})

    def chosen(self, engine_id):
        if not self.enabled:
            return
        with self.lock:
            c = self._today()["chosen"]
            c[engine_id] = c.get(engine_id, 0) + 1

    # ---- reading --------------------------------------------------------

    def summary(self, period="day"):
        """Totals over a period: "day", "week", "month" or "all"."""
        span = {"day": 1, "week": 7, "month": 30}.get(period)
        first = _day(time.time() - (span - 1) * 86400) if span else ""
        out = _empty_day()
        total_ok = 0
        series = []
        with self.lock:
            for day in sorted(self.days):
                d = self.days[day]
                total_ok += d["ok"]
                if day < first:
                    continue
                series.append({"day": day, "recv": d["recv"], "ok": d["ok"], "fail": d["fail"]})
                for k in ("recv", "ok", "fail", "out"):
                    out[k] += d[k]
                for k in ("langs", "pairs", "chosen"):
                    for a, b in d[k].items():
                        out[k][a] = out[k].get(a, 0) + b
                for eid, e in d["engines"].items():
                    t = out["engines"].setdefault(eid, {"n": 0, "err": 0, "ms": 0.0})
                    for k in ("n", "err", "ms"):
                        t[k] += e[k]
            errors = list(self.errors)
            last = self.last_translation
        engines = []
        for eid, e in out["engines"].items():
            good = e["n"] - e["err"]
            engines.append({"id": eid, "calls": e["n"], "errors": e["err"],
                            "avg_ms": int(e["ms"] / good) if good else None,
                            "success": round(100 * good / e["n"]) if e["n"] else None,
                            "chosen": out["chosen"].get(eid, 0)})
        engines.sort(key=lambda x: -x["calls"])
        good_calls = sum(e["n"] - e["err"] for e in out["engines"].values())
        total_ms = sum(e["ms"] for e in out["engines"].values())
        return {
            "period": period if span or period == "all" else "day",
            "received": out["recv"], "translated": out["ok"] + 0, "failed": out["fail"],
            "replies": out["out"], "total_translated": total_ok,
            "languages": sorted(out["langs"].items(), key=lambda x: -x[1])[:12],
            "pairs": sorted(out["pairs"].items(), key=lambda x: -x[1])[:12],
            "tr_en": out["pairs"].get("tr>en", 0), "en_tr": out["pairs"].get("en>tr", 0),
            "engines": engines,
            "avg_ms": int(total_ms / good_calls) if good_calls else None,
            "series": series[-31:],
            "errors": errors[::-1],
            "last_translation": last,
        }
