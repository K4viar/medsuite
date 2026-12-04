# Relação PaO2/FiO2

Last documentation review: 2026-11-21

## Implemented scope

Calculator: `src/apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/relacao-pao2-fio2-ards/`

Implements the P/F ratio for explicitly confirmed adults, accepts FiO2 as a fraction or percent, optionally applies the Brazilian AMIB/SBPT altitude expression, and displays the current Global Definition oxygenation bands. It quantifies one component of SARA; it does not diagnose the syndrome.

## Sources, formula, and categories

- Base ratio: `PaO2 / FiO2 fraction`. Classification uses the raw ratio and rounds only the display value to one decimal.
- The Global Definition uses P/F `<=300 mmHg` as an oxygenation criterion for nonintubated adults only while on HFNO at `>=30 L/min` or NIV/CPAP with end-expiratory pressure `>=5 cmH2O`.
- Formal intubated severity bands require PEEP `>=5 cmH2O`: mild `200 < P/F <=300`, moderate `100 < P/F <=200`, and severe `P/F <=100`.
- Both published tables include P/F = 200 in the moderate category for intubated adults.
- Measurements should be obtained at rest and at least 30 minutes after changes in position, FiO2, or flow.
- Primary international source: Matthay MA, Arabi Y, Arroliga AC, et al. A New Global Definition of Acute Respiratory Distress Syndrome. Am J Respir Crit Care Med. 2024;209(1):37-47. doi:10.1164/rccm.202303-0558WS. https://academic.oup.com/ajrccm/article/209/1/37/8427597
- Brazilian source: Ferreira JC, et al. Orientações Práticas em Ventilação Mecânica. AMIB/SBPT. 2024, Tema 14, p. 131. https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/12100249/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-11-1.pdf
- Historical source retained for continuity: ARDS Definition Task Force. Acute Respiratory Distress Syndrome: The Berlin Definition. JAMA. 2012;307(23):2526-2533. doi:10.1001/jama.2012.5669.

## Material altitude divergence

For locations above 1,000 m, the Brazilian AMIB/SBPT document publishes:

```text
corrected FiO2 = FiO2 * (local barometric pressure / 760)
corrected P/F = PaO2 / corrected FiO2
```

The international Global Definition article instead publishes:

```text
corrected P/F = (PaO2 / FiO2) * (local barometric pressure / 760)
```

For pressures below 760 mmHg, the AMIB/SBPT expression increases the ratio and the international expression decreases it. The primary result preserves the AMIB/SBPT protocol. With a local pressure entered, the calculator also displays the international ratio and the numerical band calculated from that ratio. Each equation is applied before rounding.

## Runtime and tests

- The form calls `evaluatePao2Fio2` asynchronously. `lean/MedCalc/Calculators/Pao2Fio2.lean` produces the same structured evaluation in the PWA and API.
- Required population, PaO2, FiO2, and intubation/PEEP fields begin blank; missing data does not produce a ratio.
- Optional barometric pressure is limited to `300-760 mmHg`.
- Tests cover fixture parity, below/at/above P/F 300, 200, and 100, raw-before-rounding classification, FiO2 normalization, formal versus numeric-only categories, Brazilian altitude arithmetic and divergence warning, input bounds, missing fields, and pediatric rejection.

## Limitations

The calculator does not assess predisposing factor, one-week timing, bilateral imaging, edema origin, HFNO/NIV settings, or other causes of hypoxemia. It does not implement the resource-limited or pediatric definitions. Because the two current source formulas for altitude conflict materially, the corrected value must not be treated as independently validated.
