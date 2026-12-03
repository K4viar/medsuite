# Idade gestacional por Capurro somático

Last documentation review: 2026-11-21

## Implemented scope

Calculator: `src/apps/neonatal-pediatrics/capurro-gestational-age/modes/idade-gestacional-por-capurro-somatico/`

Implements the Capurro somatic gestational-age estimate from five physical signs. The summed score is converted with the constant 204 days.

## Whitebook inventory coverage

- `Idade Gestacional por Capurro (Somático)`: implemented as a dedicated searchable module with tags for Capurro somático and neonatal gestational age.

## Sources and formulas

- Capurro H, et al. A simplified method for diagnosis of gestational age in the newborn infant. J Pediatr. 1978;93(1):120-122. DOI: https://doi.org/10.1016/S0022-3476(78)80621-0
- Ministério da Saúde. *Atenção à saúde do recém-nascido: guia para os profissionais de saúde, Vol. I – Cuidados gerais*. O guia prioriza o Capurro somático quando a DUM não é conhecida, descreve os cinco sinais, a constante 204 e o uso a partir de aproximadamente 29 semanas: https://bvsms.saude.gov.br/bvs/publicacoes/atencao_saude_recem_nascido_v1.pdf
- Formula implemented: `gestational age in days = 204 + somatic points`; weeks are reported as completed weeks plus remaining days.
- The mathematical score range is 0-94, producing 204-298 days (29+1 to 42+4), with a standard error of approximately ±9.2 days. The standard error applies to the derivation cohort. The output displays whole weeks and remaining days, plus decimal weeks rounded to the nearest tenth.
- UI selections start blank and all five somatic signs must be explicitly selected before the calculator builds clinical input.

## Limitations

Use only as a postnatal clinical maturity estimate, generally for newborns around 29 weeks or more. Compare with LMP, early ultrasound, and obstetric data. Physical findings can be affected by illness, edema, growth restriction, congenital anomalies, and examiner variability.
