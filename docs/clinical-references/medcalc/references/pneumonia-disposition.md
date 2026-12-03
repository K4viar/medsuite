# Pneumonia Disposition

Last documentation review: 2026-11-21

## Implemented scope

Calculator: `src/apps/respiratory-oxygenation/pneumonia-severity/modes/pneumonia-disposition/`

Implements PSI/PORT for community-acquired pneumonia risk class and disposition support. Existing `curb-65` behavior is not changed.

## Sources and scoring

- Original PSI/PORT rule: Fine MJ, et al. N Engl J Med 1997, DOI: https://doi.org/10.1056/NEJM199701233360402.
- Current Brazilian site-of-care context: Corrêa RA, et al. 2018 recommendations for the management of community-acquired pneumonia. J Bras Pneumol 2018;44(5):405-423, DOI: https://doi.org/10.1590/S1806-37562018000000130.
- International PSI site-of-care recommendation: Metlay JP, et al. Am J Respir Crit Care Med 2019, DOI: https://doi.org/10.1164/rccm.201908-1581ST.
- Current international CAP update: Jones BE, et al. Am J Respir Crit Care Med 2026;212(1):24-44, DOI: https://doi.org/10.1164/rccm.202507-1692ST. This selected-topic update retains individualized site-of-care decisions and does not replace the 2019 PSI recommendation.
- IDSA CAP Clinical Pathway, updated resource listed by IDSA as of 2023: https://www.idsociety.org/globalassets/idsa/practice-guidelines/community-acquired-pneumonia-in-adults/cap-clinical-pathway-final-online.pdf.
- [ATS/IDSA 2019 executive summary, question 6 on site of care](https://www.idsociety.org/globalassets/idsa/practice-guidelines/community-acquired-pneumonia-in-adults/executive_summary.pdf).

- Class I decision tree, reproduced with permission in Figure 1 of Aronsky and Haug. https://pubmed.ncbi.nlm.nih.gov/10641963/
- Full point table and score intervals, Merck Manual Professional, *Risk Stratification for Community-Acquired Pneumonia*. https://www.merckmanuals.com/professional/pulmonary-disorders/pneumonia/community-acquired-pneumonia

Implemented point groups:

- Demographics: male age in years; female age minus 10; nursing home +10.
- Comorbidities: neoplastic disease +30, liver disease +20, congestive heart failure +10, cerebrovascular disease +10, renal disease +10.
- Physical findings: altered mental status +20, respiratory rate >=30 +20, systolic BP <90 +20, temperature <35 or >=40 °C +15, pulse >=125 +10.
- Labs/radiography: arterial pH <7.35 +30, BUN >=30 mg/dL +20, sodium <130 +20, glucose >=250 +10, hematocrit <30% +10, PaO2 <60 mmHg or SpO2 <90% +10, pleural effusion +10.
- Urea mmol/L input is converted to BUN mg/dL by `urea * 2.8`; urea mg/dL is converted by `urea / 2.14`. Scoring compares the unrounded converted value with BUN >=30 mg/dL.
- Risk classes: class I by the original age <=50/no-comorbidity/no-abnormal-physical rule; nursing-home residence does not exclude class I, although it remains +10 in the quantitative PSI. Otherwise: II <=70, III 71-90, IV 91-130, V >130.
- PSI class remains the formal prognostic classification. Independently of that class, known PaO2 <60 mmHg creates an admission override.
- There is a material oxygenation divergence. The formal PSI and current IDSA pathway use SpO2 <90% as hypoxemia, while the Brazilian Thoracic Association recommends admission when SpO2 is <92%. The module therefore keeps <90% for the original PSI points but applies the Brazilian <92% threshold to disposition. This divergence is shown in the result UI.
- The UI starts with blank required numeric fields and no selected sex so missing clinical data cannot generate a synthetic low-risk score.

## Whitebook inventory coverage

- `Escore PSI (Gravidade na Pneumonia)`: covered by PSI/PORT and searchable through metadata tags `escore psi` and `gravidade na pneumonia`.

## Tests

- `calculate.test.ts` covers fixture equality, the institutional-residence class I edge, female age subtraction, class boundaries, physiologic and laboratory boundaries, equivalent BUN/urea units, the distinct PSI SpO2 <90% scoring threshold, and the Brazilian SpO2 <92% disposition threshold.

## Limitations

- Requires complete inputs; missing values are not treated as normal.
- Validated for adults with community-acquired pneumonia; current ATS guidance is scoped to immunocompetent adults. It should not be extrapolated as validated in immunocompromised patients.
- PSI predicts 30-day mortality and supports site-of-care decisions; it does not define severe CAP or ICU need.
- PSI should not override sepsis, decompensated disease, inability to take oral therapy, impaired function, unsafe home setting, patient preferences, or local admission criteria.
- The implementation preserves the formal PSI class when hypoxemia is present, but blocks outpatient guidance for SpO2 <92% (Brazilian recommendation) or PaO2 <60 mmHg.
- Arterial pH <7.35 remains a +30 PSI component. It is not converted into a standalone admission cutoff because the reviewed site-of-care sources do not define it as one; clinical judgment must address any acid-base derangement.
