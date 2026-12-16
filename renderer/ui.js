'use strict';
// DOM helpers and modal dialogs (message box, input, path, data folder).

const $ = (id) => document.getElementById(id);

// h('div', { class: 'x', text: 'hi', onclick: fn, style: '...' }, child1, child2)
function h(tag, attrs, ...children) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k === 'text') el.textContent = v;
    else if (k === 'class') el.className = v;
    else if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else el.setAttribute(k, v);
  }
  for (const c of children) if (c) el.appendChild(c);
  return el;
}

const baseName = (p) => p.split(/[\\/]/).filter(Boolean).pop() || p;

// ---------- Modal stack ----------
const modalStack = [];

function modal(title, build, opts = {}) {
  return new Promise((resolve) => {
    const prevFocus = document.activeElement;
    const overlay = h('div', { class: 'overlay' });
    const dlg = h('div', { class: 'dlg ' + (opts.cls || ''), style: opts.width ? `width:${opts.width}px` : null });
    const body = h('div', { class: 'dlg-body' });
    dlg.appendChild(h('div', { class: 'dlg-title', text: title }));
    dlg.appendChild(body);
    overlay.appendChild(dlg);
    $('modalRoot').appendChild(overlay);
    const ctrl = {
      el: dlg, body, defaultBtn: null, cancelValue: opts.cancelValue, closed: false,
      close(v) {
        if (ctrl.closed) return;
        ctrl.closed = true;
        const i = modalStack.indexOf(ctrl);
        if (i >= 0) modalStack.splice(i, 1);
        overlay.remove();
        if (modalStack.length === 0 && typeof focusActiveTab === 'function' && ctrl.restoreTerm !== false) focusActiveTab();
        else if (prevFocus && prevFocus.focus) { try { prevFocus.focus(); } catch { /* ignore */ } }
        resolve(v);
      },
    };
    modalStack.push(ctrl);
    build(body, ctrl);
  });
}

document.addEventListener('keydown', (e) => {
  const top = modalStack[modalStack.length - 1];
  if (!top) return;
  if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); top.close(top.cancelValue); }
  else if (e.key === 'Enter' && top.defaultBtn && e.target.tagName !== 'TEXTAREA' && e.target.tagName !== 'BUTTON') {
    e.preventDefault(); e.stopPropagation(); top.defaultBtn.click();
  }
}, true);

// ---------- Message box ----------
// buttons: 'OK' | 'YesNo' ; icon: Information | Warning | Error | Question ; returns 'OK' | 'Yes' | 'No'
function showMsg(text, buttons = 'OK', icon = 'Information') {
  const glyph = { Information: ['ℹ', 'var(--accent)'], Question: ['?', 'var(--accent)'], Warning: ['⚠', '#E0B45A'], Error: ['✖', 'var(--danger)'] }[icon] || ['ℹ', 'var(--accent)'];
  return modal('TheClauder', (body, ctrl) => {
    body.style.minWidth = '380px';
    body.style.maxWidth = '560px';
    const msg = h('div', { class: 'msg' }, h('div', { class: 'ico', text: glyph[0], style: `color:${glyph[1]}` }), h('div', { text }));
    const actions = h('div', { class: 'actions' });
    if (buttons === 'YesNo') {
      const no = h('button', { class: 'btn', text: T('no'), onclick: () => ctrl.close('No') });
      const yes = h('button', { class: 'btn btn-accent', text: T('yes'), onclick: () => ctrl.close('Yes') });
      actions.append(yes, no);   // Yes on the left, No on the right
      ctrl.defaultBtn = yes;
      setTimeout(() => yes.focus(), 0);
    } else {
      const ok = h('button', { class: 'btn btn-accent', text: T('ok'), style: 'min-width:80px', onclick: () => ctrl.close('OK') });
      actions.append(ok);
      ctrl.defaultBtn = ok;
      setTimeout(() => ok.focus(), 0);
    }
    body.append(msg, actions);
  }, { cancelValue: buttons === 'YesNo' ? 'No' : 'OK', width: null });
}

// ---------- Input dialog ----------
function showInput(title, label, value) {
  return modal(title, (body, ctrl) => {
    const txt = h('input', { class: 'input', type: 'text', spellcheck: 'false' });
    txt.value = value || '';
    const ok = h('button', { class: 'btn btn-accent', text: T('save'), onclick: () => { const t = txt.value.trim(); if (t) ctrl.close(t); } });
    body.append(
      h('div', { class: 'lbl', text: label }), txt,
      h('div', { class: 'actions' }, h('button', { class: 'btn', text: T('cancel'), onclick: () => ctrl.close(null) }), ok));
    ctrl.defaultBtn = ok;
    setTimeout(() => { txt.focus(); txt.select(); }, 0);
  }, { width: 460, cancelValue: null });
}

// ---------- Path dialog ----------
const samePath = (a, b) => (S.platform === 'win32' ? a.toLowerCase() === b.toLowerCase() : a === b);

function showPathDialog(title, name, path, editing) {
  return modal(title, (body, ctrl) => {
    const nameIn = h('input', { class: 'input', type: 'text', spellcheck: 'false' });
    const pathIn = h('input', { class: 'input', type: 'text', spellcheck: 'false' });
    nameIn.value = name || ''; pathIn.value = path || '';
    const err = h('div', { class: 'err' });
    const browse = h('button', { class: 'btn', text: T('browse'), onclick: async () => {
      const picked = await api.pickFolder({ defaultPath: pathIn.value.trim().replace(/^"+|"+$/g, ''), title: T('pick_folder') });
      if (picked) {
        pathIn.value = picked;
        if (!nameIn.value.trim()) nameIn.value = baseName(picked);
      }
    } });
    const ok = h('button', { class: 'btn btn-accent', text: T('save'), onclick: async () => {
      let p = pathIn.value.trim().replace(/^"+|"+$/g, '');
      let n = nameIn.value.trim();
      if (!p) { err.textContent = T('err_no_folder'); return; }
      const chk = await api.checkPath(p);
      if (!chk.ok) { err.textContent = T('err_not_exist'); return; }
      p = chk.path;
      if (S.paths.some((x) => samePath(x.Path, p) && x.Path !== editing)) { err.textContent = T('err_dup'); return; }
      if (!n) n = baseName(p);
      ctrl.close({ Name: n, Path: p });
    } });
    body.append(
      h('div', { class: 'lbl', text: T('lbl_name') }), nameIn,
      h('div', { class: 'lbl', style: 'margin-top:14px', text: T('lbl_folder') }),
      h('div', { class: 'row-inline' }, pathIn, browse),
      err,
      h('div', { class: 'actions', style: 'margin-top:14px' }, h('button', { class: 'btn', text: T('cancel'), onclick: () => ctrl.close(null) }), ok));
    ctrl.defaultBtn = ok;
    setTimeout(() => nameIn.focus(), 0);
  }, { width: 520, cancelValue: null });
}

// ---------- Data folder dialog: returns 'over' | 'keep' | null ----------
function showDataDialog(newDir, curDir) {
  return modal(T('data_title'), (body, ctrl) => {
    body.append(
      h('div', { text: T('data_text', newDir, curDir), style: 'white-space:pre-wrap;word-break:break-all;font-size:13px;line-height:1.4' }),
      h('div', { class: 'box danger' },
        h('button', { class: 'btn btn-dangerfill', text: '⚠ ' + T('data_over'), onclick: () => ctrl.close('over') }),
        h('div', { class: 'desc', text: T('data_over_desc') })),
      h('div', { class: 'box' },
        h('button', { class: 'btn btn-accent', text: T('data_keep'), onclick: () => ctrl.close('keep') }),
        h('div', { class: 'desc', text: T('data_keep_desc') })),
      h('div', { class: 'actions', style: 'margin-top:16px' }, h('button', { class: 'btn', style: 'padding:8px 22px', text: T('cancel'), onclick: () => ctrl.close(null) })));
  }, { width: 560, cancelValue: null });
}

// ---------- Selectable list (paths, chats, library...) ----------
// renderFn(item) returns the element of one row. onSelect(item|null) fires on every selection change.
function makeList(el, opts = {}) {
  const L = { el, items: [], index: -1 };
  L.selected = () => (L.index >= 0 ? L.items[L.index] || null : null);
  L.select = (i) => {
    L.index = i;
    Array.from(el.children).forEach((c, k) => c.classList.toggle('sel', k === i));
    if (i >= 0 && el.children[i]) el.children[i].scrollIntoView({ block: 'nearest' });
    if (opts.onSelect) opts.onSelect(L.selected());
  };
  L.set = (items, renderFn, selectIndex = -1) => {
    L.items = items;
    L.index = -1;
    el.textContent = '';
    items.forEach((it, i) => {
      const node = renderFn(it);
      node.classList.add('item');
      node.addEventListener('click', () => L.select(i));
      node.addEventListener('dblclick', () => { L.select(i); if (opts.onDblClick) opts.onDblClick(it); });
      el.appendChild(node);
    });
    L.select(selectIndex);
  };
  el.addEventListener('keydown', (e) => {
    if (!L.items.length || e.altKey) return;
    let i = L.index;
    if (e.key === 'ArrowDown') i = Math.min(L.items.length - 1, i + 1);
    else if (e.key === 'ArrowUp') i = Math.max(0, i < 0 ? 0 : i - 1);
    else if (e.key === 'Home') i = 0;
    else if (e.key === 'End') i = L.items.length - 1;
    else if (e.key === 'Enter' && opts.onDblClick && L.selected()) { opts.onDblClick(L.selected()); return; }
    else return;
    e.preventDefault();
    if (i !== L.index) L.select(i);
  });
  return L;
}

// Two-line row used by every list
function rowEl(l1, l2, { strong = false, title = null } = {}) {
  const el = h('div', { title });
  el.append(h('div', { class: 'l1' + (strong ? ' strong' : ''), text: l1 }));
  if (l2 !== null && l2 !== undefined) el.append(h('div', { class: 'l2', text: l2 }));
  return el;
}
