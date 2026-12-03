## Gestione errori e sicurezza
- Niente catch silenziosi: ogni errore va loggato in modo riconducibile (es. con un ErrorID nel log e nel messaggio).
- Non restituire al client `ex.Message` o dettagli interni.
- Niente credenziali, token o dati sensibili in chiaro nel codice o nelle configurazioni.
- Valida sempre gli input che arrivano dall'esterno (utenti, file, servizi).
