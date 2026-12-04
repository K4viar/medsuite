# Doses para sequência rápida de IOT

Last reviewed: 2026-08-01.

## Implemented scope

Calculator: `src/apps/critical-care/doses-para-sequencia-rapida-de-iot/`.

This module is a non-prescriptive calculation aid for an adult (18–120 years) rapid
sequence intubation (RSI) workflow. It displays IV reference doses and an explicit
per-drug range for common induction agents and neuromuscular blockers:

| Medication | Role | Reference dose | Displayed range |
| --- | --- | ---: | ---: |
| Etomidate | Induction | 0.3 mg/kg | 0.2–0.6 mg/kg |
| Ketamine | Induction | 2 mg/kg | 1–2 mg/kg |
| Propofol | Induction | 2 mg/kg | 1.5–3 mg/kg |
| Succinylcholine | Neuromuscular blockade | 1.5 mg/kg | 1–2 mg/kg |
| Rocuronium | Neuromuscular blockade | 1.2 mg/kg | 0.6–1.2 mg/kg |

The ranges are decision-support displays, not instructions to administer every drug.
Choose one induction agent and one neuromuscular blocker only after assessing the
patient, airway, contraindications, hemodynamics, monitoring, and local protocol.
The calculator does not provide vial concentration, preparation, volume, timing,
post-intubation sedation, or airway rescue instructions.

The UI requires an explicit drug selection, or confirmation that the same scalar applies to all five, followed by a weight basis (`total-body-weight` or
`protocol-defined`) and applies that weight only to the selected drug or to the explicitly requested comparison. Existing API calls without a medication continue to return the comparative panel. It does not
automatically select ideal, adjusted, lean, or other drug-specific scalars. In obesity,
very low body weight, edema, amputation, pregnancy, or other extremes, use the
drug-specific scalar and institutional pathway outside this module and do not reuse
the displayed totals without review. The ABRAMEDE/ABESO obesity position statement (Table 2) gives drug-specific scalars. SOBA distinguishes total weight for depolarizing and lean weight for nondepolarizing relaxants. DailyMed specifies actual body weight for its initial 0.6 mg/kg rocuronium dose in obesity; this label does not establish actual weight for the full rapid-sequence range.

## Clinical safety gates

- Adult age and positive-finite-weight checks are input guardrails, not a substitute
  for a clinical assessment. There is no universal upper body-weight cutoff in the
  selected dosing sources; very high or very low values still require confirmation of
  the drug-specific scalar and any local maximum before use. Pediatric, neonatal,
  and age-inappropriate pathways are out of scope.
- A calculation is blocked until the user confirms that RSI is indicated and that a
  trained team, monitoring, oxygenation/ventilation, IV access, and a rescue-airway
  plan are ready. A false or missing confirmation cannot produce a result.
- The result is labelled **not prescriptive**. Confirm the drug presentation,
  concentration, route (IV), final dose, and local rounding policy before administration.
- Use a sedative-hypnotic when a neuromuscular blocker is given; prepare post-
  intubation analgesia/sedation. A paralysed, conscious patient must not be left
  without adequate anesthesia.
- Do not use succinylcholine in its labelled contraindications (for example,
  myopathies, hypersensitivity, personal/family malignant hyperthermia, or the acute
  phase after major burns, multiple trauma, extensive denervation, or upper motor
  neuron injury). Review hyperkalemia risk and pseudocholinesterase deficiency.
- Avoid rocuronium with known hypersensitivity to rocuronium or other neuromuscular
  blocking agents; ensure ventilation and appropriate monitoring/antagonism because
  its block may be prolonged.
- Ketamine can increase blood pressure and heart rate and is unsuitable when a blood-
  pressure rise is dangerous. Propofol can cause dose-dependent hypotension and often
  needs reduction in elderly, debilitated, or ASA III–IV patients. Etomidate has no
  analgesic effect and may suppress adrenal function. Shock, cardiovascular disease,
  raised intracranial pressure, and other instability require clinician-directed
  selection and titration.

## Sources and formulas

- Associação de Medicina Intensiva Brasileira (AMIB) and Sociedade Brasileira de
  Pneumologia e Tisiologia (SBPT), *Orientações Práticas de Ventilação Mecânica*
  (2023 update, published portal PDF 2024), chapters C.7–C.8. The RSI table gives
  etomidate 0.3 mg/kg, ketamine 1–2 mg/kg, propofol 1.5–3 mg/kg, succinylcholine
  1.5 mg/kg, and rocuronium 1.5 mg/kg. The same document has a general neuromuscular
  blocker table with different ranges; this module therefore exposes ranges and asks
  the clinician to follow the chosen local protocol. Source:
  https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/18120131/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-17.pdf
- Ministério da Saúde (Brazil), *Orientações sobre intubação orotraqueal em pacientes
  com COVID-19*, page updated 2025-01-31. Its pandemic-specific adult table lists
  ketamine 2 mg/kg, etomidate 0.3 mg/kg, propofol 2 mg/kg, succinylcholine 1.5 mg/kg,
  and rocuronium 1.2 mg/kg. It is corroborating context, not a universal protocol:
  https://www.gov.br/saude/pt-br/assuntos/saude-de-a-a-z/c/covid-19/publicacoes-tecnicas/recomendacoes/orientacoes-sobre-intubacao-orotraqueal-em-pacientes-com-covid-19
- Society of Critical Care Medicine (SCCM), *Guidelines for Rapid Sequence
  Intubation in the Critically Ill Adult Patient* (2023). Recommends a sedative-
  hypnotic with an NMBA and either rocuronium or succinylcholine when there is no
  known succinylcholine contraindication; it does not set dose numbers:
  https://www.sccm.org/clinical-resources/guidelines/guidelines/guidelines-rapid-sequence-intubation
- U.S. FDA DailyMed labels: rocuronium RSI 0.6–1.2 mg/kg IV,
  https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=ad34ecc7-ff1f-4ee5-a235-e453873d0313;
  etomidate usual adult 0.3 mg/kg (individualize 0.2–0.6 mg/kg),
  https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=f38fad46-f2dd-4692-a2a9-a13d0a717bf8;
  succinylcholine contraindications and hyperkalemia warnings,
  https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=cb5b3361-9099-4a12-b545-f1e50b0781dd;
  propofol induction dose adjustments, PDF:
  https://dailymed.nlm.nih.gov/dailymed/getFile.cfm?setid=5ec25932-6c21-4cd5-8f60-80761f2e20a6&type=pdf;
  ketamine IV dosing and blood-pressure warning,
  https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=b96a0a23-3ca0-4a92-bd8b-1e9921931772.

The ABRAMEDE/ABESO position statement specifies body-weight scalars for each of the five agents in Table 2. Its obesity-specific dose ranges may differ from the adult reference panel. [Position statement](https://www.scielo.br/j/aem/a/pK4f34pX7XQ8TsBCjtP3jjj/?lang=en). The SOBA guideline distinguishes depolarizing and nondepolarizing neuromuscular blockers. [SOBA](https://doi.org/10.1111/anae.16647).

The five linked product labels describe formulation-specific administration. Concentrated ketamine requires appropriate dilution for IV use. Propofol is a ready-to-use emulsion. The selected succinylcholine label specifies dilution for continuous infusion. The etomidate and rocuronium labels identify their injectable solutions, and the rocuronium label specifies compatibility. The panel returns mg, so it cannot select a diluent or verify a volume for a particular vial.

Formula: `dose (mg) = entered weight (kg) × dose (mg/kg)`.

The displayed total doses and range endpoints are rounded to one decimal milligram for
readability (`roundTo(..., 1)`). This display rounding is not a replacement for the
institution's dose-rounding, concentration, or maximum-dose policy. Recalculate and
recheck whenever the weight basis or protocol changes.

## Tests

- Adult fixture for a 70 kg patient, including all five drugs, route, ranges, and
  interpretation warnings.
- Scaling at 100 kg and decimal-weight rounding (including decimal range endpoints).
- Adult age boundaries, positive finite weights including a value above 300 kg, and
  rejection of pediatric/non-positive/non-finite values, fractional age, missing
  weight basis, and a negative safety confirmation.
- Form-to-schema tests prove there are no unsafe defaults and that the explicit safety
  confirmation is required.
- Result-schema test protects the adult/IV/non-prescriptive contract.

## Limitations

Agent choice, contraindications, pretreatment, delayed-sequence intubation, difficult-
airway strategy, pediatric/neonatal dosing, drug-specific weight scalar, peri-
intubation shock, maximal doses, preparation/volume, neuromuscular monitoring,
reversal, and post-intubation sedation remain clinician and local-protocol decisions.
