'use strict';
// English / Italian strings (same texts as the PowerShell edition). {0}, {1} are positional arguments.
const I18N = {
  en: {
    subtitle: 'Your command deck for Claude Code',
    paths: 'PATHS', chats: 'CHATS', pick_path: 'Select a path',
    path_empty: 'No paths configured.\nPress "New" to add one.',
    chat_empty: 'No chats in this path.\nPress "+ New" to start.',
    term_empty: 'No chat open.\nPick a path, then press "+ New" or open a chat from the history.\nYou can keep several chats open in separate tabs.',
    new: 'New', edit: 'Edit', delete: 'Delete',
    new_chat: '+ New', open: 'Open', rename: 'Rename', refresh: 'Refresh',
    tip_theme_light: 'Switch to light theme', tip_theme_dark: 'Switch to dark theme', tip_lang: 'Change language', tip_move_up: 'Move path up (Alt+Up)', tip_move_down: 'Move path down (Alt+Down)',
    msgs: '{0} messages',
    dlg_new_path: 'New path', dlg_edit_path: 'Edit path',
    lbl_name: 'Name', lbl_folder: 'Folder', browse: 'Browse...', cancel: 'Cancel', save: 'Save',
    ok: 'OK', yes: 'Yes', no: 'No',
    pick_folder: 'Choose the working folder',
    err_no_folder: 'Specify a folder.', err_not_exist: 'The folder does not exist.', err_dup: 'This path is already in the list.',
    dlg_rename: 'Rename chat', rename_label: 'New chat name',
    confirm_del_path: "Remove the path '{0}' from the list?\n\nThe folder and the Claude chats are NOT touched.",
    confirm_del_chat: "Permanently delete this chat:\n'{0}'?\n\nThis cannot be undone.",
    chat_open_block: 'This chat is open in a tab: close it before deleting it.',
    err_rename: 'Unable to rename: {0}', err_delete: 'Unable to delete: {0}',
    folder_missing: 'The folder no longer exists:\n{0}',
    claude_missing: "The 'claude' command was not found in PATH. Install Claude Code or check your PATH.",
    exit_running: '{0} chat(s) still running.\nClose the program and terminate them?',
    proc_ended: 'process ended - close the tab with the x', tab_ended: '(ended)',
    ctx_close: 'Close', ctx_close_others: 'Close other tabs', ctx_close_right: 'Close tabs to the right', ctx_close_all: 'Close all tabs',
    new_chat_title: 'New chat - {0}',
    proc_start_err: 'Unable to start the process: {0}',
    md_title: 'CLAUDE.md - {0}',
    md_status_present: 'CLAUDE.md present - {0} - modified {1}',
    md_status_missing: 'No CLAUDE.md in this folder yet.',
    md_mode_lib: 'Library', md_mode_imp: 'Import', md_mode_bld: 'Builder',
    md_open: 'Open CLAUDE.md', md_folder: 'Library folder', md_gen: 'Generate with Claude',
    md_apply: 'Apply to this path', md_save: 'Save current to library', md_dellib: 'Delete from library',
    md_lib_empty: 'The library is empty.\nPut .md files in the claudemd folder\nor use "Save current to library".',
    md_imp_label: 'Copy the CLAUDE.md of another path:', md_imp_empty: 'No other path has a CLAUDE.md.', md_imp_btn: 'Copy here',
    md_bld_blocks: 'Blocks', md_bld_create: 'Create CLAUDE.md',
    md_bld_noblocks: 'No blocks found in claudemd/blocks.',
    md_bld_empty: 'Turn on at least one block.',
    md_notes: 'Free notes', md_notes_desc: 'Your own project-specific text', md_reset: 'Reset to default text',
    md_confirm_overwrite: 'A CLAUDE.md already exists in:\n{0}\n\nReplace it? A backup copy (.bak) is created first.',
    md_done: 'CLAUDE.md written.', md_done_bak: 'CLAUDE.md written. Backup: {0}',
    md_err: 'Operation failed: {0}',
    md_save_title: 'Save to library', md_save_label: 'File name in the library',
    md_confirm_lib_overwrite: "The library already has '{0}'. Replace it?",
    md_saved: 'Saved to library: {0}',
    md_confirm_dellib: "Delete '{0}' from the library?\nThe file is removed from the claudemd folder.",
    md_gen_confirm: 'A CLAUDE.md already exists here.\nClaude will analyze the project and propose changes to it (/init). Continue?',
    md_init_title: 'CLAUDE.md init - {0}',
    md_close: 'Close',
    btn_data: 'Change folder', tip_data: 'Data folder: {0}', data_pick: 'Choose the data folder',
    data_same: 'This is already the data folder.', data_title: 'Change data folder',
    data_text: 'New folder:\n{0}\n\nCurrent data folder:\n{1}',
    data_over: 'Change and overwrite',
    data_over_desc: 'DANGEROUS: your current data (settings, paths, CLAUDE.md library) is copied to the new folder and REPLACES any files already there. The new folder becomes your data folder.',
    data_keep: 'Change without overwriting',
    data_keep_desc: 'Your current data stays where it is. The new folder becomes your data folder and what it already contains is used (if empty, you start fresh).',
    data_done: 'Data folder changed:\n{0}', data_err: 'Could not change the data folder: {0}',
  },
  it: {
    subtitle: 'La tua plancia di comando per Claude Code',
    paths: 'PERCORSI', chats: 'CHAT', pick_path: 'Seleziona un percorso',
    path_empty: 'Nessun percorso configurato.\nPremi "Nuovo" per aggiungerne uno.',
    chat_empty: 'Nessuna chat in questo percorso.\nPremi "+ Nuova" per iniziare.',
    term_empty: 'Nessuna chat aperta.\nScegli un percorso, poi premi "+ Nuova" oppure apri una chat dallo storico.\nPuoi tenere più chat aperte in schede separate.',
    new: 'Nuovo', edit: 'Modifica', delete: 'Elimina',
    new_chat: '+ Nuova', open: 'Apri', rename: 'Rinomina', refresh: 'Aggiorna',
    tip_theme_light: 'Passa al tema chiaro', tip_theme_dark: 'Passa al tema scuro', tip_lang: 'Cambia lingua', tip_move_up: 'Sposta path su (Alt+Su)', tip_move_down: 'Sposta path giù (Alt+Giù)',
    msgs: '{0} messaggi',
    dlg_new_path: 'Nuovo percorso', dlg_edit_path: 'Modifica percorso',
    lbl_name: 'Nome', lbl_folder: 'Cartella', browse: 'Sfoglia...', cancel: 'Annulla', save: 'Salva',
    ok: 'OK', yes: 'Sì', no: 'No',
    pick_folder: 'Scegli la cartella di lavoro',
    err_no_folder: 'Indica una cartella.', err_not_exist: 'La cartella non esiste.', err_dup: 'Questo percorso è già presente in elenco.',
    dlg_rename: 'Rinomina chat', rename_label: 'Nuovo nome della chat',
    confirm_del_path: "Rimuovere il percorso '{0}' dall'elenco?\n\nLa cartella e le chat di Claude NON vengono toccate.",
    confirm_del_chat: "Eliminare definitivamente la chat:\n'{0}'?\n\nL'operazione non si può annullare.",
    chat_open_block: 'Questa chat è aperta in una scheda: chiudila prima di eliminarla.',
    err_rename: 'Impossibile rinominare: {0}', err_delete: 'Impossibile eliminare: {0}',
    folder_missing: 'La cartella non esiste più:\n{0}',
    claude_missing: "Comando 'claude' non trovato nel PATH. Installa Claude Code o controlla il PATH.",
    exit_running: 'Ci sono {0} chat ancora in esecuzione.\nChiudere il programma e terminarle?',
    proc_ended: 'processo terminato - chiudi la scheda con la x', tab_ended: '(terminata)',
    ctx_close: 'Chiudi', ctx_close_others: 'Chiudi tutte le altre tab', ctx_close_right: 'Chiudi le tab a destra', ctx_close_all: 'Chiudi tutte le tab',
    new_chat_title: 'Nuova chat - {0}',
    proc_start_err: 'Impossibile avviare il processo: {0}',
    md_title: 'CLAUDE.md - {0}',
    md_status_present: 'CLAUDE.md presente - {0} - modificato {1}',
    md_status_missing: 'Nessun CLAUDE.md in questa cartella.',
    md_mode_lib: 'Libreria', md_mode_imp: 'Importa', md_mode_bld: 'Assembla',
    md_open: 'Apri CLAUDE.md', md_folder: 'Cartella libreria', md_gen: 'Genera con Claude',
    md_apply: 'Applica a questo percorso', md_save: 'Salva il corrente in libreria', md_dellib: 'Elimina dalla libreria',
    md_lib_empty: 'La libreria è vuota.\nMetti file .md nella cartella claudemd\noppure usa "Salva il corrente in libreria".',
    md_imp_label: 'Copia il CLAUDE.md di un altro percorso:', md_imp_empty: 'Nessun altro percorso ha un CLAUDE.md.', md_imp_btn: 'Copia qui',
    md_bld_blocks: 'Blocchi', md_bld_create: 'Crea CLAUDE.md',
    md_bld_noblocks: 'Nessun blocco trovato in claudemd/blocks.',
    md_bld_empty: 'Attiva almeno un blocco.',
    md_notes: 'Note libere', md_notes_desc: 'Testo tuo, specifico del progetto', md_reset: 'Ripristina il testo di default',
    md_confirm_overwrite: 'Esiste già un CLAUDE.md in:\n{0}\n\nSostituirlo? Prima viene creata una copia di sicurezza (.bak).',
    md_done: 'CLAUDE.md scritto.', md_done_bak: 'CLAUDE.md scritto. Copia di sicurezza: {0}',
    md_err: 'Operazione non riuscita: {0}',
    md_save_title: 'Salva in libreria', md_save_label: 'Nome del file in libreria',
    md_confirm_lib_overwrite: "In libreria esiste già '{0}'. Sostituirlo?",
    md_saved: 'Salvato in libreria: {0}',
    md_confirm_dellib: "Eliminare '{0}' dalla libreria?\nIl file viene rimosso dalla cartella claudemd.",
    md_gen_confirm: "Qui esiste già un CLAUDE.md.\nClaude analizzerà il progetto e proporrà modifiche (/init). Continuare?",
    md_init_title: 'CLAUDE.md init - {0}',
    md_close: 'Chiudi',
    btn_data: 'Cambia cartella', tip_data: 'Cartella dati: {0}', data_pick: 'Scegli la cartella dei dati',
    data_same: 'Questa è già la cartella dei dati.', data_title: 'Cambia cartella dati',
    data_text: 'Nuova cartella:\n{0}\n\nCartella dati attuale:\n{1}',
    data_over: 'Cambia e sovrascrivi',
    data_over_desc: 'PERICOLOSO: i tuoi dati attuali (impostazioni, percorsi, libreria CLAUDE.md) vengono copiati nella nuova cartella e SOSTITUISCONO i file già presenti. La nuova cartella diventa la tua cartella dati.',
    data_keep: 'Cambia senza sovrascrivere',
    data_keep_desc: 'I tuoi dati attuali restano dove sono. La nuova cartella diventa la tua cartella dati e viene usato quello che contiene già (se è vuota, riparti da zero).',
    data_done: 'Cartella dati cambiata:\n{0}', data_err: 'Impossibile cambiare la cartella dati: {0}',
  },
};

let LANG = 'en';

function T(key, ...args) {
  let s = (I18N[LANG] && I18N[LANG][key]);
  if (s === undefined) s = I18N.en[key];
  if (s === undefined) return key;
  return args.length ? s.replace(/\{(\d+)\}/g, (m, i) => (args[i] !== undefined ? String(args[i]) : m)) : s;
}

const pad2 = (n) => String(n).padStart(2, '0');
// en: yyyy-MM-dd HH:mm   it: dd/MM/yyyy HH:mm
function fmtDate(ms) {
  const d = new Date(ms);
  const hm = pad2(d.getHours()) + ':' + pad2(d.getMinutes());
  return LANG === 'it'
    ? `${pad2(d.getDate())}/${pad2(d.getMonth() + 1)}/${d.getFullYear()} ${hm}`
    : `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())} ${hm}`;
}
function fmtKb(bytes) {
  const s = (bytes / 1024).toFixed(1);
  return (LANG === 'it' ? s.replace('.', ',') : s) + ' KB';
}
