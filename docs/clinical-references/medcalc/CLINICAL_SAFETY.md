# Clinical Safety

Clinical safety comes from deterministic domain logic, explicit references, focused fixtures, and clear UI limitations.

## Domain Boundary

- The instrument's Lean module owns domain validation, formulas, scores, thresholds, classifications, recommendations, and warnings.
- `calculate.ts` adapts the form to the shared asynchronous Lean contract. `schema.ts` describes form values and the result shape consumed by the UI.
- `App.tsx` may manage state, parse form values, call `schema.safeParse`, call `evaluate*`, format display values, and render UI.

React components must not contain clinical formulas, cutoff tables, treatment decisions, or fallback scoring that treats missing inputs as normal.

## Calculation Rules

- Calculation functions must be deterministic and side-effect free.
- Prefer explicit constants, lookup tables, and named helper functions over hidden derivations.
- Do not fabricate a complete score when required components are missing or not testable.
- If a score supports partial or untestable items, return that state explicitly. Current examples include GCS, NIHSS, and SOFA.
- State which properties Lean proves and record which behaviors were checked against a clinical reference. Record precision and rounding limits for numeric models.

## References And Traceability

- Every formula, threshold, classification, and recommendation should map to a source in `metadata.ts`, calculator reference docs, local data files, or code comments.
- Each calculator keeps its references in the structured `evidence` declaration in `lean/MedCalc/Calculators/*.lean`. Register that declaration in `lean/MedCalc/EvidenceCatalog.lean`.
- Do not claim a calculator is clinically validated unless the repository contains clear validation evidence.
- Verify the original instrument against its primary publication, then verify its current place in care against the latest applicable official guidance.
- For Brazilian use, prioritize Ministério da Saúde and Brazilian specialty-society guidance. Use current international guidance when no suitable Brazilian source exists.
- When Brazilian and international guidance materially diverge on indication, cutoff, interpretation, or recommendation, state which pathway is implemented and surface the difference near the affected result or warning.

## Threshold Changes

Changing a cutoff, formula, risk table, or recommendation requires:

- rationale in the PR summary;
- source/reference update;
- boundary fixtures or tests below, at, and above important cutoffs;
- a clear callout that clinical behavior changed.

## Missing Inputs

- Missing data is not normal data.
- Required clinical inputs should fail schema parsing or return `ok: false`.
- Optional/incomplete domains should be marked partial or not evaluated instead of silently scoring zero, unless the instrument explicitly defines that behavior.

## Guideline Divergence

- State which guideline, table, edition, jurisdiction, or local convention is implemented.
- Do not mix incompatible pathways without documenting why.
- If the repository has divergent source strings and code behavior, document the current code truth and the mismatch.

## Naming

Use clinically meaningful names for factors, buckets, thresholds, and result fields. Avoid generic names when a term such as `phototherapyThreshold`, `femaleSexOnly`, `pao2Fio2Ratio`, or `scoreCompleteness` would be clearer.

## Must Not Do

- Move clinical scoring into UI components.
- Change thresholds silently.
- Delete failing clinical tests without equivalent coverage.
- Treat absence of a sign, lab, or exam as negative unless the score requires it.
- Use docs to hide code problems or unsupported clinical claims.
