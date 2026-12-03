# VTE diagnostic

Last documentation review: 2026-07-21

Status: code-backed implementation review with explicit guideline divergences.

## Implemented scope

The adult-only module provides Wells PE, PERC, age-adjusted D-dimer, YEARS, and Wells DVT. Required criteria begin unanswered, every mode requires numeric adult age, and high pretest probability blocks use of age-adjusted D-dimer as a rule-out result.

- Wells PE and PERC use the same canonical rules as `pe-risk`.
- Age-adjusted D-dimer is `<500 ng/mL FEU` through age 50 and `<age x 10 ng/mL FEU` above age 50; DDU thresholds are half FEU.
- YEARS uses `<1000 ng/mL FEU` with zero YEARS items and `<500 ng/mL FEU` with one or more. DDU assays and high pretest probability show no YEARS threshold.
- Wells DVT assigns nine +1 criteria and -2 for an alternative diagnosis at least as likely; `>=2` is likely, while the three-level display uses `<=0`, `1–2`, and `>=3`.

Changing FEU/DDU clears the entered D-dimer so the same number cannot silently change clinical meaning. Numeric parsing accepts either decimal comma or point.

## Current Brazilian and international role

The Brazilian 2025 emergency guideline supports Wells PE, PERC, and age-adjusted D-dimer. The Brazilian 2022 VTE guideline supports Wells PE, Wells DVT, and age-adjusted D-dimer. AHA/ACC 2026 also supports YEARS for avoiding unnecessary imaging.

Material differences shown in the UI:

- PERC hospitalization qualifier: used by the current runtime and attributed locally to contemporary guidance. Kline 2004 Appendix I instead specifies surgery/trauma requiring general anesthesia in the previous four weeks; calling hospitalization the literal original definition is inaccurate. In the 2008 prospective study, question 7 on p. 773 included endotracheal intubation or hospitalization. The footnote to Table 4 on p. 777 abbreviated this to hospitalization. An intubated outpatient procedure without admission therefore distinguishes the study questionnaire from the AHA/ACC 2026 version used here.
- Wells DVT surgery window: modern implementation uses 12 weeks; the Brazilian 2022 table states 4 weeks.

The 2026 AHA/ACC clinical evaluation algorithm reserves D-dimer rule-out for eligible probabilities. YEARS requires explicit pretest probability and a FEU assay; in DDU or high clinical probability it reports no cutoff or exclusion. ACEP supports DDU for the separate age-adjusted strategy. The hospitalization variant applies to PERC. Wells DVT uses the 12-week rule in NICE NG158, Table 1.

## Tests

Tests cover all Wells PE and DVT weights and cutoffs, PERC applicability and age 49/50, strict FEU/DDU boundaries, high-probability non-applicability, strict YEARS thresholds, invalid/missing input, adult-only behavior, action levels, divergence notes, decimal comma, FEU/DDU reset, and parity with the focused Wells/PERC mode.

## Sources

- Wells PE 2001: https://doi.org/10.7326/0003-4819-135-2-200107170-00010
- Kline PERC 2004: https://doi.org/10.1111/j.1538-7836.2004.00790.x
- Righini ADJUST-PE 2014: https://doi.org/10.1001/jama.2014.2135
- van der Hulle YEARS 2017: https://doi.org/10.1016/S0140-6736(17)30885-1
- Wells DVT 1997: https://doi.org/10.1016/S0140-6736(97)08140-3
- Joint Brazilian VTE Guideline 2022: https://doi.org/10.36660/abc.20220213
- Brazilian Chest Pain Emergency Guideline 2025: https://doi.org/10.36660/abc.20250620
- AHA/ACC Multisociety Acute PE Guideline 2026: https://doi.org/10.1016/j.jacc.2025.11.005

## Technical source check — 2026-10-02

The [Kline 2004 primary publication](https://onlinelibrary.wiley.com/doi/10.1111/j.1538-7836.2004.00790.x), Appendix I, was consulted for the surgery/trauma qualifier. The structured PERC documentation records the difference from `peRules.ts` and the remaining original-definition wording in the clinical interpretation. No formula, schema, interpretation or fixture was modified.

- Prospective PERC validation (2008), question 7 on p. 773 and Table 4 on p. 777: https://doi.org/10.1111/j.1538-7836.2008.02944.x
- NICE NG158, Tables 1 and 2: https://www.nice.org.uk/guidance/ng158/chapter/recommendations
- ACEP 2018, clinical question 2: https://www.acep.org/siteassets/new-pdfs/clinical-policies/clinical.policy.suspected.acute.venous.thromboembolic.disease.pdf
