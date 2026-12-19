"""Fast, offline language guess for short chat lines.

Used to skip lines already in your language (saves time and free quota) and
to give engines that need a source language (MyMemory) one to work with.
"""

from __future__ import annotations

import re
import unicodedata

LANGUAGES = {
    "tr": "Türkçe", "en": "English", "es": "Español", "pt": "Português", "fr": "Français",
    "de": "Deutsch", "it": "Italiano", "ru": "Русский", "uk": "Українська", "pl": "Polski",
    "nl": "Nederlands", "sv": "Svenska", "da": "Dansk", "nb": "Norsk", "fi": "Suomi",
    "ro": "Română", "cs": "Čeština", "hu": "Magyar", "bg": "Български", "el": "Ελληνικά",
    "az": "Azərbaycanca", "ar": "العربية", "zh-CN": "中文 (简体)", "zh-TW": "中文 (繁體)",
    "ko": "한국어", "ja": "日本語",
}

# Turkish names, for the Turkish interface
LANGUAGES_TR = {
    "tr": "Türkçe", "en": "İngilizce", "es": "İspanyolca", "pt": "Portekizce", "fr": "Fransızca",
    "de": "Almanca", "it": "İtalyanca", "ru": "Rusça", "uk": "Ukraynaca", "pl": "Lehçe",
    "nl": "Felemenkçe", "sv": "İsveççe", "da": "Danca", "nb": "Norveççe", "fi": "Fince",
    "ro": "Rumence", "cs": "Çekçe", "hu": "Macarca", "bg": "Bulgarca", "el": "Yunanca",
    "az": "Azerbaycan Türkçesi", "ar": "Arapça", "zh-CN": "Çince (Basit)",
    "zh-TW": "Çince (Geleneksel)", "ko": "Korece", "ja": "Japonca",
}

# WoW client locales (GetLocale) -> language codes
WOW_LOCALES = {
    "enUS": "en", "enGB": "en", "esES": "es", "esMX": "es", "ptBR": "pt", "ptPT": "pt",
    "frFR": "fr", "deDE": "de", "itIT": "it", "ruRU": "ru", "koKR": "ko",
    "zhCN": "zh-CN", "zhTW": "zh-TW", "trTR": "tr",
}

_STOPWORDS = {
    "en": "the a an and is are you i to of in for with lf lfg lfm need any anyone who where "
          "thanks thx ty hi hey yes no please pls plz wts wtb tank heal healer dps group raid "
          "what how can do does it this that my your me we they have has will just go got "
          "ok okay lol im dont cant u ur np gg inv sure one more run",
    "tr": "ve bir bu da de mi mı mu mü ne var yok kim nerede ben sen biz siz o ama çok "
          "için gibi daha evet hayır tamam tmm selam slm merhaba mrb teşekkürler sağol "
          "grup lazım arıyorum gel gelir misin musun kanka abi naber nbr iyi değil olur "
          "şimdi hadi ya bi bişey neden niye nasıl nasılsın iyiyim sağ ol lütfen "
          "geliyorum gidelim bekle beni bana sana seni hepsi birlikte zindana zindan "
          "teşekkür ederim görüşürüz kardeşim tank var mı",
    "es": "el la los las de que y en un una por para con no si alguien hay falta faltan "
          "busco necesito vamos gracias hola jaja tanque mazmorra donde quien porque esta "
          "estoy pero muy bien soy mi tu yo ya puedo alguno algun ayuda perdon vienes",
    "pt": "o a os as de que e em um uma por para com nao sim alguem tem falta preciso "
          "vamos obrigado obrigada oi kkk tanque masmorra onde quem porque esta estou mas "
          "muito bem sou meu voce vc vcs ajuda desculpa valeu mano",
    "fr": "le la les de des que et en un une pour avec pas oui qui cherche besoin merci "
          "salut bonjour donjon groupe est suis mais tres bien je tu il nous vous aide",
    "de": "der die das und ist nicht ein eine mit fur auf suche brauche danke hallo jemand "
          "gruppe heute abend ich du wir ihr hat wer wo bitte noch auch hilfe lust",
    "it": "il lo la gli le di che e un una per con non si qualcuno cerco grazie ciao "
          "gruppo dove chi perche sono mio tuo ho hai aiuto",
    "pl": "nie jest sie na do ze co jak czy ktos szukam dzieki czesc grupa gdzie kto",
    "nl": "de het een en is niet van met voor wie zoek bedankt hoi groep waar ik jij",
}
_STOP = {lang: set(words.split()) for lang, words in _STOPWORDS.items()}
_TR_ASCII = str.maketrans("ıİşŞğĞçÇöÖüÜ", "iIsSgGcCoOuU")
# people often type Turkish without its letters ("nasilsin"): match those too
_STOP["tr"] |= {w.translate(_TR_ASCII) for w in _STOP["tr"]}

_ENGLISH_HINT = _STOP["en"]
_WORD = re.compile(r"[^\W\d_]+")


def _strip_accents(word: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", word)
                   if unicodedata.category(c) != "Mn")


def detect(text: str) -> str | None:
    """Best guess at the language of a short chat line, or None."""
    counts: dict[str, int] = {}
    for ch in text:
        o = ord(ch)
        if 0x0400 <= o <= 0x04FF:
            counts["cyr"] = counts.get("cyr", 0) + 1
        elif 0xAC00 <= o <= 0xD7AF or 0x1100 <= o <= 0x11FF:
            counts["ko"] = counts.get("ko", 0) + 1
        elif 0x3040 <= o <= 0x30FF:
            counts["ja"] = counts.get("ja", 0) + 1
        elif 0x4E00 <= o <= 0x9FFF:
            counts["zh"] = counts.get("zh", 0) + 1
        elif 0x0600 <= o <= 0x06FF:
            counts["ar"] = counts.get("ar", 0) + 1
        elif 0x0370 <= o <= 0x03FF:
            counts["el"] = counts.get("el", 0) + 1
    if counts.get("ja"):
        return "ja"
    if counts:
        script = max(counts, key=counts.get)
        if script == "cyr":
            return "uk" if re.search("[іїєґІЇЄҐ]", text) else "ru"
        return {"ko": "ko", "zh": "zh-CN", "ar": "ar", "el": "el"}[script]

    lower = text.lower()
    if "ə" in lower:
        return "az"
    if re.search("[ğış]", lower) or "İ" in text:
        return "tr"
    if re.search("[ñ¿¡]", lower):
        return "es"
    if re.search("[ãõ]", lower):
        return "pt"
    if "ß" in lower:
        return "de"
    if re.search("[ąęłńśźż]", lower):
        return "pl"
    words = _WORD.findall(lower)
    if not words:
        return None
    plain = [_strip_accents(w.translate(_TR_ASCII)) for w in words]
    scores = {}
    for lang, stop in _STOP.items():
        scores[lang] = sum(1 for w, p in zip(words, plain) if w in stop or p in stop)
    best = max(scores, key=scores.get)
    if scores[best] == 0:
        return "en" if all(ord(c) < 128 for c in text) and len(words) <= 2 else None
    # a tie with English on very short ASCII lines is usually English
    if scores.get("en") == scores[best] and all(ord(c) < 128 for c in text):
        return "en"
    return best


def same_language(a: str | None, b: str | None) -> bool:
    if not a or not b:
        return False
    return a.split("-")[0].lower() == b.split("-")[0].lower()


def looks_like(text: str, lang: str) -> bool:
    """True when the line is very likely already in `lang`."""
    if lang == "en":
        if any(ord(ch) > 127 for ch in text):
            return False
        words = [w.lower() for w in _WORD.findall(text)]
        if not words:
            return True
        known = sum(1 for w in words if w in _ENGLISH_HINT)
        return known / len(words) >= 0.5
    guess = detect(text)
    return same_language(guess, lang)
