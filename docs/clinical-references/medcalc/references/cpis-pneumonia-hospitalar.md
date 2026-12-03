# Escore CPIS (Pneumonia Hospitalar)

Last reviewed: 2026-11-21.

Whitebook coverage: `Escore CPIS (Pneumonia Hospitalar)`.

Implemented applicability gates:

- adult patient;
- invasive mechanical ventilation;
- clinical suspicion of ventilator-associated pneumonia after more than 48 hours of ventilation.

All three conditions must be explicitly confirmed. Otherwise, the module does not calculate CPIS.

Implemented score:

```text
temperature: 0-2
leukocytes: 4,000-11,000/mm3 = 0; <4,000 or >11,000/mm3 = 1;
             abnormal total leukocyte count plus bands >=500/mm3 = 2
tracheal secretions: rare = 0; abundant/non-purulent = 1; abundant and purulent = 2
radiograph: 0-2
endotracheal aspirate culture: 0-2
oxygenation: 0 or 2
total: 0-12
classic cutoff for increased suspicion: >6
```

The current module implements the original six-domain CPIS, with the semiquantitative categories in the original Table 1, p. 1122. It does not separately implement the optional radiographic-progression item sometimes described for 72-hour reassessment variants.

The 2-point leukocyte category requires both an abnormal total leukocyte count and at least 500 bands/mm3. Bandemia alone is not a valid 2-point category in the source table.

For tracheal secretions, sum the 0–4+ volume grades recorded at each aspiration over 24 hours. A sum below 14 scores 0. At or above 14, assign 1 point without purulence or 2 with purulence. A culture grade above 1+ gains a second point only when the same pathogen has a Gram stain grade above 1+.

Limitations:

- The published categorical table leaves temperatures from 36.1 °C through 36.4 °C without an explicit score. The UI preserves that source gap instead of assigning either adjacent category; do not infer a CPIS temperature point for this interval without a locally adopted rule.
- CPIS is a legacy aid for suspected ventilator-associated pneumonia in mechanically ventilated patients. A value at or below 6 is indeterminate, not a rule-out result.
- The 1991 development study examined only 28 patients requiring prolonged mechanical ventilation. Its proposed cutoff correlated with quantitative lower-respiratory bacterial burden; it was not an independently validated diagnostic gold standard.
- The current ATS/IDSA adult HAP/VAP guideline prefers clinical criteria alone rather than CPIS plus clinical criteria when deciding whether to start antibiotics, and suggests not using CPIS to guide discontinuation.
- CPIS does not confirm or exclude VAP/PAV and must not independently decide whether antibiotics are started or stopped.
- The current Brazilian national source is the Anvisa surveillance and mandatory-notification definition. It applies its own imaging, clinical, temporal and microbiological criteria and does not adopt CPIS as the national definition.
- The Anvisa definition includes adults and children older than 1 year. This implementation remains adult-only because the original CPIS development population was adult and this audit did not validate a pediatric CPIS pathway.

Current-role assessment:

- Original instrument: historical six-domain adjunct, cutoff `>6`, developed against quantitative bronchoalveolar bacterial burden in prolonged mechanical ventilation.
- Brazil: no current national clinical guideline endorsing CPIS to diagnose PAV or direct antimicrobial treatment was identified. Anvisa's 2024 national surveillance definition is the applicable official source and must not be replaced by CPIS.
- International: the current ATS/IDSA HAP/VAP guideline explicitly prefers clinical criteria for antibiotic initiation and advises against CPIS-guided discontinuation. The score is therefore retained only as a clearly labeled legacy adjunct.
- The IDSA guideline-status page lists a replacement HAP/VAP guideline as in development for late 2026; no replacement was published at this review date, so the 2016 recommendation remains the current official guidance.
- Documented gap: no current Brazilian national clinical recommendation specifically assigning CPIS a treatment role was found. The module does not infer one.

References:

- Pugin J, Auckenthaler R, Mili N, Janssens JP, Lew PD, Suter PM. Diagnosis of ventilator-associated pneumonia by bacteriologic analysis of bronchoscopic and nonbronchoscopic blind bronchoalveolar lavage fluid. Am Rev Respir Dis. 1991;143(5 Pt 1):1121-1129. doi:10.1164/ajrccm/143.5_Pt_1.1121.
- Fartoukh M, Maitre B, Honoré S, Cerf C, Zahar JR, Brun-Buisson C. Diagnosing pneumonia during mechanical ventilation: the Clinical Pulmonary Infection Score revisited. Am J Respir Crit Care Med. 2003;168(2):173-179. doi:10.1164/rccm.200212-1449OC.
- Rotstein C, Evans G, Born A, et al. Clinical practice guidelines for hospital-acquired pneumonia and ventilator-associated pneumonia in adults. Can J Infect Dis Med Microbiol. 2008;19(1):19-53. doi:10.1155/2008/593289.
- Kalil AC, Metersky ML, Klompas M, et al. Management of Adults With Hospital-acquired and Ventilator-associated Pneumonia. Clin Infect Dis. 2016;63(5):e61-e111. doi:10.1093/cid/ciw353. Current IDSA guideline page: https://www.idsociety.org/practice-guideline/hap_vap/
- Agência Nacional de Vigilância Sanitária. Critérios Diagnósticos das Infecções Relacionadas à Assistência à Saúde. Nota Técnica GVIMS/GGTES/DIRE3/ANVISA nº 03/2026. https://www.saude.sc.gov.br/index.php/pt/servicos/coordenacao-estadual-de-monitoramento-e-prevencao-de-infeccao-em-servicos-de-saude-cempi/notas-tecnicas-cempi/nota-tecnica-n-03-2026-criterios-de-iras/download

Fixture and tests:

- Fixture covers a case above the classic CPIS cutoff without labeling it as diagnostic confirmation or disease severity.
- Tests cover every six-domain CPIS table row, the score 6/7 cutoff boundary around `>6`, maximum score 12, mandatory confirmation of adult status, invasive ventilation and suspected PAV after more than 48 hours, missing domains, current-role warnings, and rejection of ambiguous bandemia-only or purulence-only legacy categories.
