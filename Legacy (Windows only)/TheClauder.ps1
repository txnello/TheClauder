<#
  TheClauder - Claude Code paths and chats manager (WPF + embedded terminal)
  Start: TheClauder.lnk / TheClauder.cmd (they ask for elevation) or, from an elevated PowerShell:
         powershell -STA -ExecutionPolicy Bypass -File TheClauder.ps1
  Settings (paths, theme, language): settings.json next to this script.
#>
param([switch]$SelfTest)

$ErrorActionPreference = 'Stop'

# ---------- STA (required by WPF) ----------
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    Start-Process powershell.exe -ArgumentList @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
    exit
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing

# ---------- Paths ----------
$Root         = $PSScriptRoot
$DataPointer  = Join-Path $Root 'datalocation.json'
$DataDir      = $Root
try {
    if (Test-Path -LiteralPath $DataPointer) {
        $dd = [string](Get-Content -LiteralPath $DataPointer -Raw -Encoding UTF8 | ConvertFrom-Json).dataDir
        if ($dd -and (Test-Path -LiteralPath $dd -PathType Container)) { $DataDir = $dd }
    }
} catch {}
$SettingsPath = Join-Path $DataDir 'settings.json'
$OldStorePath = Join-Path $env:APPDATA 'TheClauder\paths.json'
$LibDir       = Join-Path $Root 'lib'
$AssetsDir    = Join-Path $Root 'assets'
$IconPath     = Join-Path $Root 'TheClauder-logo.ico'
$WebViewData  = Join-Path $env:LOCALAPPDATA 'TheClauder\WebView2'
$ClaudeDir    = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $env:USERPROFILE '.claude' }
$Dot          = [string][char]0x00B7
$MdLibDir     = Join-Path $DataDir 'claudemd'
$MdBlocksDir  = Join-Path $Root 'claudemd\blocks'
$env:COLORTERM = 'truecolor'

# ---------- Languages ----------
$I18n = @{
    en = @{
        subtitle = 'Your command deck for Claude Code'; admin = 'Administrator'
        paths = 'PATHS'; chats = 'CHATS'; pick_path = 'Select a path'
        path_empty = "No paths configured.`nPress ""New"" to add one."
        chat_empty = "No chats in this path.`nPress ""+ New"" to start."
        term_empty = "No chat open.`nPick a path, then press ""+ New"" or open a chat from the history.`nYou can keep several chats open in separate tabs."
        new = 'New'; edit = 'Edit'; delete = 'Delete'
        new_chat = '+ New'; open = 'Open'; rename = 'Rename'; refresh = 'Refresh'
        tip_theme_light = 'Switch to light theme'; tip_theme_dark = 'Switch to dark theme'; tip_lang = 'Change language'
        msgs = '{0} messages'; date_fmt = 'yyyy-MM-dd HH:mm'
        dlg_new_path = 'New path'; dlg_edit_path = 'Edit path'
        lbl_name = 'Name'; lbl_folder = 'Folder'; browse = 'Browse...'; cancel = 'Cancel'; save = 'Save'
        pick_folder = 'Choose the working folder'
        err_no_folder = 'Specify a folder.'; err_not_exist = 'The folder does not exist.'; err_dup = 'This path is already in the list.'
        dlg_rename = 'Rename chat'; rename_label = 'New chat name'
        confirm_del_path = "Remove the path '{0}' from the list?`n`nThe folder and the Claude chats are NOT touched."
        confirm_del_chat = "Permanently delete this chat:`n'{0}'?`n`nThis cannot be undone."
        chat_open_block = 'This chat is open in a tab: close it before deleting it.'
        err_rename = 'Unable to rename: {0}'; err_delete = 'Unable to delete: {0}'
        folder_missing = "The folder no longer exists:`n{0}"
        claude_missing = "The 'claude' command was not found in PATH. Install Claude Code or check your PATH."
        tab_running = "The chat '{0}' is still running.`nClose the tab and terminate Claude?"
        exit_running = "{0} chat(s) still running.`nClose the program and terminate them?"
        proc_ended = 'process ended - close the tab with the x'; tab_ended = '(ended)'
        new_chat_title = 'New chat - {0}'
        term_init_err = 'Unable to initialize the terminal: {0}'; proc_start_err = 'Unable to start the process: {0}'
        need_admin = 'To use this program, restart it as administrator'
        lib_missing = "Missing file: lib\{0}`nRestore the project's lib folder."
        webview_missing = 'The Microsoft Edge WebView2 runtime is required (https://developer.microsoft.com/microsoft-edge/webview2/).'
        md_title = 'CLAUDE.md - {0}'
        md_status_present = 'CLAUDE.md present - {0} - modified {1}'
        md_status_missing = 'No CLAUDE.md in this folder yet.'
        md_mode_lib = 'Library'; md_mode_imp = 'Import'; md_mode_bld = 'Builder'
        md_open = 'Open CLAUDE.md'; md_folder = 'Library folder'; md_gen = 'Generate with Claude'
        md_apply = 'Apply to this path'; md_save = 'Save current to library'; md_dellib = 'Delete from library'
        md_lib_empty = "The library is empty.`nPut .md files in the claudemd folder`nor use ""Save current to library""."
        md_imp_label = 'Copy the CLAUDE.md of another path:'; md_imp_empty = 'No other path has a CLAUDE.md.'; md_imp_btn = 'Copy here'
        md_bld_blocks = 'Blocks'; md_bld_create = 'Create CLAUDE.md'
        md_bld_noblocks = 'No blocks found in claudemd\blocks.'
        md_bld_empty = 'Turn on at least one block.'
        md_notes = 'Free notes'; md_notes_desc = 'Your own project-specific text'; md_reset = 'Reset to default text'
        md_confirm_overwrite = "A CLAUDE.md already exists in:`n{0}`n`nReplace it? A backup copy (.bak) is created first."
        md_done = 'CLAUDE.md written.'; md_done_bak = 'CLAUDE.md written. Backup: {0}'
        md_err = 'Operation failed: {0}'
        md_save_title = 'Save to library'; md_save_label = 'File name in the library'
        md_confirm_lib_overwrite = "The library already has '{0}'. Replace it?"
        md_saved = 'Saved to library: {0}'
        md_confirm_dellib = "Delete '{0}' from the library?`nThe file is removed from the claudemd folder."
        md_gen_confirm = "A CLAUDE.md already exists here.`nClaude will analyze the project and propose changes to it (/init). Continue?"
        md_init_title = 'CLAUDE.md init - {0}'
        md_close = 'Close'
        btn_data = 'Change folder'; tip_data = 'Data folder: {0}'; data_pick = 'Choose the data folder'
        data_same = 'This is already the data folder.'; data_title = 'Change data folder'
        data_text = "New folder:`n{0}`n`nCurrent data folder:`n{1}"
        data_over = 'Change and overwrite'
        data_over_desc = "DANGEROUS: your current data (settings, paths, CLAUDE.md library) is copied to the new folder and REPLACES any files already there. The new folder becomes your data folder."
        data_keep = 'Change without overwriting'
        data_keep_desc = 'Your current data stays where it is. The new folder becomes your data folder and what it already contains is used (if empty, you start fresh).'
        data_done = "Data folder changed:`n{0}"; data_err = 'Could not change the data folder: {0}'
    }
    it = @{
        subtitle = 'La tua plancia di comando per Claude Code'; admin = 'Amministratore'
        paths = 'PERCORSI'; chats = 'CHAT'; pick_path = 'Seleziona un percorso'
        path_empty = "Nessun percorso configurato.`nPremi ""Nuovo"" per aggiungerne uno."
        chat_empty = "Nessuna chat in questo percorso.`nPremi ""+ Nuova"" per iniziare."
        term_empty = "Nessuna chat aperta.`nScegli un percorso, poi premi ""+ Nuova"" oppure apri una chat dallo storico.`nPuoi tenere piu' chat aperte in schede separate."
        new = 'Nuovo'; edit = 'Modifica'; delete = 'Elimina'
        new_chat = '+ Nuova'; open = 'Apri'; rename = 'Rinomina'; refresh = 'Aggiorna'
        tip_theme_light = 'Passa al tema chiaro'; tip_theme_dark = 'Passa al tema scuro'; tip_lang = 'Cambia lingua'
        msgs = '{0} messaggi'; date_fmt = 'dd/MM/yyyy HH:mm'
        dlg_new_path = 'Nuovo percorso'; dlg_edit_path = 'Modifica percorso'
        lbl_name = 'Nome'; lbl_folder = 'Cartella'; browse = 'Sfoglia...'; cancel = 'Annulla'; save = 'Salva'
        pick_folder = 'Scegli la cartella di lavoro'
        err_no_folder = 'Indica una cartella.'; err_not_exist = 'La cartella non esiste.'; err_dup = "Questo percorso e' gia' presente in elenco."
        dlg_rename = 'Rinomina chat'; rename_label = 'Nuovo nome della chat'
        confirm_del_path = "Rimuovere il percorso '{0}' dall'elenco?`n`nLa cartella e le chat di Claude NON vengono toccate."
        confirm_del_chat = "Eliminare definitivamente la chat:`n'{0}'?`n`nL'operazione non si puo' annullare."
        chat_open_block = "Questa chat e' aperta in una scheda: chiudila prima di eliminarla."
        err_rename = 'Impossibile rinominare: {0}'; err_delete = 'Impossibile eliminare: {0}'
        folder_missing = "La cartella non esiste piu':`n{0}"
        claude_missing = "Comando 'claude' non trovato nel PATH. Installa Claude Code o controlla il PATH."
        tab_running = "La chat '{0}' e' ancora in esecuzione.`nChiudere la scheda e terminare Claude?"
        exit_running = "Ci sono {0} chat ancora in esecuzione.`nChiudere il programma e terminarle?"
        proc_ended = 'processo terminato - chiudi la scheda con la x'; tab_ended = '(terminata)'
        new_chat_title = 'Nuova chat - {0}'
        term_init_err = 'Impossibile inizializzare il terminale: {0}'; proc_start_err = 'Impossibile avviare il processo: {0}'
        need_admin = 'Per usare il programma riavvia come amministratore'
        lib_missing = "File mancante: lib\{0}`nRipristina la cartella lib del progetto."
        webview_missing = 'Serve il runtime Microsoft Edge WebView2 (https://developer.microsoft.com/microsoft-edge/webview2/).'
        md_title = 'CLAUDE.md - {0}'
        md_status_present = 'CLAUDE.md presente - {0} - modificato {1}'
        md_status_missing = 'Nessun CLAUDE.md in questa cartella.'
        md_mode_lib = 'Libreria'; md_mode_imp = 'Importa'; md_mode_bld = 'Assembla'
        md_open = 'Apri CLAUDE.md'; md_folder = 'Cartella libreria'; md_gen = 'Genera con Claude'
        md_apply = 'Applica a questo percorso'; md_save = 'Salva il corrente in libreria'; md_dellib = 'Elimina dalla libreria'
        md_lib_empty = "La libreria e' vuota.`nMetti file .md nella cartella claudemd`noppure usa ""Salva il corrente in libreria""."
        md_imp_label = 'Copia il CLAUDE.md di un altro percorso:'; md_imp_empty = 'Nessun altro percorso ha un CLAUDE.md.'; md_imp_btn = 'Copia qui'
        md_bld_blocks = 'Blocchi'; md_bld_create = 'Crea CLAUDE.md'
        md_bld_noblocks = 'Nessun blocco trovato in claudemd\blocks.'
        md_bld_empty = 'Attiva almeno un blocco.'
        md_notes = 'Note libere'; md_notes_desc = 'Testo tuo, specifico del progetto'; md_reset = 'Ripristina il testo di default'
        md_confirm_overwrite = "Esiste gia' un CLAUDE.md in:`n{0}`n`nSostituirlo? Prima viene creata una copia di sicurezza (.bak)."
        md_done = 'CLAUDE.md scritto.'; md_done_bak = 'CLAUDE.md scritto. Copia di sicurezza: {0}'
        md_err = 'Operazione non riuscita: {0}'
        md_save_title = 'Salva in libreria'; md_save_label = 'Nome del file in libreria'
        md_confirm_lib_overwrite = "In libreria esiste gia' '{0}'. Sostituirlo?"
        md_saved = 'Salvato in libreria: {0}'
        md_confirm_dellib = "Eliminare '{0}' dalla libreria?`nIl file viene rimosso dalla cartella claudemd."
        md_gen_confirm = "Qui esiste gia' un CLAUDE.md.`nClaude analizzera' il progetto e proporra' modifiche (/init). Continuare?"
        md_init_title = 'CLAUDE.md init - {0}'
        md_close = 'Chiudi'
        btn_data = 'Cambia cartella'; tip_data = 'Cartella dati: {0}'; data_pick = 'Scegli la cartella dei dati'
        data_same = 'Questa e'' gia'' la cartella dei dati.'; data_title = 'Cambia cartella dati'
        data_text = "Nuova cartella:`n{0}`n`nCartella dati attuale:`n{1}"
        data_over = 'Cambia e sovrascrivi'
        data_over_desc = "PERICOLOSO: i tuoi dati attuali (impostazioni, percorsi, libreria CLAUDE.md) vengono copiati nella nuova cartella e SOSTITUISCONO i file gia' presenti. La nuova cartella diventa la tua cartella dati."
        data_keep = 'Cambia senza sovrascrivere'
        data_keep_desc = "I tuoi dati attuali restano dove sono. La nuova cartella diventa la tua cartella dati e viene usato quello che contiene gia' (se e' vuota, riparti da zero)."
        data_done = "Cartella dati cambiata:`n{0}"; data_err = 'Impossibile cambiare la cartella dati: {0}'
    }
}
$script:Lang = 'en'
$script:Theme = 'dark'
$script:Paths = @()
try {
    if (Test-Path -LiteralPath $SettingsPath) {
        $l = (Get-Content -LiteralPath $SettingsPath -Raw -Encoding UTF8 | ConvertFrom-Json).language
        if ($l -eq 'it' -or $l -eq 'en') { $script:Lang = [string]$l }
    }
} catch {}

function T([string]$key) {
    $s = $I18n[$script:Lang][$key]
    if ($null -eq $s) { $s = $I18n['en'][$key] }
    if ($args.Count) { $s = $s -f $args }
    $s
}

# ---------- Administrator check ----------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $SelfTest) {
    [void][Windows.MessageBox]::Show((T 'need_admin'), 'TheClauder', 'OK', 'Warning')
    exit
}

# ---------- Dependencies ----------
foreach ($f in 'Microsoft.Web.WebView2.Core.dll', 'Microsoft.Web.WebView2.Wpf.dll', 'WebView2Loader.dll') {
    if (-not (Test-Path -LiteralPath (Join-Path $LibDir $f))) {
        [void][Windows.MessageBox]::Show((T 'lib_missing' $f), 'TheClauder', 'OK', 'Error'); exit
    }
}
$env:PATH = "$LibDir;$env:PATH"
Add-Type -Path (Join-Path $LibDir 'Microsoft.Web.WebView2.Core.dll')
Add-Type -Path (Join-Path $LibDir 'Microsoft.Web.WebView2.Wpf.dll')
try { [void][Microsoft.Web.WebView2.Core.CoreWebView2Environment]::GetAvailableBrowserVersionString() }
catch { [void][Windows.MessageBox]::Show((T 'webview_missing'), 'TheClauder', 'OK', 'Error'); exit }

# ---------- App identity, window icon and title bar colors ----------
if (-not ('AppId' -as [type])) {
    Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public static class AppId {
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern System.IntPtr LoadImage(System.IntPtr hinst, string name, uint type, int cx, int cy, uint fuLoad);
    [DllImport("user32.dll")]
    static extern System.IntPtr SendMessage(System.IntPtr hWnd, int msg, System.IntPtr wParam, System.IntPtr lParam);
    [DllImport("user32.dll")]
    static extern int GetSystemMetrics(int index);
    [DllImport("dwmapi.dll")]
    static extern int DwmSetWindowAttribute(System.IntPtr hwnd, int attr, ref int value, int size);

    // Loads the .ico frame with the exact size needed (title bar = small, taskbar/Alt+Tab = big)
    public static void SetWindowIcon(System.IntPtr hwnd, string path) {
        System.IntPtr small = LoadImage(System.IntPtr.Zero, path, 1, GetSystemMetrics(49), GetSystemMetrics(50), 0x10);
        System.IntPtr big = LoadImage(System.IntPtr.Zero, path, 1, GetSystemMetrics(11), GetSystemMetrics(12), 0x10);
        if (small != System.IntPtr.Zero) SendMessage(hwnd, 0x80, System.IntPtr.Zero, small);
        if (big != System.IntPtr.Zero) SendMessage(hwnd, 0x80, (System.IntPtr)1, big);
    }

    // Dark/light title bar; caption and text colors (colors are COLORREF 0x00BBGGRR, Windows 11 only)
    public static void SetChrome(System.IntPtr hwnd, bool dark, int caption, int text) {
        int d = dark ? 1 : 0;
        if (DwmSetWindowAttribute(hwnd, 20, ref d, 4) != 0) DwmSetWindowAttribute(hwnd, 19, ref d, 4);
        DwmSetWindowAttribute(hwnd, 35, ref caption, 4);
        DwmSetWindowAttribute(hwnd, 36, ref text, 4);
    }
}
'@
}
# Must be set before creating windows: separates the app from PowerShell in the taskbar
[void][AppId]::SetCurrentProcessExplicitAppUserModelID('TheClauder.App')

# ---------- Modern folder picker (Vista+ IFileDialog) ----------
if (-not ('FolderPicker' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class FolderPicker
{
    [ComImport, Guid("DC1C5A9C-E88A-4dde-A5A1-60F82A20AEF7")]
    class FileOpenDialogCom { }

    [ComImport, Guid("43826d1e-e718-42ee-bc55-a1e261c37bfe"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IShellItem
    {
        void BindToHandler(IntPtr pbc, ref Guid bhid, ref Guid riid, out IntPtr ppv);
        void GetParent(out IShellItem ppsi);
        void GetDisplayName(uint sigdnName, out IntPtr ppszName);
        void GetAttributes(uint sfgaoMask, out uint psfgaoAttribs);
        void Compare(IShellItem psi, uint hint, out int piOrder);
    }

    [ComImport, Guid("42f85136-db7e-439c-85f1-e4075d135fc8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IFileDialog
    {
        [PreserveSig] int Show(IntPtr hwndOwner);
        void SetFileTypes(uint cFileTypes, IntPtr rgFilterSpec);
        void SetFileTypeIndex(uint iFileType);
        void GetFileTypeIndex(out uint piFileType);
        void Advise(IntPtr pfde, out uint pdwCookie);
        void Unadvise(uint dwCookie);
        void SetOptions(uint fos);
        void GetOptions(out uint pfos);
        void SetDefaultFolder(IShellItem psi);
        void SetFolder(IShellItem psi);
        void GetFolder(out IShellItem ppsi);
        void GetCurrentSelection(out IShellItem ppsi);
        void SetFileName([MarshalAs(UnmanagedType.LPWStr)] string pszName);
        void GetFileName([MarshalAs(UnmanagedType.LPWStr)] out string pszName);
        void SetTitle([MarshalAs(UnmanagedType.LPWStr)] string pszTitle);
        void SetOkButtonLabel([MarshalAs(UnmanagedType.LPWStr)] string pszText);
        void SetFileNameLabel([MarshalAs(UnmanagedType.LPWStr)] string pszLabel);
        void GetResult(out IShellItem ppsi);
        void AddPlace(IShellItem psi, int fdap);
        void SetDefaultExtension([MarshalAs(UnmanagedType.LPWStr)] string pszDefaultExtension);
        void Close(int hr);
        void SetClientGuid(ref Guid guid);
        void ClearClientData();
        void SetFilter(IntPtr pFilter);
    }

    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    static extern void SHCreateItemFromParsingName(string pszPath, IntPtr pbc, ref Guid riid, out IShellItem ppv);
    [DllImport("ole32.dll")]
    static extern void CoTaskMemFree(IntPtr pv);

    public static bool Probe()
    {
        IFileDialog dlg = (IFileDialog)new FileOpenDialogCom();
        uint o;
        dlg.GetOptions(out o);
        return true;
    }

    public static string Pick(string initial, string title, IntPtr owner)
    {
        IFileDialog dlg = (IFileDialog)new FileOpenDialogCom();
        uint opts;
        dlg.GetOptions(out opts);
        dlg.SetOptions(opts | 0x20 | 0x40 | 0x800); // PICKFOLDERS | FORCEFILESYSTEM | PATHMUSTEXIST
        if (!string.IsNullOrEmpty(title)) dlg.SetTitle(title);
        if (!string.IsNullOrEmpty(initial) && System.IO.Directory.Exists(initial))
        {
            Guid iid = new Guid("43826d1e-e718-42ee-bc55-a1e261c37bfe");
            IShellItem item;
            SHCreateItemFromParsingName(initial, IntPtr.Zero, ref iid, out item);
            dlg.SetFolder(item);
        }
        int hr = dlg.Show(owner);
        if (hr != 0) return null;
        IShellItem res;
        dlg.GetResult(out res);
        IntPtr p;
        res.GetDisplayName(0x80058000, out p);
        string path = Marshal.PtrToStringUni(p);
        CoTaskMemFree(p);
        return path;
    }
}
'@
}

# ---------- Pseudo-console (ConPTY) ----------
if (-not ('ConPty' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Collections.Concurrent;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using Microsoft.Win32.SafeHandles;

public class ConPty : IDisposable
{
    [StructLayout(LayoutKind.Sequential)]
    struct COORD { public short X; public short Y; public COORD(short x, short y) { X = x; Y = y; } }
    [StructLayout(LayoutKind.Sequential)]
    struct STARTUPINFO
    {
        public int cb; public IntPtr lpReserved; public IntPtr lpDesktop; public IntPtr lpTitle;
        public int dwX; public int dwY; public int dwXSize; public int dwYSize;
        public int dwXCountChars; public int dwYCountChars; public int dwFillAttribute; public int dwFlags;
        public short wShowWindow; public short cbReserved2; public IntPtr lpReserved2;
        public IntPtr hStdInput; public IntPtr hStdOutput; public IntPtr hStdError;
    }
    [StructLayout(LayoutKind.Sequential)]
    struct STARTUPINFOEX { public STARTUPINFO StartupInfo; public IntPtr lpAttributeList; }
    [StructLayout(LayoutKind.Sequential)]
    struct PROCESS_INFORMATION { public IntPtr hProcess; public IntPtr hThread; public int dwProcessId; public int dwThreadId; }

    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool CreatePipe(out SafeFileHandle hReadPipe, out SafeFileHandle hWritePipe, IntPtr lpPipeAttributes, int nSize);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern int CreatePseudoConsole(COORD size, SafeFileHandle hInput, SafeFileHandle hOutput, uint dwFlags, out IntPtr phPC);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern int ResizePseudoConsole(IntPtr hPC, COORD size);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern void ClosePseudoConsole(IntPtr hPC);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool InitializeProcThreadAttributeList(IntPtr lpAttributeList, int dwAttributeCount, int dwFlags, ref IntPtr lpSize);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool UpdateProcThreadAttribute(IntPtr lpAttributeList, uint dwFlags, IntPtr Attribute, IntPtr lpValue, IntPtr cbSize, IntPtr lpPreviousValue, IntPtr lpReturnSize);
    [DllImport("kernel32.dll")]
    static extern void DeleteProcThreadAttributeList(IntPtr lpAttributeList);
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool CreateProcess(string lpApplicationName, string lpCommandLine, IntPtr lpProcessAttributes, IntPtr lpThreadAttributes,
        bool bInheritHandles, uint dwCreationFlags, IntPtr lpEnvironment, string lpCurrentDirectory, ref STARTUPINFOEX lpStartupInfo, out PROCESS_INFORMATION lpProcessInformation);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll")]
    static extern uint WaitForSingleObject(IntPtr h, uint ms);

    IntPtr hPC;
    IntPtr hProcess;
    SafeFileHandle inWrite;
    SafeFileHandle outRead;
    FileStream writer;
    Thread reader;
    readonly object writeLock = new object();
    readonly ConcurrentQueue<string> queue = new ConcurrentQueue<string>();
    bool disposed;
    public int Pid;

    public ConPty(int cols, int rows, string commandLine, string cwd)
    {
        SafeFileHandle inRead;
        SafeFileHandle outWrite;
        if (!CreatePipe(out inRead, out inWrite, IntPtr.Zero, 0)) throw new Win32Exception(Marshal.GetLastWin32Error());
        if (!CreatePipe(out outRead, out outWrite, IntPtr.Zero, 0)) throw new Win32Exception(Marshal.GetLastWin32Error());
        int hr = CreatePseudoConsole(new COORD((short)cols, (short)rows), inRead, outWrite, 0, out hPC);
        if (hr != 0) throw new Win32Exception(hr);
        inRead.Dispose();
        outWrite.Dispose();

        STARTUPINFOEX si = new STARTUPINFOEX();
        si.StartupInfo.cb = Marshal.SizeOf(typeof(STARTUPINFOEX));
        si.StartupInfo.dwFlags = 0x100; // STARTF_USESTDHANDLES with null handles: forces the pseudo-console even if the parent has redirected stdio
        IntPtr size = IntPtr.Zero;
        InitializeProcThreadAttributeList(IntPtr.Zero, 1, 0, ref size);
        si.lpAttributeList = Marshal.AllocHGlobal(size);
        if (!InitializeProcThreadAttributeList(si.lpAttributeList, 1, 0, ref size)) throw new Win32Exception(Marshal.GetLastWin32Error());
        if (!UpdateProcThreadAttribute(si.lpAttributeList, 0, (IntPtr)0x20016, hPC, (IntPtr)IntPtr.Size, IntPtr.Zero, IntPtr.Zero))
            throw new Win32Exception(Marshal.GetLastWin32Error());

        PROCESS_INFORMATION pi;
        bool ok = CreateProcess(null, commandLine, IntPtr.Zero, IntPtr.Zero, false, 0x00080000, IntPtr.Zero, cwd, ref si, out pi);
        int err = Marshal.GetLastWin32Error();
        DeleteProcThreadAttributeList(si.lpAttributeList);
        Marshal.FreeHGlobal(si.lpAttributeList);
        if (!ok) throw new Win32Exception(err);
        hProcess = pi.hProcess;
        Pid = pi.dwProcessId;
        CloseHandle(pi.hThread);

        writer = new FileStream(inWrite, FileAccess.Write, 4096, false);
        FileStream rs = new FileStream(outRead, FileAccess.Read, 4096, false);
        reader = new Thread(delegate() { ReadLoop(rs); });
        reader.IsBackground = true;
        reader.Start();
    }

    void ReadLoop(FileStream rs)
    {
        byte[] buf = new byte[16384];
        char[] chars = new char[16384];
        Decoder dec = Encoding.UTF8.GetDecoder();
        try
        {
            while (true)
            {
                int n = rs.Read(buf, 0, buf.Length);
                if (n <= 0) break;
                int c = dec.GetChars(buf, 0, n, chars, 0);
                if (c > 0) queue.Enqueue(new string(chars, 0, c));
            }
        }
        catch (Exception) { }
    }

    public string ReadAvailable()
    {
        StringBuilder sb = new StringBuilder();
        string s;
        while (queue.TryDequeue(out s)) sb.Append(s);
        return sb.Length > 0 ? sb.ToString() : null;
    }

    public void Write(string text)
    {
        if (disposed) return;
        byte[] b = Encoding.UTF8.GetBytes(text);
        lock (writeLock)
        {
            try { writer.Write(b, 0, b.Length); writer.Flush(); } catch (Exception) { }
        }
    }

    public void Resize(int cols, int rows)
    {
        if (disposed) return;
        ResizePseudoConsole(hPC, new COORD((short)cols, (short)rows));
    }

    public bool HasExited
    {
        get { return disposed || WaitForSingleObject(hProcess, 0) == 0; }
    }

    public void Dispose()
    {
        if (disposed) return;
        bool alive = !HasExited;
        disposed = true;
        if (alive)
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo("taskkill.exe", "/PID " + Pid + " /T /F");
                psi.CreateNoWindow = true;
                psi.UseShellExecute = false;
                Process p = Process.Start(psi);
                if (p != null) p.WaitForExit(3000);
            }
            catch (Exception) { }
        }
        try { ClosePseudoConsole(hPC); } catch (Exception) { }
        try { writer.Dispose(); } catch (Exception) { }
        CloseHandle(hProcess);
    }
}
'@
}

# ---------- Themes (Claude palette) ----------
$Themes = @{
    dark  = @{
        BgBrush = '#1F1E1D'; PanelBrush = '#262624'; CardBrush = '#30302E'; HoverBrush = '#2B2B29'; LineBrush = '#4A4A46'
        TextBrush = '#F0EEE6'; SubBrush = '#A8A69C'; AccentBrush = '#D97757'; OnAccentBrush = '#FFFFFF'
        DangerBrush = '#E5736B'; OkBrush = '#8DC17A'
    }
    light = @{
        BgBrush = '#F0EEE6'; PanelBrush = '#FAF9F5'; CardBrush = '#E8E6DC'; HoverBrush = '#F1EFE7'; LineBrush = '#D1CFC5'
        TextBrush = '#141413'; SubBrush = '#6B6A65'; AccentBrush = '#D97757'; OnAccentBrush = '#FFFFFF'
        DangerBrush = '#B53333'; OkBrush = '#3F7A3A'
    }
}
$TermBg = @{ dark = '#1F1E1D'; light = '#FAF9F5' }

# ---------- Shared resources ----------
$ResXaml = @'
<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
                    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
  <SolidColorBrush x:Key="BgBrush" Color="#1F1E1D"/>
  <SolidColorBrush x:Key="PanelBrush" Color="#262624"/>
  <SolidColorBrush x:Key="CardBrush" Color="#30302E"/>
  <SolidColorBrush x:Key="HoverBrush" Color="#2B2B29"/>
  <SolidColorBrush x:Key="LineBrush" Color="#4A4A46"/>
  <SolidColorBrush x:Key="TextBrush" Color="#F0EEE6"/>
  <SolidColorBrush x:Key="SubBrush" Color="#A8A69C"/>
  <SolidColorBrush x:Key="AccentBrush" Color="#D97757"/>
  <SolidColorBrush x:Key="OnAccentBrush" Color="#FFFFFF"/>
  <SolidColorBrush x:Key="DangerBrush" Color="#E5736B"/>
  <SolidColorBrush x:Key="OkBrush" Color="#8DC17A"/>

  <Style x:Key="Btn" TargetType="Button">
    <Setter Property="Foreground" Value="{DynamicResource TextBrush}"/>
    <Setter Property="Background" Value="{DynamicResource CardBrush}"/>
    <Setter Property="BorderThickness" Value="0"/>
    <Setter Property="Padding" Value="14,8"/>
    <Setter Property="FontSize" Value="13"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6" Padding="{TemplateBinding Padding}">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Opacity" Value="0.8"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="bd" Property="Opacity" Value="0.35"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <Style x:Key="AccentBtn" TargetType="Button" BasedOn="{StaticResource Btn}">
    <Setter Property="Background" Value="{DynamicResource AccentBrush}"/>
    <Setter Property="Foreground" Value="{DynamicResource OnAccentBrush}"/>
    <Setter Property="FontWeight" Value="SemiBold"/>
  </Style>
  <Style x:Key="DangerBtn" TargetType="Button" BasedOn="{StaticResource Btn}">
    <Setter Property="Foreground" Value="{DynamicResource DangerBrush}"/>
  </Style>

  <Style x:Key="Switch" TargetType="ToggleButton">
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Width" Value="40"/>
    <Setter Property="Height" Value="22"/>
    <Setter Property="Focusable" Value="False"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="ToggleButton">
          <Grid>
            <Border x:Name="track" CornerRadius="11" Background="{DynamicResource LineBrush}"/>
            <Ellipse x:Name="thumb" Width="16" Height="16" Fill="#FFFFFF" HorizontalAlignment="Left" Margin="3,0,0,0"/>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="track" Property="Background" Value="{DynamicResource AccentBrush}"/>
              <Setter TargetName="thumb" Property="HorizontalAlignment" Value="Right"/>
              <Setter TargetName="thumb" Property="Margin" Value="0,0,3,0"/>
            </Trigger>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="track" Property="Opacity" Value="0.85"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="Input" TargetType="TextBox">
    <Setter Property="Background" Value="{DynamicResource CardBrush}"/>
    <Setter Property="Foreground" Value="{DynamicResource TextBrush}"/>
    <Setter Property="CaretBrush" Value="{DynamicResource TextBrush}"/>
    <Setter Property="SelectionBrush" Value="{DynamicResource AccentBrush}"/>
    <Setter Property="FontSize" Value="14"/>
    <Setter Property="Padding" Value="10,8"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="TextBox">
          <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6" BorderThickness="1" BorderBrush="{DynamicResource LineBrush}">
            <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource AccentBrush}"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>

  <Style x:Key="ItemStyle" TargetType="ListBoxItem">
    <Setter Property="Padding" Value="12,9"/>
    <Setter Property="Margin" Value="0,0,0,4"/>
    <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="ListBoxItem">
          <Border x:Name="bd" Background="Transparent" CornerRadius="6" Padding="{TemplateBinding Padding}" BorderThickness="3,0,0,0" BorderBrush="Transparent">
            <ContentPresenter/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="{DynamicResource HoverBrush}"/></Trigger>
            <Trigger Property="IsSelected" Value="True">
              <Setter TargetName="bd" Property="Background" Value="{DynamicResource CardBrush}"/>
              <Setter TargetName="bd" Property="BorderBrush" Value="{DynamicResource AccentBrush}"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
</ResourceDictionary>
'@
$script:Res = [Windows.Markup.XamlReader]::Parse($ResXaml)

# ---------- Main window ----------
$MainXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="TheClauder" Width="1280" Height="760" MinWidth="900" MinHeight="520"
        WindowState="Maximized" WindowStartupLocation="CenterScreen" FontFamily="Segoe UI"
        Background="{DynamicResource BgBrush}">
  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <Border Grid.Row="0" Background="{DynamicResource PanelBrush}" Padding="22,12">
      <DockPanel>
        <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
          <Button x:Name="BtnData" Style="{DynamicResource Btn}" Padding="10,5" FontSize="12" Margin="0,0,8,0"/>
          <Button x:Name="BtnLang" Content="EN" Style="{DynamicResource Btn}" Padding="10,5" FontSize="12" FontWeight="SemiBold" Margin="0,0,8,0"/>
          <Button x:Name="BtnTheme" Content="&#x2600;" FontFamily="Segoe UI Symbol" Style="{DynamicResource Btn}" Padding="10,3" FontSize="18" Margin="0,0,10,0"/>
          <Border Background="{DynamicResource CardBrush}" CornerRadius="12" Padding="10,4" VerticalAlignment="Center">
            <TextBlock x:Name="TxtAdmin" FontSize="12" Foreground="{DynamicResource OkBrush}"/>
          </Border>
        </StackPanel>
        <StackPanel Orientation="Horizontal">
          <TextBlock Text="The" FontSize="22" FontWeight="Light" Foreground="{DynamicResource TextBrush}"/>
          <TextBlock Text="Clauder" FontSize="22" FontWeight="Bold" Foreground="{DynamicResource AccentBrush}"/>
          <TextBlock x:Name="TxtSubtitle" FontSize="12" Foreground="{DynamicResource SubBrush}" VerticalAlignment="Bottom" Margin="14,0,0,4"/>
        </StackPanel>
      </DockPanel>
    </Border>

    <Grid Grid.Row="1" Margin="12">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="350" MinWidth="290" MaxWidth="600"/>
        <ColumnDefinition Width="8"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <!-- Sidebar: paths + chats -->
      <Border Grid.Column="0" Background="{DynamicResource PanelBrush}" CornerRadius="10" Padding="12">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="2*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="3*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <TextBlock x:Name="LblPaths" Grid.Row="0" FontSize="11" FontWeight="SemiBold" Foreground="{DynamicResource SubBrush}" Margin="4,0,0,8"/>
          <Grid Grid.Row="1">
            <ListBox x:Name="PathList" Background="Transparent" BorderThickness="0"
                     ScrollViewer.HorizontalScrollBarVisibility="Disabled"
                     ItemContainerStyle="{DynamicResource ItemStyle}">
              <ListBox.ItemTemplate>
                <DataTemplate>
                  <StackPanel>
                    <TextBlock Text="{Binding Name}" FontSize="14" FontWeight="SemiBold" Foreground="{DynamicResource TextBrush}" TextTrimming="CharacterEllipsis"/>
                    <Grid Margin="0,2,0,0">
                      <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                      </Grid.ColumnDefinitions>
                      <TextBlock Text="{Binding Path}" ToolTip="{Binding Path}" FontSize="11" Foreground="{DynamicResource SubBrush}" TextTrimming="CharacterEllipsis"/>
                      <TextBlock Grid.Column="1" Text="{Binding Md}" FontSize="10" FontWeight="SemiBold" Foreground="{DynamicResource AccentBrush}" Margin="8,0,0,0"/>
                    </Grid>
                  </StackPanel>
                </DataTemplate>
              </ListBox.ItemTemplate>
            </ListBox>
            <TextBlock x:Name="PathEmpty" Foreground="{DynamicResource SubBrush}" TextAlignment="Center" TextWrapping="Wrap"
                       HorizontalAlignment="Center" VerticalAlignment="Center" IsHitTestVisible="False"/>
          </Grid>
          <UniformGrid Grid.Row="2" Columns="4" Margin="0,8,0,0">
            <Button x:Name="BtnAdd" Style="{DynamicResource AccentBtn}" Padding="4,7" FontSize="12" Margin="0,0,3,0"/>
            <Button x:Name="BtnEdit" Style="{DynamicResource Btn}" Padding="4,7" FontSize="12" Margin="3,0,3,0"/>
            <Button x:Name="BtnDel" Style="{DynamicResource DangerBtn}" Padding="4,7" FontSize="12" Margin="3,0,3,0"/>
            <Button x:Name="BtnMd" Content="CLAUDE.md" Style="{DynamicResource AccentBtn}" Padding="4,7" FontSize="12" Margin="3,0,0,0"/>
          </UniformGrid>

          <StackPanel Grid.Row="3" Margin="4,18,0,8">
            <TextBlock x:Name="LblChats" FontSize="11" FontWeight="SemiBold" Foreground="{DynamicResource SubBrush}"/>
            <TextBlock x:Name="ChatTitle" FontSize="14" FontWeight="SemiBold" Foreground="{DynamicResource TextBrush}" TextTrimming="CharacterEllipsis" Margin="0,4,0,0"/>
          </StackPanel>
          <Grid Grid.Row="4">
            <ListBox x:Name="ChatList" Background="Transparent" BorderThickness="0"
                     ScrollViewer.HorizontalScrollBarVisibility="Disabled"
                     ItemContainerStyle="{DynamicResource ItemStyle}">
              <ListBox.ItemTemplate>
                <DataTemplate>
                  <StackPanel>
                    <TextBlock Text="{Binding Title}" FontSize="13" Foreground="{DynamicResource TextBrush}" TextTrimming="CharacterEllipsis"/>
                    <TextBlock Text="{Binding Info}" FontSize="11" Foreground="{DynamicResource SubBrush}" TextTrimming="CharacterEllipsis" Margin="0,3,0,0"/>
                  </StackPanel>
                </DataTemplate>
              </ListBox.ItemTemplate>
            </ListBox>
            <TextBlock x:Name="ChatEmpty" Foreground="{DynamicResource SubBrush}" TextAlignment="Center" TextWrapping="Wrap"
                       HorizontalAlignment="Center" VerticalAlignment="Center" IsHitTestVisible="False"/>
          </Grid>
          <UniformGrid Grid.Row="5" Columns="5" Margin="0,8,0,0">
            <Button x:Name="BtnNew" Style="{DynamicResource AccentBtn}" Padding="4,7" FontSize="12" Margin="0,0,3,0"/>
            <Button x:Name="BtnResume" Style="{DynamicResource Btn}" Padding="4,7" FontSize="12" Margin="3,0,3,0"/>
            <Button x:Name="BtnRename" Style="{DynamicResource Btn}" Padding="4,7" FontSize="12" Margin="3,0,3,0"/>
            <Button x:Name="BtnDelChat" Style="{DynamicResource DangerBtn}" Padding="4,7" FontSize="12" Margin="3,0,3,0"/>
            <Button x:Name="BtnRefresh" Style="{DynamicResource Btn}" Padding="4,7" FontSize="12" Margin="3,0,0,0"/>
          </UniformGrid>
        </Grid>
      </Border>

      <GridSplitter Grid.Column="1" HorizontalAlignment="Stretch" VerticalAlignment="Stretch" Background="Transparent" ShowsPreview="False"/>

      <!-- Terminal tabs area -->
      <Border Grid.Column="2" Background="{DynamicResource PanelBrush}" CornerRadius="10">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <ScrollViewer Grid.Row="0" HorizontalScrollBarVisibility="Auto" VerticalScrollBarVisibility="Disabled" Margin="10,10,10,6">
            <StackPanel x:Name="TabStrip" Orientation="Horizontal" MinHeight="30"/>
          </ScrollViewer>
          <Grid x:Name="TermHost" Grid.Row="1" Margin="10,0,10,10">
            <TextBlock x:Name="TermEmpty" TextAlignment="Center" TextWrapping="Wrap" FontSize="14" LineHeight="24"
                       Foreground="{DynamicResource SubBrush}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Grid>
        </Grid>
      </Border>
    </Grid>

    <Border Grid.Row="2" Background="{DynamicResource PanelBrush}" Padding="10,6">
      <TextBlock HorizontalAlignment="Center" FontSize="11" Foreground="{DynamicResource SubBrush}">
        <Hyperlink x:Name="DonateLink" NavigateUri="https://ko-fi.com/txnello" Foreground="{DynamicResource AccentBrush}">Make a donation</Hyperlink>
        <Run Text=" | v1.0.1 | "/>
        <Hyperlink x:Name="AuthorLink" NavigateUri="https://txnello.com" Foreground="{DynamicResource AccentBrush}">Manuel Tonello</Hyperlink>
      </TextBlock>
    </Border>
  </Grid>
</Window>
'@

$InputXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Width="460" SizeToContent="Height" ResizeMode="NoResize" ShowInTaskbar="False"
        WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Background="{DynamicResource PanelBrush}">
  <StackPanel Margin="22">
    <TextBlock x:Name="Lbl" Foreground="{DynamicResource SubBrush}" Margin="0,0,0,6"/>
    <TextBox x:Name="Txt" Style="{DynamicResource Input}"/>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0">
      <Button x:Name="Cancel" Style="{DynamicResource Btn}" Margin="0,0,8,0" IsCancel="True"/>
      <Button x:Name="Ok" Style="{DynamicResource AccentBtn}" IsDefault="True"/>
    </StackPanel>
  </StackPanel>
</Window>
'@

$DataXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Width="560" SizeToContent="Height" ResizeMode="NoResize" ShowInTaskbar="False"
        WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Background="{DynamicResource PanelBrush}">
  <StackPanel Margin="22">
    <TextBlock x:Name="Lbl" Foreground="{DynamicResource TextBrush}" TextWrapping="Wrap"/>
    <Border Background="{DynamicResource CardBrush}" CornerRadius="8" Padding="14" Margin="0,16,0,0" BorderThickness="1" BorderBrush="{DynamicResource DangerBrush}">
      <StackPanel>
        <Button x:Name="BtnOver" Style="{DynamicResource Btn}" Background="{DynamicResource DangerBrush}" Foreground="{DynamicResource OnAccentBrush}" FontWeight="SemiBold"/>
        <TextBlock x:Name="DescOver" Foreground="{DynamicResource DangerBrush}" FontSize="12" TextWrapping="Wrap" Margin="2,8,2,0"/>
      </StackPanel>
    </Border>
    <Border Background="{DynamicResource CardBrush}" CornerRadius="8" Padding="14" Margin="0,10,0,0">
      <StackPanel>
        <Button x:Name="BtnKeep" Style="{DynamicResource AccentBtn}"/>
        <TextBlock x:Name="DescKeep" Foreground="{DynamicResource SubBrush}" FontSize="12" TextWrapping="Wrap" Margin="2,8,2,0"/>
      </StackPanel>
    </Border>
    <Button x:Name="BtnCancel" Style="{DynamicResource Btn}" HorizontalAlignment="Right" Margin="0,16,0,0" Padding="22,8" IsCancel="True"/>
  </StackPanel>
</Window>
'@

$PathXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Width="520" SizeToContent="Height" ResizeMode="NoResize" ShowInTaskbar="False"
        WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Background="{DynamicResource PanelBrush}">
  <StackPanel Margin="22">
    <TextBlock x:Name="LblName" Foreground="{DynamicResource SubBrush}" Margin="0,0,0,6"/>
    <TextBox x:Name="TxtName" Style="{DynamicResource Input}"/>
    <TextBlock x:Name="LblFolder" Foreground="{DynamicResource SubBrush}" Margin="0,14,0,6"/>
    <DockPanel>
      <Button x:Name="Browse" Style="{DynamicResource Btn}" DockPanel.Dock="Right" Margin="8,0,0,0"/>
      <TextBox x:Name="TxtPath" Style="{DynamicResource Input}"/>
    </DockPanel>
    <TextBlock x:Name="Err" Foreground="{DynamicResource DangerBrush}" FontSize="12" Margin="0,10,0,0" TextWrapping="Wrap"/>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,14,0,0">
      <Button x:Name="Cancel" Style="{DynamicResource Btn}" Margin="0,0,8,0" IsCancel="True"/>
      <Button x:Name="Ok" Style="{DynamicResource AccentBtn}" IsDefault="True"/>
    </StackPanel>
  </StackPanel>
</Window>
'@

$MdXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Width="1000" Height="700" MinWidth="780" MinHeight="540" ShowInTaskbar="False"
        WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Background="{DynamicResource PanelBrush}">
  <Grid Margin="20">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <StackPanel Grid.Row="0">
      <TextBlock x:Name="MdTitle" FontSize="18" FontWeight="SemiBold" Foreground="{DynamicResource TextBrush}" TextTrimming="CharacterEllipsis"/>
      <TextBlock x:Name="MdStatus" FontSize="12" Foreground="{DynamicResource SubBrush}" Margin="0,4,0,0" TextWrapping="Wrap"/>
    </StackPanel>

    <DockPanel Grid.Row="1" Margin="0,16,0,12" LastChildFill="False">
      <StackPanel DockPanel.Dock="Left" Orientation="Horizontal">
        <Button x:Name="BtnMdLib" Style="{DynamicResource Btn}" Padding="14,7" FontSize="12" Margin="0,0,6,0"/>
        <Button x:Name="BtnMdImp" Style="{DynamicResource Btn}" Padding="14,7" FontSize="12" Margin="0,0,6,0"/>
        <Button x:Name="BtnMdBld" Style="{DynamicResource Btn}" Padding="14,7" FontSize="12"/>
      </StackPanel>
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
        <Button x:Name="BtnMdOpen" Style="{DynamicResource Btn}" Padding="12,7" FontSize="12" Margin="0,0,6,0"/>
        <Button x:Name="BtnMdFolder" Style="{DynamicResource Btn}" Padding="12,7" FontSize="12" Margin="0,0,6,0"/>
        <Button x:Name="BtnMdGen" Style="{DynamicResource AccentBtn}" Padding="12,7" FontSize="12"/>
      </StackPanel>
    </DockPanel>

    <Grid Grid.Row="2">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="350"/>
        <ColumnDefinition Width="14"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <Grid Grid.Column="0">
        <!-- Library -->
        <Grid x:Name="MdPanelLib">
          <Grid.RowDefinitions>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Grid Grid.Row="0">
            <ListBox x:Name="MdLibList" Background="Transparent" BorderThickness="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled"
                     ItemContainerStyle="{DynamicResource ItemStyle}">
              <ListBox.ItemTemplate>
                <DataTemplate>
                  <StackPanel>
                    <TextBlock Text="{Binding Name}" FontSize="13" FontWeight="SemiBold" Foreground="{DynamicResource TextBrush}" TextTrimming="CharacterEllipsis"/>
                    <TextBlock Text="{Binding Info}" FontSize="11" Foreground="{DynamicResource SubBrush}" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
                  </StackPanel>
                </DataTemplate>
              </ListBox.ItemTemplate>
            </ListBox>
            <TextBlock x:Name="MdLibEmpty" Foreground="{DynamicResource SubBrush}" TextAlignment="Center" TextWrapping="Wrap"
                       HorizontalAlignment="Center" VerticalAlignment="Center" IsHitTestVisible="False"/>
          </Grid>
          <StackPanel Grid.Row="1" Margin="0,10,0,0">
            <Button x:Name="BtnMdApply" Style="{DynamicResource AccentBtn}" Padding="10,8" FontSize="12" Margin="0,0,0,6"/>
            <Button x:Name="BtnMdSave" Style="{DynamicResource Btn}" Padding="10,8" FontSize="12" Margin="0,0,0,6"/>
            <Button x:Name="BtnMdDelLib" Style="{DynamicResource DangerBtn}" Padding="10,8" FontSize="12"/>
          </StackPanel>
        </Grid>

        <!-- Import -->
        <Grid x:Name="MdPanelImp" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <TextBlock x:Name="MdImpLabel" Grid.Row="0" Foreground="{DynamicResource SubBrush}" Margin="2,0,0,8" TextWrapping="Wrap"/>
          <Grid Grid.Row="1">
            <ListBox x:Name="MdImpList" Background="Transparent" BorderThickness="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled"
                     ItemContainerStyle="{DynamicResource ItemStyle}">
              <ListBox.ItemTemplate>
                <DataTemplate>
                  <StackPanel>
                    <TextBlock Text="{Binding Name}" FontSize="13" FontWeight="SemiBold" Foreground="{DynamicResource TextBrush}" TextTrimming="CharacterEllipsis"/>
                    <TextBlock Text="{Binding Info}" ToolTip="{Binding Info}" FontSize="11" Foreground="{DynamicResource SubBrush}" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
                  </StackPanel>
                </DataTemplate>
              </ListBox.ItemTemplate>
            </ListBox>
            <TextBlock x:Name="MdImpEmpty" Foreground="{DynamicResource SubBrush}" TextAlignment="Center" TextWrapping="Wrap"
                       HorizontalAlignment="Center" VerticalAlignment="Center" IsHitTestVisible="False"/>
          </Grid>
          <Button x:Name="BtnMdCopy" Grid.Row="2" Style="{DynamicResource AccentBtn}" Padding="10,8" FontSize="12" Margin="0,10,0,0"/>
        </Grid>

        <!-- Builder -->
        <Grid x:Name="MdPanelBld" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <TextBlock x:Name="MdBldBlocksLabel" Grid.Row="0" Foreground="{DynamicResource SubBrush}" Margin="2,0,0,8"/>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="MdBlocks"/>
          </ScrollViewer>
          <Button x:Name="BtnMdCreate" Grid.Row="2" Style="{DynamicResource AccentBtn}" Padding="10,8" FontSize="12" Margin="0,10,0,0"/>
        </Grid>
      </Grid>

      <TextBox x:Name="MdPreview" Grid.Column="2" Style="{DynamicResource Input}" AcceptsReturn="True" AcceptsTab="True"
               FontFamily="Consolas" FontSize="12" TextWrapping="NoWrap"
               VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto"/>
    </Grid>

    <DockPanel Grid.Row="3" Margin="0,14,0,0">
      <Button x:Name="BtnMdClose" DockPanel.Dock="Right" Style="{DynamicResource Btn}" Padding="18,8" FontSize="12" IsCancel="True"/>
      <TextBlock x:Name="MdMsg" Foreground="{DynamicResource AccentBrush}" FontSize="12" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
    </DockPanel>
  </Grid>
</Window>
'@

function ConvertTo-Color([string]$hex) { [Windows.Media.Color][Windows.Media.ColorConverter]::ConvertFromString($hex) }

# Title bar: dark/light + colors matching the current theme
function Set-Chrome([IntPtr]$h) {
    if ($h -eq [IntPtr]::Zero) { return }
    # COLORREF = 0x00BBGGRR: black bar + white text in dark mode, white bar + black text in light mode
    $dark = ($script:Theme -eq 'dark')
    [AppId]::SetChrome($h, $dark, $(if ($dark) { 0x000000 } else { 0xFFFFFF }), $(if ($dark) { 0xFFFFFF } else { 0x000000 }))
}

function New-XamlWindow([string]$xaml, $owner) {
    $w = [Windows.Markup.XamlReader]::Parse($xaml)
    $w.Resources.MergedDictionaries.Add($script:Res)
    if ($owner) { $w.Owner = $owner }
    $w.Add_SourceInitialized({
        param($s, $e)
        $h = (New-Object Windows.Interop.WindowInteropHelper $s).Handle
        if (Test-Path -LiteralPath $script:IconPath) { [AppId]::SetWindowIcon($h, $script:IconPath) }
        Set-Chrome $h
    })
    $w
}

# ---------- Settings (settings.json in the project folder) ----------
function Import-Settings {
    if (Test-Path -LiteralPath $SettingsPath) {
        try {
            $s = Get-Content -LiteralPath $SettingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($s.theme -and $Themes.ContainsKey([string]$s.theme)) { $script:Theme = [string]$s.theme }
            if ($s.language -eq 'it' -or $s.language -eq 'en') { $script:Lang = [string]$s.language }
            $script:Paths = @($s.paths | Where-Object { $_ })
        } catch { $script:Paths = @() }
    }
    elseif (Test-Path -LiteralPath $OldStorePath) {
        # migrate from the old %APPDATA% location
        try { $script:Paths = @((Get-Content -LiteralPath $OldStorePath -Raw -Encoding UTF8 | ConvertFrom-Json) | Where-Object { $_ }); Save-Settings } catch {}
    }
}

function Save-Settings {
    $obj = [pscustomobject]@{ theme = $script:Theme; language = $script:Lang; paths = @($script:Paths) }
    ConvertTo-Json -InputObject $obj -Depth 4 | Set-Content -LiteralPath $SettingsPath -Encoding UTF8
}

# ---------- UI helpers ----------
$script:MsgOwner = $null
function Get-Owner { if ($script:MsgOwner) { $script:MsgOwner } else { $script:ui.Win } }

function Show-Msg([string]$text, [string]$buttons = 'OK', [string]$icon = 'Information') {
    if ($script:ui -and $script:ui.Win) { [Windows.MessageBox]::Show((Get-Owner), $text, 'TheClauder', $buttons, $icon) }
    else { [Windows.MessageBox]::Show($text, 'TheClauder', $buttons, $icon) }
}

function Set-Theme([string]$name) {
    $map = $Themes[$name]
    foreach ($k in $map.Keys) { $script:Res[$k] = [Windows.Media.SolidColorBrush]::new((ConvertTo-Color $map[$k])) }
    $script:Theme = $name
    # sun = switch to light theme, moon = switch to dark theme
    if ($script:ui.BtnTheme) {
        $script:ui.BtnTheme.Content = if ($name -eq 'dark') { [string][char]0x2600 } else { [string][char]0x263E }
        $script:ui.BtnTheme.ToolTip = if ($name -eq 'dark') { T 'tip_theme_light' } else { T 'tip_theme_dark' }
    }
    Set-Chrome ((New-Object Windows.Interop.WindowInteropHelper $script:ui.Win).Handle)
    $c = ConvertTo-Color $TermBg[$name]
    foreach ($t in $script:Tabs.ToArray()) {
        try { $t.Wv.DefaultBackgroundColor = [Drawing.Color]::FromArgb(255, $c.R, $c.G, $c.B) } catch {}
        if ($t.Wv.CoreWebView2) { $t.Wv.CoreWebView2.PostWebMessageAsString("t$name") }
    }
}

function Show-InputDialog([string]$title, [string]$label, [string]$value) {
    $w = New-XamlWindow $InputXaml (Get-Owner)
    $w.Title = $title
    $script:dlg = @{ Win = $w; Txt = $w.FindName('Txt'); Result = $null }
    $w.FindName('Lbl').Text = $label
    $w.FindName('Ok').Content = T 'save'
    $w.FindName('Cancel').Content = T 'cancel'
    $script:dlg.Txt.Text = $value
    $w.FindName('Ok').Add_Click({
        $t = $script:dlg.Txt.Text.Trim()
        if ($t) { $script:dlg.Result = $t; $script:dlg.Win.DialogResult = $true }
    })
    $w.Add_ContentRendered({ [void]$script:dlg.Txt.Focus(); $script:dlg.Txt.SelectAll() })
    [void]$w.ShowDialog()
    $script:dlg.Result
}

function Show-DataDialog([string]$newDir, [string]$curDir) {
    $w = New-XamlWindow $DataXaml (Get-Owner)
    $w.Title = T 'data_title'
    $script:dlg = @{ Win = $w; Result = $null }
    $w.FindName('Lbl').Text = T 'data_text' $newDir $curDir
    $w.FindName('BtnOver').Content = [string][char]0x26A0 + ' ' + (T 'data_over')
    $w.FindName('DescOver').Text = T 'data_over_desc'
    $w.FindName('BtnKeep').Content = T 'data_keep'
    $w.FindName('DescKeep').Text = T 'data_keep_desc'
    $w.FindName('BtnCancel').Content = T 'cancel'
    $w.FindName('BtnOver').Add_Click({ $script:dlg.Result = 'over'; $script:dlg.Win.DialogResult = $true })
    $w.FindName('BtnKeep').Add_Click({ $script:dlg.Result = 'keep'; $script:dlg.Win.DialogResult = $true })
    [void]$w.ShowDialog()
    $script:dlg.Result
}

function Switch-DataFolder {
    $owner = (New-Object Windows.Interop.WindowInteropHelper $script:ui.Win).Handle
    $picked = [FolderPicker]::Pick($script:DataDir, (T 'data_pick'), $owner)
    if (-not $picked) { return }
    $picked = [IO.Path]::GetFullPath($picked)
    $norm = { param($p) ([IO.Path]::GetFullPath($p)).TrimEnd('\') }
    if ((& $norm $picked) -ieq (& $norm $script:DataDir)) { [void](Show-Msg (T 'data_same')); return }
    $mode = Show-DataDialog $picked $script:DataDir
    if (-not $mode) { return }
    try {
        if ($mode -eq 'over') {
            if (Test-Path -LiteralPath $script:SettingsPath) { Copy-Item -LiteralPath $script:SettingsPath -Destination (Join-Path $picked 'settings.json') -Force }
            if (Test-Path -LiteralPath $script:MdLibDir) {
                $dst = Join-Path $picked 'claudemd'
                if (-not (Test-Path -LiteralPath $dst)) { [void](New-Item -ItemType Directory -Path $dst -Force) }
                Get-ChildItem -LiteralPath $script:MdLibDir -Filter '*.md' -File | Copy-Item -Destination $dst -Force
            }
        }
        if ((& $norm $picked) -ieq (& $norm $Root)) { Remove-Item -LiteralPath $DataPointer -Force -ErrorAction SilentlyContinue }
        else { ConvertTo-Json -InputObject ([pscustomobject]@{ dataDir = $picked }) | Set-Content -LiteralPath $DataPointer -Encoding UTF8 }
    } catch { [void](Show-Msg (T 'data_err' $_.Exception.Message) 'OK' 'Error'); return }

    $script:DataDir = $picked
    $script:SettingsPath = Join-Path $picked 'settings.json'
    $script:MdLibDir = Join-Path $picked 'claudemd'
    if ($mode -eq 'keep') {
        $script:Paths = @()
        if (Test-Path -LiteralPath $script:SettingsPath) { Import-Settings }
    }
    Save-Settings
    Set-Theme $script:Theme
    Update-Language
    Update-PathList ''
    [void](Show-Msg (T 'data_done' $picked))
}

function Show-PathDialog([string]$title, [string]$name, [string]$path, [string]$editing) {
    $w = New-XamlWindow $PathXaml $script:ui.Win
    $w.Title = $title
    $script:dlg = @{
        Win = $w; Name = $w.FindName('TxtName'); Path = $w.FindName('TxtPath'); Err = $w.FindName('Err')
        Editing = $editing; Result = $null
    }
    $w.FindName('LblName').Text = T 'lbl_name'
    $w.FindName('LblFolder').Text = T 'lbl_folder'
    $w.FindName('Browse').Content = T 'browse'
    $w.FindName('Ok').Content = T 'save'
    $w.FindName('Cancel').Content = T 'cancel'
    $script:dlg.Name.Text = $name
    $script:dlg.Path.Text = $path

    $w.FindName('Browse').Add_Click({
        $owner = (New-Object Windows.Interop.WindowInteropHelper $script:dlg.Win).Handle
        $picked = [FolderPicker]::Pick($script:dlg.Path.Text.Trim().Trim('"'), (T 'pick_folder'), $owner)
        if ($picked) {
            $script:dlg.Path.Text = $picked
            if (-not $script:dlg.Name.Text.Trim()) { $script:dlg.Name.Text = Split-Path $picked -Leaf }
        }
    })
    $w.FindName('Ok').Add_Click({
        $p = $script:dlg.Path.Text.Trim().Trim('"')
        $n = $script:dlg.Name.Text.Trim()
        if (-not $p) { $script:dlg.Err.Text = T 'err_no_folder'; return }
        if (-not (Test-Path -LiteralPath $p -PathType Container)) { $script:dlg.Err.Text = T 'err_not_exist'; return }
        $p = (Resolve-Path -LiteralPath $p).ProviderPath
        $dup = @($script:Paths | Where-Object { $_.Path -eq $p -and $_.Path -ne $script:dlg.Editing })
        if ($dup.Count) { $script:dlg.Err.Text = T 'err_dup'; return }
        if (-not $n) { $n = Split-Path $p -Leaf; if (-not $n) { $n = $p } }
        $script:dlg.Result = [pscustomobject]@{ Name = $n; Path = $p }
        $script:dlg.Win.DialogResult = $true
    })
    $w.Add_ContentRendered({ [void]$script:dlg.Name.Focus() })
    [void]$w.ShowDialog()
    $script:dlg.Result
}

# ---------- Claude Code chats ----------
# Sessions live in <config>\projects\<path with every non-alphanumeric char -> '-'>\<id>.jsonl
function Get-ProjectDir([string]$p) {
    if ($p.Length -gt 3) { $p = $p.TrimEnd('\', '/') }
    Join-Path (Join-Path $ClaudeDir 'projects') ($p -replace '[^a-zA-Z0-9]', '-')
}

function Read-Chat($file) {
    $custom = $null; $first = $null; $msgs = 0
    try {
        $fs = New-Object IO.FileStream($file.FullName, 'Open', 'Read', 'ReadWrite, Delete')
        $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)
        try {
            while ($null -ne ($line = $sr.ReadLine())) {
                if ($line.Contains('"type":"custom-title"')) {
                    try { $custom = ($line | ConvertFrom-Json).customTitle } catch {}
                }
                elseif ($line.Contains('"type":"user"') -and -not $line.Contains('"tool_result"') -and -not $line.Contains('"isMeta":true')) {
                    $msgs++
                    if (-not $first) {
                        try {
                            $c = ($line | ConvertFrom-Json).message.content
                            if ($c -isnot [string]) { $c = (@($c) | Where-Object { $_.type -eq 'text' } | ForEach-Object { $_.text }) -join ' ' }
                            $c = ($c -replace '\s+', ' ').Trim()
                            if ($c -and -not $c.StartsWith('<')) { $first = $c }
                        } catch {}
                    }
                }
            }
        }
        finally { $sr.Dispose(); $fs.Dispose() }
    } catch { return $null }

    $title = if ($custom) { $custom } elseif ($first) { $first } else { return $null }
    if ($title.Length -gt 100) { $title = $title.Substring(0, 100) + '...' }
    [pscustomobject]@{
        Id    = $file.BaseName
        Title = $title
        Info  = ('{0} {1} {2}' -f $file.LastWriteTime.ToString((T 'date_fmt')), $Dot, (T 'msgs' $msgs))
        File  = $file.FullName
        Dir   = $file.DirectoryName
    }
}

function Get-Chats([string]$p) {
    $dir = Get-ProjectDir $p
    if (-not (Test-Path -LiteralPath $dir)) { return @() }
    $out = foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter '*.jsonl' -File | Sort-Object LastWriteTime -Descending)) {
        if ($f.Name -like 'agent-*') { continue }
        $c = Read-Chat $f
        if ($c) { $c }
    }
    @($out)
}

function Add-ChatTitle($chat, [string]$newTitle) {
    $json = ConvertTo-Json -Compress -InputObject ([ordered]@{ type = 'custom-title'; customTitle = $newTitle; sessionId = $chat.Id })
    $prefix = ''
    $fs = [IO.File]::Open($chat.File, 'Open', 'Read', 'ReadWrite, Delete')
    try {
        if ($fs.Length -gt 0) { [void]$fs.Seek(-1, 'End'); if ($fs.ReadByte() -ne 10) { $prefix = "`n" } }
    } finally { $fs.Dispose() }
    [IO.File]::AppendAllText($chat.File, $prefix + $json + "`n", (New-Object Text.UTF8Encoding $false))
}

# ---------- Terminal tabs ----------
$script:Tabs = New-Object 'System.Collections.Generic.List[object]'
$script:ActiveTab = $null
$script:DumpText = $null

function Select-Tab($tab) {
    foreach ($t in $script:Tabs) {
        $sel = [object]::ReferenceEquals($t, $tab)
        $t.Wv.Visibility = if ($sel) { 'Visible' } else { 'Collapsed' }
        $t.Header.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, $(if ($sel) { 'CardBrush' } else { 'BgBrush' }))
        $t.Label.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, $(if ($sel) { 'TextBrush' } else { 'SubBrush' }))
    }
    $script:ActiveTab = $tab
    $script:ui.TermEmpty.Visibility = if ($script:Tabs.Count) { 'Collapsed' } else { 'Visible' }
    if ($tab) {
        [void]$tab.Wv.Focus()
        if ($tab.Wv.CoreWebView2) { $tab.Wv.CoreWebView2.PostWebMessageAsString('f') }
    }
}

function Close-Tab($tab) {
    if ($tab.Pty -and -not $tab.Pty.HasExited) {
        $ans = Show-Msg (T 'tab_running' $tab.Title) 'YesNo' 'Warning'
        if ($ans -ne 'Yes') { return }
    }
    $idx = $script:Tabs.IndexOf($tab)
    try { if ($tab.Pty) { $tab.Pty.Dispose() } } catch {}
    $script:ui.TermHost.Children.Remove($tab.Wv)
    try { $tab.Wv.Dispose() } catch {}
    $script:ui.TabStrip.Children.Remove($tab.Header)
    [void]$script:Tabs.Remove($tab)
    $next = $null
    if ($script:Tabs.Count) { $next = $script:Tabs[[Math]::Min($idx, $script:Tabs.Count - 1)] }
    Select-Tab $next
}

function Start-TabProcess($tab, [int]$cols, [int]$rows) {
    $core = $tab.Wv.CoreWebView2
    $core.PostWebMessageAsString("t$($script:Theme)")
    $cmd = if ($tab.Cmd) { $tab.Cmd } else { ('cmd.exe /k claude ' + $tab.Args).TrimEnd() }
    try { $tab.Pty = New-Object ConPty -ArgumentList $cols, $rows, $cmd, $tab.WorkDir }
    catch { $core.PostWebMessageAsString('o' + "`r`n" + (T 'proc_start_err' $_.Exception.Message) + "`r`n") }
}

function Receive-TermMessage($core, [string]$msg) {
    if (-not $msg) { return }
    $tab = $script:Tabs | Where-Object { [object]::ReferenceEquals($_.Wv.CoreWebView2, $core) } | Select-Object -First 1
    if (-not $tab) { return }
    switch -CaseSensitive ($msg[0]) {
        'i' { if ($tab.Pty) { $tab.Pty.Write($msg.Substring(1)) } }
        'r' {
            $d = $msg.Substring(1).Split(',')
            $c = [int]$d[0]; $r = [int]$d[1]
            if ($c -lt 2 -or $r -lt 1) { return }
            if (-not $tab.Pty) { Start-TabProcess $tab $c $r } else { $tab.Pty.Resize($c, $r) }
        }
        'D' { $script:DumpText = $msg.Substring(1) }
        'C' { try { [Windows.Clipboard]::SetText($msg.Substring(1)) } catch {} }
    }
}

function New-TermTab([string]$title, [string]$workDir, [string]$claudeArgs, [string]$key, [string]$cmdOverride = '') {
    $wv = New-Object Microsoft.Web.WebView2.Wpf.WebView2
    $cp = New-Object Microsoft.Web.WebView2.Wpf.CoreWebView2CreationProperties
    $cp.UserDataFolder = $WebViewData
    $wv.CreationProperties = $cp
    $c = ConvertTo-Color $TermBg[$script:Theme]
    $wv.DefaultBackgroundColor = [Drawing.Color]::FromArgb(255, $c.R, $c.G, $c.B)

    # tab header
    $hdr = New-Object Windows.Controls.Border
    $hdr.CornerRadius = New-Object Windows.CornerRadius(6)
    $hdr.Padding = New-Object Windows.Thickness(12, 5, 4, 5)
    $hdr.Margin = New-Object Windows.Thickness(0, 0, 4, 0)
    $hdr.Cursor = [Windows.Input.Cursors]::Hand
    $sp = New-Object Windows.Controls.StackPanel
    $sp.Orientation = 'Horizontal'
    $short = if ($title.Length -gt 28) { $title.Substring(0, 28) + '...' } else { $title }
    $lbl = New-Object Windows.Controls.TextBlock
    $lbl.Text = $short
    $lbl.VerticalAlignment = 'Center'
    $lbl.ToolTip = "$title`n$workDir"
    $x = New-Object Windows.Controls.Button
    $x.Content = 'x'
    $x.Style = $script:ui.Win.FindResource('Btn')
    $x.Background = [Windows.Media.Brushes]::Transparent
    $x.Padding = New-Object Windows.Thickness(7, 0, 7, 1)
    $x.Margin = New-Object Windows.Thickness(8, 0, 0, 0)
    $x.FontSize = 13
    $x.SetResourceReference([Windows.Controls.Control]::ForegroundProperty, 'SubBrush')
    [void]$sp.Children.Add($lbl)
    [void]$sp.Children.Add($x)
    $hdr.Child = $sp

    $tab = [pscustomobject]@{
        Key = $key; Title = $title; Short = $short; WorkDir = $workDir; Args = $claudeArgs; Cmd = $cmdOverride
        Wv = $wv; Pty = $null; Header = $hdr; Label = $lbl; Ended = $false; ExitTicks = 0
    }
    $wv.Tag = $tab; $hdr.Tag = $tab; $x.Tag = $tab
    $hdr.Add_MouseLeftButtonDown({ param($s, $e) Select-Tab $s.Tag })
    $hdr.Add_MouseDown({ param($s, $e) if ($e.ChangedButton -eq 'Middle') { Close-Tab $s.Tag } })
    $x.Add_Click({ param($s, $e) Close-Tab $s.Tag })

    $wv.add_CoreWebView2InitializationCompleted({
        param($s, $e)
        if (-not $e.IsSuccess) {
            [void](Show-Msg (T 'term_init_err' $e.InitializationException.Message) 'OK' 'Error'); return
        }
        $core = $s.CoreWebView2
        $core.SetVirtualHostNameToFolderMapping('thecl.local', $script:AssetsDir, [Microsoft.Web.WebView2.Core.CoreWebView2HostResourceAccessKind]::Allow)
        $core.Settings.AreDefaultContextMenusEnabled = $false
        $core.add_WebMessageReceived({ param($cs, $ce) Receive-TermMessage $cs $ce.TryGetWebMessageAsString() })
        $core.Navigate('https://thecl.local/terminal.html')
    })

    [void]$script:ui.TermHost.Children.Add($wv)
    [void]$script:ui.TabStrip.Children.Add($hdr)
    $script:Tabs.Add($tab)
    Select-Tab $tab
    [void]$wv.EnsureCoreWebView2Async()
    $tab
}

function Open-ClaudeTab([string]$title, [string]$workDir, [string]$claudeArgs, [string]$key) {
    if (-not (Test-Path -LiteralPath $workDir -PathType Container)) {
        [void](Show-Msg (T 'folder_missing' $workDir) 'OK' 'Warning'); return
    }
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        [void](Show-Msg (T 'claude_missing') 'OK' 'Error'); return
    }
    $existing = $script:Tabs | Where-Object { $_.Key -eq $key } | Select-Object -First 1
    if ($existing) { Select-Tab $existing; return }
    [void](New-TermTab $title $workDir $claudeArgs $key)
}

# ---------- CLAUDE.md manager ----------
function Get-PathView {
    @($script:Paths | ForEach-Object {
        [pscustomobject]@{
            Name = $_.Name; Path = $_.Path
            Md   = $(if (Test-Path -LiteralPath (Join-Path $_.Path 'CLAUDE.md')) { 'CLAUDE.md' } else { '' })
        }
    })
}

function Read-MdText([string]$file) { try { [IO.File]::ReadAllText($file) } catch { '' } }

function Get-MdLibrary {
    if (-not (Test-Path -LiteralPath $MdLibDir)) { return @() }
    @(Get-ChildItem -LiteralPath $MdLibDir -Filter '*.md' -File | Sort-Object Name | ForEach-Object {
        [pscustomobject]@{
            Name = $_.Name
            Info = ('{0:N1} KB {1} {2}' -f ($_.Length / 1KB), $Dot, $_.LastWriteTime.ToString((T 'date_fmt')))
            File = $_.FullName
        }
    })
}

$MdDefaultOn = @('10-version-control-tfvc', '12-code-changes', '14-errors-security', '21-communication')
$MdPreamble = "# CLAUDE.md`n`nThis file provides guidance to Claude Code (claude.ai/code) when working with code in this repository."

function Format-MdNorm([string]$s) { ($s -replace "`r`n", "`n").Trim() }

# Blocks of the current app language (fallback: en), each with its own editable state.
function Get-MdBlocks {
    $dir = Join-Path $MdBlocksDir $script:Lang
    if (-not (Test-Path -LiteralPath $dir)) { $dir = Join-Path $MdBlocksDir 'en' }
    $list = New-Object 'System.Collections.Generic.List[object]'
    if (Test-Path -LiteralPath $dir) {
        foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter '*.md' -File | Sort-Object Name)) {
            $text = Format-MdNorm (Read-MdText $f.FullName)
            if (-not $text) { continue }
            $lines = $text -split "`n"
            $label = ($lines[0] -replace '^#+\s*', '').Trim()
            if (-not $label) { $label = $f.BaseName }
            $desc = ($lines | Select-Object -Skip 1 | Where-Object { $_.Trim() } | Select-Object -First 1)
            $desc = ("$desc" -replace '^\s*[-*]\s*', '').Trim()
            if ($desc.Length -gt 90) { $desc = $desc.Substring(0, 87) + '...' }
            $list.Add(@{ Key = $f.BaseName; Label = $label; Default = $text; Custom = $null; Enabled = ($MdDefaultOn -contains $f.BaseName); Desc = $desc })
        }
    }
    $list.ToArray()
}

# Splits the edited document into the preamble and the text of each known block (by marker line).
function Split-MdDoc([string]$doc, $labels) {
    $res = @{ Pre = ''; Segs = @{} }
    $labels = @($labels)
    if (-not $labels.Count) { $res.Pre = Format-MdNorm $doc; return $res }
    $alt = ($labels | ForEach-Object { [regex]::Escape($_) }) -join '|'
    $ms = [regex]::Matches($doc, "(?m)^<!-- block: ($alt) -->[ \t]*\r?\n?")
    if (-not $ms.Count) { $res.Pre = Format-MdNorm $doc; return $res }
    $res.Pre = Format-MdNorm $doc.Substring(0, $ms[0].Index)
    for ($i = 0; $i -lt $ms.Count; $i++) {
        $start = $ms[$i].Index + $ms[$i].Length
        $end = if ($i + 1 -lt $ms.Count) { $ms[$i + 1].Index } else { $doc.Length }
        $res.Segs[$ms[$i].Groups[1].Value] = Format-MdNorm $doc.Substring($start, $end - $start)
    }
    $res
}

# Captures what the user typed in the builder document into the per-block state.
function Sync-MdState {
    $md = $script:md
    $sp = Split-MdDoc $md.MdPreview.Text @($md.Blocks | ForEach-Object { $_.Label })
    $md.Pre = $sp.Pre
    foreach ($b in $md.Blocks) {
        if (-not $b.Enabled) { continue }
        if ($sp.Segs.ContainsKey($b.Label)) {
            $t = $sp.Segs[$b.Label]
            if ($t -ceq $b.Default) { $b.Custom = $null } else { $b.Custom = $t }
        } else { $b.Enabled = $false }
    }
}

function Get-MdDocText {
    $md = $script:md
    $parts = New-Object 'System.Collections.Generic.List[string]'
    if ($md.Pre) { $parts.Add($md.Pre) }
    foreach ($b in $md.Blocks) {
        if (-not $b.Enabled) { continue }
        $t = if ($null -ne $b.Custom) { $b.Custom } else { $b.Default }
        $parts.Add("<!-- block: $($b.Label) -->`n$t")
    }
    (($parts -join "`n`n") + "`n") -replace "`n", "`r`n"
}

function Update-MdBlockUi {
    $md = $script:md
    $on = 0
    foreach ($b in $md.Blocks) {
        if ($b.Enabled) { $on++ }
        $b.Sw.IsChecked = $b.Enabled
        $b.Reset.Visibility = if ($null -ne $b.Custom) { 'Visible' } else { 'Collapsed' }
        $brush = if ($b.Enabled) { 'AccentBrush' } else { 'LineBrush' }
        $b.Card.SetResourceReference([Windows.Controls.Border]::BorderBrushProperty, $brush)
        $b.Card.Opacity = if ($b.Enabled) { 1.0 } else { 0.75 }
    }
    $md.MdBldBlocksLabel.Text = '{0} ({1}/{2})' -f (T 'md_bld_blocks'), $on, $md.Blocks.Count
    $md.BtnMdCreate.IsEnabled = ($on -gt 0)
}

function Update-MdDoc {
    $tb = $script:md.MdPreview
    $off = $tb.VerticalOffset
    $script:md.Busy = $true
    try { $tb.Text = Get-MdDocText } finally { $script:md.Busy = $false }
    $tb.ScrollToVerticalOffset($off)
    Update-MdBlockUi
}

function Set-MdBlockEnabled($b, [bool]$on) { Sync-MdState; $b.Enabled = $on; Update-MdDoc }
function Reset-MdBlock($b) { Sync-MdState; $b.Custom = $null; Update-MdDoc }

function New-MdBlockRow($b) {
    $card = New-Object Windows.Controls.Border
    $card.CornerRadius = New-Object Windows.CornerRadius(8)
    $card.BorderThickness = New-Object Windows.Thickness(1)
    $card.Padding = New-Object Windows.Thickness(10, 8, 8, 8)
    $card.Margin = New-Object Windows.Thickness(0, 0, 8, 6)
    $card.SetResourceReference([Windows.Controls.Border]::BackgroundProperty, 'CardBrush')
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 'Auto', '*', 'Auto') {
        $cd = New-Object Windows.Controls.ColumnDefinition
        $cd.Width = if ($w -eq '*') { New-Object Windows.GridLength(1, 'Star') } else { [Windows.GridLength]::Auto }
        [void]$g.ColumnDefinitions.Add($cd)
    }
    $sw = New-Object Windows.Controls.Primitives.ToggleButton
    $sw.Style = $script:md.Win.FindResource('Switch')
    $sw.VerticalAlignment = 'Center'; $sw.Margin = New-Object Windows.Thickness(0, 0, 10, 0); $sw.Tag = $b
    $sw.Add_Click({ $bb = $args[0].Tag; Set-MdBlockEnabled $bb ([bool]$args[0].IsChecked) })
    [Windows.Controls.Grid]::SetColumn($sw, 0)

    $info = New-Object Windows.Controls.StackPanel
    $info.Background = [Windows.Media.Brushes]::Transparent
    $info.Cursor = [Windows.Input.Cursors]::Hand
    $info.VerticalAlignment = 'Center'; $info.Tag = $b
    $info.ToolTip = $b.Default
    $info.Add_MouseLeftButtonUp({ $bb = $args[0].Tag; Set-MdBlockEnabled $bb (-not $bb.Enabled) })
    $t1 = New-Object Windows.Controls.TextBlock
    $t1.Text = $b.Label; $t1.FontSize = 13; $t1.FontWeight = 'SemiBold'; $t1.TextTrimming = 'CharacterEllipsis'
    $t1.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'TextBrush')
    $t2 = New-Object Windows.Controls.TextBlock
    $t2.Text = $b.Desc; $t2.FontSize = 11; $t2.TextTrimming = 'CharacterEllipsis'; $t2.Margin = New-Object Windows.Thickness(0, 2, 0, 0)
    $t2.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'SubBrush')
    [void]$info.Children.Add($t1); [void]$info.Children.Add($t2)
    [Windows.Controls.Grid]::SetColumn($info, 1)

    $rs = New-Object Windows.Controls.Button
    $rs.Style = $script:md.Win.FindResource('Btn')
    $rs.Content = [string][char]0x21BA; $rs.FontSize = 15; $rs.Padding = New-Object Windows.Thickness(8, 1, 8, 1)
    $rs.VerticalAlignment = 'Center'; $rs.Margin = New-Object Windows.Thickness(8, 0, 0, 0)
    $rs.ToolTip = T 'md_reset'; $rs.Tag = $b; $rs.Visibility = 'Collapsed'
    $rs.SetResourceReference([Windows.Controls.Control]::BackgroundProperty, 'LineBrush')
    $rs.Add_Click({ Reset-MdBlock $args[0].Tag })
    [Windows.Controls.Grid]::SetColumn($rs, 2)

    [void]$g.Children.Add($sw); [void]$g.Children.Add($info); [void]$g.Children.Add($rs)
    $card.Child = $g
    $b.Card = $card; $b.Sw = $sw; $b.Reset = $rs
    $card
}

# Writes CLAUDE.md in $workDir from a file or a text; asks before replacing and keeps a timestamped .bak. Returns a message, or $null if cancelled.
function Install-ClaudeMd([string]$workDir, [string]$sourceFile, [string]$text) {
    $target = Join-Path $workDir 'CLAUDE.md'
    $bak = $null
    if (Test-Path -LiteralPath $target) {
        if ((Show-Msg (T 'md_confirm_overwrite' $workDir) 'YesNo' 'Warning') -ne 'Yes') { return $null }
        $bak = "$target.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
        Copy-Item -LiteralPath $target -Destination $bak
    }
    if ($sourceFile) { Copy-Item -LiteralPath $sourceFile -Destination $target -Force }
    else { [IO.File]::WriteAllText($target, $text, (New-Object Text.UTF8Encoding $false)) }
    if ($bak) { T 'md_done_bak' (Split-Path $bak -Leaf) } else { T 'md_done' }
}

# Installs what is in the preview: the original file if untouched, otherwise the edited text.
function Install-MdFromPreview([string]$file) {
    $cur = $script:md.MdPreview.Text
    if ((Format-MdNorm $cur) -ceq (Format-MdNorm (Read-MdText $file))) { Install-ClaudeMd $script:md.Dir $file $null }
    else { Install-ClaudeMd $script:md.Dir $null $cur }
}

function Update-MdStatus {
    $f = Join-Path $script:md.Dir 'CLAUDE.md'
    $exists = Test-Path -LiteralPath $f
    if ($exists) {
        $i = Get-Item -LiteralPath $f
        $script:md.MdStatus.Text = T 'md_status_present' ('{0:N1} KB' -f ($i.Length / 1KB)) $i.LastWriteTime.ToString((T 'date_fmt'))
    } else { $script:md.MdStatus.Text = T 'md_status_missing' }
    $script:md.BtnMdOpen.IsEnabled = $exists
    $script:md.BtnMdSave.IsEnabled = $exists
}

function Update-MdLibrary {
    $items = @(Get-MdLibrary)
    $script:md.MdLibList.ItemsSource = $null
    $script:md.MdLibList.ItemsSource = $items
    $script:md.MdLibEmpty.Text = if ($items.Count) { '' } else { T 'md_lib_empty' }
}

function Update-MdPreview {
    $script:md.BtnMdApply.IsEnabled = [bool]$script:md.MdLibList.SelectedItem
    $script:md.BtnMdDelLib.IsEnabled = [bool]$script:md.MdLibList.SelectedItem
    $script:md.BtnMdCopy.IsEnabled = [bool]$script:md.MdImpList.SelectedItem
    if ($script:md.Mode -eq 'bld') { Update-MdDoc; return }
    $txt = ''
    switch ($script:md.Mode) {
        'lib' { $s = $script:md.MdLibList.SelectedItem; if ($s) { $txt = Read-MdText $s.File } }
        'imp' { $s = $script:md.MdImpList.SelectedItem; if ($s) { $txt = Read-MdText $s.File } }
    }
    $script:md.Busy = $true
    try { $script:md.MdPreview.Text = $txt } finally { $script:md.Busy = $false }
}

function Set-MdMode([string]$mode) {
    $script:md.Mode = $mode
    foreach ($k in 'lib', 'imp', 'bld') {
        $on = ($k -eq $mode)
        $script:md["P_$k"].Visibility = if ($on) { 'Visible' } else { 'Collapsed' }
        $script:md["B_$k"].Style = $script:md.Win.FindResource($(if ($on) { 'AccentBtn' } else { 'Btn' }))
    }
    Update-MdPreview
}

function New-MdDialog([string]$name, [string]$workDir) {
    $w = New-XamlWindow $MdXaml $script:ui.Win
    $script:md = @{ Win = $w; Dir = $workDir; Name = $name; Mode = 'lib'; Blocks = @(); Pre = $MdPreamble; Busy = $false; Init = $false }
    foreach ($n in 'MdTitle', 'MdStatus', 'BtnMdLib', 'BtnMdImp', 'BtnMdBld', 'BtnMdOpen', 'BtnMdFolder', 'BtnMdGen',
        'MdPanelLib', 'MdPanelImp', 'MdPanelBld', 'MdLibList', 'MdLibEmpty', 'BtnMdApply', 'BtnMdSave', 'BtnMdDelLib',
        'MdImpLabel', 'MdImpList', 'MdImpEmpty', 'BtnMdCopy', 'MdBldBlocksLabel', 'MdBlocks',
        'BtnMdCreate', 'MdPreview', 'BtnMdClose', 'MdMsg') { $script:md[$n] = $w.FindName($n) }
    $script:md['P_lib'] = $script:md.MdPanelLib; $script:md['P_imp'] = $script:md.MdPanelImp; $script:md['P_bld'] = $script:md.MdPanelBld
    $script:md['B_lib'] = $script:md.BtnMdLib; $script:md['B_imp'] = $script:md.BtnMdImp; $script:md['B_bld'] = $script:md.BtnMdBld

    $w.Title = 'CLAUDE.md'
    $script:md.MdTitle.Text = T 'md_title' $name
    $script:md.BtnMdLib.Content = T 'md_mode_lib'; $script:md.BtnMdImp.Content = T 'md_mode_imp'; $script:md.BtnMdBld.Content = T 'md_mode_bld'
    $script:md.BtnMdOpen.Content = T 'md_open'; $script:md.BtnMdFolder.Content = T 'md_folder'; $script:md.BtnMdGen.Content = T 'md_gen'
    $script:md.BtnMdApply.Content = T 'md_apply'; $script:md.BtnMdSave.Content = T 'md_save'; $script:md.BtnMdDelLib.Content = T 'md_dellib'
    $script:md.MdImpLabel.Text = T 'md_imp_label'; $script:md.BtnMdCopy.Content = T 'md_imp_btn'
    $script:md.BtnMdCreate.Content = T 'md_bld_create'; $script:md.BtnMdClose.Content = T 'md_close'

    # import list: the other paths that already have a CLAUDE.md
    $imp = @($script:Paths | Where-Object { $_.Path -ne $workDir -and (Test-Path -LiteralPath (Join-Path $_.Path 'CLAUDE.md')) } | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; Info = $_.Path; File = (Join-Path $_.Path 'CLAUDE.md') }
    })
    $script:md.MdImpList.ItemsSource = $imp
    $script:md.MdImpEmpty.Text = if ($imp.Count) { '' } else { T 'md_imp_empty' }

    # builder blocks
    $blocks = @(Get-MdBlocks)
    if (-not $blocks.Count) {
        $tb = New-Object Windows.Controls.TextBlock
        $tb.Text = T 'md_bld_noblocks'; $tb.TextWrapping = 'Wrap'; $tb.Margin = New-Object Windows.Thickness(0, 0, 0, 8)
        $tb.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, 'SubBrush')
        [void]$script:md.MdBlocks.Children.Add($tb)
    }
    $notes = T 'md_notes'
    $blocks += @{ Key = '_notes'; Label = $notes; Default = "## $notes"; Custom = $null; Enabled = $false; Desc = (T 'md_notes_desc') }
    $script:md.Blocks = $blocks
    foreach ($b in $blocks) { [void]$script:md.MdBlocks.Children.Add((New-MdBlockRow $b)) }

    Update-MdStatus
    Update-MdLibrary

    $script:md.BtnMdLib.Add_Click({ Set-MdMode 'lib' })
    $script:md.BtnMdImp.Add_Click({ Set-MdMode 'imp' })
    $script:md.BtnMdBld.Add_Click({ Set-MdMode 'bld' })
    $script:md.MdLibList.Add_SelectionChanged({ Update-MdPreview })
    $script:md.MdImpList.Add_SelectionChanged({ Update-MdPreview })
    $script:md.MdPreview.Add_TextChanged({
        if ($script:md.Mode -eq 'bld' -and -not $script:md.Busy) { Sync-MdState; Update-MdBlockUi }
    })
    $script:md.BtnMdClose.Add_Click({ $script:md.Win.Close() })

    $script:md.BtnMdApply.Add_Click({
        $s = $script:md.MdLibList.SelectedItem
        if (-not $s) { return }
        try { $m = Install-MdFromPreview $s.File; if ($m) { $script:md.MdMsg.Text = $m; Update-MdStatus } }
        catch { [void](Show-Msg (T 'md_err' $_.Exception.Message) 'OK' 'Error') }
    })

    $script:md.BtnMdCopy.Add_Click({
        $s = $script:md.MdImpList.SelectedItem
        if (-not $s) { return }
        try { $m = Install-MdFromPreview $s.File; if ($m) { $script:md.MdMsg.Text = $m; Update-MdStatus } }
        catch { [void](Show-Msg (T 'md_err' $_.Exception.Message) 'OK' 'Error') }
    })

    $script:md.BtnMdCreate.Add_Click({
        Sync-MdState
        if (-not @($script:md.Blocks | Where-Object { $_.Enabled }).Count) { $script:md.MdMsg.Text = T 'md_bld_empty'; Update-MdDoc; return }
        $text = $script:md.MdPreview.Text -replace '(?m)^<!-- block: .+? -->[ \t]*\r?\n?', ''
        try { $m = Install-ClaudeMd $script:md.Dir $null $text; if ($m) { $script:md.MdMsg.Text = $m; Update-MdStatus } }
        catch { [void](Show-Msg (T 'md_err' $_.Exception.Message) 'OK' 'Error') }
    })

    $script:md.BtnMdSave.Add_Click({
        $src = Join-Path $script:md.Dir 'CLAUDE.md'
        if (-not (Test-Path -LiteralPath $src)) { return }
        $suggest = ($script:md.Name -replace '[\\/:*?"<>|\s]+', '_') + '.md'
        $n = Show-InputDialog (T 'md_save_title') (T 'md_save_label') $suggest
        if (-not $n) { return }
        $n = ($n -replace '[\\/:*?"<>|]', '_')
        if ($n -notmatch '\.md$') { $n += '.md' }
        try {
            if (-not (Test-Path -LiteralPath $MdLibDir)) { [void](New-Item -ItemType Directory -Path $MdLibDir -Force) }
            $dst = Join-Path $MdLibDir $n
            if ((Test-Path -LiteralPath $dst) -and (Show-Msg (T 'md_confirm_lib_overwrite' $n) 'YesNo' 'Warning') -ne 'Yes') { return }
            Copy-Item -LiteralPath $src -Destination $dst -Force
            Update-MdLibrary
            $script:md.MdMsg.Text = T 'md_saved' $n
        } catch { [void](Show-Msg (T 'md_err' $_.Exception.Message) 'OK' 'Error') }
    })

    $script:md.BtnMdDelLib.Add_Click({
        $s = $script:md.MdLibList.SelectedItem
        if (-not $s) { return }
        if ((Show-Msg (T 'md_confirm_dellib' $s.Name) 'YesNo' 'Warning') -ne 'Yes') { return }
        try { Remove-Item -LiteralPath $s.File -Force; Update-MdLibrary; Update-MdPreview }
        catch { [void](Show-Msg (T 'md_err' $_.Exception.Message) 'OK' 'Error') }
    })

    $script:md.BtnMdOpen.Add_Click({
        $f = Join-Path $script:md.Dir 'CLAUDE.md'
        if (Test-Path -LiteralPath $f) { Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$f`"" }
    })

    $script:md.BtnMdFolder.Add_Click({
        if (-not (Test-Path -LiteralPath $MdLibDir)) { [void](New-Item -ItemType Directory -Path $MdLibDir -Force) }
        Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$MdLibDir`""
    })

    $script:md.BtnMdGen.Add_Click({
        if (Test-Path -LiteralPath (Join-Path $script:md.Dir 'CLAUDE.md')) {
            if ((Show-Msg (T 'md_gen_confirm') 'YesNo' 'Question') -ne 'Yes') { return }
        }
        $script:md.Init = $true
        $script:md.Win.Close()
    })

    Set-MdMode 'lib'
    $w
}

function Show-ClaudeMdDialog {
    $sel = $script:ui.PathList.SelectedItem
    if (-not $sel) { return }
    $w = New-MdDialog $sel.Name $sel.Path
    $script:MsgOwner = $w
    try { [void]$w.ShowDialog() } finally { $script:MsgOwner = $null }
    $init = $script:md.Init
    Update-PathList $sel.Path
    if ($init) { Open-ClaudeTab (T 'md_init_title' $sel.Name) $sel.Path '"/init"' ([guid]::NewGuid().ToString()) }
}

# ---------- Build window ----------
Import-Settings
$win = New-XamlWindow $MainXaml $null
$script:ui = @{ Win = $win }
foreach ($n in 'PathList', 'PathEmpty', 'BtnAdd', 'BtnEdit', 'BtnDel', 'ChatTitle', 'BtnNew', 'BtnResume', 'BtnRename',
    'BtnDelChat', 'BtnRefresh', 'ChatList', 'ChatEmpty', 'BtnTheme', 'BtnLang', 'TabStrip', 'TermHost', 'TermEmpty',
    'TxtAdmin', 'TxtSubtitle', 'LblPaths', 'LblChats', 'BtnMd', 'BtnData', 'DonateLink', 'AuthorLink') { $script:ui[$n] = $win.FindName($n) }
$ui = $script:ui
$openExternalLink = { param($sender, $e) Start-Process -FilePath $sender.NavigateUri.AbsoluteUri }
$ui.DonateLink.Add_Click($openExternalLink)
$ui.AuthorLink.Add_Click($openExternalLink)

function Update-Buttons {
    $p = [bool]$ui.PathList.SelectedItem
    $c = [bool]$ui.ChatList.SelectedItem
    foreach ($b in 'BtnEdit', 'BtnDel', 'BtnNew', 'BtnRefresh', 'BtnMd') { $ui[$b].IsEnabled = $p }
    foreach ($b in 'BtnResume', 'BtnRename', 'BtnDelChat') { $ui[$b].IsEnabled = $c }
}

function Update-ChatList {
    $sel = $ui.PathList.SelectedItem
    $ui.ChatList.ItemsSource = $null
    if (-not $sel) {
        $ui.ChatTitle.Text = T 'pick_path'
        $ui.ChatEmpty.Text = ''
        Update-Buttons; return
    }
    $ui.ChatTitle.Text = $sel.Name
    $win.Cursor = [Windows.Input.Cursors]::Wait
    try { $chats = @(Get-Chats $sel.Path) } finally { $win.Cursor = $null }
    $ui.ChatList.ItemsSource = $chats
    $ui.ChatEmpty.Text = if ($chats.Count) { '' } else { T 'chat_empty' }
    Update-Buttons
}

# Applies the current language to every static text of the main window
function Update-Language {
    $ui.TxtSubtitle.Text = T 'subtitle'
    $ui.TxtAdmin.Text = ([string][char]0x25CF) + ' ' + (T 'admin')
    $ui.LblPaths.Text = T 'paths'
    $ui.LblChats.Text = T 'chats'
    $ui.PathEmpty.Text = T 'path_empty'
    $ui.TermEmpty.Text = T 'term_empty'
    $ui.BtnAdd.Content = T 'new'; $ui.BtnEdit.Content = T 'edit'; $ui.BtnDel.Content = T 'delete'
    $ui.BtnNew.Content = T 'new_chat'; $ui.BtnResume.Content = T 'open'; $ui.BtnRename.Content = T 'rename'
    $ui.BtnDelChat.Content = T 'delete'; $ui.BtnRefresh.Content = T 'refresh'
    $ui.BtnLang.Content = $script:Lang.ToUpper()
    $ui.BtnLang.ToolTip = T 'tip_lang'
    $ui.BtnData.Content = T 'btn_data'
    $ui.BtnData.ToolTip = T 'tip_data' $script:DataDir
    $ui.BtnTheme.ToolTip = if ($script:Theme -eq 'dark') { T 'tip_theme_light' } else { T 'tip_theme_dark' }
    foreach ($t in $script:Tabs.ToArray()) {
        $t.Label.Text = if ($t.Ended) { $t.Short + ' ' + (T 'tab_ended') } else { $t.Short }
    }
    Update-ChatList
}

function Update-PathList([string]$select) {
    $ui.PathList.ItemsSource = $null
    $ui.PathList.ItemsSource = @(Get-PathView)
    $ui.PathEmpty.Visibility = if ($script:Paths.Count) { 'Collapsed' } else { 'Visible' }
    $idx = -1
    for ($i = 0; $i -lt $script:Paths.Count; $i++) { if ($script:Paths[$i].Path -eq $select) { $idx = $i } }
    $ui.PathList.SelectedIndex = $idx
    Update-ChatList
}

function Resume-SelectedChat {
    $p = $ui.PathList.SelectedItem; $c = $ui.ChatList.SelectedItem
    if (-not $p -or -not $c) { return }
    Open-ClaudeTab $c.Title $p.Path "--resume $($c.Id)" $c.Id
}

Set-Theme $script:Theme
Update-Language

# ---------- Events ----------
$ui.PathList.Add_SelectionChanged({ Update-ChatList })
$ui.ChatList.Add_SelectionChanged({ Update-Buttons })
$ui.ChatList.Add_MouseDoubleClick({ Resume-SelectedChat })

$ui.BtnTheme.Add_Click({
    Set-Theme $(if ($script:Theme -eq 'dark') { 'light' } else { 'dark' })
    Save-Settings
})

$ui.BtnData.Add_Click({ Switch-DataFolder })

$ui.BtnLang.Add_Click({
    $script:Lang = if ($script:Lang -eq 'en') { 'it' } else { 'en' }
    Save-Settings
    Update-Language
})

$ui.BtnAdd.Add_Click({
    $r = Show-PathDialog (T 'dlg_new_path') '' '' ''
    if ($r) {
        $script:Paths = @($script:Paths) + $r
        Save-Settings
        Update-PathList $r.Path
    }
})

$ui.BtnEdit.Add_Click({
    $sel = $ui.PathList.SelectedItem
    if (-not $sel) { return }
    $r = Show-PathDialog (T 'dlg_edit_path') $sel.Name $sel.Path $sel.Path
    if ($r) {
        $old = $sel.Path
        $script:Paths = @($script:Paths | ForEach-Object { if ($_.Path -eq $old) { $r } else { $_ } })
        Save-Settings
        Update-PathList $r.Path
    }
})

$ui.BtnDel.Add_Click({
    $sel = $ui.PathList.SelectedItem
    if (-not $sel) { return }
    $ans = Show-Msg (T 'confirm_del_path' $sel.Name) 'YesNo' 'Question'
    if ($ans -eq 'Yes') {
        $old = $sel.Path
        $script:Paths = @($script:Paths | Where-Object { $_.Path -ne $old })
        Save-Settings
        Update-PathList ''
    }
})

$ui.BtnMd.Add_Click({ Show-ClaudeMdDialog })

$ui.BtnNew.Add_Click({
    $p = $ui.PathList.SelectedItem
    if (-not $p) { return }
    Open-ClaudeTab (T 'new_chat_title' $p.Name) $p.Path '' ([guid]::NewGuid().ToString())
})

$ui.BtnResume.Add_Click({ Resume-SelectedChat })

$ui.BtnRename.Add_Click({
    $c = $ui.ChatList.SelectedItem
    if (-not $c) { return }
    $t = Show-InputDialog (T 'dlg_rename') (T 'rename_label') $c.Title
    if ($t) {
        try { Add-ChatTitle $c $t; Update-ChatList }
        catch { [void](Show-Msg (T 'err_rename' $_.Exception.Message) 'OK' 'Error') }
    }
})

$ui.BtnDelChat.Add_Click({
    $c = $ui.ChatList.SelectedItem
    if (-not $c) { return }
    $open = $script:Tabs | Where-Object { $_.Key -eq $c.Id } | Select-Object -First 1
    if ($open) { [void](Show-Msg (T 'chat_open_block') 'OK' 'Warning'); return }
    $ans = Show-Msg (T 'confirm_del_chat' $c.Title) 'YesNo' 'Warning'
    if ($ans -eq 'Yes') {
        try {
            Remove-Item -LiteralPath $c.File -Force
            $side = Join-Path $c.Dir $c.Id
            if (Test-Path -LiteralPath $side -PathType Container) { Remove-Item -LiteralPath $side -Recurse -Force }
            Update-ChatList
        } catch { [void](Show-Msg (T 'err_delete' $_.Exception.Message) 'OK' 'Error') }
    }
})

$ui.BtnRefresh.Add_Click({ Update-ChatList })

$win.Add_Closing({
    param($s, $e)
    if (-not $script:SelfTest) {
        $live = @($script:Tabs | Where-Object { $_.Pty -and -not $_.Pty.HasExited })
        if ($live.Count) {
            $ans = Show-Msg (T 'exit_running' $live.Count) 'YesNo' 'Warning'
            if ($ans -ne 'Yes') { $e.Cancel = $true; return }
        }
    }
    foreach ($t in $script:Tabs.ToArray()) { try { if ($t.Pty) { $t.Pty.Dispose() } } catch {} }
})

# Pumps process output to the terminals
$script:PumpTimer = New-Object Windows.Threading.DispatcherTimer
$script:PumpTimer.Interval = [TimeSpan]::FromMilliseconds(20)
$script:PumpTimer.Add_Tick({
    foreach ($t in $script:Tabs.ToArray()) {
        if (-not $t.Pty -or -not $t.Wv.CoreWebView2) { continue }
        $s = $t.Pty.ReadAvailable()
        if ($s) { $t.Wv.CoreWebView2.PostWebMessageAsString('o' + $s); $t.ExitTicks = 0 }
        elseif (-not $t.Ended -and $t.Pty.HasExited) {
            $t.ExitTicks++
            if ($t.ExitTicks -ge 8) {
                $t.Ended = $true
                $t.Wv.CoreWebView2.PostWebMessageAsString('x' + (T 'proc_ended'))
                $t.Label.Text = $t.Short + ' ' + (T 'tab_ended')
            }
        }
    }
})
$script:PumpTimer.Start()

Update-PathList ''
if ($script:Paths.Count) { $ui.PathList.SelectedIndex = 0 }

if ($SelfTest) {
    $log = Join-Path $env:TEMP 'tc_selftest.txt'
    $win.Add_ContentRendered({ [void](New-TermTab 'selftest' $script:Root '' 'selftest' 'cmd.exe /k echo SELFTEST_OK') })
    $script:st = 0
    $script:StTimer = New-Object Windows.Threading.DispatcherTimer
    $script:StTimer.Interval = [TimeSpan]::FromSeconds(1)
    $script:StTimer.Add_Tick({
        $script:st++
        if (-not $script:Tabs.Count) { return }
        $tab = $script:Tabs[0]
        if ($script:st -eq 8 -and $tab.Wv.CoreWebView2) { $tab.Wv.CoreWebView2.PostWebMessageAsString('d') }
        if ($script:st -eq 9) { Set-Theme 'light'; $script:Lang = 'it'; Update-Language }
        if ($script:st -eq 10) {
            $null = New-MdDialog 'selftest' $script:Root
            Set-MdMode 'bld'
            $tbx = $script:md.MdPreview
            $lb = @($script:md.Blocks | Where-Object { $_.Enabled })[-1]
            $tbx.Text = $tbx.Text.TrimEnd() + "`r`nCUSTOMLINE"
            $r1 = $tbx.Text.Contains('CUSTOMLINE')
            Set-MdBlockEnabled $lb $false
            $r2 = $tbx.Text.Contains('CUSTOMLINE')
            Set-MdBlockEnabled $lb $true
            $r3 = $tbx.Text.Contains('CUSTOMLINE')
            Reset-MdBlock $lb
            $r4 = $tbx.Text.Contains('CUSTOMLINE')
            $mdInfo = "md: lib=$(@(Get-MdLibrary).Count) blocks=$($script:md.Blocks.Count) on=$(@($script:md.Blocks | Where-Object { $_.Enabled }).Count) doc=$($tbx.Text.Length) custom: typed=$r1 off=$r2 on-again=$r3 reset=$r4 label=[$($script:md.MdBldBlocksLabel.Text)] status=[$($script:md.MdStatus.Text)]"
            $lines = @("tabs=$($script:Tabs.Count) pty=$([bool]$tab.Pty) theme=$($script:Theme) lang=$($script:Lang) probe=$([FolderPicker]::Probe()) btn=$($ui.BtnAdd.Content)", $mdInfo, '--- buffer ---', $script:DumpText)
            Set-Content -LiteralPath $log -Value $lines -Encoding UTF8
            $script:StTimer.Stop()
            $win.Close()
        }
    })
    $script:StTimer.Start()
}

[void]$win.ShowDialog()
