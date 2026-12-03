# Native clinical facts: patient-first gate

This package is pure: contracts, validation, permissions and deterministic reducers. It never
opens storage, reads a clock, generates identifiers or publishes events. Storage verification
precedes conversion into the logical fact model; Effect services remain the authorization and
post-commit event boundary. No HTTP handler accepts an actor or raw fact from a client.

## Patient shape

Public Effect schemas in contracts/native-patient define actor snapshots, revision tokens,
registration/correction inputs and the patient read model. Input CPF normalization reuses the
existing validated contract. Persisted demographics must already be canonical. A revision token
binds fact ID, authenticated fact hash and monotonic stream version, not a wall-clock timestamp.

Native facts are PatientRegistered.v1 and PatientDemographicsCorrected.v1. Corrections require
a reason and exact superseded revision. The reducer preserves initial identity/creation time,
refuses no-ops and returns a fresh state. Logical metadata comes from the verified vault header
and encrypted content; it is not another mutable source of truth.

RecordAccessed.v1 is a separate immutable audit stream under the same patient key. It never
updates the demographics stream or publishes a patient-change notification. Search audit requires
the system scope/auth lifecycle work before the real patient API/UI gate.

## Failure cases before implementation

- Invalid CPF, noncanonical persisted CPF, unsupported fact/version or extra payload fields.
- Viewer/unknown role performs registration/correction, or forged actor is accepted by adapters.
- Opaque Better Auth user IDs are incorrectly rejected for not being UUIDs.
- Registration overwrites an existing state; correction starts a missing patient.
- Correction crosses patient/stream/encounter scope, omits its reason, targets an old revision,
  skips a version, repeats a fact or makes no actual demographic change.
- Replay depends on current time, mutates prior state, loses fields or differs from incremental use.
- Read audit overwrites demographics, accepts clinical payloads, or requires write permission.
- Stored fact/header/actor/subject mismatches survive conversion to a clinical fact.

## Sequence dependency

Patient contracts and reducers are first. Remaining domains are added after the first complete
patient vertical slice, as directed by the migration specification. Therefore phase 4 is tracked
per domain and is not marked globally complete from patient-only tests. Real patient API/UI proof
requires the minimal phase-6 vault unlock and encrypted Better Auth integration; do not substitute
a test administrator, plaintext auth database or a permanent Node bridge for that gate.
