# SpO2/FiO2 e equivalência com PaO2/FiO2

Last documentation review: 2026-11-21

## Implemented scope

Calculator: `src/apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2/`

Implements S/F for explicitly confirmed adults with SpO2 from 50% through 97%, the Global Definition oxygenation bands, and an optional inverse Rice estimate of P/F. SpO2 above 97% is rejected because the Global Definition does not validate S/F there.

## Sources, formulas, and categories

- S/F: `SpO2 percent / FiO2 fraction`. Category decisions use the raw value and round only for display.
- Rice et al. derived `S/F = 64 + 0.84 * P/F`; the optional inverse is `P/F = (S/F - 64) / 0.84`. Source: Rice TW, Wheeler AP, Bernard GR, et al. Chest. 2007;132(2):410-417. doi:10.1378/chest.07-0617. https://pubmed.ncbi.nlm.nih.gov/17573487/
- A negative inverse Rice result is not displayed or truncated to zero; it returns `null` with an out-of-domain warning.
- The Global Definition uses S/F `<=315` for eligible nonintubated adults and formal intubated bands of mild `235 < S/F <=315`, moderate `148 < S/F <=235`, and severe `S/F <=148`. SpO2 must be `<=97%`.
- Primary international source: Matthay MA, Arabi Y, Arroliga AC, et al. A New Global Definition of Acute Respiratory Distress Syndrome. Am J Respir Crit Care Med. 2024;209(1):37-47. doi:10.1164/rccm.202303-0558WS. https://academic.oup.com/ajrccm/article/209/1/37/8427597
- Brazilian source: Ferreira JC, et al. Orientações Práticas em Ventilação Mecânica. AMIB/SBPT. 2024, Tema 14, p. 131. https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/12100249/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-11-1.pdf

## Material altitude divergence

Above 1,000 m, AMIB/SBPT publishes `corrected FiO2 = FiO2 * (local barometric pressure / 760)` and then divides SpO2 by corrected FiO2. The international article publishes `(SpO2 / FiO2) * (local barometric pressure / 760)`. They are not algebraically equivalent.

The primary result follows AMIB/SBPT. When pressure is entered the international ratio and its numerical band are also displayed. The Rice estimate is suppressed in altitude-adjusted results.

## Runtime and tests

- The form calls `evaluateSpo2Fio2` asynchronously. `lean/MedCalc/Calculators/Spo2Fio2.lean` produces the same structured evaluation in the PWA and API.
- Required population, SpO2, FiO2, and intubation/PEEP fields begin blank; missing data does not produce a ratio.
- Tests cover fixture parity, below/at/above S/F 315, 235, and 148, raw-before-rounding categories, the 97% ceiling, FiO2 normalization, nonnegative Rice domain, formal versus numeric-only categories, Brazilian altitude arithmetic and divergence warning, bounds, missing fields, and pediatric rejection.

## Limitations

S/F is an approximation. Signal quality, perfusion, motion, skin pigmentation, dyshemoglobinemia, altitude, and recent FiO2/flow/position changes can materially affect it. Confirm PaO2 when a major decision depends on the category. The calculator does not diagnose SARA or implement pediatric pathways, and the altitude-corrected result is not independently validated because current source formulas conflict.
