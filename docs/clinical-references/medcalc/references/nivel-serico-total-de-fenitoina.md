# Nível sérico total de fenitoína

Last documentation review: 2026-11-21

## Implemented scope

Calculator: `src/apps/internal-medicine/nivel-serico-total-de-fenitoina/`

Adult-only calculator for a measured total phenytoin concentration. It can show a revised Winter-Tozer/Sheiner-Tozer estimate of normalized total concentration, but it does not classify that estimate as therapeutic or toxic when protein binding may be altered. In those cases the result explicitly requires a measured free phenytoin level.

The altered-binding screen is explicit and has no silent defaults: hypoalbuminemia, significant renal dysfunction/uremia, hepatic disease, pregnancy, critical illness/ICU, and a protein-binding displacer or other relevant binding alteration.

## Whitebook inventory coverage

- `Nível Sérico Total de Fenitoína`: implemented as a dedicated searchable module with tags for fenitoína, phenytoin, Sheiner-Tozer, Winter-Tozer, albumin, uremia, free level, and adult use.

## Sources and formulas

- Current US prescribing information directs monitoring of the unbound fraction in renal or hepatic disease and in hypoalbuminemia. Source: https://www.dailymed.nlm.nih.gov/dailymed/getFile.cfm?setid=31e8a777-75b1-4f48-9682-0bcc3189ad26&type=pdf
- StatPearls notes that phenytoin is highly albumin-bound, has a usual total therapeutic window of 10-20 mg/L, and total concentrations may mislead when protein binding is reduced. Source: https://www.ncbi.nlm.nih.gov/books/NBK482444/
- StatPearls Antiepileptic Drug Monitoring describes the limitations of relying on total concentration when binding is altered. Source: https://www.ncbi.nlm.nih.gov/books/NBK482298/
- A 2022 evaluation in critically ill patients found direct free-level measurement more reliable than equation-based estimates for dose individualization. Source: https://pubmed.ncbi.nlm.nih.gov/35836626/
- Cheng et al. derived the 0.275 albumin coefficient in an adult hospital population but required external validation and found all tested equations performed poorly in critical care. DOI: https://doi.org/10.4212/cjhp.v69i4.1573
- Montgomery et al. found that no tested coefficient achieved greater than 45% P20 accuracy in severe kidney dysfunction with hypoalbuminemia and concluded that free phenytoin should be measured directly when hypoalbuminemia and kidney dysfunction coexist. DOI: https://doi.org/10.1002/phar.2273
- Conselho Federal de Farmácia. _Monitorização_ (2022), educational case using the traditional coefficient 0.2 for hypoalbuminemia: https://admin.cff.org.br/src/uploads/publicacao/arquivo/954b6b8068bbdb7fc685366d4d95c38d8058dc0b.pdf
- Support equation when a normalized-total estimate is shown: `estimated normalized total = measured total / ((albumin coefficient * albumin g/dL) + 0.1)`.
- Implemented coefficient for hypoalbuminemia without significant renal dysfunction/uremia: 0.275 when albumin is <3.2 g/dL.
- Implemented coefficient for documented creatinine clearance <20 mL/min and albumin <3.2 g/dL: 0.2. A renal/uremic flag alone does not establish that clearance.
- At albumin ≥3.2 g/dL no equation is applied. At exactly 3.2 g/dL the application still flags the measured free level. The July 2020 NHS Dumfries and Galloway protocol specifies both strict cutoffs in the Phenytoin section.
- The usual measured-total reference range is 10-20 mcg/mL. Classification uses the raw value; display rounds to 1 decimal place.

## Safety behavior

- Any equation use or reported altered-binding context produces `free-level-required`, a warning-colored result, and a recommendation to obtain a free level.
- The UI explicitly shows the material divergence between the CFF educational example (traditional coefficient 0.2 for hypoalbuminemia) and the implemented Cheng coefficient 0.275. It does not mix equations and makes measured free phenytoin authoritative.
- A corrected/normalized total estimate never receives a green “therapeutic” classification.
- Hepatic disease, pregnancy, critical illness/ICU, and displacement/other binding alterations also suppress classification even when albumin is normal and no correction equation is applied.
- Only an adult measured total with normal albumin and no reported altered-binding context may be classified against the usual total range.
- Dose changes must not be based on the normalized-total estimate alone.

## Tests

- Fixture for adult hypoalbuminemia that preserves raw equation precision but requires a free level instead of classifying the estimate as elevated.
- Boundary tests below, at, and above measured-total limits when no altered-binding context exists.
- Tests for both revised coefficients, raw-versus-rounded behavior, and normal-albumin no-correction behavior.
- One safety test for each explicit binding context proving that the result requires a free level and never uses the success tone.
- Adult-scope, invalid-input, result-schema, and complete-form parsing tests.

## Limitations

The equation produces an estimate, not a measured free concentration. Free phenytoin, toxicity signs, sampling time, steady state, dose history, interactions, and local therapeutic drug monitoring policy remain authoritative.
