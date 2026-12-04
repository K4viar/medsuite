# MedCalc Gestacional

Last documentation review: 2026-11-21

Status: audited dating/EDD implementation. Brazilian guidance is the product-priority source; ACOG CO 700 supplies the explicit DUM/USG discrepancy table.

## Source hierarchy

1. FEBRASGO, Protocolo de Obstetrícia nº 43, "Ultrassonografia obstétrica do terceiro trimestre", Femina 2025.
2. [ACOG Committee Opinion No. 700, Methods for Estimating the Due Date](https://pubmed.ncbi.nlm.nih.gov/28426621/), 2017, reaffirmed 2025.
3. Ministério da Saúde, nota metodológica C3 — cuidado na gestação e puerpério, 2025.

The FEBRASGO protocol states that DUM is used only until an ultrasound biometric reference is available; dating is ideally established by CRL at 7w0d-13w6d, preferably with the earliest examination. Once ultrasound dating has been established, later examinations assess growth and must not repeatedly recalculate gestational age. ACOG CO 700 is consistent with preserving an established EDD and provides the exact discrepancy thresholds implemented here.

## Runtime contract

The UI requires an explicit calculation basis:

- `DUM`: requires DUM and ignores stale USG/manual fields.
- `USG`: requires examination date plus complete reported GA. DUM is optional and used only for reconciliation.
- `IG_MANUAL`: requires complete current GA and ignores stale dated fields.

The form calls `evaluateGestCalc` asynchronously. `lean/MedCalc/Calculators/GestCalc.lean` validates the civil dates, calculates the result and projection, and resolves the dating decision for both the PWA and API. Every request supplies the civil `referenceDate`. The optional `projectionDate` projects the selected result.

Rules:

- DUM GA is the civil-day difference between DUM and the reference date; DPP is DUM + 280 civil days.
- USG GA is the reported GA on the examination date plus elapsed civil days; DPP is the date on which GA reaches 280 days.
- Manual GA is the explicitly informed GA on the reference date.
- ISO civil dates are validated before calculation. Future DUM/USG dates, nonexistent dates, partial GA, and explicit `0w0d` USG/manual observations are rejected.
- Calculations use civil dates rather than elapsed milliseconds, preventing UTC/DST day drift.
- The operational ceiling is 45w6d so an extreme input is not silently normalized. Results at or beyond 42w0d receive a high-severity, urgent review warning; the 2025 Ministry of Health monitoring specification uses 294 days/42 weeks as its maximum gestational duration.
- The simulator accepts today/future dates only and refuses projections beyond 45w6d.

## DUM/USG reconciliation

Redating requires a difference strictly above the applicable cutoff. ACOG Committee Opinion 700, Table 1, bases the row on the age by reliable DUM on the examination date. The reported ultrasound age determines the difference between estimates. A comparison with a DUM after the examination date is invalid.

| GA by DUM on the first USG date | Redating difference |
| --- | ---: |
| up to 8w6d | >5 days |
| 9w0d-13w6d | >7 days |
| 14w0d-15w6d | >7 days |
| 16w0d-21w6d | >10 days |
| 22w0d-27w6d | >14 days |
| 28w0d or later | >21 days |

Additional safeguards:

- Concordant DUM/USG estimates retain DUM in this comparison workflow.
- A discrepant first USG before 28w0d may select the USG estimate under the ACOG table.
- A discrepant first USG at/after 28w0d may select USG only with an explicit warning that third-trimester dating is least reliable and requires review of the complete clinical picture and growth surveillance.
- A later scan, or a scan whose order is unknown, never automatically redefines the DPP. With DUM present, the comparison retains DUM and requests review of the earliest scan/documented DPP.
- If USG is the only calculable estimate but is not confirmed as the first scan, the estimate remains visible only with a clinical-review warning and must not replace a previously documented DPP.

## Scope limits

- The module consumes the GA reported by the ultrasound examination; it does not infer first-trimester GA from raw CRL or later GA from raw component measurements.
- The model does not currently accept a separately documented prior EDD. For a subsequent scan, the clinician must recover the earliest examination/established EDD rather than treat the displayed DUM fallback as a new definitive date.
- The inactive prenatal-schedule and delivery-condition files in the module are not part of this audited runtime and must not be reintroduced without their own source audit.

## Source links

- FEBRASGO Femina 2025 protocol (official PDF): https://docs.bvsalud.org/biblioref/2025/09/1619912/femina-2025-536-831-835.pdf
- ACOG CO 700 (official): https://www.acog.org/clinical/clinical-guidance/committee-opinion/articles/2017/05/methods-for-estimating-the-due-date
- ACOG CO 700 journal page: https://journals.lww.com/greenjournal/fulltext/2017/05000/committee_opinion_no_700__methods_for_estimating.50.aspx
- Ministério da Saúde C3 note (2025): https://www.gov.br/saude/pt-br/composicao/saps/publicacoes/fichas-tecnicas/equipe-de-atencao-primaria-e-saude-da-familia/nota-metodologica-c3-cuidado-na-gestacao-e-puerperio
