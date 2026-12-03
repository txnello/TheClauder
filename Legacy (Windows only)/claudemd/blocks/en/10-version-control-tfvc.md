## Version control
- The project uses TFVC (TFS). Never run `tf` commands that change the code or the server state (check-in, undo, shelve, etc.); only read-only checks such as tf status, tf reconcile /preview and tf diff, nothing else.
- Do not create Git repositories.
- I handle check-in and review of changes myself from Visual Studio.
- Never add code comments of any kind. Comments I wrote must stay where they are.
- I run the builds myself from Visual Studio, so don't spend time building; when you are done, just tell me what you did.
- Always tell me when you add or remove a file so I can add it to or remove it from Source Control.
