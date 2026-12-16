'use strict';
// TheClauder - main UI logic (paths, chats, terminal tabs, theme, language, data folder).

const S = { theme: 'dark', lang: 'en', paths: [], dataDir: '', version: '', platform: '', tabs: [], active: null, selftest: false };
const IS_MAC = /Mac/i.test(navigator.platform);

// ---------- Terminal themes (Claude palette) ----------
const TERM_THEMES = {
  dark: {
    background: '#1F1E1D', foreground: '#E8E6DC', cursor: '#D97757', cursorAccent: '#1F1E1D',
    selectionBackground: 'rgba(217,119,87,0.35)',
    black: '#3D3D3A', red: '#E5736B', green: '#8DC17A', yellow: '#E0B45A', blue: '#7AA2D8', magenta: '#C68BC6', cyan: '#6FC1C1', white: '#E8E6DC',
    brightBlack: '#6B6A65', brightRed: '#F08A82', brightGreen: '#A3D391', brightYellow: '#EBC672', brightBlue: '#93B6E4', brightMagenta: '#D8A3D8', brightCyan: '#8AD3D3', brightWhite: '#FAF9F5',
  },
  light: {
    background: '#FAF9F5', foreground: '#141413', cursor: '#C6613F', cursorAccent: '#FAF9F5',
    selectionBackground: 'rgba(217,119,87,0.30)',
    black: '#141413', red: '#B53333', green: '#3F7A3A', yellow: '#8A6A00', blue: '#2F5D9E', magenta: '#8B4A8B', cyan: '#1F7A7A', white: '#5E5D59',
    brightBlack: '#6B6A65', brightRed: '#C94A4A', brightGreen: '#4F8F49', brightYellow: '#A07D10', brightBlue: '#4474B8', brightMagenta: '#A15EA1', brightCyan: '#2F9090', brightWhite: '#141413',
  },
};

// ---------- Settings ----------
async function saveSettings() {
  try { await api.saveSettings({ theme: S.theme, language: S.lang, paths: S.paths }); }
  catch (e) { console.error('save settings failed', e); }
}

// ---------- Theme ----------
function setTheme(name) {
  S.theme = name;
  document.body.dataset.theme = name;
  // sun = switch to light theme, moon = switch to dark theme
  $('btnTheme').textContent = name === 'dark' ? '☀' : '☾';
  $('btnTheme').title = name === 'dark' ? T('tip_theme_light') : T('tip_theme_dark');
  api.setTheme(name);
  for (const t of S.tabs) t.term.options.theme = TERM_THEMES[name];
}

// ---------- Lists ----------
const pathList = makeList($('pathList'), { onSelect: () => updateChatList() });
const chatList = makeList($('chatList'), { onSelect: () => updateButtons(), onDblClick: () => resumeSelected() });

function renderPath(p) {
  const el = h('div', { title: p.Path });
  el.append(
    h('div', { class: 'l1 strong', text: p.Name }),
    h('div', { class: 'row' }, h('div', { class: 'p', text: p.Path }), h('div', { class: 'md', text: p.md ? 'CLAUDE.md' : '' })));
  return el;
}

function renderChat(c) {
  return rowEl(c.title, `${fmtDate(c.mtime)} · ${T('msgs', c.msgs)}`);
}

function updateButtons() {
  const p = !!pathList.selected();
  const c = !!chatList.selected();
  for (const b of ['btnEdit', 'btnDel', 'btnNew', 'btnRefresh', 'btnMd']) $(b).disabled = !p;
  const pi = p ? S.paths.findIndex((x) => x.Path === pathList.selected().Path) : -1;
  $('btnUp').disabled = pi <= 0;
  $('btnDown').disabled = pi < 0 || pi >= S.paths.length - 1;
  for (const b of ['btnResume', 'btnRename', 'btnDelChat']) $(b).disabled = !c;
}

let chatToken = 0;
async function updateChatList() {
  const sel = pathList.selected();
  const tok = ++chatToken;
  if (!sel) {
    $('chatTitle').textContent = T('pick_path');
    $('chatEmpty').textContent = '';
    chatList.set([], renderChat);
    updateButtons();
    return;
  }
  $('chatTitle').textContent = sel.Name;
  document.body.style.cursor = 'wait';
  let chats = [];
  try { chats = await api.listChats(sel.Path); } finally { document.body.style.cursor = ''; }
  if (tok !== chatToken) return;   // another path was selected meanwhile
  chatList.set(chats, renderChat);
  $('chatEmpty').textContent = chats.length ? '' : T('chat_empty');
  updateButtons();
}

async function updatePathList(select) {
  const flags = await api.mdFlags(S.paths.map((p) => p.Path));
  const view = S.paths.map((p, i) => ({ Name: p.Name, Path: p.Path, md: flags[i] }));
  $('pathEmpty').textContent = S.paths.length ? '' : T('path_empty');
  pathList.set(view, renderPath, view.findIndex((v) => v.Path === select));
}

// Applies the current language to every static text of the window
function updateLanguage(reloadChats = true) {
  LANG = S.lang;
  document.documentElement.lang = S.lang;
  $('txtSubtitle').textContent = T('subtitle');
  $('lblPaths').textContent = T('paths');
  $('lblChats').textContent = T('chats');
  $('pathEmpty').textContent = S.paths.length ? '' : T('path_empty');
  $('termEmpty').textContent = T('term_empty');
  $('btnAdd').textContent = T('new'); $('btnEdit').textContent = T('edit'); $('btnDel').textContent = T('delete');
  $('btnNew').textContent = T('new_chat'); $('btnResume').textContent = T('open'); $('btnRename').textContent = T('rename');
  $('btnDelChat').textContent = T('delete'); $('btnRefresh').textContent = T('refresh');
  $('btnLang').textContent = S.lang.toUpperCase();
  $('btnLang').title = T('tip_lang');
  $('btnUp').title = T('tip_move_up'); $('btnDown').title = T('tip_move_down');
  $('btnData').textContent = T('btn_data');
  $('btnData').title = T('tip_data', S.dataDir);
  $('btnTheme').title = S.theme === 'dark' ? T('tip_theme_light') : T('tip_theme_dark');
  for (const t of S.tabs) t.label.textContent = t.ended ? `${t.short} ${T('tab_ended')}` : t.short;
  if (reloadChats) updateChatList();
}

// ---------- Terminal tabs ----------
let tabSeq = 0;
const tabByUid = (uid) => S.tabs.find((t) => t.uid === uid);
const focusActiveTab = () => { if (S.active) S.active.term.focus(); };

function doFit(tab) {
  if (!tab.el.classList.contains('sel')) return;
  try {
    tab.fit.fit();
    const c = tab.term.cols, r = tab.term.rows;
    if (c < 2 || r < 1) return;
    if (!tab.started) {
      tab.started = true;
      tab.cols = c; tab.rows = r;
      api.ptyCreate({ id: tab.uid, cols: c, rows: r, cwd: tab.workDir, args: tab.args, raw: tab.raw || '' }).then((res) => {
        if (res && res.error) tab.term.write('\r\n' + T('proc_start_err', res.error) + '\r\n');
      });
    } else if (c !== tab.cols || r !== tab.rows) {
      tab.cols = c; tab.rows = r;
      api.ptyResize(tab.uid, c, r);
    }
  } catch { /* the element may be hidden */ }
}

function selectTab(tab) {
  for (const t of S.tabs) {
    const sel = t === tab;
    t.el.classList.toggle('sel', sel);
    t.header.classList.toggle('sel', sel);
  }
  S.active = tab || null;
  $('termEmpty').style.display = S.tabs.length ? 'none' : 'flex';
  if (tab) {
    tab.header.scrollIntoView({ block: 'nearest', inline: 'nearest' });
    // a timer (not requestAnimationFrame): frames are paused while the window is hidden or in the background
    setTimeout(() => { doFit(tab); tab.term.focus(); }, 30);
  }
}

function closeTab(tab) {
  const idx = S.tabs.indexOf(tab);
  api.ptyKill(tab.uid);
  try { tab.term.dispose(); } catch { /* ignore */ }
  tab.ro.disconnect();
  tab.el.remove();
  tab.header.remove();
  S.tabs.splice(idx, 1);
  selectTab(S.tabs.length ? S.tabs[Math.min(idx, S.tabs.length - 1)] : null);
}

// ---------- Tab context menu ----------
function hideTabMenu() { const m = document.getElementById('tabMenu'); if (m) m.remove(); }

function showTabMenu(tab, x, y) {
  hideTabMenu();
  const idx = S.tabs.indexOf(tab);
  const closeMany = (list) => { for (const t of list) closeTab(t); };
  const items = [
    [T('ctx_close'), true, () => closeTab(tab)],
    [T('ctx_close_others'), S.tabs.length > 1, () => closeMany(S.tabs.filter((t) => t !== tab))],
    [T('ctx_close_right'), idx < S.tabs.length - 1, () => closeMany(S.tabs.slice(idx + 1))],
    [T('ctx_close_all'), true, () => closeMany(S.tabs.slice())],
  ];
  const menu = h('div', { id: 'tabMenu', class: 'ctxmenu' });
  for (const [label, enabled, fn] of items) {
    menu.appendChild(h('div', {
      class: 'ctxitem' + (enabled ? '' : ' disabled'), text: label,
      onclick: () => { hideTabMenu(); if (enabled) fn(); },
    }));
  }
  document.body.appendChild(menu);
  const r = menu.getBoundingClientRect();
  menu.style.left = Math.max(0, Math.min(x, window.innerWidth - r.width - 4)) + 'px';
  menu.style.top = Math.max(0, Math.min(y, window.innerHeight - r.height - 4)) + 'px';
}
document.addEventListener('mousedown', (e) => { if (!e.target.closest || !e.target.closest('#tabMenu')) hideTabMenu(); });
document.addEventListener('keydown', (e) => { if (e.key === 'Escape') hideTabMenu(); });
window.addEventListener('blur', hideTabMenu);
window.addEventListener('resize', hideTabMenu);

// Pastes the text clipboard into a tab (bracketed paste when the app asked for it). If the clipboard holds no text,
// optionally forwards Ctrl+V so Claude Code can paste an image by itself.
async function pasteInto(tab, forwardEmpty) {
  let text = '';
  try { text = await api.clipboardRead(); } catch { /* ignore */ }
  if (text) tab.term.paste(text);
  else if (forwardEmpty) api.ptyWrite(tab.uid, '\x16');
  tab.term.focus();
}

function createTab(title, workDir, args, key, raw) {
  const uid = `t${++tabSeq}`;
  const short = title.length > 28 ? title.slice(0, 28) + '...' : title;

  const term = new Terminal({
    fontFamily: '"Cascadia Mono", "Cascadia Code", Menlo, Consolas, "DejaVu Sans Mono", monospace',
    fontSize: 14, cursorBlink: true, cursorStyle: 'bar', cursorWidth: 2, scrollback: 10000, allowProposedApi: true,
    theme: TERM_THEMES[S.theme],
  });
  const fit = new FitAddon.FitAddon();
  term.loadAddon(fit);

  const tdiv = h('div', { class: 't' });
  const el = h('div', { class: 'termview' }, tdiv);
  $('termHost').appendChild(el);
  term.open(tdiv);

  const label = h('span', { text: short });
  const x = h('button', { class: 'x', type: 'button', text: 'x', onclick: (e) => { e.stopPropagation(); closeTab(tab); } });
  const header = h('div', { class: 'tab', title: `${title}\n${workDir}` }, label, x);
  const tab = { uid, key, title, short, workDir, args, raw, term, fit, el, header, label, started: false, exited: false, ended: false, cols: 0, rows: 0 };

  header.addEventListener('mousedown', (e) => { if (e.button === 1) { e.preventDefault(); closeTab(tab); } });
  header.addEventListener('click', () => selectTab(tab));
  header.addEventListener('contextmenu', (e) => { e.preventDefault(); showTabMenu(tab, e.clientX, e.clientY); });

  // --- input / clipboard / keys ---
  term.onData((d) => { if (term.hasSelection()) term.clearSelection(); api.ptyWrite(uid, d); });

  term.attachCustomKeyEventHandler((ev) => {
    // Shift+Enter: newline in the prompt (ESC+CR, same as Alt+Enter) instead of submit
    if (ev.key === 'Enter' && ev.shiftKey && !ev.ctrlKey && !ev.altKey && !ev.metaKey) {
      if (ev.type === 'keydown') api.ptyWrite(uid, '\x1b\r');
      return false;
    }
    // Ctrl+V / Ctrl+Shift+V (Cmd+V on macOS): paste the text clipboard. With no text (e.g. an image) the key is
    // sent to Claude Code, which reads the system clipboard itself.
    if (ev.key.toLowerCase() === 'v' && (IS_MAC ? ev.metaKey : ev.ctrlKey) && !ev.altKey) {
      // preventDefault: otherwise the browser also fires its own paste event and the text is pasted twice
      ev.preventDefault();
      if (ev.type === 'keydown') pasteInto(tab, true);
      return false;
    }
    // Ctrl+C (Cmd+C on macOS) with a selection: copy it instead of sending ^C. Ctrl+Shift+C always copies.
    if (ev.type === 'keydown' && ev.key.toLowerCase() === 'c' && term.hasSelection()) {
      const mod = IS_MAC ? ev.metaKey : ev.ctrlKey;
      if (mod && (!ev.shiftKey || !IS_MAC)) {
        api.clipboardWrite(term.getSelection());
        term.clearSelection();
        return false;
      }
    }
    return true;
  });

  // OSC 52 (clipboard write requested by the app, e.g. Claude Code's copy): "52;<targets>;<base64>"
  term.parser.registerOscHandler(52, (data) => {
    const i = data.indexOf(';');
    const b64 = i >= 0 ? data.slice(i + 1) : '';
    if (!b64 || b64 === '?') return true;
    try {
      const bytes = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
      api.clipboardWrite(new TextDecoder().decode(bytes));
    } catch { /* ignore */ }
    return true;
  });

  // Right click (no native menu): copy the selection if there is one, otherwise paste
  el.addEventListener('contextmenu', (ev) => {
    ev.preventDefault(); ev.stopPropagation();
    if (term.hasSelection()) { api.clipboardWrite(term.getSelection()); term.clearSelection(); }
    else pasteInto(tab, false);
  }, true);

  // --- resize ---
  let timer = null;
  tab.ro = new ResizeObserver(() => { clearTimeout(timer); timer = setTimeout(() => doFit(tab), 60); });
  tab.ro.observe(tdiv);

  $('tabStrip').appendChild(header);
  S.tabs.push(tab);
  selectTab(tab);
  return tab;
}

async function openClaudeTab(title, workDir, args, key) {
  if (!(await api.checkPath(workDir)).ok) { await showMsg(T('folder_missing', workDir), 'OK', 'Warning'); return; }
  if (!(await api.claudeAvailable())) { await showMsg(T('claude_missing'), 'OK', 'Error'); return; }
  const existing = S.tabs.find((t) => t.key === key);
  if (existing) { selectTab(existing); return; }
  createTab(title, workDir, args, key);
}

api.onPtyData((id, data) => { const t = tabByUid(id); if (t) t.term.write(data); });
api.onPtyExit((id) => {
  const t = tabByUid(id);
  if (!t || t.ended) return;
  t.exited = true;
  t.ended = true;
  t.term.write('\r\n\x1b[90m[' + T('proc_ended') + ']\x1b[0m\r\n');
  t.label.textContent = `${t.short} ${T('tab_ended')}`;
});

// closing the window: confirm when chats are still running
api.onRequestClose(async () => {
  const live = S.tabs.filter((t) => t.started && !t.exited);
  if (live.length && (await showMsg(T('exit_running', live.length), 'YesNo', 'Warning')) !== 'Yes') return;
  api.confirmClose();
});

// ---------- Actions ----------
function resumeSelected() {
  const p = pathList.selected(), c = chatList.selected();
  if (!p || !c) return;
  openClaudeTab(c.title, p.Path, `--resume ${c.id}`, c.id);
}

const normDir = (p) => { const n = p.replace(/[\\/]+$/, ''); return S.platform === 'win32' ? n.toLowerCase() : n; };

async function switchDataFolder() {
  const picked = await api.pickFolder({ defaultPath: S.dataDir, title: T('data_pick') });
  if (!picked) return;
  if (normDir(picked) === normDir(S.dataDir)) { await showMsg(T('data_same')); return; }
  const mode = await showDataDialog(picked, S.dataDir);
  if (!mode) return;
  const r = await api.applyDataFolder({ picked, mode });
  if (r.error) { await showMsg(T('data_err', r.error), 'OK', 'Error'); return; }
  S.dataDir = r.dataDir;
  if (mode === 'keep') {
    S.paths = [];
    if (r.loaded) {
      if (r.loaded.theme) S.theme = r.loaded.theme;
      if (r.loaded.language) S.lang = r.loaded.language;
      S.paths = r.loaded.paths;
    }
  }
  await saveSettings();
  setTheme(S.theme);
  updateLanguage(false);
  await updatePathList('');
  await showMsg(T('data_done', picked));
}

// ---------- Events ----------
$('btnTheme').addEventListener('click', () => { setTheme(S.theme === 'dark' ? 'light' : 'dark'); saveSettings(); });
$('btnLang').addEventListener('click', () => { S.lang = S.lang === 'en' ? 'it' : 'en'; saveSettings(); updateLanguage(); });
$('btnData').addEventListener('click', () => switchDataFolder());

$('btnAdd').addEventListener('click', async () => {
  const r = await showPathDialog(T('dlg_new_path'), '', '', '');
  if (r) { S.paths = S.paths.concat([r]); await saveSettings(); await updatePathList(r.Path); }
});

$('btnEdit').addEventListener('click', async () => {
  const sel = pathList.selected();
  if (!sel) return;
  const r = await showPathDialog(T('dlg_edit_path'), sel.Name, sel.Path, sel.Path);
  if (r) {
    S.paths = S.paths.map((p) => (p.Path === sel.Path ? r : p));
    await saveSettings();
    await updatePathList(r.Path);
  }
});

$('btnDel').addEventListener('click', async () => {
  const sel = pathList.selected();
  if (!sel) return;
  if ((await showMsg(T('confirm_del_path', sel.Name), 'YesNo', 'Question')) === 'Yes') {
    S.paths = S.paths.filter((p) => p.Path !== sel.Path);
    await saveSettings();
    await updatePathList('');
  }
});

// Reorder the selected path (dir = -1 up, +1 down); the order is saved in settings
async function movePath(dir) {
  const sel = pathList.selected();
  if (!sel) return;
  const i = S.paths.findIndex((p) => p.Path === sel.Path);
  const j = i + dir;
  if (i < 0 || j < 0 || j >= S.paths.length) return;
  const arr = S.paths.slice();
  [arr[i], arr[j]] = [arr[j], arr[i]];
  S.paths = arr;
  await saveSettings();
  await updatePathList(sel.Path);
  pathList.el.focus();
}
$('btnUp').addEventListener('click', () => movePath(-1));
$('btnDown').addEventListener('click', () => movePath(1));
pathList.el.addEventListener('keydown', (e) => {
  if (!e.altKey || (e.key !== 'ArrowUp' && e.key !== 'ArrowDown')) return;
  e.preventDefault();
  movePath(e.key === 'ArrowUp' ? -1 : 1);
});

$('btnMd').addEventListener('click', async () => {
  const sel = pathList.selected();
  if (!sel) return;
  const init = await showClaudeMdDialog(sel.Name, sel.Path);
  await updatePathList(sel.Path);
  if (init) openClaudeTab(T('md_init_title', sel.Name), sel.Path, '"/init"', crypto.randomUUID());
});

$('btnNew').addEventListener('click', () => {
  const p = pathList.selected();
  if (p) openClaudeTab(T('new_chat_title', p.Name), p.Path, '', crypto.randomUUID());
});

$('btnResume').addEventListener('click', () => resumeSelected());

$('btnRename').addEventListener('click', async () => {
  const c = chatList.selected();
  if (!c) return;
  const t = await showInput(T('dlg_rename'), T('rename_label'), c.title);
  if (t) {
    const r = await api.renameChat({ file: c.file, id: c.id, title: t });
    if (r.error) await showMsg(T('err_rename', r.error), 'OK', 'Error');
    else updateChatList();
  }
});

$('btnDelChat').addEventListener('click', async () => {
  const c = chatList.selected();
  if (!c) return;
  if (S.tabs.some((t) => t.key === c.id)) { await showMsg(T('chat_open_block'), 'OK', 'Warning'); return; }
  if ((await showMsg(T('confirm_del_chat', c.title), 'YesNo', 'Warning')) === 'Yes') {
    const r = await api.deleteChat({ file: c.file, dir: c.dir, id: c.id });
    if (r.error) await showMsg(T('err_delete', r.error), 'OK', 'Error');
    else updateChatList();
  }
});

$('btnRefresh').addEventListener('click', () => updateChatList());

for (const id of ['donateLink', 'authorLink']) {
  $(id).addEventListener('click', (e) => { e.preventDefault(); api.openExternal($(id).href); });
}

// Resizable sidebar (290..600 px)
$('splitter').addEventListener('mousedown', (e) => {
  e.preventDefault();
  const startX = e.clientX;
  const startW = $('side').getBoundingClientRect().width;
  const move = (ev) => document.documentElement.style.setProperty('--sideW', Math.max(290, Math.min(600, startW + ev.clientX - startX)) + 'px');
  const up = () => { window.removeEventListener('mousemove', move); window.removeEventListener('mouseup', up); document.body.style.cursor = ''; };
  document.body.style.cursor = 'col-resize';
  window.addEventListener('mousemove', move);
  window.addEventListener('mouseup', up);
});

// ---------- Start ----------
(async function init() {
  const s = await api.loadSettings();
  S.theme = s.theme; S.lang = s.language; S.paths = s.paths;
  S.dataDir = s.dataDir; S.version = s.version; S.platform = s.platform; S.selftest = s.selftest;
  LANG = S.lang;
  $('verText').textContent = ` | v${s.version} | `;
  setTheme(S.theme);
  updateLanguage(false);
  updateButtons();
  await updatePathList('');
  if (S.paths.length) pathList.select(0);

  if (S.selftest) {
    window.__tc = {
      openTestTab: () => { createTab('selftest', S.dataDir, '', 'selftest', 'echo SELFTEST_OK'); },
      dump: (n = 0) => { const b = S.tabs[n].term.buffer.active; const l = []; for (let i = 0; i < b.length; i++) l.push(b.getLine(i).translateToString(true)); return l.join('\n').trim(); },
      toggleTheme: () => setTheme(S.theme === 'dark' ? 'light' : 'dark'),
      toggleLang: () => { S.lang = S.lang === 'en' ? 'it' : 'en'; updateLanguage(false); },
      openMd: () => { showClaudeMdDialog('selftest', S.dataDir); },
      mdMode: (m) => window.__mdState.setMode(m),
      closeMd: () => { window.__mdState.ctrl.close(); },
      addPath: async (name, p) => { S.paths = S.paths.concat([{ Name: name, Path: p }]); await saveSettings(); await updatePathList(p); },
      chats: () => chatList.items.map((c) => [c.title.slice(0, 50), c.msgs]),
      ask: () => { showMsg(T('confirm_del_chat', 'Example chat'), 'YesNo', 'Warning'); },
      resume: () => { chatList.select(0); resumeSelected(); },
      openClaude: (args) => { openClaudeTab('claude test', S.dataDir, args, 'ct'); },
      mdInfo: () => window.__mdState.info(),
    };
  }
})();
