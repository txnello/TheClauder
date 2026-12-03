## Database
- Update scripts must be re-runnable (`IF NOT EXISTS`, etc.).
- Do not modify update scripts that have already been released: add a new one.
- Never `DROP`, `TRUNCATE` or `DELETE` without `WHERE` without my confirmation.
- Always use parameterized queries: no SQL built by string concatenation.
- Write SQL scripts in the chat and leave it to me to put them in files.
