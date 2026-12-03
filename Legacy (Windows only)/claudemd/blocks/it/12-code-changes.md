## Modifiche al codice
- Modifica, non refactoring: cambia solo quello che serve. Non riformattare, non "abbellire" e non ristrutturare il codice esistente.
- Il codice scritto da altri sviluppatori (già sul server) non va toccato, salvo che sia indispensabile e dopo avermelo chiesto. Il codice aggiunto da noi invece si può sistemare.
- Mantieni invariati spazi, tab, a capo ed encoding dei file esistenti: niente differenze di sole spaziature nel changeset.
- Prima di scrivere codice nuovo cerca se esiste già un meccanismo o una funzione da riusare. Niente duplicazioni.
- Niente valori hardcoded (GUID, nomi di entità, codici): usa le costanti esistenti o aggiungile nella classe di costanti adatta.
- Importa e referenzia il minimo indispensabile.
- Se fai modifiche, alla fine della risposta mostrami "File modificati:" e l'elenco dei file modificati, "File aggiunti:" e l'elenco dei file aggiunti, "File cancellati:" e l'elenco dei file cancellati (senza spiegare il perché, al massimo te lo chiederò io se ne ho bisogno)
- Se aggiungi/rimuovi file (e se riesci) aggiungili/rimuovili anche da Source Code
