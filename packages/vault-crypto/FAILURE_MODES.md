# Vault crypto failure modes and acceptance

Written before implementation. This is cryptographic format validation, not clinical parity.

- A modified nonce/tag/ciphertext/AAD/key version, wrong key or unknown format is accepted.
- Malformed/noncanonical base64, extra fields, huge ciphertext or hostile KDF parameters allocate
  unbounded resources before rejection.
- Unicode, field order or floating-point serialization changes a signed digest.
- Different key purposes, vaults or patient scopes derive identical keys or allow key substitution.
- Recovery stores a passphrase/hash-equivalent unlocking secret in cleartext or rewrites facts.
- Calibration drops below RFC 9106 memory/time floors or accepts attacker-controlled maxima.
- A signature accepts a changed message, another device key, a truncated signature or a wrong type.
- A nonce repeats across retries; a key rotation loses access to explicitly retained old versions.
- The primitive disagrees with RFC/NIST vectors or an independent WebCrypto implementation.

Positive tests pair with wrong-key/bit-flip/scope-swap/parameter/signature negative controls.
Property checks iterate every encrypted byte and independently compare canonical output.
Argon2id uses Bun's `node:crypto` implementation, not `Bun.password` (which chooses its own salt),
not a stored password verifier and not an added native module. KDF output is never persisted.
