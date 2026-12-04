# Clinical References

Each instrument's scientific evidence and public documentation live beside its implementation in `formal/medcalc-lean/MedCalc/Calculators/<Instrument>.lean` and are registered in `formal/medcalc-lean/MedCalc/EvidenceCatalog.lean`. This folder retains source material and implementation notes.

## One Editable Instrument Module

Add or change the instrument's `evidence : ScientificEvidence` value when introducing a formula, coefficient, domain restriction, classification or recommendation. The shared types are in `formal/medcalc-lean/MedCalc/Types.lean`.

A source records a citation, URL, edition/version and an optional preserved artifact (`path` and SHA-256). A claim records the rule, its source passages, fully qualified implementation declarations, associated theorems and the limits of its source review. Keep `descriptor.references` equal to the non-internal clinical bibliography (`evidence.bibliographicReferences`) as an independent array so runtime descriptors stay decoupled from `evidence`; `CheckAxioms.lean` enforces exact equality, checks 1-to-1 parity with `MedCalc.Catalog.allCalculators`, and rejects internal repository Markdown notes in `references[]` or `.sourceVerified` claims.

Author each public view in `evidence.publicDocs`. Use the exact public `toolId` for a suite destination and omit it for a standalone calculator. Use `.evidence` to link a public citation to its bibliography entry, with overrides for the displayed citation or reviewed URL when needed. Use `.publicContext` for sources cited only by the public view. Technical check dates and notes belong to each public citation. Use the document's local source IDs in its discrepancies.

Do not create a second Markdown dossier for every calculator. Keep a separate note only when it adds useful context that does not belong in the module, or preserves an earlier documentary record.

## Source Review States

| Lean state | Meaning |
| --- | --- |
| `.sourceVerified` | The cited source passage was accessed and compared with this rule. Record the exact locator and the checked scope in `notes`. This is not a clinical certification. |
| `.repositoryDocumented` | The repository contains a documentary basis, but the original source has not been independently confirmed for this claim. |
| `.unverified` | Support is missing, inaccessible or unresolved; explain the specific gap. |
| `.projectDecision` | The rule is an explicit implementation choice, with its rationale. Do not attribute it to a clinical source. |

These states describe source review. Lean proof coverage remains separate. A citation that supports an equation does not automatically support its use in a different population or a treatment recommendation.

## Guideline Details

- Prefer stable guideline pages, DOI links, PubMed pages, or local PDFs already stored under `docs/references/pdfs/`.
- Record every local PDF in `docs/references/pdfs/PROVENANCE.md`, including public source URL, source type, calculator, access date, and uncertainty.
- If a source has jurisdiction-specific meaning, state it, for example AAP 2022, SBP 2021, ESC 2020/2024, or ACOG Committee Opinion No. 700.
- If a reference is stale, uncertain, superseded, or not traceable to current code, say so directly instead of treating it as implemented.
- Download PDFs only from public, legal official/guideline/journal/government sources. For paywalled sources, cite the DOI, PubMed, or journal page instead.
- Preserve section, page, table, equation or recommendation identifiers. Do not infer them from a title or abstract.
- Preserve the source's own distinction between recommendation strength and certainty of evidence. Do not invent a grade when none is given.
- A preserved internal Markdown note under `docs/references/` identifies that note's bytes, not the original publication. Keep its `url` empty (relying on its `artifact` path and SHA-256 instead of commit-pinned URLs), label internal records explicitly, link them only when a claim cites them, and keep the original publication's review state separate. Internal Markdown notes are omitted from public `references[]` and rendered in their own section of the generated evidence HTML.

## Calculator directories in preserved notes

| Preserved note | Former category under `src/apps/` | Current category |
| --- | --- | --- |
| [Bishop](bishop-score.md) | `obstetrics` | `obstetrics-fetal` |
| [RSI](doses-para-sequencia-rapida-de-iot.md) | `critical-care` | `perioperative-anesthesia` |
| [Phenytoin](nivel-serico-total-de-fenitoina.md) | `internal-medicine` | `pharmacology-dosing-conversions` |
| [R-ISS](prognostico-no-mieloma-multiplo-r-iss.md) | `internal-medicine` | `oncology-hematology` |
| [RoPE](risco-de-embolia-paradoxal-rope.md) | `internal-medicine` | `neurology-stroke-coma` |
| [SOFA](sofa.md) | `critical-care` | `critical-care-sepsis` |
| [Trauma imaging](trauma-imaging-rules.md) | `emergency-medicine` | `emergency-trauma` |

SOFA interpretation lives in `formal/medcalc-lean/MedCalc/Calculators/Sofa.lean`.

## Build and Documentation

`bun run lean:verify` compiles the native Lean engine (`medcalc_native`) and runs `medcalc_check_axioms`. It also resolves the evidence's declaration links, checks that claimed theorems are real theorems, and exports their statements from the compiled Lean environment. Preserved source artifacts are checked against their SHA-256.

The build generates scientific evidence HTML and one public documentation JSON file per category in `packages/medcalc-core/lean-engine/`. The `app.json` manifest names each file by its content hash, and the server serves these static files alongside the web app. The native API exposes the structured evidence in `GET /api/medcalc/calculators/{id}` and the catalog, with fields described in OpenAPI. All Web, Electron, and Android calculator evaluations run on the native Lean engine on the server (no browser Wasm or offline cache).

Generated files under `packages/medcalc-core/lean-engine/` are produced by `bun run lean:verify` and verified by `bun run lean:verify -- --check-only`; do not hand-edit them. `formal/medcalc-lean/.lake/` is an untracked build cache. Source identity checks, valid declaration links and successful proofs do not establish that a natural-language source was interpreted correctly.

## Updating a Source or Rule

Read the exact source passage, identify the affected rules and update their evidence in the same module. Have the interpretation checked against the source rather than only against another agent's summary. Keep unresolved differences explicit. A new source edition does not automatically change a clinical rule, and a changed artifact hash alone does not show a clinical change.

When a clinical rule changes, follow the project's clinical versioning and release review requirements. The build should use fixed source material; consulting newer guidelines is a source-update task, not a network dependency of every compilation.
