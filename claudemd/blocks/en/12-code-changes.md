## Code changes
- Change, don't refactor: touch only what is needed. Do not reformat, "prettify" or restructure existing code.
- Code written by other developers (already on the server) must not be touched unless essential and only after asking me. Code we added ourselves can be tidied up.
- Keep spaces, tabs, line endings and encoding of existing files unchanged: no whitespace-only differences in the changeset.
- Before writing new code, look for an existing mechanism or function to reuse. No duplication.
- No hardcoded values (GUIDs, entity names, codes): use existing constants or add them to the appropriate constants class.
- Import and reference the bare minimum.
- If you make changes, at the end of your reply show me "Modified files:" with the list of modified files, "Added files:" with the list of added files, "Deleted files:" with the list of deleted files (without explaining why; I'll ask if I need it)
- If you add/remove files (and if you can) add/remove them from Source Control too
