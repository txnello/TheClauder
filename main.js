'use strict';
/*
  TheClauder (Electron) - main process.
  Owns everything that touches the system: settings, Claude Code chat history, pseudo-terminals (PTY),
  CLAUDE.md files, native dialogs. The renderer (renderer/) only draws the UI and talks to us through preload.js.
*/
const { app, BrowserWindow, ipcMain, dialog, shell, nativeTheme, clipboard, Menu } = require('electron');
const path = require('path');
const fs = require('fs');
const os = require('os');
const readline = require('readline');
const { execFile } = require('child_process');

const IS_WIN = process.platform === 'win32';
const IS_MAC = process.platform === 'darwin';
const SELFTEST = process.argv.includes('--selftest');
// the self test never touches the real settings
if (SELFTEST) app.setPath('userData', path.join(os.tmpdir(), 'tc_selftest_user'));

let nodePty = null;
let nodePtyError = null;
try { nodePty = require('@lydell/node-pty'); } catch (e) { nodePtyError = e; }

if (!app.requestSingleInstanceLock() && !SELFTEST) { app.quit(); }

// ---------- Paths ----------
const APP_ROOT = __dirname;
const USER_DIR = app.getPath('userData');                       // default data folder
const POINTER = path.join(USER_DIR, 'datalocation.json');       // optional pointer to another data folder
const BLOCKS_DIR = path.join(APP_ROOT, 'claudemd', 'blocks');
const CLAUDE_DIR = process.env.CLAUDE_CONFIG_DIR || path.join(os.homedir(), '.claude');
const ICON = path.join(APP_ROOT, IS_WIN ? 'TheClauder-logo.ico' : 'TheClauder-logo.png');

let dataDir = USER_DIR;
let settingsPath = path.join(dataDir, 'settings.json');
let mdLibDir = path.join(dataDir, 'claudemd');

function readJson(file) {
  const raw = fs.readFileSync(file, 'utf8').replace(/^﻿/, '');   // the PowerShell edition writes a BOM
  return JSON.parse(raw);
}

function resolveDataDir() {
  dataDir = USER_DIR;
  try {
    if (fs.existsSync(POINTER)) {
      const dd = String(readJson(POINTER).dataDir || '');
      if (dd && fs.statSync(dd).isDirectory()) dataDir = dd;
    }
  } catch { /* fall back to the default folder */ }
  settingsPath = path.join(dataDir, 'settings.json');
  mdLibDir = path.join(dataDir, 'claudemd');
}
resolveDataDir();

const normDir = (p) => {
  let n = path.resolve(p).replace(/[\\/]+$/, '');
  if (IS_WIN) n = n.toLowerCase();
  return n;
};

// ---------- Settings (same file format as the PowerShell edition) ----------
function readSettings(file) {
  const out = { theme: null, language: null, paths: [] };
  const s = readJson(file);
  if (s.theme === 'dark' || s.theme === 'light') out.theme = s.theme;
  if (s.language === 'it' || s.language === 'en') out.language = s.language;
  const arr = Array.isArray(s.paths) ? s.paths : (s.paths ? [s.paths] : []);
  out.paths = arr.filter((x) => x && x.Path).map((x) => ({ Name: String(x.Name || ''), Path: String(x.Path) }));
  return out;
}

ipcMain.handle('settings:load', () => {
  let s = { theme: null, language: null, paths: [] };
  try { if (fs.existsSync(settingsPath)) s = readSettings(settingsPath); } catch { /* corrupted file: start empty */ }
  const fallbackLang = app.getLocale().toLowerCase().startsWith('it') ? 'it' : 'en';
  return {
    theme: s.theme || 'dark',
    language: s.language || fallbackLang,
    paths: s.paths,
    dataDir,
    version: app.getVersion(),
    platform: process.platform,
    selftest: SELFTEST,
  };
});

ipcMain.handle('settings:save', (_e, s) => {
  fs.mkdirSync(path.dirname(settingsPath), { recursive: true });
  const obj = { theme: s.theme, language: s.language, paths: s.paths };
  fs.writeFileSync(settingsPath, JSON.stringify(obj, null, 4), 'utf8');
  return true;
});

ipcMain.handle('theme:set', (_e, name) => { nativeTheme.themeSource = name === 'light' ? 'light' : 'dark'; return true; });

// ---------- Dialogs ----------
ipcMain.handle('dialog:pickFolder', async (_e, { defaultPath, title }) => {
  const win = BrowserWindow.getFocusedWindow() || mainWindow;
  let dp = defaultPath;
  try { if (!dp || !fs.statSync(dp).isDirectory()) dp = undefined; } catch { dp = undefined; }
  const r = await dialog.showOpenDialog(win, { title, defaultPath: dp, properties: ['openDirectory', 'createDirectory'] });
  return r.canceled || !r.filePaths.length ? null : r.filePaths[0];
});

ipcMain.handle('path:check', (_e, p) => {
  try {
    const abs = path.resolve(String(p));
    if (!fs.statSync(abs).isDirectory()) return { ok: false };
    return { ok: true, path: abs };
  } catch { return { ok: false }; }
});

ipcMain.handle('paths:mdFlags', (_e, list) => list.map((p) => { try { return fs.existsSync(path.join(p, 'CLAUDE.md')); } catch { return false; } }));

// ---------- Data folder switch ----------
ipcMain.handle('data:apply', (_e, { picked, mode }) => {
  try {
    picked = path.resolve(picked);
    if (normDir(picked) === normDir(dataDir)) return { same: true };
    fs.mkdirSync(picked, { recursive: true });
    if (mode === 'over') {
      if (fs.existsSync(settingsPath)) fs.copyFileSync(settingsPath, path.join(picked, 'settings.json'));
      if (fs.existsSync(mdLibDir)) {
        const dst = path.join(picked, 'claudemd');
        fs.mkdirSync(dst, { recursive: true });
        for (const f of fs.readdirSync(mdLibDir)) {
          if (f.toLowerCase().endsWith('.md')) fs.copyFileSync(path.join(mdLibDir, f), path.join(dst, f));
        }
      }
    }
    if (normDir(picked) === normDir(USER_DIR)) { try { fs.rmSync(POINTER, { force: true }); } catch { /* ignore */ } }
    else { fs.mkdirSync(USER_DIR, { recursive: true }); fs.writeFileSync(POINTER, JSON.stringify({ dataDir: picked }, null, 4), 'utf8'); }
    dataDir = picked;
    settingsPath = path.join(dataDir, 'settings.json');
    mdLibDir = path.join(dataDir, 'claudemd');
    let loaded = null;
    if (mode === 'keep' && fs.existsSync(settingsPath)) { try { loaded = readSettings(settingsPath); } catch { /* ignore */ } }
    return { ok: true, dataDir, loaded };
  } catch (e) { return { error: e.message }; }
});

// ---------- Claude Code chats ----------
// Sessions live in <config>/projects/<path with every non-alphanumeric char -> '-'>/<id>.jsonl
function projectDirOf(p) {
  if (p.length > 3) p = p.replace(/[\\/]+$/, '');
  return path.join(CLAUDE_DIR, 'projects', p.replace(/[^a-zA-Z0-9]/g, '-'));
}

function insideProjects(file) {
  const root = path.resolve(CLAUDE_DIR, 'projects') + path.sep;
  const f = path.resolve(file);
  return (IS_WIN ? f.toLowerCase().startsWith(root.toLowerCase()) : f.startsWith(root));
}

async function readChat(file, stat) {
  let custom = null, first = null, msgs = 0;
  try {
    const rl = readline.createInterface({ input: fs.createReadStream(file, { encoding: 'utf8' }), crlfDelay: Infinity });
    for await (const line of rl) {
      if (line.includes('"type":"custom-title"')) {
        try { custom = JSON.parse(line).customTitle; } catch { /* ignore */ }
      } else if (line.includes('"type":"user"') && !line.includes('"tool_result"') && !line.includes('"isMeta":true')) {
        msgs++;
        if (!first) {
          try {
            let c = JSON.parse(line).message.content;
            if (typeof c !== 'string') c = (Array.isArray(c) ? c : []).filter((x) => x && x.type === 'text').map((x) => x.text).join(' ');
            // Pasted text is stored as <pasted_content id="..">text</pasted_content>: keep the text
            c = String(c).replace(/<\/?pasted_content[^>]*>/g, ' ').replace(/\s+/g, ' ').trim();
            // Skip system-generated entries (slash commands, hooks, reminders, IDE context)
            if (c && !/^<(command-|local-command|system-reminder|user-prompt-submit-hook|ide_)/.test(c)) first = c;
          } catch { /* ignore */ }
        }
      }
    }
  } catch { return null; }
  let title = custom || first;
  if (!title) {
    if (msgs === 0) return null; // empty session: nothing to resume
    title = '(' + path.basename(file, '.jsonl').slice(0, 8) + ')';
  }
  if (title.length > 100) title = title.slice(0, 100) + '...';
  return { id: path.basename(file, '.jsonl'), title, msgs, mtime: stat.mtimeMs, file, dir: path.dirname(file) };
}

ipcMain.handle('chats:list', async (_e, p) => {
  const dir = projectDirOf(p);
  let files;
  try { files = fs.readdirSync(dir).filter((f) => f.endsWith('.jsonl') && !f.startsWith('agent-')); } catch { return []; }
  const items = [];
  for (const f of files) { try { items.push({ file: path.join(dir, f), stat: fs.statSync(path.join(dir, f)) }); } catch { /* skip */ } }
  items.sort((a, b) => b.stat.mtimeMs - a.stat.mtimeMs);
  const out = [];
  for (let i = 0; i < items.length; i += 8) {
    const part = await Promise.all(items.slice(i, i + 8).map((x) => readChat(x.file, x.stat)));
    for (const c of part) if (c) out.push(c);
  }
  return out;
});

ipcMain.handle('chats:rename', (_e, { file, id, title }) => {
  try {
    if (!insideProjects(file)) throw new Error('Invalid path');
    let prefix = '';
    const fd = fs.openSync(file, 'r');
    try {
      const size = fs.fstatSync(fd).size;
      if (size > 0) { const b = Buffer.alloc(1); fs.readSync(fd, b, 0, 1, size - 1); if (b[0] !== 10) prefix = '\n'; }
    } finally { fs.closeSync(fd); }
    const json = JSON.stringify({ type: 'custom-title', customTitle: title, sessionId: id });
    fs.appendFileSync(file, prefix + json + '\n', 'utf8');
    return { ok: true };
  } catch (e) { return { error: e.message }; }
});

ipcMain.handle('chats:delete', (_e, { file, dir, id }) => {
  try {
    if (!insideProjects(file)) throw new Error('Invalid path');
    fs.rmSync(file, { force: true });
    const side = path.join(dir, id);
    if (insideProjects(side) && fs.existsSync(side) && fs.statSync(side).isDirectory()) fs.rmSync(side, { recursive: true, force: true });
    return { ok: true };
  } catch (e) { return { error: e.message }; }
});

// ---------- Is the `claude` command available? ----------
let claudeFound = false;
function userShell() { return process.env.SHELL || (IS_MAC ? '/bin/zsh' : '/bin/bash'); }

ipcMain.handle('claude:available', () => new Promise((resolve) => {
  if (claudeFound) return resolve(true);
  const done = (ok) => { if (ok) claudeFound = true; resolve(ok); };
  if (IS_WIN) execFile('where', ['claude'], { windowsHide: true }, (err) => done(!err));
  else execFile(userShell(), ['-l', '-i', '-c', 'command -v claude'], { timeout: 10000 }, (err, out) => done(!err && !!String(out).trim()));
}));

// ---------- Pseudo-terminals ----------
const ptys = new Map();   // id -> { p, buf, timer }
let mainWindow = null;

function sendToRenderer(channel, ...args) {
  if (mainWindow && !mainWindow.isDestroyed()) mainWindow.webContents.send(channel, ...args);
}

function flushPty(id) {
  const e = ptys.get(id);
  if (!e) return;
  e.timer = null;
  if (e.buf) { const d = e.buf; e.buf = ''; sendToRenderer('pty:data', id, d); }
}

ipcMain.handle('pty:create', (_e, { id, cols, rows, cwd, args, raw }) => {
  if (!nodePty) return { error: 'Terminal engine not available: ' + (nodePtyError && nodePtyError.message) };
  try {
    const env = Object.assign({}, process.env, { TERM: 'xterm-256color', COLORTERM: 'truecolor' });
    delete env.ELECTRON_RUN_AS_NODE;
    // `raw` replaces the claude command (self test only)
    const command = raw ? String(raw) : ('claude ' + String(args || '').trim()).trimEnd();
    let file, spawnArgs;
    if (IS_WIN) {
      // a plain string is passed verbatim as the command line: `cmd.exe /c claude <args>`.
      // /c (not /k): when claude exits (e.g. the user types "exit") the process ends and the tab shows "ended",
      // the user never lands in a bare shell.
      // absolute path: the terminal engine must not depend on how it searches PATH (long or unusual PATH values break it)
      file = process.env.ComSpec || path.join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'cmd.exe');
      spawnArgs = '/c ' + command;
    } else {
      // login + interactive shell so the usual PATH is loaded; it ends together with claude
      file = userShell();
      spawnArgs = ['-l', '-i', '-c', command];
    }
    const p = nodePty.spawn(file, spawnArgs, { name: 'xterm-256color', cols: Math.max(2, cols), rows: Math.max(1, rows), cwd, env });
    const entry = { p, buf: '', timer: null };
    ptys.set(id, entry);
    p.onData((d) => {
      entry.buf += d;
      if (!entry.timer) entry.timer = setTimeout(() => flushPty(id), 6);
    });
    p.onExit(({ exitCode }) => {
      flushPty(id);
      ptys.delete(id);
      sendToRenderer('pty:exit', id, exitCode);
    });
    return { ok: true, pid: p.pid };
  } catch (e) {
    // include what was launched, so a failure can be understood from the message alone
    return { error: `${e.message}\n[${IS_WIN ? 'cmd' : 'shell'}: ${args || '(new chat)'} | folder: ${cwd}]` };
  }
});

ipcMain.on('pty:write', (_e, id, data) => { const e = ptys.get(id); if (e) { try { e.p.write(data); } catch { /* ignore */ } } });
ipcMain.on('pty:resize', (_e, id, cols, rows) => {
  const e = ptys.get(id);
  if (e && cols >= 2 && rows >= 1) { try { e.p.resize(cols, rows); } catch { /* ignore */ } }
});

function killPty(id) {
  const e = ptys.get(id);
  if (!e) return;
  ptys.delete(id);
  const pid = e.p.pid;
  try {
    if (IS_WIN && pid) execFile('taskkill', ['/PID', String(pid), '/T', '/F'], { windowsHide: true }, () => {});
    e.p.kill();
  } catch { /* ignore */ }
}
ipcMain.on('pty:kill', (_e, id) => killPty(id));

// ---------- Clipboard / external links ----------
ipcMain.on('clipboard:write', (_e, text) => { try { clipboard.writeText(String(text)); } catch { /* ignore */ } });
ipcMain.handle('clipboard:read', () => { try { return clipboard.readText(); } catch { return ''; } });
ipcMain.on('app:openExternal', (_e, url) => { if (/^https:\/\//i.test(url)) shell.openExternal(url); });

// ---------- CLAUDE.md manager ----------
const readText = (f) => { try { return fs.readFileSync(f, 'utf8').replace(/^﻿/, ''); } catch { return ''; } };
const toOsEol = (t) => (IS_WIN ? t.replace(/\r?\n/g, '\r\n') : t.replace(/\r\n/g, '\n'));

ipcMain.handle('md:status', (_e, dir) => {
  try { const s = fs.statSync(path.join(dir, 'CLAUDE.md')); return { exists: true, size: s.size, mtime: s.mtimeMs }; }
  catch { return { exists: false }; }
});

ipcMain.handle('md:library', () => {
  try {
    return fs.readdirSync(mdLibDir).filter((f) => f.toLowerCase().endsWith('.md') && fs.statSync(path.join(mdLibDir, f)).isFile())
      .sort((a, b) => a.localeCompare(b)).map((f) => { const s = fs.statSync(path.join(mdLibDir, f)); return { name: f, size: s.size, mtime: s.mtimeMs, file: path.join(mdLibDir, f) }; });
  } catch { return []; }
});

ipcMain.handle('md:libExists', (_e, name) => fs.existsSync(path.join(mdLibDir, name)));
ipcMain.handle('md:read', (_e, file) => readText(file));

ipcMain.handle('md:blocks', (_e, lang) => {
  let dir = path.join(BLOCKS_DIR, lang);
  if (!fs.existsSync(dir)) dir = path.join(BLOCKS_DIR, 'en');
  const list = [];
  try {
    for (const f of fs.readdirSync(dir).filter((x) => x.toLowerCase().endsWith('.md')).sort()) {
      const text = readText(path.join(dir, f)).replace(/\r\n/g, '\n').trim();
      if (!text) continue;
      const lines = text.split('\n');
      let label = lines[0].replace(/^#+\s*/, '').trim();
      const key = path.basename(f, path.extname(f));
      if (!label) label = key;
      let desc = (lines.slice(1).find((l) => l.trim()) || '').replace(/^\s*[-*]\s*/, '').trim();
      if (desc.length > 90) desc = desc.slice(0, 87) + '...';
      list.push({ key, label, text, desc });
    }
  } catch { /* no blocks */ }
  return list;
});

ipcMain.handle('md:importList', (_e, { paths, current }) => paths
  .filter((p) => p.Path !== current && fs.existsSync(path.join(p.Path, 'CLAUDE.md')))
  .map((p) => ({ name: p.Name, info: p.Path, file: path.join(p.Path, 'CLAUDE.md') })));

// Writes CLAUDE.md in `dir` from a file or a text. The caller has already asked for confirmation when it exists:
// a timestamped .bak copy is created first.
ipcMain.handle('md:install', (_e, { dir, sourceFile, text }) => {
  try {
    const target = path.join(dir, 'CLAUDE.md');
    let bak = null;
    if (fs.existsSync(target)) {
      const d = new Date();
      const p2 = (n) => String(n).padStart(2, '0');
      bak = `${target}.bak-${d.getFullYear()}${p2(d.getMonth() + 1)}${p2(d.getDate())}-${p2(d.getHours())}${p2(d.getMinutes())}${p2(d.getSeconds())}`;
      fs.copyFileSync(target, bak);
    }
    if (sourceFile) fs.copyFileSync(sourceFile, target);
    else fs.writeFileSync(target, toOsEol(text), 'utf8');
    return { ok: true, bak: bak ? path.basename(bak) : null };
  } catch (e) { return { error: e.message }; }
});

ipcMain.handle('md:saveLib', (_e, { dir, name }) => {
  try {
    fs.mkdirSync(mdLibDir, { recursive: true });
    fs.copyFileSync(path.join(dir, 'CLAUDE.md'), path.join(mdLibDir, name));
    return { ok: true };
  } catch (e) { return { error: e.message }; }
});

ipcMain.handle('md:deleteLib', (_e, file) => {
  try {
    if (path.resolve(path.dirname(file)) !== path.resolve(mdLibDir)) throw new Error('Invalid path');
    fs.rmSync(file, { force: true });
    return { ok: true };
  } catch (e) { return { error: e.message }; }
});

ipcMain.handle('md:openClaude', (_e, dir) => { const f = path.join(dir, 'CLAUDE.md'); return fs.existsSync(f) ? shell.openPath(f) : ''; });
ipcMain.handle('md:openLibFolder', () => { fs.mkdirSync(mdLibDir, { recursive: true }); return shell.openPath(mdLibDir); });

// ---------- Window ----------
let forceClose = false;

function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1280, height: 760, minWidth: 900, minHeight: 520, show: false, title: 'TheClauder',
    backgroundColor: '#1F1E1D', icon: ICON, autoHideMenuBar: true,
    webPreferences: { preload: path.join(APP_ROOT, 'preload.js'), contextIsolation: true, nodeIntegration: false, sandbox: true, spellcheck: false, backgroundThrottling: !SELFTEST },
  });
  mainWindow.once('ready-to-show', () => { mainWindow.maximize(); mainWindow.show(); });
  mainWindow.loadFile(path.join(APP_ROOT, 'renderer', 'index.html'));

  // External links open in the browser; the window itself never navigates away
  mainWindow.webContents.setWindowOpenHandler(({ url }) => { if (/^https:\/\//i.test(url)) shell.openExternal(url); return { action: 'deny' }; });
  mainWindow.webContents.on('will-navigate', (e) => e.preventDefault());

  // Closing: the renderer knows which chats are still running and asks for confirmation
  mainWindow.on('close', (e) => {
    if (forceClose || SELFTEST) return;
    e.preventDefault();
    sendToRenderer('app:request-close');
  });
  mainWindow.on('closed', () => { mainWindow = null; });
}

ipcMain.on('app:confirmClose', () => { forceClose = true; if (mainWindow) mainWindow.close(); });

app.on('before-quit', () => { for (const id of Array.from(ptys.keys())) killPty(id); });
app.on('window-all-closed', () => app.quit());

app.whenReady().then(() => {
  if (IS_MAC) {
    Menu.setApplicationMenu(Menu.buildFromTemplate([{ role: 'appMenu' }, { role: 'editMenu' }, { role: 'windowMenu' }]));
  } else {
    Menu.setApplicationMenu(null);
  }
  createWindow();
  if (SELFTEST) runSelfTest();
});

app.on('second-instance', () => { if (mainWindow) { if (mainWindow.isMinimized()) mainWindow.restore(); mainWindow.focus(); } });

// ---------- Self test (npm run selftest): opens a terminal, switches theme/language, writes a log and screenshots ----------
async function runSelfTest() {
  const out = path.join(os.tmpdir(), 'tc_selftest');
  fs.mkdirSync(out, { recursive: true });
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const js = (code) => mainWindow.webContents.executeJavaScript(code);
  const shot = async (name) => fs.writeFileSync(path.join(out, name), (await mainWindow.webContents.capturePage()).toPNG());
  const log = [];
  try {
    await new Promise((r) => mainWindow.webContents.once('did-finish-load', r));
    await wait(1500);
    await js(`window.__tc.openTestTab()`);
    await wait(4000);
    log.push('buffer: ' + JSON.stringify(await js(`window.__tc.dump()`)));
    await shot('1-dark-en.png');
    await js(`window.__tc.toggleTheme(); window.__tc.toggleLang();`);
    await wait(600);
    await shot('2-light-it.png');
    await js(`window.__tc.openMd()`);
    await wait(1200);
    await shot('3-md-library.png');
    await js(`window.__tc.mdMode('bld')`);
    await wait(600);
    await shot('4-md-builder.png');
    log.push('md: ' + JSON.stringify(await js(`window.__tc.mdInfo()`)));
    await js(`window.__tc.closeMd()`);
    await wait(300);
    const here = path.resolve(APP_ROOT, '..');
    await js(`window.__tc.addPath('TheClauder', ${JSON.stringify(here)})`);
    await wait(2500);
    log.push('settings: ' + fs.readFileSync(path.join(USER_DIR, 'settings.json'), 'utf8').replace(/\s+/g, ' '));
    log.push('chats: ' + JSON.stringify(await js(`window.__tc.chats()`)));
    await js(`window.__tc.openClaude('--version')`);
    await wait(6000);
    log.push('claude tab: ' + JSON.stringify(await js(`window.__tc.dump(1)`)));
    await js(`window.__tc.resume()`);
    await wait(7000);
    log.push('resume tab: ' + JSON.stringify((await js(`window.__tc.dump(2)`)).slice(0, 300)));
    await shot('5-chats.png');
    // long names must never break the sidebar layout
    const long = 'D:\\Workspaces\\wsBrain\\Trunk';
    if (fs.existsSync(long)) {
      await js(`window.__tc.addPath('A very long path name that must be cut with an ellipsis and never widen the column', ${JSON.stringify(long)})`);
      await wait(2500);
      log.push('long path chats: ' + JSON.stringify(await js(`window.__tc.chats()`)));
      await js(`window.__tc.resume()`);
      await wait(7000);
      log.push('resume long: ' + JSON.stringify((await js(`window.__tc.dump(3)`)).slice(0, 200)));
      await shot('6-long.png');
    }
    await js(`window.__tc.ask()`);
    await wait(600);
    await shot('7-yesno.png');
    log.push('tabs ended: ' + JSON.stringify(await js(`window.__tc.dump(0).slice(-120)`)));
    log.push('ok');
  } catch (e) { log.push('ERROR ' + e.message); }
  fs.writeFileSync(path.join(out, 'log.txt'), log.join('\n'), 'utf8');
  forceClose = true;
  app.quit();
}
