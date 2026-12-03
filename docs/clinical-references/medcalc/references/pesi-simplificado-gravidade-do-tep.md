# PESI simplificado

Last documentation review: 2026-07-21

Status: formula and cutoffs verified; `GAP` for a current Brazilian national guideline explicitly defining the score's present role.

## Implemented scope

Jiménez Table 1 and AHA/ACC Table 6 specify the same six items. History of heart failure or chronic lung disease contributes at most one point. Jiménez Table 2 reports 30-day mortality by score group.

The module assigns one point each for age >80 years, cancer, chronic cardiopulmonary disease, heart rate >=110 bpm, systolic BP <100 mmHg, and oxygen saturation <90%. Score 0 is low risk; score >=1 is higher risk. Required data are never defaulted to normal.

## Current role

AHA/ACC 2026 uses PESI/sPESI as part of a broader acute-PE assessment. Hemodynamic and respiratory stability, right-ventricular dysfunction, biomarkers, bleeding risk, and follow-up feasibility remain necessary; the UI explicitly warns that score 0 alone does not establish outpatient eligibility.

No current Brazilian national guideline explicitly harmonizing this role was confirmed during this checkpoint. The unit therefore remains `GAP` in the audit ledger.

## Tests and sources

Tests cover every one-point factor, age 80/81, heart rate 109/110, systolic BP 99/100, SpO2 89.9/90, score 0/1, missing input, and non-finite values.

- Jiménez D, et al. Arch Intern Med. 2010;170(15):1383-1389. DOI: https://doi.org/10.1001/archinternmed.2010.199
- AHA/ACC Multisociety Acute PE Guideline 2026. DOI: https://doi.org/10.1016/j.jacc.2025.11.005
