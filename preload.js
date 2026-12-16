'use strict';
// Bridge between the UI (renderer) and the main process. Only these functions are exposed to the page.
const { contextBridge, ipcRenderer } = require('electron');

const invoke = (ch) => (...a) => ipcRenderer.invoke(ch, ...a);

contextBridge.exposeInMainWorld('api', {
  loadSettings: invoke('settings:load'),
  saveSettings: invoke('settings:save'),
  setTheme: invoke('theme:set'),
  pickFolder: invoke('dialog:pickFolder'),
  checkPath: invoke('path:check'),
  mdFlags: invoke('paths:mdFlags'),
  applyDataFolder: invoke('data:apply'),

  listChats: invoke('chats:list'),
  renameChat: invoke('chats:rename'),
  deleteChat: invoke('chats:delete'),
  claudeAvailable: invoke('claude:available'),

  ptyCreate: invoke('pty:create'),
  ptyWrite: (id, d) => ipcRenderer.send('pty:write', id, d),
  ptyResize: (id, c, r) => ipcRenderer.send('pty:resize', id, c, r),
  ptyKill: (id) => ipcRenderer.send('pty:kill', id),
  onPtyData: (cb) => ipcRenderer.on('pty:data', (_e, id, d) => cb(id, d)),
  onPtyExit: (cb) => ipcRenderer.on('pty:exit', (_e, id, code) => cb(id, code)),

  clipboardWrite: (t) => ipcRenderer.send('clipboard:write', t),
  clipboardRead: () => ipcRenderer.invoke('clipboard:read'),
  openExternal: (u) => ipcRenderer.send('app:openExternal', u),
  onRequestClose: (cb) => ipcRenderer.on('app:request-close', () => cb()),
  confirmClose: () => ipcRenderer.send('app:confirmClose'),

  md: {
    status: invoke('md:status'),
    library: invoke('md:library'),
    libExists: invoke('md:libExists'),
    read: invoke('md:read'),
    blocks: invoke('md:blocks'),
    importList: invoke('md:importList'),
    install: invoke('md:install'),
    saveLib: invoke('md:saveLib'),
    deleteLib: invoke('md:deleteLib'),
    openClaude: invoke('md:openClaude'),
    openLibFolder: invoke('md:openLibFolder'),
  },
});
