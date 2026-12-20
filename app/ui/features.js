// Optional features: pinned and tagged messages, tone hints, engine
// comparison and translation statistics. Each can be turned off in
// Settings > Features. Uses h(), T(), S and showMenu() from app.js.
// Chat text is only ever inserted as text, never as HTML.
"use strict";

const TAGS = [
  ["important", "#ff6b6b"], ["friend", "#5fd38d"], ["guild", "#40d27a"], ["trade", "#ffcf5a"],
  ["dungeon", "#5fb8ff"], ["raid", "#ff9a52"], ["quest", "#f2e15c"], ["pvp", "#c98bff"],
  ["followup", "#8fd3ff"], ["ignore", "#8a8f99"],
];
const TAG_PALETTE = ["#e88bd1", "#7fe0d0", "#f5a97f", "#a3be8c", "#b48ead", "#88c0d0", "#ebcb8b"];
const TONE_STYLE = {
  friendly: ["#5fd38d", "☺"], angry: ["#ff6b6b", "!"], sarcastic: ["#c98bff", "~"], joking: ["#ffcf5a", "☻"],
  toxic: ["#ff4f6d", "⚠"], urgent: ["#ff9a52", "⚡"], confused: ["#8fd3ff", "?"], helpful: ["#40d27a", "✚"],
  formal: ["#b8bfd6", "§"], unclear: ["#8a8f99", "…"],
};

const feat = (name) => S.cfg[`feature_${name}`] !== false;

// ---------------------------------------------------------------- tags

function allTags() {
  const out = TAGS.map(([id, color]) => ({ id, name: T(`tag_${id}`), color }));
  for (const t of S.cfg.custom_tags || []) out.push({ id: "c:" + t.name.toLowerCase(), name: t.name, color: t.color });
  return out;
}
function tagInfo(id) {
  return allTags().find((t) => t.id === id) || { id, name: id.replace(/^c:/, ""), color: "#8a8f99" };
}
function tagChip(id, onclick) {
  const t = tagInfo(id);
  return h(onclick ? "button" : "span", { type: onclick ? "button" : undefined, class: "tagchip",
    style: `--tag: ${t.color}`, text: "#" + t.name, onclick });
}

function tagMenu(anchor, current, onToggle) {
  const r = anchor.getBoundingClientRect();
  const has = new Set(current || []);
  showMenu($("context-menu"), r.left - 120, r.bottom + 4, [
    { heading: T("tagMsg") },
    ...allTags().map((t) => ({ label: (has.has(t.id) ? "✓ " : "    ") + t.name, run: () => onToggle(t.id) })),
    { sep: true },
    { label: T("manageTags"), run: () => openSettings("features") },
  ], anchor);
}

function toggled(list, id) {
  const has = (list || []).includes(id);
  return has ? list.filter((x) => x !== id) : [...(list || []), id];
}

// ---------------------------------------------------------------- on a message

// The row under a message: pin, tone and tags.
function messageBadges(m) {
  const row = h("div", { class: "badges" });
  if (m.pinned && feat("pins")) row.append(h("span", { class: "pinmark", text: "📌", title: T("pinned") }));
  if (!m.out && m.tone && feat("tone") && TONE_STYLE[m.tone]) {
    const [color, icon] = TONE_STYLE[m.tone];
    const label = m.tone === "unclear" ? T("tone_unclear")
      : (m.tone_sure ? T(`tone_${m.tone}`) : T("toneMaybe", T(`tone_${m.tone}`)));
    row.append(h("span", { class: "tone", style: `--tone: ${color}`, title: `${T("toneTitle")}: ${label}. ${T("toneNote")}` },
      h("i", { text: icon, "aria-hidden": "true" }), label));
  }
  if (feat("tags")) for (const id of m.tags || []) row.append(tagChip(id));
  return row.childNodes.length ? row : null;
}

// Extra buttons in a message's tool row.
function messageTools(m) {
  const out = [];
  if (feat("pins")) {
    out.push(h("button", { type: "button", text: "📌", title: m.pinned ? T("unpinMsg") : T("pinMsg"),
      "aria-label": m.pinned ? T("unpinMsg") : T("pinMsg"), "aria-pressed": String(!!m.pinned),
      onclick: () => S.api.pin_message(m.id, !m.pinned) }));
  }
  if (feat("tags")) {
    out.push(h("button", { type: "button", text: "#", title: T("tagMsg"), "aria-label": T("tagMsg"),
      onclick: (e) => tagMenu(e.currentTarget, m.tags, (id) => S.api.tag_message(m.id, toggled(m.tags, id))) }));
  }
  if (feat("compare") && !m.out && m.state !== "own") {
    out.push(h("button", { type: "button", text: "⇄", title: T("compare"), "aria-label": T("compare"),
      onclick: () => openCompare(m) }));
  }
  return out;
}

// ---------------------------------------------------------------- the shared panel

let panelTimer = null;
let panelKind = "";
function openPanel(kind, title) {
  clearInterval(panelTimer);
  panelKind = kind;
  $("panel").dataset.kind = kind;
  $("panel-title").textContent = title;
  $("panel-tools").replaceChildren();
  $("panel-body").replaceChildren();
  if (!$("panel").open) $("panel").showModal();
}
function closePanel() {
  clearInterval(panelTimer);
  panelKind = "";
  if ($("panel").open) $("panel").close();
}

// ---------------------------------------------------------------- saved messages

let savedFilter = "all";
async function openSaved() {
  openPanel("saved", T("savedTitle"));
  await renderSaved();
}

async function renderSaved() {
  if (panelKind !== "saved") return;
  const list = (await S.api.saved()) || [];
  const used = [...new Set(list.flatMap((e) => e.tags))];
  if (savedFilter !== "all" && savedFilter !== "pin" && !used.includes(savedFilter)) savedFilter = "all";
  const chip = (id, label, color) => h("button", {
    type: "button", class: "filter" + (savedFilter === id ? " on" : ""), style: color ? `--tag: ${color}` : "",
    "aria-pressed": String(savedFilter === id), text: label,
    onclick: () => { savedFilter = id; renderSaved(); },
  });
  const filters = h("div", { class: "filters" }, chip("all", T("savedAll")),
    feat("pins") ? chip("pin", "📌 " + T("savedPinned")) : null,
    ...used.map((id) => { const t = tagInfo(id); return chip(id, "#" + t.name, t.color); }));
  const shown = list.filter((e) => savedFilter === "all" || (savedFilter === "pin" ? e.pinned : e.tags.includes(savedFilter)));
  const body = $("panel-body");
  body.replaceChildren(filters);
  if (!shown.length) {
    body.append(h("p", { class: "panel-empty", text: list.length ? T("savedNoMatch") : T("savedEmpty") }));
    return;
  }
  const ul = h("ul", { class: "saved-list" });
  for (const e of shown) {
    const when = new Date(e.ts * 1000).toLocaleString(S.uiLang === "tr" ? "tr-TR" : undefined,
      { day: "numeric", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" });
    const colour = classColour(e.cls);
    const head = h("div", { class: "saved-head" },
      e.pinned ? h("span", { class: "pinmark", text: "📌", title: T("pinned") }) : null,
      h("span", { class: "who", style: colour ? `color: ${colour}` : "", text: e.out ? T("you") : e.who }),
      e.title && e.title !== e.who ? h("span", { class: "where", text: e.title }) : null,
      h("span", { class: "at", text: when }),
      ...e.tags.map((id) => tagChip(id)));
    const main = h("div", { class: "saved-text", text: e.out ? e.text : (e.tr || e.text) });
    const orig = !e.out && e.tr ? h("div", { class: "orig" }, h("span", { class: "lang", text: (e.lang || "?").toUpperCase() }), e.text) : null;
    const canOpen = S.convs.has(e.conv);
    const actions = h("div", { class: "saved-actions" },
      canOpen ? h("button", { type: "button", class: "btn ghost small", text: T("openConv"), onclick: () => { closePanel(); openConv(e.conv); } }) : null,
      h("button", { type: "button", class: "btn ghost small", text: T("copy"), onclick: () => S.api.copy(e.out ? e.text : (e.tr || e.text)) }),
      feat("pins") ? h("button", { type: "button", class: "btn ghost small", text: e.pinned ? T("unpinMsg") : T("pinMsg"),
        onclick: async () => { await S.api.update_saved(e.id, { pinned: !e.pinned }); renderSaved(); } }) : null,
      feat("tags") ? h("button", { type: "button", class: "btn ghost small", text: "# " + T("tagMsg"), "data-menu": "",
        onclick: (ev) => tagMenu(ev.currentTarget, e.tags, async (id) => { await S.api.update_saved(e.id, { tags: toggled(e.tags, id) }); renderSaved(); }) }) : null,
      h("button", { type: "button", class: "btn ghost small danger-text", text: T("removeSaved"),
        onclick: async () => { await S.api.update_saved(e.id, { remove: true }); renderSaved(); } }));
    ul.append(h("li", { class: "saved-item" }, head, main, orig, actions));
  }
  body.append(ul);
}

// ---------------------------------------------------------------- comparing engines

async function openCompare(m) {
  openPanel("compare", T("compareTitle"));
  const ready = S.engines.filter((en) => engineReady(en, S.cfg) && (!S.cfg.offline_only || (S.localEngines || []).includes(en.id)));
  const picked = new Set(ready.filter((en) => en.id !== m.engine).slice(0, 2).map((en) => en.id));
  if (m.engine && ready.some((en) => en.id === m.engine)) picked.add(m.engine);
  const body = $("panel-body");
  const source = h("div", { class: "compare-source" },
    h("span", { class: "who", text: m.who }), h("div", { class: "main", text: m.text }));
  const results = h("div", { class: "compare-grid" });
  const run = h("button", { type: "button", class: "btn primary small", text: T("compareRun") });
  const note = h("span", { class: "hint" });
  const updateNote = () => { note.textContent = T("compareCost", picked.size); run.disabled = !picked.size; };
  const boxes = h("div", { class: "checks compare-engines" }, ready.map((en) => checkbox(en.name,
    () => picked.has(en.id),
    (v) => {
      if (v && picked.size >= 5) { renderCompareChecks(); return; }
      if (v) picked.add(en.id); else picked.delete(en.id);
      updateNote();
    })));
  function renderCompareChecks() {   // more than five: undo the tick
    boxes.querySelectorAll("input").forEach((input, i) => { input.checked = picked.has(ready[i].id); });
    note.textContent = T("compareMax");
  }
  run.addEventListener("click", async () => {
    run.disabled = true;
    results.replaceChildren(...[...picked].map((id) => h("div", { class: "compare-card wait" },
      h("div", { class: "compare-name", text: engineName(id) }), h("div", { class: "note", text: T("translating") }))));
    const r = await S.api.compare(m.id, [...picked]);
    run.disabled = false;
    results.replaceChildren();
    if (!r || !r.ok) { results.append(h("p", { class: "note err", text: T("compareFailed") })); return; }
    const fastest = Math.min(...r.results.filter((x) => !x.error).map((x) => x.ms));
    for (const x of r.results) {
      const card = h("div", { class: "compare-card" + (x.error ? " err" : "") });
      card.append(h("div", { class: "compare-name" }, engineName(x.engine),
        h("span", { class: "ms" + (x.ms === fastest && !x.error ? " fast" : ""), text: x.cached ? T("compareCached") : `${x.ms} ms` })));
      if (x.error) {
        card.append(h("div", { class: "note err", text: x.error }));
      } else {
        card.append(h("div", { class: "main", text: x.text }));
        if (x.same) card.append(h("div", { class: "note", text: T("compareSame") }));
        card.append(h("div", { class: "compare-actions" },
          h("button", { type: "button", class: "btn primary small", text: T("compareChoose"), onclick: async (ev) => {
            await S.api.choose_translation(m.id, x.text, x.engine);
            ev.currentTarget.textContent = T("compareChosen") + " ✓";
          } }),
          S.chain[0] !== x.engine ? h("button", { type: "button", class: "btn ghost small", text: T("compareDefault"), onclick: async (ev) => {
            await S.api.make_default_engine(x.engine);
            const st = await S.api.get_state();
            applyState(st);
            ev.currentTarget.textContent = T("compareIsDefault") + " ✓";
            ev.currentTarget.disabled = true;
          } }) : h("span", { class: "hint", text: T("compareIsDefault") })));
      }
      results.append(card);
    }
  });
  updateNote();
  body.append(source, h("h4", { text: T("compareWhich") }), boxes,
    h("div", { class: "compare-run" }, run, note), results);
  if (!ready.length) body.append(h("p", { class: "note err", text: T("compareNone") }));
}

// ---------------------------------------------------------------- statistics

let statsPeriod = "day";
async function openStats() {
  openPanel("stats", T("statsTitle"));
  const periods = [["day", T("statsDay")], ["week", T("statsWeek")], ["month", T("statsMonth")], ["all", T("statsAll")]];
  $("panel-tools").append(
    h("div", { class: "filters", role: "group" }, periods.map(([id, label]) => h("button", {
      type: "button", class: "filter" + (statsPeriod === id ? " on" : ""), text: label, "data-period": id,
      "aria-pressed": String(statsPeriod === id),
      onclick: (e) => {
        statsPeriod = id;
        $("panel-tools").querySelectorAll("[data-period]").forEach((b) => {
          b.classList.toggle("on", b.dataset.period === id); b.setAttribute("aria-pressed", String(b.dataset.period === id));
        });
        renderStats();
      },
    }))),
    h("button", { type: "button", class: "btn ghost small", text: T("statsReset"), onclick: async () => {
      if (!confirm(T("statsResetConfirm"))) return;
      await S.api.reset_stats();
      renderStats();
    } }));
  await renderStats();
  panelTimer = setInterval(renderStats, 3000);   // reads numbers kept here; calls no engine
}

const fmtMs = (ms) => (ms == null ? "—" : ms >= 1000 ? `${(ms / 1000).toFixed(1)} s` : `${ms} ms`);
function ago(ts) {
  if (!ts) return T("statsNever");
  const s = Math.max(0, Math.round(Date.now() / 1000 - ts));
  if (s < 60) return T("agoSec", s);
  if (s < 3600) return T("agoMin", Math.round(s / 60));
  return T("agoHour", Math.round(s / 3600));
}

function bars(rows, label) {
  const max = Math.max(1, ...rows.map((r) => r[1]));
  return h("ul", { class: "hbars", "aria-label": label }, rows.map(([name, n]) => h("li", {},
    h("span", { class: "hb-name", text: name }),
    h("span", { class: "hb-track" }, h("span", { class: "hb-fill", style: `width: ${Math.max(2, (100 * n) / max)}%` })),
    h("span", { class: "hb-n", text: n }))));
}

async function renderStats() {
  if (panelKind !== "stats") return;
  let st;
  try { st = await S.api.stats(statsPeriod); } catch { return; }
  if (panelKind !== "stats" || !st) return;
  const body = $("panel-body");
  const keep = body.scrollTop;
  const done = st.translated + st.failed;
  const rate = done ? Math.round((100 * st.translated) / done) : null;
  const card = (label, value, sub, tone) => h("div", { class: "stat" + (tone ? " " + tone : "") },
    h("div", { class: "stat-value", text: value }), h("div", { class: "stat-label", text: label }),
    sub ? h("div", { class: "stat-sub", text: sub }) : null);
  const statusName = { connected: T("connected"), idle: T("connected"), searching: T("searching"), demo: T("demo"),
    lost: T("statsLost"), nostrip: T("statsLost"), starting: T("starting") }[st.status] || st.status;
  const live = st.status === "connected" || st.status === "idle" || st.status === "demo";
  const grid = h("div", { class: "stat-grid" },
    card(T("statsReceived"), st.received),
    card(T("statsTranslated"), st.translated, T("statsTotal", st.total_translated)),
    card(T("statsSuccess"), rate == null ? "—" : `${rate}%`, T("statsFailedN", st.failed), st.failed ? "warn" : ""),
    card(T("statsActive"), st.conversations, T("statsActiveSub")),
    card(T("statsLatency"), fmtMs(st.avg_ms)),
    card(T("statsPending"), st.pending, T("statsLast", ago(st.last_translation))),
    card(T("statsLink"), statusName, T("statsLinkSub"), live ? "ok" : "warn"),
    card(T("statsMinute"), `${st.calls_last_minute}/${st.calls_per_minute}`, T("statsMinuteSub"),
      st.calls_last_minute > st.calls_per_minute * 0.8 ? "warn" : ""));
  const parts = [grid];
  if (!st.enabled) parts.unshift(h("p", { class: "note err", text: T("statsOff") }));

  if (st.series.length > 1) {
    const max = Math.max(1, ...st.series.map((d) => d.recv + d.ok));
    const cols = h("div", { class: "vbars", role: "img", "aria-label": T("statsDaily") }, st.series.map((d) => h("div", {
      class: "vb", title: `${d.day}: ${T("statsReceived")} ${d.recv}, ${T("statsTranslated")} ${d.ok}, ${T("statsFailed")} ${d.fail}` },
      h("div", { class: "vb-bars" },
        h("span", { class: "vb-recv", style: `height: ${(100 * d.recv) / max}%` }),
        h("span", { class: "vb-ok", style: `height: ${(100 * d.ok) / max}%` })),
      h("span", { class: "vb-day", text: d.day.slice(8) }))));
    parts.push(h("section", { class: "stat-block" }, h("h4", { text: T("statsDaily") }), cols,
      h("p", { class: "legend" }, h("i", { class: "k-recv" }), T("statsReceived"), h("i", { class: "k-ok" }), T("statsTranslated"))));
  }

  const name = (code) => (code === "?" ? "?" : langName(code));
  const pairs = st.pairs.map(([p, n]) => { const [a, b] = p.split(">"); return [`${a.toUpperCase()} → ${b.toUpperCase()}`, n]; });
  const two = h("div", { class: "stat-two" },
    h("section", { class: "stat-block" }, h("h4", { text: T("statsLanguages") }),
      st.languages.length ? bars(st.languages.map(([c, n]) => [name(c), n]), T("statsLanguages")) : h("p", { class: "hint", text: T("statsNone") })),
    h("section", { class: "stat-block" }, h("h4", { text: T("statsPairs") }),
      h("p", { class: "hint", text: T("statsTrEn", st.tr_en, st.en_tr) }),
      pairs.length ? bars(pairs, T("statsPairs")) : h("p", { class: "hint", text: T("statsNone") })));
  parts.push(two);

  const table = h("table", { class: "stat-table" },
    h("thead", {}, h("tr", {}, [T("statsEngine"), T("statsCalls"), T("statsAvg"), T("statsOk"), T("statsErrors"), T("statsChosen")]
      .map((t) => h("th", { text: t })))),
    h("tbody", {}, st.engines.map((e) => h("tr", {},
      h("td", {}, e.name, e.resting ? h("span", { class: "resting", text: T("statsResting") }) : null),
      h("td", { text: e.calls }), h("td", { text: fmtMs(e.avg_ms) }),
      h("td", { text: e.success == null ? "—" : `${e.success}%` }),
      h("td", { class: e.errors ? "bad" : "", text: e.errors }), h("td", { text: e.chosen || "" })))));
  parts.push(h("section", { class: "stat-block" }, h("h4", { text: T("statsEngines") }),
    st.engines.length ? table : h("p", { class: "hint", text: T("statsNone") }),
    st.resting.length ? h("p", { class: "hint" }, T("statsQuota"), " ",
      st.resting.map((r) => `${r.name} (${Math.ceil(r.seconds / 60)} ${T("min")}): ${r.why}`).join(" · ")) : null));

  if (st.errors.length) {
    parts.push(h("section", { class: "stat-block" }, h("h4", { text: T("statsRecentErrors") }),
      h("ul", { class: "errlist" }, st.errors.slice(0, 8).map((e) => h("li", {},
        h("span", { class: "at", text: new Date(e.ts * 1000).toLocaleTimeString() }),
        e.engine ? h("b", { text: engineName(e.engine) }) : null, " ", e.text)))));
  }
  parts.push(h("p", { class: "hint", text: T("statsPrivacy") }));
  body.replaceChildren(...parts);
  body.scrollTop = keep;
}

// ---------------------------------------------------------------- settings page

function pageFeatures(box) {
  box.append(h("p", { text: T("featuresIntro") }));
  const item = (key, label, help) => {
    box.append(checkbox(label, () => draft[`feature_${key}`] !== false, (v) => { draft[`feature_${key}`] = v; renderSettings(); }));
    if (help) box.append(h("p", { class: "hint feat-help", text: help }));
  };
  item("pins", T("featPins"), T("featPinsHelp"));
  item("tags", T("featTags"), T("featTagsHelp"));
  if (draft.feature_tags !== false) {
    draft.custom_tags = draft.custom_tags || [];
    const list = h("div", { class: "taglist" });
    const draw = () => {
      list.replaceChildren(...draft.custom_tags.map((t, i) => h("div", { class: "tagrow" },
        h("input", { type: "color", value: t.color || TAG_PALETTE[i % TAG_PALETTE.length], "aria-label": T("tagColour"),
          oninput: (e) => { t.color = e.target.value; } }),
        h("input", { type: "text", maxlength: "24", value: t.name, "aria-label": T("tagName"),
          oninput: (e) => { t.name = e.target.value; } }),
        h("button", { type: "button", class: "btn ghost small", text: T("remove"),
          onclick: () => { draft.custom_tags.splice(i, 1); draw(); } }))));
      if (draft.custom_tags.length < 10) {
        list.append(h("button", { type: "button", class: "btn ghost small", text: T("addTag"), onclick: () => {
          draft.custom_tags.push({ name: "", color: TAG_PALETTE[draft.custom_tags.length % TAG_PALETTE.length] });
          draw();
          list.querySelectorAll('input[type="text"]')[draft.custom_tags.length - 1]?.focus();
        } }));
      }
    };
    draw();
    box.append(field(T("customTags"), list, T("customTagsHelp")));
  }
  item("tone", T("featTone"), T("featToneHelp"));
  item("compare", T("featCompare"), T("featCompareHelp"));
  item("stats", T("featStats"), T("featStatsHelp"));
  box.append(h("p", { class: "hint", text: T("featAddon") }));
}

// Show the header buttons of features that are on.
function renderFeatureButtons() {
  $("btn-saved").hidden = !(feat("pins") || feat("tags"));
  $("btn-stats").hidden = !feat("stats");
}

function bindFeatures() {
  $("btn-saved").addEventListener("click", openSaved);
  $("btn-stats").addEventListener("click", openStats);
  $("panel-close").addEventListener("click", closePanel);
  // "close" comes a moment later: by then another panel may be open in it
  $("panel").addEventListener("close", () => { if (!$("panel").open) { clearInterval(panelTimer); panelKind = ""; } });
}
