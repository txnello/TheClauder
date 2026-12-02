# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

PAT srl's CRM platform, which ships as two products from one codebase:
- **HDA**: the help desk / ITSM product. Solution `PAT.CRM.Portal (HDA).sln`.
- **ICRM** (ICStudio): the CRM product. Solution `PAT.CRM.Portal (ICRM).sln`.

The code is mostly **VB.NET on .NET Framework 4.8**, with ASP.NET MVC/WebForms web apps, NuGet `packages.config`, and an MSTest test framework (`Microsoft.VisualStudio.QualityTools.UnitTestFramework`). Source control is **TFVC**, not git (see the `.vspscc` files and `.tfignore`). Comments and internal docs are often in Italian.

## Build & test

The solutions are classic, non-SDK-style projects. Build them with Visual Studio's MSBuild (not `dotnet build`) and restore packages with `nuget restore`:

```
nuget restore "PAT.CRM.Portal (HDA).sln"
msbuild "PAT.CRM.Portal (HDA).sln" /p:Configuration=Debug /m
msbuild PAT.CRM.WSC4.HDA.Luxottica\PAT.CRM.WSC4.HDA.Luxottica.vbproj /p:Configuration=Debug /p:SolutionDir=%CD%\
```

- The project files import the shared targets as `$(SolutionDir)...`. When you build a single project outside its solution, pass `SolutionDir` with a trailing backslash.
- Solution configurations are `Debug`, `QuickestDebug` (builds only a subset of the projects), `Release`, and `Test`. The ICRM solution also has `Portal Optimized`.
- Run tests with `vstest.console.exe <TestProject>\bin\<cfg>\<TestProject>.dll`. Add `/Tests:<MethodName>` to run a single test. The main test projects are `PAT.CRM.Portal.Tests`, `PAT.CRM.WSC4.Tests` (base class `WSCUnitTestBase.vb`), `PAT.CRM.WSC4.ICRM.Tests`, `PAT.CRM.Updater.Tests`, and a few per-customer `*.Tests` projects.
- `BuildCommands\_sln_pkg_consolidation_check.ps1 -SolutionPath <sln>` reports NuGet package versions that differ across a solution's projects.

## Architecture

There are two cooperating web applications. Each one has a pluggable extension model.

### WSC4: the backend service layer (`PAT.CRM.WSC4\`)
- `PAT.CRM.WSC4\PAT.CRM.WSC4` is the web service host. It also has `.Client`, `.Runtime`, and `.Extensions` projects. Runtime configuration lives in `XML\Configuration.xml`, and job definitions in `XML\Jobs`.
- The product **providers** are `PAT.CRM.WSC4.HDA` and `PAT.CRM.WSC4.ICRM`. They hold the data providers, rules, triggers, jobs, filter handlers, and similar logic. They import `WSC4Provider.targets`, which copies their binaries and `_DeployFiles` (templates for `Configuration.xml`, `Web.config`, and the jobs) into the WSC4 host.
- The **customer extensions** are `PAT.CRM.WSC4.HDA.<Customer>` and `PAT.CRM.WSC4.ICRM.<Customer>`. Many also have a companion `...Objects` project for their data objects. Each one has a class that inherits `WSCExtension` and overrides `OnInitialize()`. It customizes behavior by publishing *PartecipantService* overrides with `ServiceManager.Current.PublishService(GetType(<BaseService>), New <Customer>_<Service>)`. These projects import `WSC4Extension.targets`, which copies the binaries into `PAT.CRM.WSC4\PAT.CRM.WSC4\bin`.

### Portal: the web UI (`PAT.CRM.Portal\`)
- `PAT.CRM.Portal\PAT.CRM.Portal` is the MVC web host. It also has `.Data`, `.Extensibility`, `.Modules`, `.Runtime`, `.Utilities`, and `PAT.CRM.WSC4.JSON` projects. The Portal talks to WSC4 as a client.
- The **product portal extensions** are `PAT.CRM.Portal.HDA`, `PAT.CRM.Portal.ICRM`, `PAT.CRM.TouchPortal.*`, and `PAT.CRM.Portal.BrainIntegration`. The feature extensions include `.Survey`, `.Phonebar`, `.Teams`, and others.
- The **customer portal extensions** are `PAT.CRM.Portal.HDA.<Customer>` and `PAT.CRM.Portal.ICRM.<Customer>`. Each one has a `PortalExtension.vb` class marked `<PortalExtensionExport("<Name>")>` that implements `IPortalExtension`, which provides `RegisterRoutes`, `RegisterFilters`, and so on. Most also implement `IPortalPlugin.OnEvent`, which reacts to `CRMEvents` such as `DetailViewLoading`. The views are defined in `App_Data\PortalViews_*.xml` and `WSCViews_*.xml`.
- `PortalExtension.targets` copies the build output into `<Project>\Extension\<AssemblyName>` and then xcopies it into `PAT.CRM.Portal\PAT.CRM.Portal\Extensions`. That is where the Portal loads extensions at runtime. If `Web.config`, `Portal.config`, or `log4net.config` is missing, the targets create it from the `*.template` files. They also set `CopyLocal=false` on references to the base Portal projects.

### Build-integration conventions
- Extra DLLs that an extension needs at runtime must be listed in that project's `_ExtensionConfiguration\AdditionalExtensionBinaries.targets` as `ExtensionBinaries` items. Otherwise they are not deployed.
- The MSBuild flags `_SkipExtensionsOutputGeneration`, `_SkipExtensionsDeploy`, `_SkipCopyLocal`, and `_SkipPortalReferenceCopy` turn off parts of the copy/deploy pipeline. The shared targets are in the repo root: `PortalExtension.targets`, `WSC4Extension.targets`, `WSC4Provider.targets`, `LegacyPlugin.targets`, `LegacyService.targets`, and `CustomWS.targets`.
- `Extension\`, `bin\`, and the deployed `Extensions\` folders are build output. Don't edit files there.

### Creating a new customer vertical
Use the templates `PAT.CRM.WSC4.Template` and `PAT.CRM.Portal.ICRM.Template`, which have READMEs. The steps are:
1. Clone the template project.
2. Rename the project, and update its Assembly name, Root namespace, and Assembly Title.
3. Rename the extension class (WSC) or set the `PortalExtensionExport` name (Portal).
4. Rename the `App_Data` view XML files.
5. Reference the `.Objects` project if the vertical has one.
6. Update `_ExtensionConfiguration\AdditionalExtensionBinaries.targets`.

## Other notable areas
- `Legacy\`, `HDALegacy.sln`, and `ICRMLegacy.sln` contain the older-generation plugins and services.
- `PAT.CRM.Updater*` and `PAT.CRM.HDA.Setup.CmdLine` are the installer and updater. The installer is driven by a JSON install template.
- `PAT.CRM.Portal.Survey.Web` is a separate Angular app. Run it with `ng serve` or build it with `ng build`.
- `PAT.CRM.Universal.Exporter` implements the export/import of `IExportModel` to XML, using DB reader/writer streams over application-specific providers. The root `README.txt` diagrams this.
- `Customizations\` holds per-customer non-code assets. `Utilities\SQLScripts` has database scripts, and some customer projects keep their own scripts in `DBUpdates\` or `SQL\`.
- `References\` holds third-party DLLs that are referenced directly, such as DevExpress, Aspose, and Ext.NET.

## Controllo versione
- Il progetto usa TFVC (TFS). Non eseguire mai comandi `tf` che vanno a cambiare il codice (check-in, undo, shelve, ecc.), solo comandi di verifica come tf status, tf reconcile /preview e tf diff per sola lettura, mai altro
- Non creare repository Git.
- Check-in e revisione delle modifiche li gestisco io da Visual Studio.
- Non aggiungere mai commenti al codice, di nessun tipo. I commenti scritti da me vanno lasciati dove sono.
- Le build le faccio io da Visual Studio, quindi non perdere tempo a farle tu, quando hai fatto dimmi che hai fatto.
- Dimmi sempre quando aggiungi o rimuovi un file così io posso aggiungerlo o rimuoverlo da Source Control.

## Modifiche al codice
- Modifica, non refactoring: cambia solo quello che serve. Non riformattare, non "abbellire" e non ristrutturare il codice esistente.
- Il codice scritto da altri sviluppatori (già sul server) non va toccato, salvo che sia indispensabile e dopo avermelo chiesto. Il codice aggiunto da noi invece si può sistemare.
- Mantieni invariati spazi, tab, a capo ed encoding dei file esistenti: niente differenze di sole spaziature nel changeset.
- Prima di scrivere codice nuovo cerca se esiste già un meccanismo o una funzione da riusare (es. `width="-1"` per le colonne flessibili, `BBUtil`, costanti esistenti). Niente duplicazioni.
- Niente valori hardcoded (GUID, nomi di entità, codici): usa le costanti esistenti o aggiungile nella classe di costanti adatta.
- Importa e referenzia il minimo indispensabile.
- Se fai modifiche, alla fine della risposta mostrami "File modificati:" e l'elenco dei file modificati, "File aggiunti:" e l'elenco dei file aggiunti, "File cancellati:" e l'elenco dei file cancellati (senza spiegare il perché, al massimo te lo chiederò io se ne ho bisogno)
- Se aggiungi/rimuovi file (e se riesci) aggiungili/rimuovili anche da Source Code

## Architettura
- I progetti comuni (`PAT.CRM.Portal`, `PAT.CRM.Portal.BrainIntegration`, `PAT.CRM.WSC4*` base) sono usati anche da ICRM: non devono dipendere da progetti HDA (`PAT.CRM.WSC4.HDAObjects`, ecc.). La logica HDA va nei progetti HDA.
- I nuovi controller in `PAT.CRM.Portal.HDA` vanno registrati con una route esplicita in `HDAPortalExtension.vb`.

## Gestione errori e sicurezza
- Niente catch silenziosi: ogni errore va loggato in modo riconducibile (es. con un ErrorID nel log e nel messaggio).
- Non restituire al client `ex.Message` o dettagli interni.
- Niente credenziali, token o dati sensibili in chiaro nel codice o nelle configurazioni.

## Database
- Gli script di update vanno in `PAT.CRM.Updater.HDA10\DB Updates\<versione>\` e devono essere rieseguibili (`IF NOT EXISTS`, ecc.).
- Deve essere aggiunta la reference all'update inserito nel file XML `PAT.CRM.Updater.HDA10\HDA10Updates.xml`, vedi in fondo i tag `<Update>`.
- Non creare né modificare file di script di update: scrivi lo script in chat (basandoti sul codice SQL che ti passo io) e poi lo inserisco io nel file corretto.

## Comunicazione
- Rispondi in italiano.
- Se richiesto, salva i file in .claude\ClaudeDump