# SOFA clássico (SOFA-1) / qSOFA

Last documentation review: 2026-07-27

Status: code-backed implementation summary. This is not a claim of independent clinical validation.

## Implemented Sources

- Vincent JL et al., original SOFA score, Intensive Care Medicine 1996.
- Singer M et al., Sepsis-3 definitions, JAMA 2016.
- [Lambden S et al., The SOFA score—development, utility and challenges of accurate assessment in clinical trials (2019)](https://doi.org/10.1186/s13054-019-2663-7).
- Ranzani OT et al., development and validation of SOFA-2, JAMA 2025.
- Moreno R et al., SOFA-2 methodological consensus statement, JAMA Network Open 2025.
- Prescott HC et al., Surviving Sepsis Campaign adult guidelines, Intensive Care Medicine 2026.
- Instituto Latino Americano de Sepse (ILAS), official adult sepsis protocol, reviewed in
  August 2018, and ILAS 2024 national report.

## Version Boundary: SOFA-1 Versus SOFA-2

This module implements the six-domain score published in 1996, now explicitly labeled **classic SOFA (SOFA-1)**. It does not calculate SOFA-2.

SOFA-2 was published in 2025 and modifies all six organ systems with new variables and revised thresholds. It can reclassify both domain and total scores, so SOFA-1 and SOFA-2 are not interchangeable labels and their rules must not be mixed. The SOFA-2 consensus statement says the Sepsis-3 sponsoring bodies should determine whether SOFA-2 supersedes SOFA-1; until that decision and a dedicated implementation, this calculator remains SOFA-1. The development article received a minor typographical correction in January 2026; this review used the corrected publication record.

## Current Code-Backed SOFA-1 Domains

SOFA-1 scores six systems from 0-4:

For every system, the UI instructs the user to enter the worst value observed during the 24-hour
assessment window. For the neurologic domain, it explicitly asks for the pre-sedation GCS when
available or a documented clinical estimate of the value without sedation when sedation interferes
with examination.

- Respiratory: PaO2/FiO2 ratio; scores 3-4 require respiratory support to be known and present. At ratios of 200 or higher the score is determined by the ratio alone. An unanswered support status remains unknown.
- Coagulation: platelets <150, <100, <50, <20.
- Hepatic: bilirubin >=1.2, >=2, >=6, >12.
- Hepatic source boundary for score 4 is bilirubin >12.0 mg/dL; exact 12.0 remains in the score-3 band.
- Cardiovascular: MAP and vasoactive/inotropic support and doses. Absence or presence of eligible agents must be confirmed explicitly; an unanswered status does not default to no use.
- Neurologic: Glasgow Coma Scale.
- Renal: creatinine (>5 for the highest creatinine tier) and/or urine output; the higher renal component is used.
- Renal source boundary for creatinine score 4 is >5.0 mg/dL; exact 5.0 remains in the score-3 band.

The total score is returned only when all six systems are evaluated:

- 0/6 systems: no result card, total, score band, or clinical interpretation is shown.
- 1-5/6 systems: available domain scores are shown as an incomplete assessment, with no subtotal, `/24` denominator, score band, or clinical interpretation.
- 6/6 systems: `totalScore` is returned in the 0-24 range and a contextual interpretation is available.

`evaluateSofa` validates the SOFA-1/qSOFA input schema before scoring, including FiO2 format, integer GCS, and plausible numeric bounds. The form adapter and cardiovascular scorer preserve the explicit vasoactive state and leave the domain unevaluated when it is unanswered or internally inconsistent. Missing domains are never imputed as normal by this app.

The previous local SOFA total-score bands were removed because they were not tied to a validated, source-specific interpretation table. A complete total is presented neutrally rather than mapped to locally invented severity classes.

## Current qSOFA Rules

qSOFA scores 0-3:

- Altered mental status.
- Respiratory rate >=22/min.
- Systolic blood pressure <=100 mmHg.

A score >=2 identifies the source-backed higher-risk cutoff, but qSOFA does not confirm or exclude sepsis and is not presented as a standalone preferred screening tool. All three criteria require an explicit Sim/Não answer in the UI; no score is displayed from the untouched or partially answered form.

The Surviving Sepsis Campaign 2026 recommends NEWS/NEWS2, MEWS, or SIRS over qSOFA when a single hospital screening tool is used for acutely ill adults. The app therefore describes qSOFA only as complementary risk stratification.

The official Brazilian ILAS protocol likewise states that qSOFA should not be used to screen
patients with suspected sepsis because its mortality discrimination comes with low sensitivity.
ILAS places qSOFA after a more sensitive triage step to identify patients at higher risk. Although
that clinical protocol was last reviewed in 2018, its screening position is aligned with the
current SSC 2026 recommendation. The ILAS 2024 national report documents ongoing SOFA use in
Brazilian sepsis care but does not resolve whether SOFA-2 should replace SOFA-1.

## Brazilian guidance gap

No current Brazilian national guideline was found that decides the SOFA-1 versus SOFA-2
transition or supersedes the last ILAS clinical protocol on qSOFA screening. The calculator keeps
the verifiable classic SOFA-1 and qSOFA formulas, labels them as adult tools, and tracks this
version-policy uncertainty as `GAP-SOFA-BR-CURRENT-VERSION`.

## Whitebook Inventory Coverage

- `Escore SOFA (Falência dos Órgãos)`: covered by the SOFA-1 mode and searchable through metadata tags `escore sofa` and `falência dos órgãos`.
- `Escore qSOFA (Quick sofa)`: covered by the qSOFA mode and searchable through metadata tags `escore qsofa` and `quick sofa`.

## Implementation Files

- Logic: `src/apps/critical-care/sofa/calculate.ts`
- Interpretation: `src/apps/critical-care/sofa/interpret.ts`
- Schema: `src/apps/critical-care/sofa/schema.ts`
- Metadata: `src/apps/critical-care/sofa/metadata.ts`
- Fixtures/tests: `src/apps/critical-care/sofa/fixtures.ts`, `src/apps/critical-care/sofa/calculate.test.ts`, `src/apps/critical-care/sofa/formState.test.ts`, `src/apps/critical-care/sofa/model.test.ts`

## Assumptions

- Missing SOFA-1 domains are not scored as normal.
- Vasoactive doses are interpreted as continuous infusions for at least 1 hour, consistent with the SOFA-1 source convention and current warning copy.
- Renal replacement therapy is not modeled as a direct input; if present, use an explicit institutional scoring strategy.

## Limitations And Non-Goals

- SOFA-1 and qSOFA do not confirm sepsis or prescribe treatment in this app.
- Both implemented modes are adult tools. Pediatric and obstetric adaptations are not calculated.
- The module does not implement SOFA-2 or silently combine SOFA-2 variables/thresholds with SOFA-1.
- The app does not implement infection-source evaluation, lactate, fluid, antibiotic, source-control, or ICU admission algorithms.
- If Sepsis-3 delta-SOFA behavior is added later, baseline handling must be implemented explicitly with boundary fixtures.

## Protected Behaviors

Focused fixtures and tests cover canonical SOFA-1 thresholds, incomplete-domain behavior, explicit vasoactive confirmation, absent-dose handling, 0/6 and 1-5/6 readiness states, complete 6/6 totals, explicit qSOFA answers, and the qSOFA >=2 cutoff.

## Source Links

- Vincent 1996 PubMed: https://pubmed.ncbi.nlm.nih.gov/8844239/
- Vincent 1996 DOI: https://doi.org/10.1007/BF01709751
- Sepsis-3 DOI: https://doi.org/10.1001/jama.2016.0287
- Lambden 2019 DOI: https://doi.org/10.1186/s13054-019-2663-7
- SOFA-2 development/validation DOI: https://doi.org/10.1001/jama.2025.20516
- SOFA-2 consensus DOI: https://doi.org/10.1001/jamanetworkopen.2025.45040
- SSC 2026 DOI: https://doi.org/10.1007/s00134-026-08361-1
- SSC 2026 official recommendations: https://sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-campaign-international-guidelines-for-management-of-sepsis-and-septic-shock-2026
- ILAS official adult protocol: https://ilas.org.br/wp-content/uploads/2022/02/protocolo-de-tratamento.pdf
- ILAS 2024 national report: https://ilas.org.br/wp-content/uploads/2025/01/Relatorio-Nacional-ILAS-2024.pdf


## Primary-source comparison (2026-11-21)

Vincent et al. (1996), p. 708, Table 3, specifies strict P/F and platelet cutoffs, the four Glasgow bands below 15, the vasoactive doses and the one-hour minimum, and the creatinine or 24-hour urine criteria. Singer et al. (2016), Table 1, reproduces the classic score with some doses displayed at fixed precision. The app keeps strict upper-tier requirements for bilirubin >12 and creatinine >5 mg/dL and assigns the exact endpoints to tier 3. Extending printed decimal bands without rounding is an implementation convention. For urine output ≥500 mL/day the urine criterion adds no points. Users should include creatinine when available.

Singer et al., Box 4 and the discussion of qSOFA, support the three bedside criteria and the ≥2 risk threshold for adults with suspected infection. The optional measured respiratory rate and systolic pressure must agree with the corresponding answers. Altered mentation remains a clinical assessment. SSC 2026, Screening for sepsis, prefers NEWS/NEWS2, MEWS or SIRS over qSOFA for single-tool screening in acutely ill inpatients.

Ranzani et al. (2025), Table 2, retain six domains and 0–24 points and update organ support and cutoffs, including new Glasgow, bilirubin and platelet bands. A P/F of 350 scores 1 in SOFA-1 and 0 in SOFA-2. SOFA-2 also includes defined uses of S/F, ECMO, combined catecholamine doses and renal replacement criteria. The app uses the 1996 version.

[Vincent et al., original article](https://www.esicm.org/wp-content/uploads/2018/03/esicmworking5-2.pdf) · [Singer et al.](https://pmc.ncbi.nlm.nih.gov/articles/PMC4968574/) · [Ranzani et al.](https://jamanetwork.com/journals/jama/fullarticle/2840822)
