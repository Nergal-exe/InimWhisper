"""WoW chat shorthand -> plain words, before a line goes to a classic machine
translation engine (Google, Lingva, MyMemory, LibreTranslate, DeepL).

Those engines translate "falta tanque y heal pra dg" far better once it reads
"falta tanque y healer para dungeon". AI engines (Gemini, Groq, Ollama...)
understand slang on their own, so they get the original line.
"""

from __future__ import annotations

import re

# per source language; "*" applies to every language
EXPAND = {
    "*": {
        "lf": "looking for", "lfg": "looking for group", "lfm": "looking for more",
        "wts": "selling", "wtb": "buying", "wtt": "trading", "pst": "whisper me",
        "inv": "invite", "brb": "be right back", "afk": "away", "ty": "thank you",
        "thx": "thanks", "np": "no problem", "gz": "congratulations", "grats": "congratulations",
        "oom": "out of mana", "omw": "on my way", "idk": "I don't know", "nvm": "never mind",
        "mb": "my bad", "pls": "please", "plz": "please", "rn": "right now", "ofc": "of course",
        "gtg": "got to go", "ppl": "people", "u": "you", "ur": "your",
        "dg": "dungeon", "dung": "dungeon", "ress": "resurrect", "rez": "resurrect",
    },
    "es": {"q": "que", "xq": "porque", "pq": "porque", "tb": "también", "tmb": "también",
           "dnd": "donde", "toy": "estoy", "pa": "para", "x": "por", "porfa": "por favor",
           "xfa": "por favor", "salu2": "saludos", "heal": "sanador", "pala": "paladín",
           "dk": "caballero de la muerte", "lock": "brujo", "tanquear": "hacer de tanque", "jaja": "(risas)",
           "jajaja": "(risas)"},
    "pt": {"vc": "você", "vcs": "vocês", "q": "que", "pq": "porque", "tb": "também",
           "tbm": "também", "n": "não", "nn": "não", "blz": "beleza", "vlw": "valeu",
           "obg": "obrigado", "pra": "para", "cmg": "comigo", "td": "tudo", "mt": "muito",
           "kkk": "(risos)", "kkkk": "(risos)", "rs": "(risos)", "heal": "curandeiro",
           "pala": "paladino"},
    "fr": {"stp": "s'il te plaît", "svp": "s'il vous plaît", "jsp": "je ne sais pas",
           "jsuis": "je suis", "tkt": "t'inquiète", "mdr": "(rires)", "dsl": "désolé",
           "bcp": "beaucoup", "pk": "pourquoi", "qqn": "quelqu'un", "heal": "soigneur"},
    "de": {"vllt": "vielleicht", "kp": "keine Ahnung", "bb": "bis bald", "nen": "einen",
           "grp": "Gruppe", "heal": "Heiler", "hdl": "hab dich lieb"},
    "ru": {"спс": "спасибо", "плз": "пожалуйста", "пж": "пожалуйста", "го": "пошли",
           "лвл": "уровень", "хил": "целитель", "хилер": "целитель", "дд": "бойцы", "пала": "паладин", "норм": "нормально",
           "щас": "сейчас", "чё": "что", "че": "что", "мб": "может быть", "хз": "не знаю"},
    "tr": {"slm": "selam", "mrb": "merhaba", "tmm": "tamam", "tm": "tamam", "nbr": "ne haber",
           "naber": "ne haber", "tşk": "teşekkürler", "tsk": "teşekkürler", "sğl": "sağ ol",
           "bi": "bir", "bişey": "bir şey", "bişi": "bir şey", "nolur": "ne olur",
           "napıyon": "ne yapıyorsun", "napıyorsun": "ne yapıyorsun", "nerdesin": "neredesin",
           "gelcem": "geleceğim", "gelicem": "geleceğim", "yapcam": "yapacağım",
           "yapıcam": "yapacağım", "kanka": "dostum", "knk": "dostum",
           "dk": "dakika", "sn": "saniye", "bb": "görüşürüz", "gg": "iyi oyundu",
           "eyv": "eyvallah", "eyw": "eyvallah", "hg": "hoş geldin", "hb": "hoş bulduk"},
}

_TOKEN = re.compile(r"[^\W\d_]+|\d+|\s+|.", re.UNICODE)


def expand(text: str, lang: str | None) -> str:
    """Replace whole-word shorthand with plain words (case-insensitive)."""
    table = dict(EXPAND["*"])
    if lang:
        table.update(EXPAND.get(lang.split("-")[0], {}))
    out = []
    for token in _TOKEN.findall(text):
        repl = table.get(token.lower())
        out.append(token if repl is None else repl)
    result = "".join(out)
    return re.sub(r"\s{2,}", " ", result).strip() or text
