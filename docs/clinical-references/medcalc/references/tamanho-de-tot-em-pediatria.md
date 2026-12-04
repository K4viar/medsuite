# Tamanho de TOT em pediatria

Last documentation review: 2026-08-01

## Implemented scope

Calculator: `src/apps/neonatal-pediatrics/pediatric-bedside-support/modes/tamanho-de-tot-em-pediatria/`

Provides age-based starting estimates for oral endotracheal-tube internal diameter with and without a cuff, plus oral insertion depth, from 2 through 12 years. It does not establish an indication for intubation and does not cover neonates, infants, or adolescents who should use adult/local sizing.

## Priority sources

- Sociedade Brasileira de Pediatria. **Recomendações para os Serviços de Emergências Pediátricas.** 2021, Table 1: https://www.sbp.com.br/fileadmin/user_upload/23123c-MO-Recom_Servicos_de_Emergencias_Pediatricas.pdf
  - Brazilian bedside reference uses weight bands (adapted from a Broselow length-based tape) for tube internal diameter and depth at the lip. This is the priority local cross-check and is not silently mixed into the age formulas.
- Cole F. **Pediatric Formulas for the Anesthesiologist.** AMA Am J Dis Child. 1957;94(6):672-673. DOI: https://doi.org/10.1001/archpedi.1957.04030070084009
  - Original source for the uncuffed age formula used here.
- Khine HH et al. **Comparison of cuffed and uncuffed endotracheal tubes in children during general anesthesia.** Anesthesiology. 1997;86(3):627-631.
  - Primary publication for the cuffed age formula (`age/4 + 3.5`); the calculator still follows the current age-band exception at 1–2 years from ANZCOR.
- Duracher C et al. **Evaluation of cuffed tracheal tube size predicted using the Khine formula in children.** Paediatr Anaesth. 2008;18(2):113-118. DOI: https://doi.org/10.1111/j.1460-9592.2007.02382.x
  - Prospective validation of the Khine formula; this corrects the previous imprecise attribution to “Motoyama”.
- American Heart Association/American Academy of Pediatrics. **2025 Guidelines for Pediatric Advanced Life Support.** https://cpr.heart.org/en/resuscitation-science/cpr-and-ecc-guidelines/pediatric-advanced-life-support
  - Current guidance considers cuffed tubes reasonable over uncuffed tubes and requires attention to size, position, and cuff pressure, usually below 20-25 cmH2O.
- ANZCOR. **Guideline 12.2 – Paediatric Advanced Life Support.** Approved April 2026: https://www.anzcor.org/home/paediatric-advanced-life-support/guideline-12-2-paediatric-advanced-life-support-pals
  - Official current table provides uncuffed `age/4 + 4` for children older than 1 year; cuffed 3.5 mm for ages 1-2 and `age/4 + 3.5` only above 2 years; oral depth `age/2 + 12` measured at the centre of the teeth/gums; immediate and repeated position confirmation is required.

## Implemented formulas and boundary behavior

- Without cuff, internal diameter: `(ageYears / 4) + 4` mm.
- With cuff:
  - exactly 2 years: `3.5 mm` from the ANZCOR 1-2-year band;
  - above 2 years: `(ageYears / 4) + 3.5` mm (Duracher/ANZCOR).
- Oral depth starting point: `(ageYears / 2) + 12` cm at the teeth/gums.
- Formula values are displayed to two decimals, while tube selection rounds the unrounded formula directly to the nearest available `0.5 mm`; a tube 0.5 mm smaller and larger must remain available. This avoids double-rounding immediately below a half-millimetre boundary.
- Depth is displayed to `0.1 cm` as a formula estimate. It is not a placement confirmation and should be reconciled with actual tube markings and the chosen measurement landmark.

The exact 2-year cuffed boundary is intentionally discontinuous: applying the greater-than-2 formula at exactly 2 produced 4.0 mm and was a confirmed defect. The corrected result is 3.5 mm; immediately above 2 years the formula is used.

## Brazilian versus age-based pathway

SBP 2021 gives tube sizes and lip depths by weight/length band, whereas this legacy mode is explicitly an age-formula tool and reports ANZCOR depth at teeth/gums. The UI and interpretation instruct users to cross-check weight or a length-based tape and not treat lip and teeth/gum landmarks as interchangeable. No unsupported conversion between the two pathways is performed.

## Safety interpretation

- Age-based formulas do not account for airway anatomy, nutritional status, or manufacturer-specific outer diameter.
- If insertion meets resistance, use a 0.5 mm smaller tube; if sealing/ventilation is inadequate, reassess rather than overinflating the cuff.
- Confirm tracheal placement immediately and serially with exhaled CO2/capnography, bilateral chest expansion and breath sounds, and imaging when indicated.
- Monitor cuff pressure with an appropriate manometer and local/device protocol; the current AHA reference describes pressures usually below 20-25 cmH2O.
- The tool stops at 12 years because adult/local sizes are generally used above this legacy formula range.

## Runtime and tests

Canonical path:

`App.tsx -> buildPediatricEtTubeInput (form.ts) -> pediatricEtTubeInputSchema.safeParse -> calculatePediatricEtTube -> interpretPediatricEtTube -> render`

- `calculate.test.ts` protects the corrected exact-2-year boundary, immediately-above-2 behavior, direct rounding below/at a formula midpoint, the 2-12-year lower/upper bounds, non-finite and missing age, the SBP cross-check warning, cuff-pressure limit, capnography instruction, and blank/decimal form input.
- `fixtures.ts` protects a 4-year case through the public evaluator and parent-suite dispatcher.

## Audit changes

- Corrected the cuffed result at exactly 2 years from 4.0 to 3.5 mm.
- Removed double-rounding at 0.5 mm boundaries by sizing from the unrounded age formula.
- Corrected formula provenance from a vague Cole/Motoyama reference to Cole 1957 and Duracher 2008.
- Corrected the oral-depth landmark from “lip” to teeth/gums for the implemented ANZCOR formula and exposed the Brazilian lip-based table as a separate cross-check.
- Replaced English-facing `ID/cuffed` output with Portuguese `DI/com cuff`, while retaining standard abbreviations.
- Added native age bounds, decimal-age helper text, adjacent-size guidance, cuff-pressure limits, manufacturer/anatomy limitations, and serial position-confirmation instructions.
