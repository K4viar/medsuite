# Projeção proporcional de vancomicina por AUC

Last audited: 2026-07-29.

Calculator: `src/apps/renal-electrolytes-acid-base/renal-function-and-dosing/modes/ajuste-posologico-da-vancomicina/`

Implementation: `calculate.ts`, `schema.ts`, `form.ts`, `fixtures.ts`, and `calculate.test.ts` in that module.

## Implemented scope

This is a narrow adult projection from a reliable AUC24 already associated with the current total daily dose:

```text
projected total daily dose = current total daily dose × target AUC24 / current AUC24
```

The same proportional relation produces the daily-dose projections corresponding to AUC24 400 and 600. The result is a pharmacokinetic projection, not a prescription. It does not choose an interval, individual dose, infusion duration, or presentation and does not predict peak or trough.

The percentage change is calculated from the unrounded projection. Dose values are then rounded to the nearest milligram for display; real regimens must be selected and re-estimated with a pharmacokinetic model.

## Required public-path confirmations

The evaluator calculates only when all of the following are explicit:

- adult age 18-120 years;
- serious/invasive MRSA, or another MRSA context explicitly governed by a local protocol;
- acceptance that the 400-600 target is interpreted with an MIC assumption of 1 mg/L;
- current AUC24 obtained by a reliable pharmacokinetic method and tied to the current regimen;
- stable renal function, regimen, and pharmacokinetics since that AUC;
- no pregnancy;
- no dialysis or other kidney replacement therapy.

Missing data, a trough alone, an assumed AUC, unstable clearance, pregnancy, and kidney replacement therapy are rejected rather than silently treated as ordinary inputs.

## Target and guideline scope

The 2020 ASHP/IDSA/PIDS/SIDP consensus recommends AUC/MIC 400-600 for serious MRSA infection, assuming broth-microdilution MIC of 1 mg/L. It recommends AUC-guided monitoring rather than a trough-only target and supports Bayesian estimation or first-order pharmacokinetic estimation from two concentrations.

Sanford documents that AUC24 is proportional to total daily dose and that subsequent dose adjustments can use that relation. Its full workflow also predicts a new peak and trough after dose, interval, and infusion duration are selected.

The Mato Grosso State Health Secretariat protocol is a Brazilian institutional protocol, not a national guideline or a validation study. It:

- uses AUC 400-600;
- extends AUC-guided monitoring beyond the serious-MRSA population emphasized by the international consensus;
- excludes MSSA and MIC above 1 mg/L;
- directs clinicians to the Sanford pharmacokinetic calculator using dose, interval, infusion, sampling times, peak, and trough;
- recommends more frequent monitoring in unstable or high-risk patients;
- calls for caution above 4 g/day and individualization in impaired renal function.

The UI explicitly exposes the international/local scope divergence. It also states that this proportional projection cannot replace the fuller workflow required by the Brazilian protocol.

## Safety behavior

- AUC below 400 is classified below target; 400 and 600 are included in range; values above 600 are classified above target.
- Target input is limited to 400-600.
- The public input accepts a positive current daily dose up to 10,000 mg/day and AUC24 from 100 to 1,500 mg·h/L; these are guardrails for a projection, not dosing recommendations.
- Current dose and AUC have finite plausibility domains to prevent zero, division-by-zero, negative, infinite, or accidental extreme input.
- No arbitrary percentage-change cutoff is presented as a clinical rule. Every projected change still requires regimen modeling and clinical-pharmacy validation.
- The calculator cannot be used as initial dosing, Bayesian estimation, first-order AUC calculation, pediatric dosing, pregnancy dosing, dialysis/CRRT dosing, or trough-only dosing.

## Verification

- Independent fixture verifies proportional reduction from AUC 800 to target 500.
- Tests cover below, at, and above the 400 and 600 exposure boundaries.
- Tests cover target 400 and 600 and reject 399 and 601.
- Tests verify the SES-MT 4 g/day caution against the raw projected dose and current regimen, including a case that rounds to 4,000 mg/day but remains above the boundary.
- Tests verify raw proportional arithmetic, percentage calculation, missing form data, age, zero dose, unreliable AUC, MIC assumption, unstable pharmacokinetics, pregnancy, and kidney replacement therapy.
- A dedicated test verifies that the additional local-protocol MRSA scope produces the material divergence warning.

## Sources

1. Rybak MJ, et al. Therapeutic monitoring of vancomycin for serious MRSA infections: revised consensus guideline. *Am J Health Syst Pharm.* 2020;77:835-864. https://pubmed.ncbi.nlm.nih.gov/32191793/
2. American Society of Health-System Pharmacists. Full consensus guideline on vancomycin monitoring. https://www.ashp.org/-/media/assets/policy-guidelines/docs/therapeutic-guidelines/therapeutic-guidelines-monitoring-vancomycin-ASHP-IDSA-PIDS.ashx
3. Sanford Guide. Vanco AUC24 Explained. https://www.sanfordguide.com/vanco-auc24-explained/
4. Secretaria de Estado de Saúde de Mato Grosso. Monitoramento terapêutico da vancomicina. https://www.saude.mt.gov.br/storage/files/8lMuuma1rlODS0kyXgWuAhBnhm6Z6xSL4j4rezuP.pdf
