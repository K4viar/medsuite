# Relação proteína/creatinina urinária

Last reviewed: 2026-07-29.

Whitebook coverage: `Relação Proteína/Creatinina Urinária (Amostra Isolada)`.

## Implemented scope

Quantifies total urine protein indexed to urine creatinine from a spot urine sample in nonpregnant adults. Protein and creatinine must come from the same sample and use the same concentration basis.

The module blocks pediatric and pregnancy pathways rather than applying adult general-nephrology bands to populations with different criteria. It is a total-protein calculator, not an albumin-to-creatinine ratio (ACR/RAC) calculator.

## Formula and units

```text
RPC (mg/mg) = proteína urinária (mg/dL) / creatinina urinária (mg/dL)
RPC (mg/g) = RPC (mg/mg) x 1000
```

The UI requires explicit applicability, protein, and creatinine entries before calculating. Classification uses the unrounded ratio; the result is rounded only for display.

## Implemented interpretation

- `<200 mg/g` (`<0.2 g/g`): mild or absent total proteinuria.
- `200-1000 mg/g` (`0.2-1.0 g/g`, inclusive): moderate total proteinuria.
- `>1000-3500 mg/g` (`>1.0-3.5 g/g`, with `3.5` included): severe total proteinuria.
- `>3500 mg/g` (`>3.5 g/g`): nephrotic-range proteinuria.

The first three bands follow Table 3 of the final 2026 Brazilian Society of Nephrology recommendations, published in the Brazilian Journal of Nephrology. The `>3.5 mg/mg` nephrotic-range boundary follows the original adult validation by Ginsberg et al.; the exact `3.5 mg/mg` value remains in the severe band because the primary publication describes nephrotic range as strictly greater than `3.5`.

Nephrotic-range proteinuria does not establish nephrotic syndrome by itself. The clinical diagnosis also requires assessment of serum albumin, edema, lipid profile, urine sediment, kidney function, and etiology.

## Current role and sampling

- For adult CKD detection and risk stratification, KDIGO 2024 and the 2026 SBN recommendations prioritize ACR/RAC because albumin measurement is more sensitive and standardized. RPC remains useful when the clinical question concerns total urinary protein.
- A first-morning midstream specimen is preferred. A random spot sample is acceptable when that is not available.
- Repeat a positive result to confirm persistence. If creatinine excretion is unusually low or high, RPC can respectively overestimate or underestimate protein excretion; use a supervised timed collection when the result is discordant or would materially change management.
- The original spot-to-24-hour correlation was validated in people with stable renal function. Interpret the estimate cautiously when kidney function is changing rapidly.
- Interpret RPC with urine sediment, eGFR, albuminuria, persistence, and the clinical context.

## Excluded populations

- Pediatrics: age- and disease-specific thresholds differ, so the calculator returns an applicability error instead of inventing an adult classification.
- Pregnancy: FEBRASGO uses `P/C >=0.3` in the diagnostic context of preeclampsia. The calculator blocks pregnancy and directs the user to the obstetric pathway rather than applying the general renal bands.

## References

- Ginsberg JM, Chang BS, Matarese RA, Garella S. Use of single voided urine samples to estimate quantitative proteinuria. N Engl J Med. 1983;309(25):1543-1546. doi:10.1056/NEJM198312223092503. <https://pubmed.ncbi.nlm.nih.gov/6656849/>
- Samaan F, et al. Recomendações da Sociedade Brasileira de Nefrologia para o manejo da doença renal crônica na atenção primária à saúde. Braz J Nephrol. 2026;48:e20260093. Tabela 3. <https://www.scielo.br/j/jbn/a/WL7s6v8JmSF5FdPVtgqWbsh/?lang=pt>
- Kidney Disease: Improving Global Outcomes (KDIGO). 2024 Clinical Practice Guideline for the Evaluation and Management of Chronic Kidney Disease. Kidney Int. 2024;105(4S):S117-S314. <https://kdigo.org/guidelines/ckd-evaluation-and-management/>
- Federação Brasileira das Associações de Ginecologia e Obstetrícia (FEBRASGO). Hipertensão arterial crônica e gravidez. Femina. 2025;53(2):117–123. Quadro 2. <https://www.febrasgo.org.br/media/k2/attachments/FeminaZn2ZdeZ2025.pdf>
