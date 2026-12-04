# Encrypted projection adapters

Adapters convert verified vault records into pure clinical facts, enforce header/actor/subject
consistency, reduce them and declare keyed exact indexes. They do not authenticate HTTP sessions
or publish events. Clinical services own those boundaries. No web package imports this package.

Patient state retains a canonical CPF and an authenticated revision token. It has one unique
CPF claim and a nonunique patient-kind token. Record-access evidence uses separate streams and
nonunique patient-audit tokens; it cannot advance or replace demographics.

Failure cases before implementation: non-UUID Better Auth IDs rejected; forged payload actor;
patient header/data mismatch; duplicate CPF; stale/no-op correction; viewer writes; an audit
stream overwrites a patient; replay duplicates facts; clean rebuild changes the canonical view;
patient name/CPF/notes/actor leaks into DB, WAL or SHM; unknown clinical fact is silently skipped.

Patient search reads matching projections inside one verified SQLite snapshot. Name normalization,
CPF/phone matching and stable pagination happen in request-local memory, never a persistent FTS
index or a retained cache. Each query sees fresh revisions, including another writer's commits.
Closing or corrupting the vault refuses the next query rather than serving old or empty results.
Numeric/formatted queries match CPF/phone; mixed text is not stripped into accidental digit matches.
Search is linear in the patient projection set; no representative-scale latency is claimed.
JavaScript strings returned to callers cannot be promised secure erasure.

This is patient-first storage/domain integration, not a passed real-auth API/UI vertical slice.
Authentication, unlock lifecycle, search/read audit and browser/log scans remain the next gates.

Longitudinal queries require a patient ID. The consolidated context reads one SQLite
snapshot. Lab and vital timelines use observation time, with stable ordering for equal times.
Record serum creatinine with analyte `creatinine` and an explicit unit. The projection
preserves the measured value and unit. Active allergies and medications come from the current
structured safety records. Transcript queries also require an encounter ID and show the latest
revision for each turn. Rebuilds replay the original facts and revisions.
