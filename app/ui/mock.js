// Browser preview only (index.html?mock): a stand-in for the Python side,
// with sample chat and made-up translations. The real app never uses this.
(function () {
  if (!new URLSearchParams(location.search).has("mock")) return;

  const params = new URLSearchParams(location.search);
  const EN = params.get("lang") === "en";   // English UI, English as "my language"
  const now = () => Date.now() / 1000;
  const LANGS = EN
    ? { en: "English", tr: "Turkish", es: "Spanish", pt: "Portuguese", fr: "French", de: "German", it: "Italian", ru: "Russian", pl: "Polish" }
    : { tr: "Türkçe", en: "İngilizce", es: "İspanyolca", pt: "Portekizce", fr: "Fransızca", de: "Almanca", it: "İtalyanca", ru: "Rusça", pl: "Lehçe" };
  const FAKE = { en: "Hello, how are you?", de: "Hallo, wie geht es dir?", fr: "Salut, comment ça va ?", es: "Hola, ¿cómo estás?", ru: "Привет, как дела?", it: "Ciao, come stai?", pt: "Olá, tudo bem?", pl: "Cześć, jak się masz?", tr: "Merhaba, nasılsın?" };
  const FAKE_EN = { es: "¡Voy en camino! Dame 2 minutos", de: "Ich bin unterwegs! Gib mir 2 Minuten", fr: "J'arrive ! Donne-moi 2 minutes", ru: "Уже иду! Дай мне 2 минуты", tr: "Geliyorum! 2 dakika ver", pt: "Estou a caminho! Me dá 2 minutos" };
  const ENGINES = [
    { id: "google", name: "Google (web)", kind: "mt", needs: [], signup: "", note: "Free, no key.", defaults: {} },
    { id: "lingva", name: "Lingva", kind: "mt", needs: [], signup: "", note: "Free, no key.", defaults: { url: "https://lingva.ml" } },
    { id: "mymemory", name: "MyMemory", kind: "mt", needs: [], signup: "", note: "Free, 5,000 characters a day.", defaults: { email: "" } },
    { id: "gemini", name: "Gemini", kind: "ai", needs: ["key"], signup: "https://aistudio.google.com/apikey", note: "Free key from Google AI Studio.", defaults: { model: "gemini-flash-lite-latest" } },
    { id: "openrouter", name: "OpenRouter", kind: "ai", needs: ["key", "model"], signup: "https://openrouter.ai/keys", note: "", defaults: { model: "openrouter/free" } },
    { id: "azure", name: "Microsoft Translator", kind: "mt", needs: ["key"], signup: "https://portal.azure.com", note: "", defaults: { region: "" } },
    { id: "cloudflare", name: "Cloudflare Workers AI", kind: "mt", needs: ["account", "key"], signup: "https://dash.cloudflare.com/profile/api-tokens", note: "", defaults: { account: "", model: "@cf/meta/m2m100-1.2b" } },
    { id: "ollama", name: "Ollama (local)", kind: "ai", needs: ["model"], signup: "https://ollama.com/download", note: "Free and offline.", defaults: { url: "http://localhost:11434/v1", model: "gemma3:4b" } },
  ];
  const SAMPLES_EN = [
    ["w:Pedro", "Pedro", "whispers", "PALADIN", "hola! vienes a la mazmorra? nos falta tanque", "hi! are you coming to the dungeon? we're missing a tank", "es"],
    ["g:party", "Party", "groups", "HUNTER", "vcs sabem onde fica o treinador de pesca?", "do you guys know where the fishing trainer is?", "pt", "Lucas"],
    ["c:trade", "Trade", "channels", "WARRIOR", "кто идёт в рейд сегодня? нужен хил", "who's going to the raid today? we need a healer", "ru", "Ivan"],
    ["w:Pedro", "Pedro", "whispers", "PALADIN", "soy pala, puedo tanquear si quieres jaja", "I'm a paladin, I can tank if you want haha", "es"],
    ["w:Sophie", "Sophie", "whispers", "DRUID", "salut! tu peux m'aider pour la quête des loups stp?", "hi! can you help me with the wolf quest please?", "fr"],
    ["g:guild", "Guild", "groups", "MAGE", "Hat jemand Lust auf Gnomeregan heute Abend?", "Anyone up for Gnomeregan tonight?", "de", "Klaus"],
  ];
  const SAMPLES_TR = [
    ["w:Pedro", "Pedro", "whispers", "PALADIN", "hola! vienes a la mazmorra? nos falta tanque", "merhaba! zindana geliyor musun? tankımız eksik", "es"],
    ["g:party", "Party", "groups", "HUNTER", "vcs sabem onde fica o treinador de pesca?", "balıkçılık eğitmeninin nerede olduğunu biliyor musunuz?", "pt", "Lucas"],
    ["c:trade", "Trade", "channels", "WARRIOR", "кто идёт в рейд сегодня? нужен хил", "bugün kim raide geliyor? healer lazım", "ru", "Ivan"],
    ["w:Pedro", "Pedro", "whispers", "PALADIN", "soy pala, puedo tanquear si quieres jaja", "paladinim, istersen tanklık yapabilirim haha", "es"],
    ["w:Sophie", "Sophie", "whispers", "DRUID", "salut! tu peux m'aider pour la quête des loups stp?", "selam! kurt görevinde bana yardım edebilir misin lütfen?", "fr"],
    ["g:guild", "Guild", "groups", "MAGE", "Hat jemand Lust auf Gnomeregan heute Abend?", "Bu akşam Gnomeregan'a gelmek isteyen var mı?", "de", "Klaus"],
  ];
  const SAMPLES = EN ? SAMPLES_EN : SAMPLES_TR;
  const MINE = EN ? "en" : "tr";

  class MockApi {
    constructor() {
      this.id = 1; this.events = []; this.convs = new Map(); this.msgs = new Map();
      this.config = {
        my_language: "auto", ui_language: EN ? "en" : "tr", engines: ["google", "lingva", "mymemory"], engine_settings: {},
        ai_context: true, show_original: true, show_untranslated: true, back_translate: true, chat_prefix: true,
        jump_to_wow: false, save_history: true, history_days: 30, always_on_top: false, theme: "midnight", font_scale: 1, chat_scale: 1,
        sound: "chime", sound_groups: false, flash_window: true, channels_tab: true,
        translate: {}, favorite_languages: EN ? ["es", "de", "fr", "ru", "tr"] : ["en", "de", "fr", "es", "ru"],
        quick_replies: EN ? ["on my way", "one minute", "thanks!"] : ["geliyorum", "bir dakika", "teşekkürler!"], contacts: {}, drafts: {},
      };
      // two older lines so the log isn't empty
      this.add(["w:Pedro", "Pedro", "whispers", "PALADIN", "buenas, eres tanque?", EN ? "hey, are you a tank?" : "selam, tank mısın?", "es"], now() - 600, true);
      this.add(["w:Pedro", "Pedro", "whispers", "", "sí, guerrero protección", null, "es"], now() - 560, true, true, EN ? "yes, protection warrior" : "evet, koruma savaşçısı");
      let i = 0;
      this.events.push({ t: "status", status: "searching" });
      setTimeout(() => this.events.push({ t: "status", status: "connected" }), 1200);
      const timer = setInterval(() => { if (i >= SAMPLES.length) return clearInterval(timer); this.add(SAMPLES[i++], now()); }, 1600);
    }
    add(s, ts, quiet, out, wrote) {
      const [conv, title, section, cls, text, tr, lang, who] = s;
      if (!this.convs.has(conv)) this.convs.set(conv, { id: conv, title, section, unread: 0, cls: "", lang: "", bnet: false, number: conv === "c:trade" ? "2" : "", last: 0, preview: "", preview_out: false });
      const c = this.convs.get(conv);
      if (cls && section === "whispers") c.cls = cls;
      const m = { id: this.id++, ts, conv, who: out ? "me" : (who || title), cls, out: !!out, type: "", label: title, mention: false, flags: "", text, tr: out ? wrote : null, lang: "", engine: "", err: "", state: out ? "own" : "pending" };
      if (!this.msgs.has(conv)) this.msgs.set(conv, []);
      this.msgs.get(conv).push(m);
      c.last = ts; c.preview = text; c.preview_out = !!out;
      if (!quiet && conv !== this.active) c.unread += 1;
      if (quiet && !out) { m.state = "done"; m.tr = tr; m.lang = lang; m.engine = "google"; c.lang = lang; c.preview = tr; return; }
      if (out) return;
      this.events.push({ t: "msg", m: { ...m }, conv: { ...c } });
      if (!quiet && conv.startsWith("w:")) this.events.push({ t: "notify", conv });
      setTimeout(() => {
        Object.assign(m, { state: "done", tr, lang, engine: "google" });
        c.lang = lang; c.preview = tr;
        this.events.push({ t: "upd", m: { ...m }, conv: { ...c } });
      }, 700);
    }
    async get_state() {
      return { version: "mock", config: this.config, my_language: MINE, ui_language: this.config.ui_language === "en" ? "en" : "tr",
        player: "Inim", status: "starting", languages: LANGS, engines: ENGINES, glossary_default: ["tank", "healer", "ZG"],
        conversations: [...this.convs.values()].map((c) => ({ ...c })), translator: { chain: this.config.engines, resting: {}, usage: {} }, demo: false };
    }
    async poll() { const e = this.events; this.events = []; return e; }
    async messages(id) { return (this.msgs.get(id) || []).map((m) => ({ ...m })); }
    async search(q) {
      q = (q || "").trim().toLowerCase();
      const out = {};
      if (q.length < 2) return out;
      for (const [id, list] of this.msgs) {
        const m = [...list].reverse().find((x) => (x.text || "").toLowerCase().includes(q) || (x.tr || "").toLowerCase().includes(q));
        if (m) out[id] = { id: m.id, text: (m.tr || "").toLowerCase().includes(q) ? m.tr : m.text, ts: m.ts };
      }
      return out;
    }
    async set_active(id, focused) { this.active = id; const c = this.convs.get(id); if (c && focused) c.unread = 0; return true; }
    async translator_status() { return { chain: this.config.engines, resting: {}, usage: {} }; }
    _tr(text, target) {
      if (!target) return text;
      if (/merhaba/i.test(text) && FAKE[target]) return FAKE[target];
      if (/on my way/i.test(text) && FAKE_EN[target]) return FAKE_EN[target];
      return `[${target}] ${text}`;
    }
    _prefix(conv) { return conv.startsWith("w:") ? `/w ${conv.slice(2)} ` : conv === "g:party" ? "/p " : conv === "g:guild" ? "/g " : "/2 "; }
    async preview_reply(text, targets) {
      await new Promise((r) => setTimeout(r, 600));
      return targets.map((t) => ({ lang: t, text: this._tr(text, t), back: t ? text : null, engine: "google" }));
    }
    async copy_reply(conv, translated, original) {
      const full = this._prefix(conv) + translated;
      setTimeout(() => {
        const c = this.convs.get(conv);
        const m = { id: this.id++, ts: now(), conv, who: conv.slice(2), cls: "", out: true, type: "", label: "", mention: false, flags: "O", text: translated, tr: original, lang: "", engine: "", err: "", state: "own" };
        this.msgs.get(conv).push(m); c.last = m.ts; c.preview = translated; c.preview_out = true;
        this.events.push({ t: "msg", m: { ...m }, conv: { ...c } });
      }, 4000);
      return { ok: true, text: translated, full, copied: true, focused: false };
    }
    async send_reply(conv, text, target) {
      await new Promise((r) => setTimeout(r, 500));
      const out = this._tr(text, target);
      const res = await this.copy_reply(conv, out, text);
      return { ...res, back: target ? text : null, engine: "google" };
    }
    async copy() { return true; }
    async retranslate(id) { return true; }
    async test_engine(id) { await new Promise((r) => setTimeout(r, 400)); return id === "gemini" ? { ok: false, error: "the key was rejected (HTTP 403)" } : { ok: true, text: "merhaba! zindan için biri var mı? tankımız eksik", ms: 412 }; }
    async save_settings(cfg) { Object.assign(this.config, cfg); return this.get_state(); }
    async set_contact(id, field, value) { const e = this.config.contacts[id] = this.config.contacts[id] || {}; if (!value) delete e[field]; else e[field] = value; return true; }
    async save_draft() { return true; }
    async flush() { return true; }
    async export_conversation() { return { ok: true, path: "C:/Users/you/Documents/InimWhisper/chat.txt" }; }
    async clear_history() { this.convs.clear(); this.msgs.clear(); return this.get_state(); }
    async open_link() { return true; }
    async focus_wow() { return false; }
  }
  window.MockApi = MockApi;

  // ?mock&scene=...: set the page up for a README screenshot
  const scene = params.get("scene");
  if (scene) {
    const btn = (label) => [...document.querySelectorAll("button")].find((b) => b.textContent.trim() === label);
    const later = (ms, fn) => setTimeout(fn, ms);
    later(11500, () => {
      if (scene === "reply") {
        [...document.querySelectorAll(".contact")].find((c) => c.textContent.includes("Pedro"))?.click();
        later(300, () => {
          btn(EN ? "One language" : "Tek dil")?.click();
          later(150, () => {
            for (const code of EN ? ["DE", "FR"] : ["EN", "DE", "FR"]) btn(code)?.click();
            if (!EN) btn("ES")?.click();
            const box = document.getElementById("reply");
            box.value = EN ? "on my way! give me 2 minutes" : "merhaba nasılsın";
            later(150, () => document.getElementById("send").click());
          });
        });
      } else if (scene === "groups") {
        document.querySelectorAll('[role="tab"]')[1]?.click();
        later(300, () => document.querySelector(".contact")?.click());
      } else if (scene === "channels") {
        document.querySelectorAll('[role="tab"]')[2]?.click();
        later(300, () => document.querySelector(".contact")?.click());
      } else if (scene.startsWith("settings")) {
        document.getElementById("btn-settings")?.click();
        const page = scene.split("-")[1];
        if (page) later(300, () => document.querySelectorAll("#settings-nav button")[Number(page)]?.click());
        const down = Number(scene.split("-")[2] || 0);
        if (down) later(600, () => {
          const box = [...document.querySelectorAll("#settings *")].find((el) => el.scrollHeight > el.clientHeight + 40
            && getComputedStyle(el).overflowY !== "visible");
          if (box) box.scrollTop = down;
        });
      }
    });
  }
})();
