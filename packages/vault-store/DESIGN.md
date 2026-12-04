# Vault store design

The store owns the SQLite transaction, encrypted state, immutable facts, authenticated blob
chunks and snapshot publication. Its callers supply validated commands and deterministic
projection reducers. Application authorization, job lifecycle and events belong to
`server-runtime`.

The format, checkpoint trust boundary and backup and recovery procedures are documented in
the repository architecture. [Vault and recovery](../../docs/architecture/vault-and-recovery.md)
