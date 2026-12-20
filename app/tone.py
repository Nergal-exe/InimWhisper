"""A rough guess at the tone of one chat message: friendly, angry, joking...

It runs on this PC with word lists and the shape of the text (capitals,
"!!!", "???", "haha", ":D"); no message is sent anywhere for it. It reads the
original line and, when there is one, its translation, so English and
Turkish word lists also cover lines translated from other languages.

It is a guess about one message only. It never rates the person who wrote
it, and when the clues are weak or point two ways it answers "unclear".
"""

from __future__ import annotations

import re

TONES = ("friendly", "neutral", "angry", "sarcastic", "joking", "toxic", "urgent",
         "confused", "helpful", "formal", "unclear")


def _words(*groups):
    out = set()
    for g in groups:
        out.update(w.strip() for w in g.split("|") if w.strip())
    return out


# Single words (matched as whole words) and phrases (matched inside the text).
LAUGH_WORDS = _words(
    "haha|hahaha|hahah|hehe|hihi|jaja|jajaja|jeje|kkk|kkkk|kkkkk|rsrs|rsrsrs|lol|lmao|lmfao|rofl|xd|xdd|mdr|ptdr",
    "ahah|ahahah|ahaha|хаха|ахах|ахаха|хахах|ржу|ㅋㅋ|ㅋㅋㅋ|555|5555|wkwk|wkwkwk|asdasd|sjsj|ksks|kdkd|jk|jajajaja")
LAUGH_PHRASES = _words("just kidding|şaka yapıyorum|şakaydı|es broma|c'est une blague|nur spaß|просто шучу")
EMOTICON_FUN = re.compile(r"(?:(?<!\w)[:;=]-?[dpDP](?!\w)|\bxD+\b|\^\^|\^_\^|:'\)|😂|🤣|😆|😜|😝)")
EMOTICON_SMILE = re.compile(r"(?:(?<!\w)[:;=]-?\)+|\(:|<3|😊|🙂|😀|😁|😉|❤️|❤|♥)")
EMOTICON_SAD_ANGRY = re.compile(r"(?:(?<!\w)>:\(|😠|😡|🤬|💢)")

FRIENDLY_WORDS = _words(
    "thanks|thank|thx|ty|tyvm|cheers|mate|buddy|bro|pal|friend|hello|hi|hey|heya|yo|gl|hf|glhf|welcome|np|nice|awesome|cool|great|love",
    "merci|salut|danke|hallo|gracias|hola|amigo|amiga|obrigado|obrigada|valeu|grazie|ciao|спасибо|привет|друг|дружище",
    "teşekkürler|teşekkür|tesekkurler|sağol|sagol|saol|selam|merhaba|kanka|dostum|kardeşim|canım|eyvallah|harika|süper")
FRIENDLY_PHRASES = _words("thank you|have fun|good luck|gg wp|nice to meet|iyi oyunlar|kolay gelsin|eline sağlık")

ANGRY_WORDS = _words(
    "wtf|wth|ffs|omfg|damn|dammit|seriously|ridiculous|unbelievable|stop|angry|annoying|pathetic|useless",
    "shit|fuck|fucking|noob|nub|scrub",
    "verdammt|mierda|joder|merde|putain|блин|черт|чёрт|бесит",
    "yeter|bıktım|biktim|saçmalık|saçma|rezalet|lan|offf|offf")
ANGRY_PHRASES = _words("what the hell|what are you doing|are you kidding me|why would you|are you serious|"
                       "ne yapıyorsun|ne yapiyorsun|ne alaka|was soll das|qué haces|tu fais quoi")

TOXIC_WORDS = _words(
    "idiot|idiots|stupid|moron|retard|retarded|dumb|dumbass|loser|trash|garbage|kys|stfu|cunt|fucker|bitch|asshole",
    "idiota|estúpido|estupido|pendejo|cabrón|cabron|puta|imbécil|imbecil|connard|salope|abruti|arschloch|scheiße|scheisse|wichser|hurensohn|depp",
    "сука|блять|бля|дебил|идиот|урод|нуб|лох|придурок",
    "salak|aptal|gerizekalı|gerizekali|amk|aq|siktir|oç|piç|şerefsiz|serefsiz|ezik|beyinsiz|ibne|yarrak|orospu")
TOXIC_PHRASES = _words("fuck you|shut up|kill yourself|uninstall the game|go die|sus lan|kapa çeneni|hijo de puta|va te faire")

URGENT_STRONG = _words("asap|hurry|urgent|immediately|emergency|sos|dringend|urgente|срочно|помогите|acil|imdat")
URGENT_WORDS = _words(
    "now|quick|quickly|fast|help|inv|invite|rez|res",
    "schnell|sofort|rápido|rapido|ahora|vite|maintenant|быстро|сейчас",
    "hemen|çabuk|cabuk|şimdi|simdi|yardım|yardim")
URGENT_PHRASES = _words("right now|as soon as possible|need help|help me|come quick|hemen gel|yardım edin|ayuda por favor")

CONFUSED_WORDS = _words(
    "huh|confused|idk|dunno|hmm|wut|wat|quoi|чего|anlamadım|anlamadim|hıı|neee")
CONFUSED_PHRASES = _words(
    "i don't understand|i dont understand|don't get it|dont get it|what do you mean|how do i|where is|i'm lost|im lost|"
    "no entiendo|je comprends pas|je ne comprends pas|verstehe nicht|versteh nicht|не понимаю|не понял|"
    "anlamadım|ne demek|ne diyorsun|nerede|nereye")

HELPFUL_PHRASES = _words(
    "i can help|can i help|let me help|i'll help|need help?|need some help|want help|i can show|follow me|i'll show|you need to|"
    "you have to|go to|try this|here is|here's how|i can carry|i can tank|i can heal|i'll invite|i will invite|"
    "puedo ayudar|te ayudo|je peux aider|ich kann helfen|могу помочь|помогу|"
    "yardım edebilirim|yardımcı olayım|yardımcı olabilirim|ben yardım ederim|gel göstereyim|davet ediyorum|seni davet")

FORMAL_WORDS = _words("dear|sir|madam|kindly|greetings|regards|sincerely|usted|ustedes|vous|monsieur|madame|"
                      "здравствуйте|уважаемый|sayın|efendim|saygılarımla|rica")
FORMAL_PHRASES = _words("would you be so kind|could you please|would you mind|i would appreciate|"
                        "könnten sie|würden sie|podría usted|pourriez-vous|не могли бы вы|"
                        "rica ederim|rica etsem|mümkün müdür|yardımcı olur musunuz|lütfen ... misiniz")
FORMAL_TR = re.compile(r"\b\w+(?:misiniz|mısınız|musunuz|müsünüz|ebilir misiniz|abilir misiniz)\b")
FORMAL_DE = re.compile(r"(?<=\w )Sie\b|\bIhnen\b|\bIhr(?:e|en)?\b")

PRAISE_WORDS = _words("great|nice|awesome|wonderful|amazing|brilliant|genius|perfect|fantastic|bravo|well done|good job|"
                      "great job|nice job|thanks a lot|thanks a ton|harika|süper|mükemmel|bravo|aferin|tebrikler|"
                      "genial|super|toll|prima|отлично|супер|молодец")
SARCASM_PHRASES = _words("yeah right|sure thing|oh great|oh wonderful|what a surprise|how surprising|thanks for nothing|"
                         "nice one|good job genius|ne güzel|çok güzel ya|aynen öyle|tabii canım|tabi canım|"
                         "claro que sí|super merci|na toll|ну конечно|ага конечно")

_WORD = re.compile(r"[^\W\d_]+|\d+", re.UNICODE)


def _has(text_lower, words_set, phrases_set, tokens):
    score = 0
    for t in tokens:
        if t in words_set:
            score += 1
    for p in phrases_set:
        if p in text_lower:
            score += 1.5
    return score


def detect(text: str, translated: str | None = None):
    """(tone, sure) for one message; tone is one of TONES. sure is False for a
    likely-but-weak guess. Plain lines come back as ("neutral", True)."""
    original = (text or "").strip()
    if not original:
        return "neutral", True
    joined = original if not translated else original + " \n " + translated
    low = joined.lower()
    tokens = [t for t in _WORD.findall(low)]
    letters = [c for c in original if c.isalpha()]
    cased = [c for c in letters if c.isupper() or c.islower()]
    upper = sum(1 for c in cased if c.isupper())
    shouting = len(cased) >= 6 and upper / max(1, len(cased)) >= 0.7
    bangs = original.count("!")
    questions = original.count("?")
    ellipsis = "..." in original or "…" in original

    s = dict.fromkeys(TONES, 0.0)
    s["joking"] += _has(low, LAUGH_WORDS, LAUGH_PHRASES, tokens) * 1.2
    s["joking"] += len(EMOTICON_FUN.findall(joined)) * 1.2
    if re.search(r"(?:ha|he|ja|je|ah|ха|ах){3,}", low):
        s["joking"] += 1
    s["friendly"] += _has(low, FRIENDLY_WORDS, FRIENDLY_PHRASES, tokens)
    s["friendly"] += len(EMOTICON_SMILE.findall(joined)) * 1.0
    s["toxic"] += _has(low, TOXIC_WORDS, TOXIC_PHRASES, tokens) * 1.6
    s["angry"] += _has(low, ANGRY_WORDS, ANGRY_PHRASES, tokens) * 0.9
    s["angry"] += len(EMOTICON_SAD_ANGRY.findall(joined)) * 1.2
    urgent = _has(low, URGENT_STRONG, URGENT_PHRASES, tokens) * 1.2 \
        + sum(0.5 for t in tokens if t in URGENT_WORDS)
    s["urgent"] += urgent
    s["confused"] += _has(low, CONFUSED_WORDS, CONFUSED_PHRASES, tokens) * 0.8
    s["helpful"] += _has(low, set(), HELPFUL_PHRASES, tokens)
    s["formal"] += _has(low, FORMAL_WORDS, FORMAL_PHRASES, tokens)
    if FORMAL_TR.search(low) or FORMAL_DE.search(joined):
        s["formal"] += 1.2

    # the shape of the text
    if shouting:
        if urgent:
            s["urgent"] += 1.6
        else:
            s["angry"] += 1.6
    if bangs >= 2:
        if urgent:
            s["urgent"] += 0.6
        elif s["friendly"] or s["joking"]:
            s["friendly"] += 0.3
        else:
            s["angry"] += 0.6
    if questions >= 2 and not shouting:
        s["confused"] += 1.0
    elif questions >= 2 and shouting:
        s["angry"] += 0.8
    if questions and (s["confused"] or s["helpful"]):
        s["confused" if s["confused"] >= s["helpful"] else "helpful"] += 0.4

    # "great job..." or "/s": praise that probably means the opposite
    praise = sum(1 for p in PRAISE_WORDS if p in low)
    sarcasm = _has(low, set(), SARCASM_PHRASES, tokens)
    if "/s" in low.split() or low.rstrip().endswith("/s"):
        sarcasm += 2.5
    if praise and ellipsis:
        sarcasm += 1.6
        s["friendly"] = max(0.0, s["friendly"] - praise)
    if praise and ("🙄" in joined or "🙃" in joined):
        sarcasm += 1.5
    s["sarcastic"] += sarcasm

    # urgency wins over anger when there is no insult in it
    if s["urgent"] and s["angry"] and not s["toxic"]:
        s["angry"] *= 0.5

    best = max(s, key=s.get)
    top = s[best]
    if top < 1.0:
        return "neutral", True
    second = max(v for k, v in s.items() if k != best)
    if second >= 1.0 and top - second < 0.45 and {best, max((k for k in s if k != best), key=s.get)} \
            not in ({"friendly", "joking"}, {"friendly", "helpful"}, {"angry", "toxic"}):
        return "unclear", False
    sure = top >= 2.0 and top - second >= 0.8
    if best == "sarcastic":
        sure = sure and sarcasm >= 2.5   # sarcasm is hard to be sure of
    return best, sure
