// InimWhisper window. Chat text from other players is only ever inserted as
// text (textContent), never as HTML, so a message can't run anything here.
"use strict";

const $ = (id) => document.getElementById(id);

function h(tag, props, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k === "class") el.className = v;
    else if (k === "text") el.textContent = v;
    else if (k === "style") el.style.cssText = v;
    else if (k === "value") el.value = v;   // also right for <textarea>
    else if (k.startsWith("on")) el.addEventListener(k.slice(2), v);
    else if (k in el && typeof v !== "string") el[k] = v;
    else el.setAttribute(k, v === true ? "" : v);
  }
  for (const kid of kids.flat()) {
    if (kid === null || kid === undefined || kid === false) continue;
    el.append(kid instanceof Node ? kid : document.createTextNode(String(kid)));
  }
  return el;
}

const CLASS_COLOURS = {
  WARRIOR: "#C69B6D", PALADIN: "#F48CBA", HUNTER: "#AAD372", ROGUE: "#FFF468", PRIEST: "#FFFFFF",
  DEATHKNIGHT: "#C41E3A", SHAMAN: "#0070DD", MAGE: "#3FC7EB", WARLOCK: "#8788EE", MONK: "#00FF98",
  DRUID: "#FF7C0A", DEMONHUNTER: "#A330C9", EVOKER: "#33937F",
};
const SECTION_COLOUR = { whispers: "var(--c-whisper)", groups: "var(--c-party)", channels: "var(--c-channel)" };

const S = {
  api: null, cfg: {}, uiLang: "en", my: "en", player: "", status: "starting", demo: false,
  languages: {}, engines: [], convs: new Map(), msgs: new Map(), active: null,
  section: "whispers", search: "", hits: {}, translated: 0, chain: [], resting: {},
  sendBusy: false, targets: new Map(), lastOriginal: "",
};

const T = (key, ...args) => {
  const table = window.I18N[S.uiLang] || window.I18N.en;
  const v = table[key] ?? window.I18N.en[key] ?? key;
  const out = typeof v === "function" ? v(...args) : v;
  return IS_MAC && typeof out === "string" ? out.replace(/Ctrl\+V/g, "Cmd+V").replace(/Ctrl\+F/g, "Cmd+F") : out;
};
const IS_MAC = /Mac/.test(navigator.platform || navigator.userAgent || "");

// ---------------------------------------------------------------- boot

function connectApi() {
  return new Promise((resolve) => {
    if (window.pywebview && window.pywebview.api) return resolve(window.pywebview.api);
    let done = false;
    window.addEventListener("pywebviewready", () => { done = true; resolve(window.pywebview.api); });
    // browser preview only: index.html?mock shows sample chat without the app
    if (window.MockApi && new URLSearchParams(location.search).has("mock")) {
      setTimeout(() => { if (!done) resolve(new window.MockApi()); }, 100);
    }
  });
}

async function boot() {
  S.api = await connectApi();
  const st = await S.api.get_state();
  applyState(st);
  for (const c of st.conversations) S.convs.set(c.id, c);
  bindStatic();
  renderAll();
  const first = sortedConvs(S.section)[0];
  if (first) openConv(first.id);
  setInterval(pollOnce, 180);
  setInterval(refreshTranslator, 5000);
}

function applyState(st) {
  S.cfg = st.config;
  S.version = st.version || "";
  S.addonVersion = st.addon_version || S.addonVersion || "";
  $("version").textContent = S.version;
  S.uiLang = st.ui_language;
  S.my = st.my_language;
  S.player = st.player || S.player;
  S.status = st.status || S.status;
  S.languages = st.languages;
  S.engines = st.engines;
  S.glossaryDefault = st.glossary_default || [];
  S.demo = st.demo;
  S.chain = st.translator.chain;
  S.resting = st.translator.resting;
  S.localEngines = st.local_engines || [];
  document.documentElement.lang = S.uiLang;
  document.body.dataset.theme = S.cfg.theme || "midnight";
  applyScale(S.cfg);
  if (!S.cfg.channels_tab && S.section === "channels") S.section = "whispers";
  translateStatic();
  renderFeatureButtons();
}

function applyScale(cfg) {
  document.documentElement.style.setProperty("--scale", cfg.font_scale || 1);
  document.documentElement.style.setProperty("--chat", cfg.chat_scale || 1);
}

function translateStatic() {
  document.querySelectorAll("[data-i18n]").forEach((el) => { el.textContent = T(el.dataset.i18n); });
  document.querySelectorAll("[data-i18n-title]").forEach((el) => {
    el.title = T(el.dataset.i18nTitle); el.setAttribute("aria-label", T(el.dataset.i18nTitle));
  });
  document.querySelectorAll("[data-i18n-placeholder]").forEach((el) => { el.placeholder = T(el.dataset.i18nPlaceholder); });
}

async function pollOnce() {
  let events;
  try { events = await S.api.poll(); } catch { return; }
  for (const ev of events) handleEvent(ev);
}

async function refreshTranslator() {
  try {
    const t = await S.api.translator_status();
    S.chain = t.chain; S.resting = t.resting;
    renderStatus();
  } catch { /* window closing */ }
}

function handleEvent(ev) {
  if (ev.t === "status") { S.status = ev.status; renderStatus(); }
  else if (ev.t === "hello") { S.player = ev.player; S.my = ev.my_language; S.addonVersion = ev.addon_version || ""; renderStatus(); renderLangbar(); }
  else if (ev.t === "engine") { if (ev.config) S.cfg = ev.config; refreshTranslator(); }
  else if (ev.t === "notify") { playSound(S.cfg.sound); }
  else if (ev.t === "marks") { renderSaved(); }
  else if (ev.t === "del") {
    S.convs.delete(ev.conv); S.msgs.delete(ev.conv);
    if (S.active === ev.conv) { S.active = null; $("results").hidden = true; }
    renderAll();
  }
  else if (ev.t === "msg" || ev.t === "upd") {
    if (ev.conv) S.convs.set(ev.conv.id, ev.conv);
    if (ev.t === "upd" && ev.m.state === "done") S.translated += 1;
    const list = S.msgs.get(ev.m.conv);
    if (list) {
      const i = list.findIndex((m) => m.id === ev.m.id);
      if (i >= 0) list[i] = ev.m; else list.push(ev.m);
    }
    if (ev.m.conv === S.active) {
      if (ev.t === "msg") appendMessage(ev.m); else replaceMessage(ev.m);
      if (ev.t === "upd" && ev.m.lang && !S.targets.has(ev.m.conv)) renderLangbar();
      // the reply you copied was sent in game: clear the box
      if (ev.t === "msg" && ev.m.out && ev.m.tr && ev.m.tr === S.lastOriginal) {
        $("results").hidden = true;
        if ($("reply").value.trim() === S.lastOriginal) $("reply").value = "";
        S.lastOriginal = "";
      }
    }
    if (S.active === null && ev.t === "msg") {
      const c = S.convs.get(ev.m.conv);
      if (c && c.section === S.section) openConv(c.id);
    }
    renderSections(); renderContacts(); renderStatus();
  }
}

// ---------------------------------------------------------------- helpers

const contactCfg = (id) => (S.cfg.contacts || {})[id] || {};
const displayName = (c) => contactCfg(c.id).nickname || c.title;

function accentFor(id) {
  if (id.startsWith("w:")) return "var(--c-whisper)";
  if (id.startsWith("g:")) return `var(--c-${id.slice(2)})`;
  if (id === "c:nearby") return "var(--c-say)";
  return "var(--c-channel)";
}
const classColour = (cls) => CLASS_COLOURS[cls] || null;

function fmtTime(ts) {
  return new Date(ts * 1000).toLocaleTimeString(S.uiLang, { hour: "2-digit", minute: "2-digit" });
}
function fmtDay(ts) {
  const d = new Date(ts * 1000);
  const today = new Date();
  if (d.toDateString() === today.toDateString()) return S.uiLang === "tr" ? "Bugün" : "Today";
  return d.toLocaleDateString(S.uiLang, { weekday: "long", day: "numeric", month: "long" });
}
const langName = (code) => S.languages[code] || S.languages[(code || "").split("-")[0]] || (code || "?").toUpperCase();
const engineName = (id) => (S.engines.find((e) => e.id === id) || {}).name || id;
// "Gemini · gemini-2.5-flash": the engine, and the model for AI engines
function engineLabel(id) {
  const en = S.engines.find((e) => e.id === id);
  if (!en) return id;
  const model = String((((S.cfg.engine_settings || {})[id] || {}).model) || (en.defaults || {}).model || "").trim();
  return model ? `${en.name} · ${model}` : en.name;
}

function sortedConvs(section) {
  const q = S.search.trim().toLowerCase();
  return [...S.convs.values()]
    .filter((c) => c.section === section)
    .filter((c) => {
      if (!q) return true;
      const cc = contactCfg(c.id);
      return [c.title, cc.nickname, cc.note, c.preview].some((s) => (s || "").toLowerCase().includes(q)) || !!S.hits[c.id];
    })
    .sort((a, b) => (!!contactCfg(b.id).pinned - !!contactCfg(a.id).pinned) || b.last - a.last);
}

// ---------------------------------------------------------------- sidebar

function renderAll() {
  renderSections(); renderContacts(); renderStatus(); renderChat();
}

function renderSections() {
  const nav = $("sections");
  nav.replaceChildren();
  const sections = ["whispers", "groups"];
  if (S.cfg.channels_tab) sections.push("channels");
  for (const sec of sections) {
    const unread = [...S.convs.values()].filter((c) => c.section === sec && !contactCfg(c.id).muted)
      .reduce((n, c) => n + (c.unread || 0), 0);
    nav.append(h("button", {
      type: "button", role: "tab", "aria-selected": String(sec === S.section),
      style: `--sec-colour: ${SECTION_COLOUR[sec]}`,
      onclick: () => { S.section = sec; renderSections(); renderContacts(); },
    }, T(sec), unread ? h("span", { class: "count", text: unread > 99 ? "99+" : unread }) : null));
  }
}

function renderContacts() {
  const ul = $("contacts");
  ul.replaceChildren();
  const list = sortedConvs(S.section);
  if (!list.length) {
    ul.append(h("li", { class: "none", text: S.search ? T("noMatch") : T("noContacts") }));
    return;
  }
  for (const c of list) {
    const cc = contactCfg(c.id);
    const colour = classColour(c.cls);
    const li = h("li", {
      class: "contact" + (cc.muted ? " muted" : ""), role: "option", tabindex: "0",
      "aria-selected": String(c.id === S.active),
      style: `--accent: ${accentFor(c.id)};${colour ? ` --name: ${colour};` : ""}`,
      onclick: () => openConv(c.id),
      onkeydown: (e) => { if (e.key === "Enter") openConv(c.id); },
      oncontextmenu: (e) => { e.preventDefault(); contactMenu(c, e.clientX, e.clientY); },
    },
    h("span", { class: "name", text: displayName(c) }),
    h("span", { class: "time", text: c.last ? fmtTime(c.last) : "" }),
    S.hits[c.id] && S.search.trim()
      ? h("span", { class: "preview hit", text: "🔍 " + S.hits[c.id].text })
      : h("span", { class: "preview", text: (c.preview_out ? T("you") + ": " : "") + (c.preview || "") }),
    h("span", { class: "badges" },
      cc.pinned ? h("span", { class: "flag", title: T("pin"), text: "▲" }) : null,
      cc.muted ? h("span", { class: "flag", title: T("mute"), text: "◌" }) : null,
      c.unread && !cc.muted ? h("span", { class: "unread", text: c.unread > 99 ? "99+" : c.unread }) : null));
    ul.append(li);
  }
}

function renderStatus() {
  const box = $("status");
  const connected = ["connected", "idle", "demo"].includes(S.status);
  box.classList.toggle("connected", connected);
  const warn = ["lost", "nostrip", "nowow", "noperm"].includes(S.status);
  let text = T(["connected", "idle", "demo", "searching", ...(warn ? [S.status] : [])].includes(S.status) ? S.status : "starting");
  box.classList.toggle("warn", warn);
  box.title = warn ? T(S.status + "Help") : "";
  if (S.translated) text += " · " + T("translatedCount", S.translated);
  if (connected && !S.demo && S.version && S.addonVersion && S.addonVersion !== S.version) {
    text = T("versionMismatch", S.addonVersion, S.version);
    box.title = T("versionMismatchHelp");
  }
  $("status-text").textContent = text;
  const resting = Object.keys(S.resting || {});
  const firstReady = S.chain.find((id) => !resting.includes(id));
  $("status-engine").textContent = (firstReady ? engineLabel(firstReady) : (S.chain.length ? T("engineResting", S.chain.length) : "—")) + " ▾";
  $("status-engine").title = T("pickEngineTip") + "\n" + S.chain.map(engineName).join(" › ");
}

// The quick engine and model picker (the engine name at the bottom left).
function engineMenu(anchor) {
  // a local engine (Ollama...) only once it is turned on: it may not be running
  const ready = S.engines.filter((en) => engineReady(en, S.cfg) && (S.chain.includes(en.id) || !S.localEngines.includes(en.id)));
  const order = (id) => { const i = S.chain.indexOf(id); return i < 0 ? 99 : i; };
  ready.sort((a, b) => order(a.id) - order(b.id));
  const current = S.chain[0];
  const items = [{ heading: T("pickEngine") }];
  for (const en of ready) {
    const chosen = String((((S.cfg.engine_settings || {})[en.id] || {}).model) || (en.defaults || {}).model || "");
    const models = en.kind === "ai" && (en.models || []).length ? [...new Set([chosen, ...en.models].filter(Boolean))] : [""];
    for (const model of models) {
      const on = en.id === current && (!model || model === chosen);
      items.push({ label: (on ? "✓ " : "   ") + en.name + (model ? " · " + model : ""), run: () => chooseEngine(en.id, model) });
    }
  }
  items.push({ sep: true }, { label: T("moreEngines"), run: () => openSettings("engines") });
  const r = anchor.getBoundingClientRect();
  const menu = $("context-menu");
  showMenu(menu, r.left, r.top, items, anchor);
  menu.style.top = Math.max(6, r.top - menu.offsetHeight - 6) + "px";
}

async function chooseEngine(id, model) {
  const r = await S.api.choose_engine(id, model || "");
  if (r && r.state) { applyState(r.state); renderStatus(); }
}

function contactMenu(c, x, y) {
  const cc = contactCfg(c.id);
  showMenu($("context-menu"), x, y, [
    { label: cc.pinned ? T("unpin") : T("pin"), run: () => setContact(c.id, "pinned", !cc.pinned) },
    { label: cc.muted ? T("unmute") : T("mute"), run: () => setContact(c.id, "muted", !cc.muted) },
    { label: T("nickname"), run: () => {
      const v = prompt(T("nicknamePrompt"), cc.nickname || "");
      if (v !== null) setContact(c.id, "nickname", v.trim().slice(0, 32));
    } },
    { label: T("note"), run: () => {
      const v = prompt(T("notePrompt"), cc.note || "");
      if (v !== null) setContact(c.id, "note", v.trim().slice(0, 200));
    } },
    { sep: true },
    { label: T("markRead"), run: () => { c.unread = 0; S.api.set_active(S.active, document.hasFocus()); renderSections(); renderContacts(); } },
    { sep: true },
    { label: T("exportTxt"), run: () => exportConv(c, "txt") },
    { label: T("exportHtml"), run: () => exportConv(c, "html") },
    { sep: true },
    { label: T("deleteConv"), run: () => {
      if (confirm(T("deleteConvConfirm", c.title))) S.api.delete_conversation(c.id);
    } },
  ]);
}

async function exportConv(c, fmt) {
  const r = await S.api.export_conversation(c.id, fmt);
  if (r && r.ok) alert(T("exported", r.path));
  else if (r && !r.cancelled) alert(T("exportFailed"));
}

async function setContact(id, field, value) {
  S.cfg.contacts = S.cfg.contacts || {};
  const entry = S.cfg.contacts[id] = S.cfg.contacts[id] || {};
  if (value === "" || value === false || value === null) delete entry[field]; else entry[field] = value;
  if (field === "langs") { await S.api.set_contact(id, field, value); return; }
  await S.api.set_contact(id, field, value);
  renderSections(); renderContacts(); if (id === S.active) renderHead();
}

// ---------------------------------------------------------------- menus

function showMenu(menu, x, y, items, anchor) {
  // a menu opened from inside a dialog has to be inside it to be seen
  const dialog = anchor?.closest?.("dialog[open]");
  if (menu.id === "context-menu") {
    const home = dialog || document.body;
    if (menu.parentElement !== home) home.append(menu);
  }
  menu.replaceChildren();
  for (const it of items) {
    if (it.sep) { menu.append(h("li", { class: "sep", role: "separator" })); continue; }
    if (it.heading) { menu.append(h("li", { class: "label", text: it.heading })); continue; }
    menu.append(h("li", { role: "none" }, h("button", {
      type: "button", role: "menuitem", text: it.label, title: it.label,
      onclick: () => { hideMenus(); it.run(); },
    })));
  }
  menu.hidden = false;
  const r = menu.getBoundingClientRect();
  menu.style.left = Math.max(6, Math.min(x, innerWidth - r.width - 6)) + "px";
  menu.style.top = Math.max(6, Math.min(y, innerHeight - r.height - 6)) + "px";
  menu.querySelector("button")?.focus();
}
function hideMenus() {
  const menu = $("context-menu");
  menu.hidden = true; $("quick-menu").hidden = true;
  if (menu.parentElement !== document.body) document.body.append(menu);
}

// ---------------------------------------------------------------- conversation

async function openConv(id) {
  S.active = id;
  const c = S.convs.get(id);
  if (c) { c.unread = 0; S.section = c.section; }
  S.api.set_active(id, document.hasFocus());
  S.msgs.set(id, await S.api.messages(id));
  $("results").hidden = true;
  renderAll();
  const draft = (S.cfg.drafts || {})[id] || "";
  $("reply").value = draft;
}

function renderChat() {
  const c = S.active && S.convs.get(S.active);
  $("chat-head").hidden = $("log").hidden = $("composer").hidden = $("langbar").hidden = !c;
  const empty = $("empty");
  empty.hidden = !!c;
  if (!c) {
    empty.replaceChildren();
    if (S.convs.size) {
      empty.append(h("p", { text: T("emptyPick") }));
    } else {
      empty.append(h("h2", { text: T("emptyTitle") }));
      const ol = h("ol");
      for (const step of T("emptySteps")) ol.append(h("li", {}, ...richText(step)));
      empty.append(ol);
    }
    return;
  }
  $("chat").style.setProperty("--accent", accentFor(c.id));
  renderHead();
  renderLog();
  renderLangbar();
}

function renderHead() {
  const c = S.convs.get(S.active);
  if (!c) return;
  const cc = contactCfg(c.id);
  const colour = classColour(c.cls);
  $("chat-head").style.cssText = colour ? `--name: ${colour}` : "";
  $("chat-title").textContent = displayName(c);
  const sub = $("chat-sub");
  sub.replaceChildren();
  let line;
  if (c.id.startsWith("w:")) line = c.bnet ? T("bnetSub") : T("whisperSub", c.lang && c.lang !== S.my ? langName(c.lang) : "");
  else if (c.id === "c:nearby") line = T("nearbySub");
  else if (c.id.startsWith("g:")) line = T("groupSub");
  else line = T("channelSub", c.number);
  sub.append(line);
  if (cc.nickname) sub.append(" · " + c.title);
  if (cc.note) sub.append(" · ", h("span", { class: "tag", text: cc.note }));
  const pin = $("btn-pin"), mute = $("btn-mute");
  pin.textContent = cc.pinned ? T("unpin") : T("pin");
  pin.setAttribute("aria-pressed", String(!!cc.pinned));
  mute.textContent = cc.muted ? T("unmute") : T("mute");
  mute.setAttribute("aria-pressed", String(!!cc.muted));
}

function hiddenLine(m) {
  const c = S.convs.get(m.conv);
  return m.state === "same" && !S.cfg.show_untranslated && c && c.section === "channels";
}

function renderLog() {
  const log = $("log");
  log.replaceChildren();
  let prev = null;
  for (const m of S.msgs.get(S.active) || []) {
    if (hiddenLine(m)) continue;
    if (!prev || fmtDay(prev.ts) !== fmtDay(m.ts)) log.append(h("div", { class: "day", text: fmtDay(m.ts) }));
    const node = messageNode(m, prev);
    const q = S.search.trim().toLowerCase();
    if (q.length >= 2 && ((m.text || "").toLowerCase().includes(q) || (m.tr || "").toLowerCase().includes(q))) {
      node.classList.add("found");
    }
    log.append(node);
    prev = m;
  }
  log.scrollTop = log.scrollHeight;
  const hit = S.hits[S.active] && S.search.trim() ? log.querySelectorAll(".msg.found") : [];
  if (hit.length) hit[hit.length - 1].scrollIntoView({ block: "center" });
}

function isFirst(m, prev) {
  return !prev || prev.who !== m.who || prev.out !== m.out || m.ts - prev.ts > 180;
}

function messageNode(m, prev) {
  const first = isFirst(m, prev);
  const colour = classColour(m.cls);
  const node = h("div", {
    class: `msg ${m.out ? "out" : "in"} ${m.state}` + (first ? " first" : "") + (m.mention ? " mention" : ""),
    "data-id": m.id, style: colour ? `--name: ${colour}` : "",
  });
  if (first) {
    node.append(h("div", { class: "meta" },
      h("span", { class: "who", text: m.out ? T("you") : m.who }),
      h("span", { class: "at", text: fmtTime(m.ts) })));
  }
  const showOrig = S.cfg.show_original !== false;
  if (m.out) {
    const bubble = h("div", { class: "bubble" }, h("div", { class: "main", text: m.text }));
    if (m.tr) bubble.append(h("div", { class: "orig" }, h("span", { class: "lang", text: T("youWrote") }), m.tr));
    if (m.tr && m.engine) bubble.append(h("div", { class: "via", text: T("via", engineLabel(m.engine)) }));
    node.append(bubble);
    const badges = messageBadges(m);
    if (badges) node.append(badges);
    const mine = messageTools(m);
    if (mine.length) node.append(h("div", { class: "tools" }, mine));
    return node;
  }
  if (m.state === "done" && m.tr) {
    node.append(h("div", { class: "main", text: m.tr }));
    if (showOrig) node.append(h("div", { class: "orig" }, h("span", { class: "lang", text: (m.lang || "?").toUpperCase() }), m.text));
    if (m.engine) node.append(h("div", { class: "via", text: T("via", engineLabel(m.engine)) }));
  } else {
    node.append(h("div", { class: "main", text: m.text }));
  }
  if (m.state === "pending") node.append(h("div", { class: "note", text: T("translating") }));
  if (m.state === "error") {
    node.append(h("div", { class: "note err" }, `${T("failed")}: ${m.err} `,
      h("button", { type: "button", text: T("retry"), onclick: () => S.api.retranslate(m.id, "") })));
  }
  const tools = h("div", { class: "tools" },
    h("button", { type: "button", text: T("copy"), onclick: () => S.api.copy(m.tr || m.text) }),
    m.tr ? h("button", { type: "button", text: T("copyOrig"), onclick: () => S.api.copy(m.text) }) : null,
    h("button", { type: "button", text: "⟳", title: T("retranslateWith"), "aria-label": T("retranslateWith"),
      onclick: (e) => retranslateMenu(m, e) }),
    ...messageTools(m));
  if (m.engine) tools.title = T("via", engineLabel(m.engine));
  const badges = messageBadges(m);
  if (badges) node.append(badges);
  node.append(tools);
  return node;
}

function retranslateMenu(m, e) {
  const r = e.currentTarget.getBoundingClientRect();
  const ready = S.engines.filter((en) => engineReady(en, S.cfg));
  showMenu($("context-menu"), r.left - 160, r.bottom + 4, [
    { heading: T("retranslateWith") },
    ...ready.map((en) => ({ label: en.name, run: () => S.api.retranslate(m.id, en.id) })),
  ]);
}

function appendMessage(m) {
  if (hiddenLine(m)) return;
  const log = $("log");
  const atEnd = log.scrollHeight - log.scrollTop - log.clientHeight < 60;
  const list = (S.msgs.get(m.conv) || []).filter((x) => !hiddenLine(x));
  const idx = list.findIndex((x) => x.id === m.id);
  const prev = idx > 0 ? list[idx - 1] : null;
  if (!prev || fmtDay(prev.ts) !== fmtDay(m.ts)) log.append(h("div", { class: "day", text: fmtDay(m.ts) }));
  log.append(messageNode(m, prev));
  if (atEnd || m.out) log.scrollTop = log.scrollHeight;
}

function replaceMessage(m) {
  const old = $("log").querySelector(`[data-id="${m.id}"]`);
  if (!old) { appendMessage(m); return; }
  if (hiddenLine(m)) { old.remove(); return; }
  const list = S.msgs.get(m.conv) || [];
  const idx = list.findIndex((x) => x.id === m.id);
  const log = $("log");
  const atEnd = log.scrollHeight - log.scrollTop - log.clientHeight < 60;
  old.replaceWith(messageNode(m, idx > 0 ? list[idx - 1] : null));
  if (atEnd) log.scrollTop = log.scrollHeight;
}

// Our own UI strings may use <b> and <code>; build them as elements, never as HTML.
function richText(str) {
  return str.split(/(<b>.*?<\/b>|<code>.*?<\/code>)/).filter(Boolean).map((part) => {
    const m = part.match(/^<(b|code)>(.*)<\/\1>$/);
    return m ? h(m[1], { text: m[2] }) : document.createTextNode(part);
  });
}

// A link or file dropped on the window must never open inside it.
function blockDrops() {
  const editable = (t) => t instanceof Element && t.closest("textarea, input");
  const hasFiles = (e) => [...(e.dataTransfer?.types || [])].includes("Files");
  for (const type of ["dragover", "drop"]) {
    window.addEventListener(type, (e) => {
      if (hasFiles(e) || !editable(e.target)) {
        e.preventDefault();
        if (e.dataTransfer) e.dataTransfer.dropEffect = "none";
      }
    }, true);
  }
}

// ---------------------------------------------------------------- replying

const sameLang = (a, b) => !!a && !!b && a.split("-")[0] === b.split("-")[0];
const favorites = () => (S.cfg.favorite_languages || ["en", "de", "fr", "es", "ru"]).filter((c) => c in S.languages && !sameLang(c, S.my));

// Languages picked for this conversation's replies. "" = send as typed.
function selectedTargets(c) {
  if (S.targets.has(c.id)) return S.targets.get(c.id);
  const saved = contactCfg(c.id).langs;
  if (Array.isArray(saved) && saved.length) {
    const list = saved.map((x) => (x === "none" ? "" : x)).filter((x) => x === "" || x in S.languages);
    if (list.length) return list;
  }
  if (c.lang && c.lang !== "?" && sameLang(c.lang, S.my)) return [""];   // they write in my language
  if (c.lang && c.lang !== "?" && c.lang in S.languages) return [c.lang];
  return sameLang(S.my, "en") ? [""] : ["en"];
}

function setTargets(c, list, persist = true) {
  if (!list.length) list = [""];
  S.targets.set(c.id, list);
  if (persist) setContact(c.id, "langs", list.length === 1 && list[0] === "" ? ["none"] : list);
  renderLangbar();
}

function toggleTarget(c, code, additive) {
  let list = selectedTargets(c).filter((x) => x !== "none");
  if (code === "") list = [""];
  else if (!additive) list = [code];
  else {
    list = list.filter((x) => x !== "");
    list = list.includes(code) ? list.filter((x) => x !== code) : [...list, code];
  }
  setTargets(c, list);
}

function renderLangbar() {
  const c = S.active && S.convs.get(S.active);
  const bar = $("langbar");
  bar.replaceChildren();
  if (!c) return;
  const picked = selectedTargets(c).map((x) => (x === "none" ? "" : x));
  const codes = [...favorites()];
  for (const x of picked) if (x && !codes.includes(x)) codes.push(x);
  const chip = (code, label, title) => h("button", {
    type: "button", text: label, title, "aria-pressed": String(picked.includes(code)),
    onclick: (e) => toggleTarget(c, code, e.ctrlKey || e.metaKey || e.shiftKey || picked.length > 1 || multiMode),
    oncontextmenu: (e) => { if (!code) return; e.preventDefault(); favMenu(code, e.clientX, e.clientY); },
  });
  bar.append(chip("", T("noTranslateChip"), T("noTranslate")));
  for (const code of codes) bar.append(chip(code, code.split("-")[0].toUpperCase() + (code.includes("-") ? code.slice(2) : ""), langName(code)));
  bar.append(h("button", { type: "button", class: "add", text: T("addLang"), "aria-haspopup": "menu",
    onclick: (e) => addLangMenu(c, e) }));
  bar.append(h("button", { type: "button", class: "add", text: multiMode ? T("multiOn") : T("multiOff"),
    "aria-pressed": String(multiMode), title: T("langHint"),
    onclick: () => { multiMode = !multiMode; renderLangbar(); } }));
}
let multiMode = false;

function addLangMenu(c, e) {
  const r = e.currentTarget.getBoundingClientRect();
  const fav = favorites();
  const items = Object.entries(S.languages).filter(([code]) => !sameLang(code, S.my) && !fav.includes(code))
    .map(([code, name]) => ({ label: `${name} (${code})`, run: () => {
      S.cfg.favorite_languages = [...fav, code];
      S.api.save_settings({ favorite_languages: S.cfg.favorite_languages });
      toggleTarget(c, code, multiMode);
    } }));
  showMenu($("context-menu"), r.left, r.top - Math.min(items.length * 34, 360) - 8, items);
}

function favMenu(code, x, y) {
  showMenu($("context-menu"), x, y, [{ label: `${T("removeFav")}: ${langName(code)}`, run: () => {
    S.cfg.favorite_languages = favorites().filter((f) => f !== code);
    S.api.save_settings({ favorite_languages: S.cfg.favorite_languages });
    renderLangbar();
  } }]);
}

function resultCard(c, r, original) {
  const card = h("div", { class: "result" + (r.error ? " err" : "") });
  card.append(h("span", { class: "code", text: r.lang ? r.lang.split("-")[0].toUpperCase() : "—", title: r.lang ? langName(r.lang) : T("noTranslate") }));
  card.append(h("div", { class: "text", text: r.error ? `${T("replyFailed")}: ${r.error}` : r.text }));
  if (!r.error) {
    card.append(h("button", { type: "button", class: "copy", text: T("copyThis"), onclick: async () => {
      const res = await S.api.copy_reply(c.id, r.text, original);
      markCopied(card, res);
    } }));
    if (r.back) card.append(h("div", { class: "back", text: r.back }));
  }
  return card;
}

function markCopied(card, res) {
  const box = $("results");
  box.querySelectorAll(".result.copied").forEach((el) => {
    el.classList.remove("copied"); el.querySelector(".copy").textContent = T("copyThis");
  });
  box.querySelector(".how")?.remove();
  if (res && res.ok && res.copied) {
    card.classList.add("copied");
    card.querySelector(".copy").textContent = T("copiedThis");
  }
  const how = !res || !res.ok || !res.copied ? T("copyFailed") : res.focused ? T("howToJumped") : T("howTo");
  box.append(h("div", { class: "how" + (!res || !res.copied ? " err" : ""), text: (res && res.full ? `${res.full} · ` : "") + how }));
}

async function sendReply(text) {
  const c = S.convs.get(S.active);
  text = (text ?? $("reply").value).trim();
  if (!c || !text || S.sendBusy) return;
  const targets = selectedTargets(c).map((x) => (x === "none" ? "" : x));
  S.sendBusy = true;
  $("send").disabled = true;
  const box = $("results");
  box.hidden = false;
  box.replaceChildren(h("div", { class: "how", text: T("translating") + "…" }));
  S.lastOriginal = text;
  try {
    if (targets.length === 1) {
      // one language: translate and copy straight away
      const res = await S.api.send_reply(c.id, text, targets[0]);
      box.replaceChildren();
      if (!res.ok) {
        box.append(resultCard(c, { lang: targets[0], error: res.error }, text));
      } else {
        const card = resultCard(c, { lang: targets[0], text: res.text, back: res.back }, text);
        box.append(card);
        markCopied(card, res);
      }
    } else {
      // several languages: show them all, copy the one you pick
      const results = await S.api.preview_reply(text, targets);
      box.replaceChildren(...results.map((r) => resultCard(c, r, text)));
    }
  } catch (err) {
    box.replaceChildren(h("div", { class: "how err", text: `${T("replyFailed")}: ${err}` }));
  } finally {
    S.sendBusy = false;
    $("send").disabled = false;
    $("reply").select();
  }
}

function quickMenu() {
  const btn = $("btn-quick").getBoundingClientRect();
  const items = (S.cfg.quick_replies || []).slice(0, 10).map((q) => ({ label: q, run: () => sendReply(q) }));
  if (!items.length) items.push({ label: T("settings"), run: () => openSettings("replies") });
  const menu = $("quick-menu");
  showMenu(menu, btn.right - 240, btn.top - 12 - items.length * 34, items);
}

// ---------------------------------------------------------------- sounds

let audioCtx = null;
function playSound(kind) {
  if (!kind || kind === "none") return;
  try {
    audioCtx = audioCtx || new AudioContext();
    const ctx = audioCtx, now = ctx.currentTime;
    const tone = (freq, start, dur, type = "sine", vol = 0.18) => {
      const o = ctx.createOscillator(), g = ctx.createGain();
      o.type = type; o.frequency.value = freq;
      g.gain.setValueAtTime(0, now + start);
      g.gain.linearRampToValueAtTime(vol, now + start + 0.01);
      g.gain.exponentialRampToValueAtTime(0.0001, now + start + dur);
      o.connect(g).connect(ctx.destination);
      o.start(now + start); o.stop(now + start + dur + 0.05);
    };
    if (kind === "chime") { tone(880, 0, 0.35); tone(1318.5, 0.12, 0.5); }
    else if (kind === "ping") { tone(1568, 0, 0.25, "triangle", 0.15); }
    else if (kind === "bell") { tone(659.3, 0, 0.9, "sine", 0.2); tone(1318.5, 0, 0.6, "sine", 0.06); tone(1977, 0, 0.4, "sine", 0.03); }
    else if (kind === "whisper") { tone(523.3, 0, 0.18, "sine", 0.12); tone(784, 0.09, 0.3, "sine", 0.12); }
  } catch { /* no audio device */ }
}

// ---------------------------------------------------------------- settings

let draft = null;
let settingsPage = "general";

function engineReady(en, cfg) {
  const s = { ...en.defaults, ...((cfg.engine_settings || {})[en.id] || {}) };
  return en.needs.every((n) => String(s[n] || "").trim());
}

function openSettings(page) {
  draft = JSON.parse(JSON.stringify(S.cfg));
  settingsPage = page || settingsPage;
  $("settings-note").textContent = "";
  renderSettings();
  $("settings").showModal();
}

function renderSettings() {
  const pages = [
    ["general", T("tabGeneral"), pageGeneral], ["connection", T("tabConnection"), pageConnection],
    ["engines", T("tabEngines"), pageEngines],
    ["replies", T("tabReplies"), pageReplies], ["alerts", T("tabAlerts"), pageAlerts],
    ["look", T("tabLook"), pageLook], ["features", T("tabFeatures"), pageFeatures],
    ["privacy", T("tabPrivacy"), pagePrivacy],
  ];
  const nav = $("settings-nav");
  nav.replaceChildren(...pages.map(([id, label]) => h("button", {
    type: "button", text: label, "aria-current": String(id === settingsPage),
    onclick: () => { settingsPage = id; renderSettings(); },
  })));
  const page = pages.find((p) => p[0] === settingsPage) || pages[0];
  const box = h("section", { class: "page" }, h("h3", { text: page[1] }));
  page[2](box);
  $("settings-pages").replaceChildren(box);
}

const field = (label, control, help) =>
  h("div", { class: "field" }, h("span", {}, label, help ? h("small", { text: help }) : null), control);

function checkbox(label, get, set) {
  return h("label", { class: "check" },
    h("input", { type: "checkbox", checked: !!get(), onchange: (e) => set(e.target.checked) }), label);
}

function select(options, value, onchange) {
  const sel = h("select", { onchange: (e) => onchange(e.target.value) },
    options.map(([v, label]) => h("option", { value: v, text: label })));
  sel.value = value;
  return sel;
}

function pageGeneral(box) {
  box.append(h("p", { text: T("generalIntro") }));
  const langs = [["auto", `${T("auto")} (${langName(S.my)})`], ...Object.entries(S.languages)];
  box.append(field(T("myLanguage"), select(langs, draft.my_language || "auto", (v) => { draft.my_language = v; }), T("myLanguageHelp")));
  box.append(field(T("uiLanguage"), select([["auto", T("auto")], ["tr", "Türkçe"], ["en", "English"]],
    draft.ui_language || "auto", (v) => { draft.ui_language = v; })));
  const types = ["whisper", "party", "raid", "instance", "guild", "officer", "say", "yell", "channel"];
  const names = { whisper: "Whisper", party: "Party", raid: "Raid", instance: "Instance", guild: "Guild",
    officer: "Officer", say: "Say", yell: "Yell", channel: "Trade / General / LFG" };
  draft.translate = draft.translate || {};
  box.append(field(T("translateTypes"), h("div", { class: "checks" }, types.map((t) =>
    checkbox(names[t], () => draft.translate[t] !== false, (v) => { draft.translate[t] = v; })))));
  box.append(checkbox(T("showOriginal"), () => draft.show_original !== false, (v) => { draft.show_original = v; }));
  box.append(checkbox(T("showUntranslated"), () => draft.show_untranslated, (v) => { draft.show_untranslated = v; }));
  box.append(checkbox(T("aiContext"), () => draft.ai_context !== false, (v) => { draft.ai_context = v; }));
  box.append(checkbox(T("aiChannels"), () => draft.ai_channels, (v) => { draft.ai_channels = v; }));
}

function pageConnection(box) {
  box.append(h("p", { text: T(IS_MAC ? "connectionIntroMac" : "connectionIntro") }));
  const status = ["connected", "idle", "demo"].includes(S.status) ? T("connected")
    : T(["searching", "lost", "nostrip", "nowow", "noperm"].includes(S.status) ? S.status : "starting");
  box.append(field(T("connectionNow"), h("strong", { text: status })));
  const input = h("input", {
    type: "text", value: draft.wow_folder || "", spellcheck: false,
    placeholder: IS_MAC ? "/Applications/World of Warcraft" : "C:\\Program Files (x86)\\World of Warcraft",
    oninput: (e) => { draft.wow_folder = e.target.value.trim(); },
  });
  box.append(field(T("wowFolder"), input, T(IS_MAC ? "wowFolderHelpMac" : "wowFolderHelp")));
  box.append(h("div", { class: "actions", style: "margin:2px 0 14px" },
    h("button", { type: "button", class: "btn small", text: T("chooseFolder"), onclick: async () => {
      const r = await S.api.choose_wow_folder();
      if (r && r.ok) { draft.wow_folder = r.path; input.value = r.path; }
    } }),
    h("button", { type: "button", class: "btn ghost small", text: T("findAlone"),
      onclick: () => { draft.wow_folder = ""; input.value = ""; } })));
  if (IS_MAC) {
    box.append(h("p", { class: "hint", text: T("screenPermHelp") }));
    box.append(h("div", { class: "actions" }, h("button", { type: "button", class: "btn ghost small",
      text: T("openScreenSettings"), onclick: () => S.api.open_screen_settings() })));
  }
  const out = h("pre", { class: "check-out", hidden: true });
  const run = h("button", { type: "button", class: "btn small", text: T("checkConnection"), onclick: async () => {
    run.disabled = true;
    out.hidden = false;
    out.textContent = T("checking");
    try {
      const r = await S.api.check_connection();
      out.textContent = checkSummary(r) + "\n\n" + JSON.stringify(r, null, 2);
    } catch (e) {
      out.textContent = String(e);
    }
    run.disabled = false;
  } });
  box.append(h("p", { class: "hint", text: T("checkConnectionHelp") }), h("div", { class: "actions" }, run), out);
}

function checkSummary(r) {
  if (!r) return "";
  if (!r.screen_access) return "✗ " + T("noperm");
  if (!Array.isArray(r.wow_window)) return "✗ " + T("nowow");
  if (r.capture_error) return "✗ " + T("checkNoPicture");
  if (r.picture && r.picture.brightness < 2) return "✗ " + T("checkBlack");
  if (!r.strip_found) return "✗ " + T("checkNoStrip");
  if (!r.strip_read) return "✗ " + T("checkUnreadable");
  return "✓ " + T("checkOk");
}

function pageEngines(box) {
  box.append(h("p", { text: T("enginesIntro") }));
  box.append(checkbox(T("offlineOnly"), () => !!draft.offline_only, (v) => { draft.offline_only = v; renderSettings(); }));
  if (draft.offline_only) box.append(h("p", { class: "hint", text: T("offlineOnlyHelp") }));
  box.append(checkbox(T("gameTerms"), () => draft.game_terms !== false, (v) => { draft.game_terms = v; }));
  box.append(h("p", { class: "hint", text: T("gameTermsHelp") }));
  const terms = draft.glossary == null ? (S.glossaryDefault || []) : draft.glossary;
  box.append(field(T("glossary"), h("textarea", {
    value: terms.join(", "),
    oninput: (e) => { draft.glossary = e.target.value.split(/[,\n]/).map((s) => s.trim()).filter(Boolean).slice(0, 150); },
  }), T("glossaryHelp")));
  box.append(h("div", { class: "actions", style: "margin:2px 0 14px" }, h("button", { type: "button", class: "btn ghost small", text: T("glossaryReset"),
    onclick: () => { draft.glossary = null; renderSettings(); } })));
  draft.engine_settings = draft.engine_settings || {};
  const order = [...(draft.engines || [])];
  const all = [...order.map((id) => S.engines.find((e) => e.id === id)).filter(Boolean),
    ...S.engines.filter((e) => !order.includes(e.id))];
  all.forEach((en) => {
    const on = order.includes(en.id);
    const s = draft.engine_settings[en.id] = { ...(draft.engine_settings[en.id] || {}) };
    const card = h("div", { class: "engine" + (on ? "" : " off") });
    const move = (dir) => {
      const i = draft.engines.indexOf(en.id), j = i + dir;
      if (i < 0 || j < 0 || j >= draft.engines.length) return;
      [draft.engines[i], draft.engines[j]] = [draft.engines[j], draft.engines[i]];
      renderSettings();
    };
    card.append(h("div", { class: "engine-top" },
      h("span", { class: "order", text: on ? order.indexOf(en.id) + 1 : "·" }),
      h("input", { type: "checkbox", checked: on, "aria-label": `${en.name}: ${T("on")}`, onchange: (e) => {
        draft.engines = draft.engines || [];
        if (e.target.checked) draft.engines.push(en.id); else draft.engines = draft.engines.filter((x) => x !== en.id);
        renderSettings();
      } }),
      h("span", { class: "title", text: en.name }),
      h("span", { class: "kind", text: en.kind === "ai" ? T("kindAi") : T("kindMt") }),
      h("span", { class: "grow" }),
      on ? h("button", { type: "button", class: "move", text: "↑", title: T("up"), "aria-label": T("up"), onclick: () => move(-1) }) : null,
      on ? h("button", { type: "button", class: "move", text: "↓", title: T("down"), "aria-label": T("down"), onclick: () => move(1) }) : null));
    card.append(h("div", { class: "engine-note", text: (T("engineNotes") || {})[en.id] || en.note }));
    const body = h("div", { class: "engine-body" });
    const FIELD_ORDER = [["account", "text"], ["key", "password"], ["region", "text"], ["model", "text"], ["url", "text"], ["email", "email"]];
    const wanted = new Set([...en.needs, ...Object.keys(en.defaults)]);
    if (["libretranslate", "custom"].includes(en.id)) wanted.add("key");
    const fields = FIELD_ORDER.filter(([n]) => wanted.has(n)).map(([n, type]) => [n, T(n), type]);
    for (const [name, label, type] of fields) {
      body.append(h("div", { class: "row" }, h("label", { text: label, for: `f-${en.id}-${name}` }),
        h("input", { id: `f-${en.id}-${name}`, type, value: s[name] ?? en.defaults[name] ?? "", spellcheck: "false",
          list: name === "model" && (en.models || []).length ? `models-${en.id}` : null,
          placeholder: (en.env || []).includes(name) ? T("fromEnv") : en.defaults[name] || "", oninput: (e) => { s[name] = e.target.value.trim(); } })));
      if (name === "model" && (en.models || []).length)
        body.append(h("datalist", { id: `models-${en.id}` }, ...en.models.map((m) => h("option", { value: m }))));
    }
    const result = h("span", { class: "test-result" });
    body.append(h("div", { class: "actions" },
      h("button", { type: "button", class: "btn ghost small", text: T("test"), onclick: async () => {
        result.className = "test-result"; result.textContent = T("testing");
        const r = await S.api.test_engine(en.id, { ...en.defaults, ...s });
        result.className = "test-result " + (r.ok ? "ok" : "err");
        result.textContent = r.ok ? `✓ ${r.ms} ms — “${r.text}”` : `✗ ${r.error}`;
      } }),
      en.signup ? h("button", { type: "button", class: "linkish", text: T("getKey"), onclick: () => S.api.open_link(en.signup) }) : null,
      result));
    card.append(body);
    box.append(card);
  });
}

function pageReplies(box) {
  box.append(h("p", { text: T("repliesIntro") }));
  draft.favorite_languages = draft.favorite_languages || ["en", "de", "fr", "es", "ru"];
  box.append(field(T("favLangs"), h("div", { class: "checks" }, Object.entries(S.languages)
    .filter(([code]) => !sameLang(code, S.my)).map(([code, name]) => checkbox(name,
      () => draft.favorite_languages.includes(code),
      (v) => { draft.favorite_languages = v ? [...draft.favorite_languages, code] : draft.favorite_languages.filter((x) => x !== code); }))),
  T("favLangsHelp")));
  box.append(checkbox(T("chatPrefix"), () => draft.chat_prefix !== false, (v) => { draft.chat_prefix = v; }));
  box.append(checkbox(T("backTranslate"), () => draft.back_translate !== false, (v) => { draft.back_translate = v; }));
  box.append(checkbox(T("jumpToWow"), () => !!draft.jump_to_wow, (v) => { draft.jump_to_wow = v; }));
  box.append(checkbox(T("overlay"), () => draft.overlay !== false, (v) => { draft.overlay = v; }));
  box.append(checkbox(T("overlaySound"), () => draft.overlay_sound !== false, (v) => { draft.overlay_sound = v; }));
  box.append(field(T("quickReplies"), h("textarea", {
    value: (draft.quick_replies || []).join("\n"),
    oninput: (e) => { draft.quick_replies = e.target.value.split("\n").map((s) => s.trim()).filter(Boolean).slice(0, 10); },
  }), T("quickRepliesHelp")));
}

function pageAlerts(box) {
  box.append(h("p", { text: T("alertsIntro") }));
  const sounds = [["none", T("soundNone")], ["chime", T("soundChime")], ["ping", T("soundPing")],
    ["bell", T("soundBell")], ["whisper", T("soundWhisper")]];
  box.append(field(T("sound"), h("div", { style: "display:flex;gap:8px" },
    select(sounds, draft.sound || "chime", (v) => { draft.sound = v; }),
    h("button", { type: "button", class: "btn ghost small", text: T("preview"), onclick: () => playSound(draft.sound) }))));
  box.append(checkbox(T("soundGroups"), () => draft.sound_groups, (v) => { draft.sound_groups = v; }));
  box.append(checkbox(T("flash"), () => draft.flash_window !== false, (v) => { draft.flash_window = v; }));
}

function pageLook(box) {
  box.append(field(T("theme"), select([["midnight", T("themeMidnight")], ["daylight", T("themeDaylight")]],
    draft.theme || "midnight", (v) => { draft.theme = v; document.body.dataset.theme = v; })));
  box.append(field(T("fontScale"), select([["0.9", "90%"], ["1", "100%"], ["1.1", "110%"], ["1.25", "125%"], ["1.4", "140%"]],
    String(draft.font_scale || 1), (v) => { draft.font_scale = Number(v); applyScale(draft); })));
  box.append(field(T("chatScale"), select([["0.85", "85%"], ["1", "100%"], ["1.15", "115%"], ["1.3", "130%"], ["1.5", "150%"], ["1.75", "175%"]],
    String(draft.chat_scale || 1), (v) => { draft.chat_scale = Number(v); applyScale(draft); }), T("chatScaleHelp")));
  box.append(checkbox(T("onTop"), () => draft.always_on_top, (v) => { draft.always_on_top = v; }));
  box.append(checkbox(T("channelsTab"), () => draft.channels_tab !== false, (v) => { draft.channels_tab = v; }));
}

function pagePrivacy(box) {
  box.append(h("p", { text: T("privacyIntro") }));
  box.append(checkbox(T("saveHistory"), () => draft.save_history !== false, (v) => { draft.save_history = v; }));
  box.append(field(T("historyDays"), h("input", { type: "number", min: "1", max: "365", value: draft.history_days || 30,
    oninput: (e) => { draft.history_days = Math.max(1, Math.min(365, Number(e.target.value) || 30)); } })));
  box.append(h("p", {}, h("button", { type: "button", class: "btn danger small", text: T("clearHistory"), onclick: async () => {
    if (!confirm(T("clearConfirm"))) return;
    const st = await S.api.clear_history();
    S.convs.clear(); S.msgs.clear(); S.active = null;
    for (const c of st.conversations) S.convs.set(c.id, c);
    renderAll();
  } })));
}

async function saveSettings() {
  const st = await S.api.save_settings(draft);
  applyState(st);
  $("settings").close();
  if (S.active) S.msgs.set(S.active, await S.api.messages(S.active));   // features on or off
  renderAll();
  if ($("panel").open) closePanel();
}

// ---------------------------------------------------------------- wiring

let draftTimer = null;
function bindStatic() {
  $("btn-settings").addEventListener("click", () => openSettings());
  bindFeatures();
  $("settings-save").addEventListener("click", saveSettings);
  $("settings-cancel").addEventListener("click", () => {
    document.body.dataset.theme = S.cfg.theme || "midnight";
    applyScale(S.cfg);
    $("settings").close();
  });
  $("settings").addEventListener("close", () => {
    document.body.dataset.theme = S.cfg.theme || "midnight";
    applyScale(S.cfg);
  });
  let searchTimer = null;
  $("search").addEventListener("input", (e) => {
    S.search = e.target.value;
    renderContacts();
    clearTimeout(searchTimer);
    searchTimer = setTimeout(async () => {   // words inside the messages too
      const q = S.search.trim();
      S.hits = q.length >= 2 ? (await S.api.search(q)) || {} : {};
      renderContacts();
    }, 200);
  });
  $("composer").addEventListener("submit", (e) => { e.preventDefault(); sendReply(); });
  $("reply").addEventListener("input", (e) => {
    clearTimeout(draftTimer);
    const id = S.active, value = e.target.value;
    S.cfg.drafts = S.cfg.drafts || {};
    S.cfg.drafts[id] = value;
    draftTimer = setTimeout(() => S.api.save_draft(id, value), 600);
  });
  $("btn-quick").addEventListener("click", quickMenu);
  $("status-engine").addEventListener("click", (e) => engineMenu(e.currentTarget));
  $("btn-pin").addEventListener("click", () => setContact(S.active, "pinned", !contactCfg(S.active).pinned));
  $("btn-mute").addEventListener("click", () => setContact(S.active, "muted", !contactCfg(S.active).muted));
  document.addEventListener("click", (e) => {
    if (!e.target.closest(".menu") && !e.target.closest("#btn-quick") && !e.target.closest(".tools")
        && !e.target.closest("[data-menu]")) hideMenus();
  });
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") hideMenus();
    if ((e.ctrlKey || e.metaKey) && e.key === "f") { e.preventDefault(); $("search").focus(); }
  });
  window.addEventListener("focus", () => {
    S.api.set_active(S.active, true);
    const c = S.active && S.convs.get(S.active);
    if (c && c.unread) { c.unread = 0; renderSections(); renderContacts(); }
  });
  window.addEventListener("blur", () => S.api.set_active(S.active, false));
  window.addEventListener("beforeunload", () => S.api.flush && S.api.flush());
}

blockDrops();
boot();
