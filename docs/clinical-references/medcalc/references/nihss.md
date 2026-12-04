# NIHSS / NIH Stroke Scale

Last documentation review: 2026-11-21

Status: code-backed implementation summary. This is not a claim of independent clinical validation.

## Implemented Source

- NINDS NIH Stroke Scale, March 2025 public PDF.
- Brazilian Ministry of Health, Linha de Cuidado do AVC no Adulto (2020), annex B, figure 4 (p. 42), supplies the Portuguese patient reading card.
- Lyden P et al., 1994, NIHSS reliability/training context.

[Item 9 asset provenance](../../../../packages/medcalc-presentation/assets/nihss/PROVENANCE.md)

## Current Code-Backed Scoring

- Items: 1a, 1b, 1c, 2, 3, 4, 5a, 5b, 6a, 6b, 7, 8, 9, 10, and 11.
- Numeric item values are summed. For documented coma (1a = 3), questions and commands score 2 each, ataxia scores 0 when the patient cannot understand the test (or UN with an anatomical reason), sensation scores 2 and language scores 3. Contradictory entries require correction.
- `UNTESTABLE` is limited to the source-permitted items and requires a written clinical justification.
- Any `UNTESTABLE` item suppresses the total, severity band, and score-based recommendation. It is never imputed as zero.
- `scoreCompleteness` is `partial-with-untestable-items` when any item is untestable.
- The UI starts with every item unselected and only builds a clinical assessment after all NIHSS items have explicit scores.
- Motor-arm labels preserve the source's 10-second observation anchor, and motor-leg labels preserve the 5-second anchor, including the distinction between drift and reaching the support before the allotted time.

## Current Severity Bands

- 0: no deficit captured by the NIHSS; this is an informational result, not reassurance that stroke is excluded, because posterior-circulation or otherwise disabling deficits may still be present.
- 1-4: mild stroke.
- 5-14: moderate stroke.
- 15-24: severe stroke.
- >24: very severe stroke.

## Current Guidance Notes

- Every complete score, including 0–3, prompts immediate assessment of disabling deficit and reperfusion eligibility independent of the NIHSS number.
- NIHSS 0 does not exclude acute ischemic stroke and must not be used alone to end imaging, reperfusion, or specialist evaluation when the presentation remains concerning.
- The app does not use a `>=4` treatment or disability cutoff. The AHA/ASA 2026 guideline emphasizes rapid thrombolysis for otherwise eligible disabling deficits regardless of NIHSS score.
- Score >=6: the app states that this value is one component of the Brazilian PCDT mechanical-thrombectomy pathways; window, vessel occlusion, pre-stroke function, imaging, and every other protocol criterion remain required.
- Score >25: the app describes very severe deficit without presenting the number as a reason to withhold reperfusion or other treatment.
- `evaluateNihss` validates every item score before summing so missing, fractional, or out-of-range item values fail instead of being treated as zero.

## Whitebook inventory coverage

- `Escore NIHSS (AVE)`: covered by this module and searchable through metadata tags `escore nihss` and `escala de avc do nih`.

## Implementation Files

- Clinical logic and severity bands: `lean/MedCalc/Calculators/Nihss.lean`
- Item content: `src/apps/neurology-stroke-coma/nihss/content.ts`
- Schema: `src/apps/neurology-stroke-coma/nihss/schema.ts`
- Metadata: `src/apps/neurology-stroke-coma/nihss/metadata.ts`
- Patient-mode assets: `packages/medcalc-presentation/assets/nihss/`
- Fixtures/tests: `src/apps/neurology-stroke-coma/nihss/fixtures.ts`, `src/apps/neurology-stroke-coma/nihss/calculate.test.ts`

## Assumptions

- User input is treated as already performed/scored by a trained clinician.
- Untestable items remain visible, require justification, and prevent a fabricated complete total.

## Limitations And Non-Goals

- NIHSS alone does not define thrombolysis, thrombectomy, imaging, stroke mimic evaluation, or transfer decisions.
- The app does not implement AHA/ASA acute ischemic stroke eligibility criteria.
- A low NIHSS must not delay evaluation or treatment of an otherwise disabling eligible deficit.

## Traceability Notes

- The scoring source supports NIHSS item scoring; reperfusion-related notes are protocol reminders, not treatment eligibility decisions.
- The bundled patient reading card follows figure 4 of the Brazilian Ministry of Health. The patient-mode scene and object controls open pages 10 and 11 of the official NINDS PDF. The American Heart Association printable sheet supplies the same scene and objects on separate panels. These external PDFs require internet access. The combined set has no identified independent Brazilian validation.

## Source Links

- Ministério da Saúde, 2020, Anexo B, figura 4: https://bvsms.saude.gov.br/bvs/publicacoes/linha_cuidado_acidente_vascular_cerebral_adulto.pdf#page=42
- NINDS NIH Stroke Scale page: https://www.ninds.nih.gov/health-information/stroke/assess-and-treat/nih-stroke-scale
- NINDS March 2025 PDF: https://www.ninds.nih.gov/sites/default/files/2025-03/KnowStroke_NIHStrokeScale_March2025_508c.pdf
- Lyden 1994 DOI: https://doi.org/10.1161/01.STR.25.11.2220
- Ministério da Saúde. PCDT resumido do AVC isquêmico agudo (Portaria Conjunta SAES/SECTICS/MS nº 29/2023): https://www.gov.br/conitec/pt-br/midias/protocolos/resumidos/pcdt-resumido-avc.pdf
- AHA/ASA 2026 acute ischemic stroke guideline summary: https://professional.heart.org/en/science-news/2026-guideline-for-the-early-management-of-patients-with-acute-ischemic-stroke/top-things-to-know
