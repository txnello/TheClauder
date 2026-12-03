## Error handling and security
- No silent catches: every error must be logged in a traceable way (e.g. with an ErrorID in the log and in the message).
- Never return `ex.Message` or internal details to the client.
- No credentials, tokens or sensitive data in clear text in code or configuration.
- Always validate input coming from outside (users, files, services).
