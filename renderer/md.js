'use strict';
// CLAUDE.md manager dialog: Library / Import / Builder (blocks).

const MD_DEFAULT_ON = ['10-version-control-tfvc', '12-code-changes', '14-errors-security', '21-communication'];
const MD_PREAMBLE = '# CLAUDE.md\n\nThis file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.';

const mdNorm = (s) => s.replace(/\r\n/g, '\n').trim();
const escapeRe = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

// Splits the edited document into the preamble and the text of each known block (by marker line).
function splitMdDoc(doc, labels) {
  const res = { pre: '', segs: {} };
  if (!labels.length) { res.pre = mdNorm(doc); return res; }
  const re = new RegExp('^<!-- block: (' + labels.map(escapeRe).join('|') + ') -->[ \\t]*\\r?\\n?', 'gm');
  const ms = Array.from(doc.matchAll(re));
  if (!ms.length) { res.pre = mdNorm(doc); return res; }
  res.pre = mdNorm(doc.slice(0, ms[0].index));
  ms.forEach((m, i) => {
    const start = m.index + m[0].length;
    const end = i + 1 < ms.length ? ms[i + 1].index : doc.length;
    res.segs[m[1]] = mdNorm(doc.slice(start, end));
  });
  return res;
}

// Returns true when the user asked to generate the file with Claude (/init)
async function showClaudeMdDialog(name, dir) {
  const md = { dir, name, mode: 'lib', blocks: [], pre: MD_PREAMBLE, init: false, msgEl: null };

  await modal('CLAUDE.md', (body, ctrl) => {
    ctrl.restoreTerm = false;
    const dlgBody = body;

    // header
    const title = h('div', { class: 'md-title', text: T('md_title', name) });
    const status = h('div', { class: 'md-status' });

    // toolbar
    const bLib = h('button', { class: 'btn', text: T('md_mode_lib'), onclick: () => setMode('lib') });
    const bImp = h('button', { class: 'btn', text: T('md_mode_imp'), onclick: () => setMode('imp') });
    const bBld = h('button', { class: 'btn', text: T('md_mode_bld'), onclick: () => setMode('bld') });
    const bOpen = h('button', { class: 'btn', text: T('md_open'), onclick: () => api.md.openClaude(dir) });
    const bFolder = h('button', { class: 'btn', text: T('md_folder'), onclick: () => api.md.openLibFolder() });
    const bGen = h('button', { class: 'btn btn-accent', text: T('md_gen'), onclick: async () => {
      if ((await api.md.status(dir)).exists && (await showMsg(T('md_gen_confirm'), 'YesNo', 'Question')) !== 'Yes') return;
      md.init = true;
      ctrl.close();
    } });
    const tools = h('div', { class: 'md-tools' }, h('div', { class: 'grp' }, bLib, bImp, bBld), h('div', { class: 'grp r' }, bOpen, bFolder, bGen));

    // library panel
    const libListEl = h('div', { class: 'list', tabindex: '0' });
    const libEmpty = h('div', { class: 'empty' });
    const bApply = h('button', { class: 'btn btn-accent', text: T('md_apply') });
    const bSave = h('button', { class: 'btn', text: T('md_save') });
    const bDelLib = h('button', { class: 'btn btn-danger', text: T('md_dellib') });
    const pLib = h('div', { class: 'md-left' }, h('div', { class: 'list-wrap' }, libListEl, libEmpty), bApply, bSave, bDelLib);
    bApply.style.marginTop = '10px';

    // import panel
    const impListEl = h('div', { class: 'list', tabindex: '0' });
    const impEmpty = h('div', { class: 'empty' });
    const bCopy = h('button', { class: 'btn btn-accent', text: T('md_imp_btn'), style: 'margin-top:10px' });
    const pImp = h('div', { class: 'md-left' }, h('div', { class: 'lead', text: T('md_imp_label') }), h('div', { class: 'list-wrap' }, impListEl, impEmpty), bCopy);

    // builder panel
    const bldLabel = h('div', { class: 'lead' });
    const blocksEl = h('div', { class: 'blocks' });
    const bCreate = h('button', { class: 'btn btn-accent', text: T('md_bld_create'), style: 'margin-top:10px' });
    const pBld = h('div', { class: 'md-left' }, bldLabel, blocksEl, bCreate);

    const left = h('div', { style: 'min-height:0;display:flex;flex-direction:column' }, pLib, pImp, pBld);
    const preview = h('textarea', { class: 'input md-preview', spellcheck: 'false', wrap: 'off' });
    const bodyGrid = h('div', { class: 'md-body' }, left, preview);

    md.msgEl = h('div', { class: 'md-msg' });
    const bClose = h('button', { class: 'btn', text: T('md_close'), onclick: () => ctrl.close() });
    const foot = h('div', { class: 'md-foot' }, md.msgEl, bClose);

    dlgBody.append(h('div', {}, title, status), tools, bodyGrid, foot);
    const msg = (t) => { md.msgEl.textContent = t; };

    // ----- lists -----
    const libList = makeList(libListEl, { onSelect: () => updatePreview() });
    const impList = makeList(impListEl, { onSelect: () => updatePreview() });

    async function updateStatus() {
      const s = await api.md.status(dir);
      status.textContent = s.exists ? T('md_status_present', fmtKb(s.size), fmtDate(s.mtime)) : T('md_status_missing');
      bOpen.disabled = !s.exists;
      bSave.disabled = !s.exists;
    }

    async function updateLibrary() {
      const items = await api.md.library();
      libList.set(items, (it) => {
        const el = rowEl(it.name, `${fmtKb(it.size)} · ${fmtDate(it.mtime)}`);
        el.firstChild.classList.add('strong'); el.firstChild.style.fontSize = '13px';
        return el;
      });
      libEmpty.textContent = items.length ? '' : T('md_lib_empty');
    }

    // ----- builder state -----
    function syncState() {
      const sp = splitMdDoc(preview.value, md.blocks.map((b) => b.label));
      md.pre = sp.pre;
      for (const b of md.blocks) {
        if (!b.enabled) continue;
        if (Object.prototype.hasOwnProperty.call(sp.segs, b.label)) {
          const t = sp.segs[b.label];
          b.custom = (t === b.def) ? null : t;
        } else b.enabled = false;
      }
    }

    function docText() {
      const parts = [];
      if (md.pre) parts.push(md.pre);
      for (const b of md.blocks) {
        if (!b.enabled) continue;
        parts.push(`<!-- block: ${b.label} -->\n${b.custom !== null ? b.custom : b.def}`);
      }
      return parts.join('\n\n') + '\n';
    }

    function updateBlockUi() {
      let on = 0;
      for (const b of md.blocks) {
        if (b.enabled) on++;
        b.sw.classList.toggle('on', b.enabled);
        b.reset.style.display = b.custom !== null ? '' : 'none';
        b.card.classList.toggle('on', b.enabled);
        b.card.classList.toggle('off', !b.enabled);
      }
      bldLabel.textContent = `${T('md_bld_blocks')} (${on}/${md.blocks.length})`;
      bCreate.disabled = on === 0;
    }

    function updateDoc() {
      const off = preview.scrollTop;
      preview.value = docText();
      preview.scrollTop = off;
      updateBlockUi();
    }

    function setEnabled(b, on) { syncState(); b.enabled = on; updateDoc(); }
    function resetBlock(b) { syncState(); b.custom = null; updateDoc(); }

    function blockRow(b) {
      const sw = h('button', { class: 'switch', type: 'button', onclick: () => setEnabled(b, !b.enabled) });
      const info = h('div', { class: 'info', title: b.def, onclick: () => setEnabled(b, !b.enabled) },
        h('div', { class: 'l1', text: b.label }), h('div', { class: 'l2', text: b.desc }));
      const reset = h('button', { class: 'reset', type: 'button', title: T('md_reset'), text: '↺', onclick: () => resetBlock(b) });
      reset.style.display = 'none';
      const card = h('div', { class: 'bcard off' }, sw, info, reset);
      b.card = card; b.sw = sw; b.reset = reset;
      return card;
    }

    // ----- install helpers -----
    // Writes CLAUDE.md from a file or a text; asks before replacing. Returns a message, or null if cancelled.
    async function install(sourceFile, text) {
      if ((await api.md.status(dir)).exists) {
        if ((await showMsg(T('md_confirm_overwrite', dir), 'YesNo', 'Warning')) !== 'Yes') return null;
      }
      const r = await api.md.install({ dir, sourceFile, text });
      if (r.error) throw new Error(r.error);
      return r.bak ? T('md_done_bak', r.bak) : T('md_done');
    }

    // Installs what is in the preview: the original file if untouched, otherwise the edited text.
    async function installFromPreview(file) {
      const same = mdNorm(preview.value) === mdNorm(await api.md.read(file));
      return same ? install(file, null) : install(null, preview.value);
    }

    async function guarded(fn) {
      try { const m = await fn(); if (m) { msg(m); await updateStatus(); } }
      catch (e) { await showMsg(T('md_err', e.message), 'OK', 'Error'); }
    }

    // ----- preview / mode -----
    async function updatePreview() {
      bApply.disabled = !libList.selected();
      bDelLib.disabled = !libList.selected();
      bCopy.disabled = !impList.selected();
      if (md.mode === 'bld') { updateDoc(); return; }
      let txt = '';
      const s = md.mode === 'lib' ? libList.selected() : impList.selected();
      if (s) txt = await api.md.read(s.file);
      preview.value = txt;
    }

    function setMode(mode) {
      md.mode = mode;
      const panels = { lib: pLib, imp: pImp, bld: pBld };
      const btns = { lib: bLib, imp: bImp, bld: bBld };
      for (const k of Object.keys(panels)) {
        panels[k].style.display = k === mode ? 'flex' : 'none';
        btns[k].classList.toggle('btn-accent', k === mode);
      }
      updatePreview();
    }
    md.setMode = setMode;
    md.info = () => ({ blocks: md.blocks.length, on: md.blocks.filter((b) => b.enabled).length, doc: preview.value.length, status: status.textContent, label: bldLabel.textContent });
    md.ctrl = ctrl;
    window.__mdState = md;

    // ----- events -----
    bApply.addEventListener('click', () => { const s = libList.selected(); if (s) guarded(() => installFromPreview(s.file)); });
    bCopy.addEventListener('click', () => { const s = impList.selected(); if (s) guarded(() => installFromPreview(s.file)); });
    preview.addEventListener('input', () => { if (md.mode === 'bld') { syncState(); updateBlockUi(); } });

    bCreate.addEventListener('click', async () => {
      syncState();
      if (!md.blocks.some((b) => b.enabled)) { msg(T('md_bld_empty')); updateDoc(); return; }
      const text = preview.value.replace(/^<!-- block: .+? -->[ \t]*\r?\n?/gm, '');
      guarded(() => install(null, text));
    });

    bSave.addEventListener('click', async () => {
      if (!(await api.md.status(dir)).exists) return;
      const suggest = name.replace(/[\\/:*?"<>|\s]+/g, '_') + '.md';
      let n = await showInput(T('md_save_title'), T('md_save_label'), suggest);
      if (!n) return;
      n = n.replace(/[\\/:*?"<>|]/g, '_');
      if (!/\.md$/i.test(n)) n += '.md';
      try {
        if ((await api.md.libExists(n)) && (await showMsg(T('md_confirm_lib_overwrite', n), 'YesNo', 'Warning')) !== 'Yes') return;
        const r = await api.md.saveLib({ dir, name: n });
        if (r.error) throw new Error(r.error);
        await updateLibrary();
        msg(T('md_saved', n));
      } catch (e) { await showMsg(T('md_err', e.message), 'OK', 'Error'); }
    });

    bDelLib.addEventListener('click', async () => {
      const s = libList.selected();
      if (!s) return;
      if ((await showMsg(T('md_confirm_dellib', s.name), 'YesNo', 'Warning')) !== 'Yes') return;
      try {
        const r = await api.md.deleteLib(s.file);
        if (r.error) throw new Error(r.error);
        await updateLibrary();
        updatePreview();
      } catch (e) { await showMsg(T('md_err', e.message), 'OK', 'Error'); }
    });

    // ----- initial load -----
    (async () => {
      // import list: the other paths that already have a CLAUDE.md
      const imp = await api.md.importList({ paths: S.paths, current: dir });
      impList.set(imp, (it) => rowEl(it.name, it.info, { title: it.info }));
      impEmpty.textContent = imp.length ? '' : T('md_imp_empty');

      // builder blocks (+ the free notes block)
      const raw = await api.md.blocks(LANG);
      md.blocks = raw.map((b) => ({ key: b.key, label: b.label, def: b.text, desc: b.desc, custom: null, enabled: MD_DEFAULT_ON.includes(b.key) }));
      if (!md.blocks.length) blocksEl.appendChild(h('div', { class: 'lead', text: T('md_bld_noblocks'), style: 'margin-bottom:8px' }));
      const notes = T('md_notes');
      md.blocks.push({ key: '_notes', label: notes, def: `## ${notes}`, desc: T('md_notes_desc'), custom: null, enabled: false });
      md.blocks.forEach((b) => blocksEl.appendChild(blockRow(b)));

      await updateStatus();
      await updateLibrary();
      setMode('lib');
    })();
  }, { cls: 'md-dlg', cancelValue: undefined });

  return md.init;
}
