// Settings > Game glossary: the words that stay as they are in a translation.
// Works on a copy of the list, like the rest of the settings: nothing changes
// until "Save". Uses h(), T(), S, checkbox(), select() and showMenu() from
// app.js. Terms can come from an imported file, so they are only ever
// inserted as text.
"use strict";

const GL_STEP = 100;      // rows drawn at a time
let gl = null;            // the copy: { on, terms, categories, changed }
let glView = null;        // what is shown: search, filters, the row being edited

function glossaryReset() {
  gl = null;
  glView = { q: "", cat: "all", show: "all", limit: GL_STEP, edit: null, message: "" };
}

// The same comparison as norm() in glossary.py
const glKey = (s) => s.replace(/[’‘`´]/g, "'").replace(/[İı]/g, "i").toLowerCase()
  .replace(/-/g, " ").replace(/:(?=\s|$)/g, " ").trim().split(/\s+/).join(" ");
const glCatName = (id) => (T("glCategories") || {})[id] || id;
const glClean = (s) => s.replace(/[[\]|]/g, " ").trim().split(/\s+/).join(" ");

function glTake(data) {
  const order = new Intl.Collator("en", { sensitivity: "base", numeric: true });
  const terms = data.terms.slice().sort((a, b) => (a.key ? 1 : 0) - (b.key ? 1 : 0) || order.compare(a.term, b.term));
  gl = { on: data.on, terms, categories: data.categories, changed: gl ? gl.changed : false };
}
function glTouch() {
  gl.changed = true;
  $("settings-note").textContent = T("glUnsaved");
}

async function saveGlossary() {
  if (gl && gl.changed) await S.api.save_glossary({ on: gl.on, terms: gl.terms });
}

async function pageGlossary(box) {
  box.append(h("p", { text: T("glIntro") }));
  const body = h("div", { class: "gl" });
  box.append(body);
  if (!gl) {
    const data = await S.api.get_glossary();
    if (!gl) glTake(data);
    if (!body.isConnected) return;     // another page was opened meanwhile
  }
  glDraw(body);
}

function glDraw(body) {
  const list = h("ul", { class: "gl-list" });
  const count = h("p", { class: "gl-count", role: "status" });
  const bulk = h("div", { class: "gl-bulk" });
  const formBox = h("div");
  const message = h("p", { class: "gl-message", role: "status", hidden: !glView.message, text: glView.message });
  const cats = h("span");

  const say = (text) => { glView.message = text; message.textContent = text; message.hidden = !text; };

  const shown = () => {
    const q = glKey(glView.q);
    return gl.terms.filter((t) => (glView.cat === "all" || t.category === glView.cat)
      && (glView.show === "all" || (glView.show === "on" ? t.on : glView.show === "off" ? !t.on : !t.key))
      && (!q || glKey(t.term).includes(q) || (t.note && glKey(t.note).includes(q))));
  };

  const drawCats = () => {
    const n = {};
    for (const t of gl.terms) n[t.category] = (n[t.category] || 0) + 1;
    const ids = [...gl.categories.filter((c) => n[c]), ...Object.keys(n).filter((c) => !gl.categories.includes(c))];
    if (glView.cat !== "all" && !n[glView.cat]) glView.cat = "all";
    const sel = select([["all", `${T("glAllCats")} (${gl.terms.length})`], ...ids.map((c) => [c, `${glCatName(c)} (${n[c]})`])],
      glView.cat, (v) => { glView.cat = v; glView.limit = GL_STEP; drawList(); });
    sel.setAttribute("aria-label", T("glCategory"));
    cats.replaceChildren(sel);
  };

  const drawList = () => {
    const rows = shown();
    const on = rows.filter((t) => t.on).length;
    count.textContent = T("glCount", rows.length, gl.on ? on : 0);
    bulk.replaceChildren(
      h("button", { type: "button", class: "btn ghost small", text: T("glAllOn"), disabled: on === rows.length,
        onclick: () => { rows.forEach((t) => { t.on = true; }); glTouch(); drawList(); } }),
      h("button", { type: "button", class: "btn ghost small", text: T("glAllOff"), disabled: !on,
        onclick: () => { rows.forEach((t) => { t.on = false; }); glTouch(); drawList(); } }));
    body.classList.toggle("gl-paused", !gl.on);
    list.replaceChildren(...rows.slice(0, glView.limit).map((t) => (glView.edit === t ? h("li", {}, form(t)) : row(t))));
    if (!rows.length) list.append(h("li", { class: "gl-none", text: T("glNone") }));
    if (rows.length > glView.limit) {
      list.append(h("li", { class: "gl-more" }, h("button", { type: "button", class: "btn ghost small",
        text: T("glMore", rows.length - glView.limit), onclick: () => { glView.limit += GL_STEP * 3; drawList(); } })));
    }
  };

  const row = (t) => {
    const li = h("li", { class: "gl-row" + (t.on ? "" : " off") });
    li.append(
      h("label", {},
        h("input", { type: "checkbox", checked: t.on, onchange: (e) => {
          t.on = e.target.checked;
          li.classList.toggle("off", !t.on);
          glTouch();
          const rows = shown();
          count.textContent = T("glCount", rows.length, gl.on ? rows.filter((x) => x.on).length : 0);
        } }),
        h("span", { class: "gl-term", text: t.term })),
      h("span", { class: "gl-info" }, [t.note, t.cased ? T("glCasedShort") : ""].filter(Boolean).join(", ")),
      h("span", { class: "gl-cat", text: glCatName(t.category) }),
      h("span", { class: "gl-tools" },
        h("button", { type: "button", class: "linkish", text: T("glEdit"), "aria-label": `${T("glEdit")}: ${t.term}`,
          onclick: () => { glView.edit = t; formBox.replaceChildren(); drawList(); list.querySelector(".gl-form input")?.focus(); } }),
        h("button", { type: "button", class: "linkish gl-del", text: T("glDelete"), "aria-label": `${T("glDelete")}: ${t.term}`,
          onclick: () => {
            gl.terms.splice(gl.terms.indexOf(t), 1);
            glTouch();
            say(T("glDeleted", t.term));
            drawCats(); drawList();
          } })));
    return li;
  };

  // One form for a new term (t = null) and for changing one.
  const form = (t) => {
    const v = { ...(t || { term: "", category: gl.categories.includes(glView.cat) ? glView.cat : "custom", cased: false, note: "" }) };
    const problem = h("p", { class: "gl-problem", role: "alert", hidden: true });
    const term = h("input", { type: "text", maxlength: "60", value: v.term, spellcheck: "false", placeholder: T("glTermHint"),
      oninput: (e) => { v.term = e.target.value; problem.hidden = true; } });
    const own = [...new Set(gl.terms.map((x) => x.category))].filter((c) => !gl.categories.includes(c));
    const newCat = h("input", { type: "text", maxlength: "30", hidden: true, placeholder: T("glNewCatHint"), "aria-label": T("glNewCatHint"),
      oninput: (e) => { v.category = e.target.value; } });
    const cat = select([...["custom", ...gl.categories.filter((c) => c !== "custom"), ...own].map((c) => [c, glCatName(c)]), ["+", T("glNewCat")]],
      v.category, (c) => {
        newCat.hidden = c !== "+";
        v.category = c === "+" ? newCat.value : c;
        if (c === "+") newCat.focus();
      });
    const note = h("input", { type: "text", maxlength: "80", value: v.note, placeholder: T("glNoteHint"), oninput: (e) => { v.note = e.target.value; } });
    const close = () => { glView.edit = null; formBox.replaceChildren(); drawList(); };
    const fail = (text) => { problem.textContent = text; problem.hidden = false; term.focus(); };
    const done = () => {
      const name = glClean(v.term), key = glKey(name);
      if (!key) return fail(T("glNeedTerm"));
      const twin = gl.terms.find((x) => x !== t && glKey(x.term) === key);
      if (twin) return fail(T("glTwin", twin.term, glCatName(twin.category), twin.on));
      const wanted = glClean(v.category) || "custom";
      // a category typed by its shown name is that category, not a new one
      const category = [...gl.categories, ...own].find((c) => glKey(glCatName(c)) === glKey(wanted)) || wanted;
      const next = { term: name, category, cased: v.cased, note: glClean(v.note) };
      if (t) Object.assign(t, next); else gl.terms.unshift({ ...next, on: true });
      glTouch();
      say(t ? T("glChanged", name) : T("glAdded", name));
      drawCats();
      if (t) return close();
      drawList();
      formBox.replaceChildren(form(null));      // ready for the next one
      formBox.querySelector("input").focus();
      return undefined;
    };
    return h("div", { class: "gl-form", onkeydown: (e) => {
      if (e.key === "Enter" && e.target.matches("input[type=text]")) { e.preventDefault(); done(); }
      if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); close(); }
    } },
      h("label", {}, T("glTerm"), term),
      h("label", {}, T("glCategory"), cat, newCat),
      h("label", {}, T("glNote"), note),
      h("div", { class: "gl-form-cased" }, checkbox(T("glCased"), () => v.cased, (on) => { v.cased = on; }),
        h("p", { class: "hint", text: T("glCasedHelp") })),
      problem,
      h("div", { class: "gl-form-actions" },
        h("button", { type: "button", class: "btn primary small", text: t ? T("glApply") : T("glAddDo"), onclick: done }),
        h("button", { type: "button", class: "btn ghost small", text: T(t ? "cancel" : "close"), onclick: close })));
  };

  const search = h("input", { type: "search", value: glView.q, placeholder: T("glSearch"), "aria-label": T("glSearch"),
    autocomplete: "off", spellcheck: "false",
    onkeydown: (e) => { if (e.key === "Enter") e.preventDefault(); },     // Enter would close the settings
    oninput: (e) => { glView.q = e.target.value; glView.limit = GL_STEP; drawList(); } });
  const show = select([["all", T("glShowAll")], ["on", T("glShowOn")], ["off", T("glShowOff")], ["own", T("glShowOwn")]],
    glView.show, (v) => { glView.show = v; glView.limit = GL_STEP; drawList(); });
  show.setAttribute("aria-label", T("glShow"));

  const importFile = async (e) => {
    const button = e.currentTarget;
    button.disabled = true;
    try {
      const r = await S.api.import_glossary({ on: gl.on, terms: gl.terms });
      if (r && r.ok) {
        glView.edit = null;
        glTake(r);
        if (r.count.added || r.count.changed) glTouch();
        say(T("glImported", r.file, r.count));
        drawCats(); drawList();
      } else if (r && r.error) say(T(r.error));
    } catch (err) { say(`${T("glImportUnreadable")} ${err}`); }
    button.disabled = false;
  };
  const exportMenu = (e) => {
    const at = e.currentTarget, r = at.getBoundingClientRect();
    const own = gl.terms.filter((t) => !t.key);
    const run = (terms, fmt) => async () => {
      const done = await S.api.export_glossary(terms, fmt);
      if (done && done.ok) say(T("exported", done.path));
      else if (!done || !done.cancelled) say(T("exportFailed"));
    };
    const items = [{ heading: T("glExportAll", gl.terms.length) },
      { label: "JSON", run: run(gl.terms, "json") }, { label: "CSV (Excel)", run: run(gl.terms, "csv") }];
    if (own.length) items.push({ sep: true }, { heading: T("glExportOwn", own.length) },
      { label: "JSON", run: run(own, "json") }, { label: "CSV (Excel)", run: run(own, "csv") });
    showMenu($("context-menu"), r.left, r.bottom + 4, items, at);
  };
  const restore = async () => {
    if (!confirm(T("glRestoreConfirm"))) return;
    const fresh = await S.api.glossary_builtin();
    const taken = new Set(fresh.map((t) => glKey(t.term)));
    glView.edit = null;
    glTake({ on: gl.on, categories: gl.categories, terms: [...gl.terms.filter((t) => !t.key && !taken.has(glKey(t.term))), ...fresh] });
    glTouch();
    say(T("glRestored"));
    drawCats(); drawList();
  };

  body.replaceChildren(
    checkbox(T("glOn"), () => gl.on, (v) => { gl.on = v; glTouch(); drawList(); }),
    h("div", { class: "gl-actions" },
      h("button", { type: "button", class: "btn primary small", text: T("glAdd"), onclick: () => {
        glView.edit = null; drawList();
        formBox.replaceChildren(form(null)); formBox.querySelector("input").focus();
      } }),
      h("button", { type: "button", class: "btn ghost small", text: T("glImport"), onclick: importFile }),
      h("button", { type: "button", class: "btn ghost small", text: T("glExport"), "data-menu": "", "aria-haspopup": "menu", onclick: exportMenu }),
      h("button", { type: "button", class: "btn ghost small gl-restore", text: T("glRestore"), onclick: restore })),
    formBox, message,
    h("div", { class: "gl-filters" }, search, cats, show),
    h("div", { class: "gl-head" }, count, bulk),
    list);
  drawCats();
  drawList();
}
