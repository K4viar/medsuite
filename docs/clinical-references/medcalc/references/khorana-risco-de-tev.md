# Escore de Khorana (risco de TEV)

Last documentation review: 2026-07-21

Status: original formula and current ASCO threshold verified; `GAP` for a current Brazilian national guideline explicitly harmonizing this use.

## Implemented scope

The adult-only module applies to ambulatory patients with cancer initiating systemic chemotherapy. Table 3 awards two points for stomach or pancreatic cancer, one for lung, lymphoma, gynecologic, bladder or testicular cancer, and zero for other sites. It also scores prechemotherapy platelets >=350 x10^9/L, hemoglobin <10 g/dL or erythropoiesis-stimulating agent use, leukocytes >11 x10^9/L, and BMI >=35 kg/m².

The original prognostic bands remain 0 low, 1–2 intermediate, and >=3 high. They are not rewritten to match a treatment threshold. Separately, ASCO 2023 states that thromboprophylaxis may be offered from Khorana >=2 after assessment of bleeding risk, contraindications, and interactions; the UI presents this as a consideration, not an automatic recommendation.

No current Brazilian national guideline explicitly harmonizing Khorana with this prophylaxis threshold was confirmed during this checkpoint, so the audit status remains `GAP`.

## Tests and sources

Tests cover every factor and boundary, original bands, the separate score-2 ASCO note, adult applicability, explicit form values, missing input, non-finite values, and score bounds.

- Khorana AA, et al. Blood. 2008;111(10):4902-4907. DOI: https://doi.org/10.1182/blood-2007-10-116327
- Key NS, et al. J Clin Oncol. 2023;41(16):3063-3071. DOI: https://doi.org/10.1200/JCO.23.00294
