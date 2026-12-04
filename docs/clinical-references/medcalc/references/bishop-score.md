# Bishop Score

Last documentation review: 2026-11-21

Status: code-backed implementation summary. This is not a claim of independent clinical validation.

## Implemented Source

- Bishop EH, "Pelvic Scoring for Elective Induction", Obstetrics & Gynecology, 1964.
- ACOG Clinical Practice Guideline No. 9, "Cervical Ripening in Pregnancy", July 2025, as current guideline context only.
- EBSERH/Maternidade-Escola Assis Chateaubriand, protocol PRO.UOBT-MEAC.032 V7, issued 2025-12-17, for current Brazilian institutional context.
- ANS, *Parto Adequado: estratégias de qualificação da jornada da gestante*, 2023, for an additional Brazilian pathway.

## Current Code-Backed Scoring

| Domain | Current code scoring |
| --- | --- |
| Dilation | 0 cm or <1 cm = 0; 1-2 cm = 1; 3-4 cm = 2; >=5 cm = 3 |
| Effacement | <40% = 0; 40-59% = 1; 60-79% = 2; >=80% = 3 |
| Station | -3 = 0; -2 = 1; -1 or 0 = 2; +1 or +2 = 3 |
| Consistency | firm = 0; medium = 1; soft = 2 |
| Position | posterior = 0; midposition = 1; anterior = 2 |

Total range is 0–13. Figure 1 on p. 267 lists discrete dilation and effacement categories. Extending these to continuous measurements between printed ranges is an application decision.

The UI starts blank for all five components and only builds a clinical input after explicit dilation, effacement, station, consistency, and position values are entered.

## Current Interpretation

- ≤6: group for which NICE offers cervical ripening when induction is indicated.
- 7: above the NICE method-selection cutoff and below 8. The app presents 7 separately.
- ≥8: cervix generally ready to dilate under the NICE definition.

The application uses three display bands and does not turn it into an induction order. Current guidance uses different operational cutoffs: NICE uses Bishop ≤6 when selecting a cervical-ripening method and >6 for amniotomy/oxytocin pathways; the 2025 EBSERH/MEAC protocol calls a score <7 unfavorable and >7 favorable (leaving exactly 7 unspecified in its text). The ANS Parto Adequado pathway uses ≥6 as a favorable branch. EBSERH/MEAC also describes the station category “0 ou abaixo” as 3 points, whereas this module keeps the original −1/0 = 2 and +1/+2 = 3 table. These differences are shown in the calculator note and must be resolved by the treating service's protocol, not by the score alone.

## Whitebook inventory coverage

- `Índice de Bishop`: covered by this module and searchable through metadata tags `índice de bishop` and `escore de bishop`.

## Implementation Files

- Calculation, interpretation, result bands, and proofs in [Bishop.lean](../../../../formal/medcalc-lean/MedCalc/Calculators/Bishop.lean).
- Schema: [schema.ts](../../../../packages/medcalc-core/src/apps/obstetrics-fetal/bishop-score/schema.ts)
- Metadata: [metadata.ts](../../../../packages/medcalc-core/src/apps/obstetrics-fetal/bishop-score/metadata.ts)
- Fixtures/tests: [fixtures.ts](../../../../packages/medcalc-core/src/apps/obstetrics-fetal/bishop-score/fixtures.ts), [reference fixtures](../../../../packages/medcalc-core/test/reference-fixtures.test.ts)

## Assumptions

- The calculator assumes a term induction context but does not decide whether induction is indicated.
- Cervical findings are expected to come from a clinician-performed exam.

## Limitations And Non-Goals

- The app does not model parity, membrane status, fetal presentation, uterine scar, fetal status, contraindications, or induction method selection.
- ACOG 2025 is cited for current cervical-ripening context; it is not treated as validation evidence for this implementation.

## Known Gaps

- The original table and the implementation agree on the 0–13 domains and thresholds. The original table assigns 3 points to +1 or +2; the schema intentionally rejects +3 because it is outside that published table.
- The -2 station option is a distinct 1-point original category and is exposed in the UI and boundary tests.
- Guideline cutoffs and table variants are intentionally not collapsed into the score formula: NICE (≤6), EBSERH/MEAC (<7 versus >7, plus the station wording), and ANS (≥6 pathway) differ. The module reports the five original component scores and its descriptive display bands and a contextual warning.

## Source Links

- Original article citation page: https://journals.lww.com/greenjournal/Citation/1964/08000/Pelvic_Scoring_for_Elective_Induction.18.aspx
- PubMed record for the original article: https://pubmed.ncbi.nlm.nih.gov/14199536/
- ACOG Clinical Practice Guideline No. 9: https://www.acog.org/clinical/clinical-guidance/clinical-practice-guideline/articles/2025/06/cervical-ripening-in-pregnancy
- EBSERH/MEAC PRO.UOBT-MEAC.032 V7 (17 Dec 2025): https://www.gov.br/ebserh/pt-br/hospitais-universitarios/regiao-nordeste/ch-ufc/acesso-a-informacao/protocolos-e-pops/protocolos-meac/maternidade-escola-assis-chateaubriand/obstetricia/pro-med-obs-017-v6-inducao-do-trabalho-de-parto-com-feto-vivo.pdf/%40%40download/file/1000
- NICE NG207 induction recommendations: https://www.nice.org.uk/guidance/ng207/chapter/Recommendations
- ANS Parto Adequado pathway (2023): https://www.gov.br/ans/pt-br/assuntos/noticias/sobre-ans/ans-divulga-relatorio-sobre-parto-adequado/Parto_Adequado_Estratgias_de_Qualificao_da_Jornada_da_Gestante_r14.pdf/%40%40download/file
