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
    { id: "mymemory", name: "MyMemory", kind: "mt", needs: [], signup: "", note: "Free, 5,000 characters a day.", defaults: { email: "" } },
    { id: "gemini", name: "Gemini", kind: "ai", needs: ["key"], signup: "https://aistudio.google.com/apikey", note: "Free key from Google AI Studio.", defaults: { model: "gemini-flash-lite-latest" }, models: ["gemini-flash-lite-latest", "gemini-flash-latest", "gemini-2.5-flash"] },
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
        my_language: "auto", ui_language: EN ? "en" : "tr", engines: ["google", "gemini", "mymemory"], engine_settings: { gemini: { key: "demo" } },
        ai_context: true, show_original: true, show_untranslated: true, back_translate: true, chat_prefix: true,
        jump_to_wow: false, save_history: true, history_days: 30, always_on_top: false, theme: "midnight", font_scale: 1, chat_scale: 1,
        sound: "chime", sound_groups: false, flash_window: true, channels_tab: true,
        translate: {}, favorite_languages: EN ? ["es", "de", "fr", "ru", "tr"] : ["en", "de", "fr", "es", "ru"],
        quick_replies: EN ? ["on my way", "one minute", "thanks!"] : ["geliyorum", "bir dakika", "teşekkürler!"], contacts: {}, drafts: {},
        feature_pins: true, feature_tags: true, feature_tone: true, feature_compare: true, feature_stats: true,
        custom_tags: [{ name: "Raid team", color: "#e88bd1" }],
      };
      this.marks = new Map();
      this.statsData = { recv: 0, ok: 0 };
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
      if (!out) Object.assign(m, MockApi.tone(text));
      if (!out) this.statsData.recv += 1;
      if (quiet && !out) { m.state = "done"; m.tr = tr; m.lang = lang; m.engine = "google"; c.lang = lang; c.preview = tr; return; }
      if (out) return;
      this.events.push({ t: "msg", m: { ...m }, conv: { ...c } });
      if (!quiet && conv.startsWith("w:")) this.events.push({ t: "notify", conv });
      setTimeout(() => {
        this.statsData.ok += 1;
        Object.assign(m, { state: "done", tr, lang, engine: "google" });
        c.lang = lang; c.preview = tr;
        this.events.push({ t: "upd", m: { ...m }, conv: { ...c } });
      }, 700);
    }
    async get_state() {
      return { version: "mock", config: this.config, my_language: MINE, ui_language: this.config.ui_language === "en" ? "en" : "tr",
        player: "Inim", status: "starting", languages: LANGS, engines: ENGINES,
        conversations: [...this.convs.values()].map((c) => ({ ...c })), translator: { chain: this.config.engines, resting: {}, usage: {} }, demo: false };
    }
    async poll() { const e = this.events; this.events = []; return e; }
    async messages(id) { return (this.msgs.get(id) || []).map((m) => this.view(m)); }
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
    // a short glossary for the preview; the real one comes from gameterms.py
    async glossary_builtin() {
      const t = (term, category, more) => ({ term, category, on: true, cased: false, note: "", key: term.toLowerCase().replace(/-/g, " "), ...more });
      return [t("Tank", "core"), t("Healer", "core"), t("Need", "core", { cased: true }), t("Loot", "core"), t("Paladin", "classes"), t("Frost Mage", "specs"),
        t("Night Elf", "races"), t("Gnomeregan", "dungeons"), t("Molten Core", "raids"), t("Stormwind", "cities"), t("Blessing of Kings", "paladin"),
        t("Avenger's Shield", "paladin", { on: false }), t("Black Lotus", "alchemy"), t("BRD", "short", { note: "Blackrock Depths" }), t("UBRS", "short", { note: "Upper Blackrock Spire" })];
    }
    async get_glossary() {
      this.glossary = this.glossary || { on: true, categories: ["core", "classes", "specs", "races", "dungeons", "raids", "cities", "paladin", "alchemy", "short", "custom"],
        terms: [{ term: "Thunderfury", category: "custom", on: true, cased: false, note: "" }, ...(await this.glossary_builtin())] };
      return JSON.parse(JSON.stringify(this.glossary));
    }
    async save_glossary(g) { this.glossary = { ...this.glossary, on: g.on, terms: JSON.parse(JSON.stringify(g.terms)) }; return true; }
    async import_glossary(g) {
      return { ok: true, file: "terms.csv", count: { added: 1, changed: 0, same: 2, skipped: 0 }, on: g.on, categories: this.glossary.categories,
        terms: [{ term: "Sulfuras", category: "custom", on: true, cased: false, note: "" }, ...g.terms] };
    }
    async export_glossary(terms, fmt) { return { ok: true, path: `C:/Users/you/Documents/InimWhisper-glossary.${fmt}` }; }
    async set_contact(id, field, value) { const e = this.config.contacts[id] = this.config.contacts[id] || {}; if (!value) delete e[field]; else e[field] = value; return true; }
    async save_draft() { return true; }
    async flush() { return true; }
    async export_conversation() { return { ok: true, path: "C:/Users/you/Documents/InimWhisper/chat.txt" }; }
    async clear_history() { this.convs.clear(); this.msgs.clear(); return this.get_state(); }
    async open_link() { return true; }
    async focus_wow() { return false; }
    async choose_wow_folder() { return { ok: true, path: "/Applications/World of Warcraft" }; }
    async open_screen_settings() { return true; }
    async check_connection() { return { app: "1.5.0", screen_access: true, wow_window: [0, 0, 2880, 1800], picture: { size: [1296, 810], brightness: 41.2 }, strip_found: true, strip_read: true }; }
    static tone(text) {
      if (/jaja|haha/i.test(text)) return { tone: "joking", tone_sure: true };
      if (/stp|please|por favor/i.test(text)) return { tone: "friendly", tone_sure: false };
      if (/нужен|falta/i.test(text)) return { tone: "urgent", tone_sure: false };
      return {};
    }
    find(id) { for (const list of this.msgs.values()) { const m = list.find((x) => x.id === id); if (m) return m; } return null; }
    view(m) { const e = this.marks.get(m.id); return { ...m, pinned: !!(e && e.pinned), tags: e ? e.tags : [] }; }
    mark(id, change) {
      const m = this.find(id); if (!m) return false;
      const c = this.convs.get(m.conv);
      const e = this.marks.get(id) || { id: "k" + id, msg: id, conv: m.conv, title: c.title, who: m.who, cls: m.cls, out: m.out, text: m.text, tr: m.tr, lang: m.lang, ts: m.ts, pinned: 0, tags: [] };
      Object.assign(e, change);
      if (!e.pinned && !e.tags.length) this.marks.delete(id); else this.marks.set(id, e);
      this.events.push({ t: "upd", m: this.view(m), conv: { ...c } }, { t: "marks" });
      return true;
    }
    async pin_message(id, on) { return this.mark(id, { pinned: on ? now() : 0 }); }
    async tag_message(id, tags) { return this.mark(id, { tags }); }
    async saved() { return [...this.marks.values()].map((e) => ({ ...e })).sort((a, b) => (b.pinned ? 1 : 0) - (a.pinned ? 1 : 0) || b.ts - a.ts); }
    async update_saved(key, change) {
      const e = [...this.marks.values()].find((x) => x.id === key); if (!e) return false;
      if (change.remove) { this.marks.delete(e.msg); this.events.push({ t: "marks" }); const m = this.find(e.msg); if (m) this.events.push({ t: "upd", m: this.view(m), conv: { ...this.convs.get(m.conv) } }); return true; }
      return this.mark(e.msg, { ...(change.pinned !== undefined ? { pinned: change.pinned ? now() : 0 } : {}), ...(change.tags ? { tags: change.tags } : {}) });
    }
    async compare(id, ids) {
      const m = this.find(id);
      await new Promise((r) => setTimeout(r, 500));
      const alt = { google: m.tr, gemini: m.tr && m.tr.replace(/!/g, "."), mymemory: m.tr && m.tr.toLowerCase() };
      return { ok: true, id, text: m.text, results: ids.map((e, i) => e === "mymemory" && /loup|wolf/.test(m.text)
        ? { engine: e, error: "daily limit reached", ms: 140 }
        : { engine: e, text: alt[e] || m.tr, ms: 180 + 220 * i, cached: e === m.engine, lang: m.lang }) };
    }
    async choose_translation(id, text, engine) { const m = this.find(id); Object.assign(m, { tr: text, engine }); this.events.push({ t: "upd", m: this.view(m), conv: { ...this.convs.get(m.conv) } }); return true; }
    async choose_engine(e, model) {
      if (model) this.config.engine_settings[e] = { ...(this.config.engine_settings[e] || {}), model };
      this.config.engines = [e, ...this.config.engines.filter((x) => x !== e)];
      return { ok: true, label: e, state: await this.get_state() };
    }
    async make_default_engine(e) { this.config.engines = [e, ...this.config.engines.filter((x) => x !== e)]; return true; }
    async stats(period) {
      const d = (n) => new Date(Date.now() - n * 864e5).toISOString().slice(0, 10);
      const series = period === "day" ? [] : Array.from({ length: period === "week" ? 7 : 30 }, (_, i) => {
        const recv = Math.round(20 + 18 * Math.sin(i / 2) + (i % 3) * 6); return { day: d((period === "week" ? 6 : 29) - i), recv, ok: Math.round(recv * .8), fail: i % 5 === 0 ? 2 : 0 };
      });
      const k = period === "day" ? 1 : series.length;
      const recv = this.statsData.recv + (k > 1 ? series.reduce((a, x) => a + x.recv, 0) : 0);
      const ok = this.statsData.ok + (k > 1 ? series.reduce((a, x) => a + x.ok, 0) : 0);
      return { period, received: recv, translated: ok, failed: k > 1 ? 9 : 0, replies: 3, total_translated: ok + 240,
        languages: [["es", 4 * k], ["fr", 2 * k], ["de", k], ["ru", k], ["pt", k]],
        pairs: [["es>" + MINE, 4 * k], ["fr>" + MINE, 2 * k], [MINE + ">es", 2], ["de>" + MINE, k], ["tr>en", 1], ["en>tr", 0]],
        tr_en: 1, en_tr: 0,
        engines: [{ id: "google", name: "Google (web)", calls: 6 * k, errors: 0, avg_ms: 310, success: 100, chosen: 1, resting: false },
          { id: "gemini", name: "Gemini", calls: 2 * k, errors: k > 1 ? 3 : 0, avg_ms: 620, success: k > 1 ? 85 : 100, chosen: 0, resting: false },
          { id: "mymemory", name: "MyMemory", calls: k, errors: 1, avg_ms: 480, success: k > 1 ? 90 : 0, chosen: 0, resting: true }],
        avg_ms: 395, series, errors: [{ ts: now() - 300, engine: "mymemory", text: "daily limit reached" }],
        last_translation: now() - 12, conversations: this.convs.size, pending: 0, status: "connected",
        chain: ["Google (web)", "Gemini"], resting: [{ name: "MyMemory", seconds: 420, why: "daily limit reached" }],
        calls_last_minute: 3, calls_per_minute: 40, enabled: true };
    }
    async reset_stats() { this.statsData = { recv: 0, ok: 0 }; return this.stats("day"); }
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
