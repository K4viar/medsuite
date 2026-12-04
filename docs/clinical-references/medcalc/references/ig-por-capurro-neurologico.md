# IG por Capurro neurológico

Last documentation review: 2026-11-21

## Implemented scope

Calculator: `src/apps/neonatal-pediatrics/capurro-gestational-age/modes/ig-por-capurro-neurologico/`

Implements the Capurro somatoneurologic gestational-age estimate using four physical signs plus scarf sign and head-drop sign. The summed score is converted with the constant 200 days.

## Whitebook inventory coverage

- `IG por Capurro (Neurológico)`: implemented as a dedicated searchable module with tags for Capurro neurológico, Capurro somatoneurológico, and neonatal gestational age.

## Sources and formulas

- Capurro H, et al. A simplified method for diagnosis of gestational age in the newborn infant. J Pediatr. 1978;93(1):120-122. DOI: https://doi.org/10.1016/S0022-3476(78)80621-0
- Ministério da Saúde. *Atenção à saúde do recém-nascido: guia para os profissionais de saúde, Vol. I – Cuidados gerais*. The current Brazilian guide prioritizes the somatic variant when LMP is unknown; the somatoneurologic variant remains a historical bedside estimate rather than a preferred replacement for reliable prenatal dating: https://bvsms.saude.gov.br/bvs/publicacoes/atencao_saude_recem_nascido_v1.pdf
- Formula implemented: `gestational age in days = 200 + somatoneurologic points`; weeks are reported as completed weeks plus remaining days.
- The mathematical score range is 0-109, producing 200-309 days (28+4 to 44+1), with a standard error of approximately ±8.4 days. The standard error applies to the derivation cohort. The output displays whole weeks and remaining days, plus decimal weeks rounded to the nearest tenth.
- UI selections start blank and all four somatic plus two neurologic signs must be explicitly selected before the calculator builds clinical input.

## Limitations

The 1994 Brazilian manual, p. 35, permits this variant after 6 hours in healthy newborns and shows a 24-hour chart. Capurro et al., p. 122, proposed the combined method after 12 hours. The 18-point scarf finding is the elbow between the midline and the anterior axillary line on the same side. The chart prints 18 and its prose on p. 36 prints 8 for the same position. The app uses the points from Quadro 1. The original cohort standard error was 8.4 days. [Ministério da Saúde, pp. 35–36](https://bvsms.saude.gov.br/bvs/publicacoes/0104manual_assistencia.pdf). Avoid or interpret the neurologic components cautiously when tone is affected by sedation, hypoxia, seizure, neurologic injury, congenital neuromuscular disease, or instability. Compare with prenatal dating whenever available.
