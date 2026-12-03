## Database
- Gli script di update devono essere rieseguibili (`IF NOT EXISTS`, ecc.).
- Non modificare script di update già rilasciati: aggiungine uno nuovo.
- Mai `DROP`, `TRUNCATE` o `DELETE` senza `WHERE` senza la mia conferma.
- Usa sempre query parametrizzate: niente SQL costruito concatenando stringhe.
- Scrivi gli script SQL in chat e lascia a me l'inserimento nei file.
