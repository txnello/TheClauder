# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is the PAT "BrainBusiness" / APM workflow platform: a single large Visual Studio solution (`PAT.Workflow.sln`, ~183 projects) under `Trunk`. It is almost entirely **VB.NET on .NET Framework 4.8** (≈120 `.vbproj`, ≈10 `.csproj`), using classic `packages.config` NuGet restore into the top-level `packages/` folder. There is no git repo here (TFS/SCC-era: `.vspscc`/`mssccprj.scc` files); there is no README.

## Build / test

Windows-only, Visual Studio (MSBuild) based. There is no CI script in the repo.

- Restore + build: `nuget restore PAT.Workflow.sln` then `msbuild PAT.Workflow.sln /p:Configuration=Debug` (or open in Visual Studio). Build a single project the same way with its `.vbproj`.
- Tests are MSTest 3.1.1 (net48), in `PAT.WorkFlow.UnitTest`, `PAT.Workflow.Designer.Test`, `PAT.Workflow.Hash.Test`, `PAT.Workflow.Service.Test`, `PAT.Workflow.ListenerService.Test`, `PAT.Workflow.InfinityHR.Test`. Run with `vstest.console.exe <test dll> /TestCaseFilter:"Name=<TestName>"` or Test Explorer. Many tests are integration tests against external systems (Ansible, Jira, BrainBusiness, WCF) and need live config.
- Helper scripts at the root:
  - `Clean-AzureDependencies.ps1 [-UninstallGac]` — deletes all `bin`/`obj`, clears NuGet caches, lists/removes `Azure.Core`/`Azure.Identity` from the GAC (use when Azure assembly version conflicts appear; supports `-WhatIf`).
  - `BuildUtilities/_sln_pkg_consolidation_check.ps1 -SolutionPath PAT.Workflow.sln` — reports NuGet package version mismatches across projects (several packages exist in multiple versions in `packages/`, e.g. Azure.Identity, Google.Apis).
  - `PrepareFilesToZip.ps1 -S <path>` — **destructive**: strips configs, `obj`, `Properties`, etc. and zips each folder for source distribution. Do not run in the working tree.
- Shared assembly metadata lives in `SolutionItems/SharedAssemblyInfo.vb`.
- `*.config` files are environment-specific; the repo convention is committing `App.config.template` / `Web.config.template` / `log4net.config.template` alongside. Edit the template when changing defaults.
- Several projects' post-build events copy DLLs from `References/` (third-party binaries checked in: Northwoods GoDiagram, EPPlus, Ext.NET, Ionic.Zip, HDA/ICRM DLLs, etc.) and the provider projects (e.g. ICRM) copy output DLLs into the top-level `PublishedProviders/` folder.

## Architecture

The product is a workflow engine built on **Windows Workflow Foundation (WF4)** with a visual designer, a hosting service, and a very large set of pluggable "activity providers" for integrating third-party systems.

### Core layers
- `PAT.Workflow.Runtime` — central library: activity provider contracts (`IActivityProvider`, `AdminActivity`, `ActivityRepository`), expression evaluator, security/authentication, license manager, stores/repositories, SQL scripts, logging. Almost every other project references it.
- `PAT.Workflow.Common` / `Common.Design` — shared base activities, connections, utilities (OCR, WSC, UserManager, BBCallManager integration). `Common` hosts base connection classes; `.Design` holds the WPF/WinForms designers.
- `PAT.Workflow.Server` — workflow application manager (`WorkflowApplicationManager`, state, notification service, Hangfire-style `Jobs`, WCF + WebAPI endpoints, WF extensions).
- `PAT.Workflow.Service` — Windows Service host (`APMService`) that exposes the server via WCF service-host factories in `Hosts/` (Administration, Authentication, Import, Workflow, WSC4). Config in `Configuration/Configuration.xml` and `App.config(.template)`. `ListenerService` is a separate listener host; `Updater`/`BrainBusinessUpdater` handle updates.
- `PAT.Workflow.Designer` (+ `Designer.Test`, `Runtime.Designer`, `Utilities.Designer`) — WinForms/WPF desktop workflow designer (WinExe) using Northwoods GoDiagram.
- Web front ends: `PAT.Workflow.Web` (MVC), `PAT.Workflow.Gallery` (WebForms), `Forms.Web`, `PAT.CRM.Portal`, `BBCallManager` (MVC; `Views/Web.config.template` must be preserved).
- Setup/installers: `APMServerSetup`, `APMClientSetup`, `BrainBusinessTrayletSetup`, `Setup/*` (WiX `.wxs`).

### Activity provider pattern (most of the solution)
Each integration (Jira, Ansible, CMDBuild, ServiceNow, FIAT, ICRM, Kafka, AzureServiceBus, TFS, Mail, SMS*, Luxottica, Unipol, etc.) is split into sibling projects by suffix:
- `PAT.Workflow.<X>` — runtime: `<X>ActivityProvider` (implements `IActivityProvider.RegisterActivities`, decorated with `<Category>` and `<Connection(GetType(<X>Connection))>`), `<X>Connection`, and an `Activities/` folder of activity classes registered via `New AdminActivity(GetType(...))`. Sub-areas under `Plugins/` (e.g. Jira/Tempo) mirror in `.Design`.
- `PAT.Workflow.<X>.Design` — designer-time project: `ConnectionDesigner` UI and activity designers. Runtime activities must not depend on `.Design`; keep UI code out of the runtime assembly.
- `PAT.Workflow.<X>.WebHook` (optional) — ASP.NET MVC/WebHooks receiver that turns inbound events from the external system into workflow triggers (Jira, TFS, FourMe, GPI, Ansible, UNINA.Jira).

When adding an activity: add the class in `<X>/Activities`, register it in `<X>ActivityProvider.RegisterActivities`, and add a designer in `<X>.Design` if it needs custom UI.

Provider discovery: `ActivityRepository` (Runtime) scans assemblies in the current directory with `Assembly.LoadFrom`, looks for `IActivityProvider` implementations, and also loads third-party assemblies via `ThirdPartyAssemblyRepository`. So a new provider DLL only needs to be deployed next to the host (Service/Designer) — no central registration list.

### Other notes
- `PAT.CRM.*` and `ICRM*`/`HDA*`/`WSC4*` are the CRM / help-desk side (BrainBusiness CRM); `Http/` and `Components/Sdk4me` are standalone supporting code.
- `PAT.WorkFlow.MyApplication` (+ `.Design`) is the template/skeleton for a new provider — copy it as a starting point.
- Folder/project casing is inconsistent (`PAT.WorkFlow.*` vs `PAT.Workflow.*`); on Windows this is harmless, but match the existing spelling in references.
- Scratch/leftover files at the root (`analysis_temp.py`, `temp_memorydata_refs.txt`, `UpgradeLog.htm`, `*_wpftmp.vbproj`, `TestResults/`) are not part of the product; ignore them.
- Documentation is sparse: `Documentation/Architecture` and `Documentation/Installation` contain old Word/text drafts only.

## Controllo versione
- Il progetto usa TFVC (TFS). Non eseguire mai comandi `tf` (check-in, undo, shelve, ecc.).
- Non creare repository Git.
- Check-in e revisione delle modifiche li gestisco io da Visual Studio.
- Non aggiungere mai commenti al codice, di nessun tipo. I commenti scritti da me vanno lasciati dove sono.
- Le build le faccio io da Visual Studio, quindi non perdere tempo a farle tu, quando hai fatto dimmi che hai fatto.
- Dimmi sempre quando aggiungi o rimuovi un file così io posso aggiungerlo o rimuoverlo da Source Control.

## Modifiche al codice
- Modifica, non refactoring: cambia solo quello che serve. Non riformattare, non "abbellire" e non ristrutturare il codice esistente.
- Il codice scritto da altri sviluppatori (già sul server) non va toccato, salvo che sia indispensabile e dopo avermelo chiesto. Il codice aggiunto da noi invece si può sistemare.
- Mantieni invariati spazi, tab, a capo ed encoding dei file esistenti: niente differenze di sole spaziature nel changeset.
- Prima di scrivere codice nuovo cerca se esiste già un meccanismo o una funzione da riusare. Niente duplicazioni.
- Niente valori hardcoded (GUID, nomi di entità, codici): usa le costanti esistenti o aggiungile nella classe di costanti adatta.
- Importa e referenzia il minimo indispensabile.
- Se fai modifiche, alla fine della risposta mostrami "File modificati:" e l'elenco dei file modificati, "File aggiunti:" e l'elenco dei file aggiunti, "File cancellati:" e l'elenco dei file cancellati (senza spiegare il perché, al massimo te lo chiederò io se ne ho bisogno)
- Se aggiungi/rimuovi file (e se riesci) aggiungili/rimuovili anche da Source Code

## Gestione errori e sicurezza
- Niente catch silenziosi: ogni errore va loggato in modo riconducibile (es. con un ErrorID nel log e nel messaggio).
- Non restituire al client `ex.Message` o dettagli interni.
- Niente credenziali, token o dati sensibili in chiaro nel codice o nelle configurazioni.

## Comunicazione
- Rispondi in italiano.
- Se richiesto, salva i file in .claude\ClaudeDump