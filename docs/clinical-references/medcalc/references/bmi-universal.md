# BMI Universal / Growth Calculator

Last documentation review: 2026-11-21

Status: source-gated implementation summary. The active calculator supports standard WHO/CDC growth references, CDC adult/child BMI categories, and CDC/Zemel Down syndrome growth charts. Other special-population and preterm LMS modes remain visible for discovery but blocked from clinical output until their tables are fully reconciled to primary sources.

## Implemented Sources

- WHO Child Growth Standards (2006) and WHO head-circumference standards, represented in local LMS arrays.
- CDC Growth Charts (2000), represented in local LMS arrays.
- CDC BMI categories for adults and children/teens.
- CDC/Zemel Down syndrome LMS tables from the Pediatrics supplemental tables archived by CDC Stacks.
- Ministério da Saúde/SISVAN, *Orientações para coleta e análise de dados antropométricos em serviços de saúde* (2011), for the Brazilian reference pathway.
- The preterm pathway links to the official INTERGROWTH-21st calculator for postmenstrual age. The application has no authorized, verified Fenton 2013 numerical LMS table. The published Fenton parameters were provided for research without permission for public redistribution in the Chou et al. study (2023, Data availability).

### Original publications

- [WHO growth standards for length, weight and BMI (2006)](https://www.who.int/publications/i/item/924154693X)
- [WHO circumference and skinfold standards (2007)](https://www.who.int/publications/i/item/9789241547185)
- [NCHS methods for the 2000 CDC Growth Charts (2002)](https://stacks.cdc.gov/view/cdc/6451)
- [Fenton and Kim, revised preterm growth chart (2013)](https://doi.org/10.1186/1471-2431-13-59)

## Whitebook inventory coverage

- `IMC e Obesidade Pediátrica`: covered by the pediatric BMI/growth path and searchable through metadata tag `imc e obesidade pediátrica`.

## Dataset Inventory

| Dataset | Measurements | Age range | Sexes | Source | Runtime status | Provenance status |
| --- | --- | --- | --- | --- | --- | --- |
| `standard` WHO/CDC | BMI, height/length, weight, head circumference | WHO 0-60 months; CDC mostly 24-240 months; CDC weight 24-240 months | M/F | WHO 2006/2007 PDFs, CDC 2000 PDF | Active default; WHO for younger children, CDC for older children where implemented | WHO monthly XLSX and CDC monthly CSV LMS rows reconciled on 2026-09-13 |
| `down-syndrome` | Height/length, weight, BMI, head circumference | Weight 0-240 months; height/head circumference 1-240 months; BMI 24-240 months | M/F | CDC Down syndrome growth charts / Zemel 2015 supplemental LMS tables | Active for source-backed percentiles/z-scores; no automatic nutritional category | Primary source cited and local LMS rows replaced from CDC/Pediatrics supplemental tables |
| `turner-syndrome` | Height, weight, BMI | 2–20 years in the Brazilian charts | F | SBP, Carpini-Dantas et al. | External charts | No locally reconciled coefficients |
| `achondroplasia` | Varies by chart | Up to age 20, depending on measure | M/F | European charts in the SBP collection | External charts | No locally reconciled coefficients |
| `preterm` | Weight, length, head circumference | Varies by study and postmenstrual age | M/F | Fenton 2013 and INTERGROWTH-21st | External charts and the authors’ INTERGROWTH calculator | Fenton coefficients were not cleared for redistribution |
| `williams-beuren` | Height and weight in the SBP charts | 2–18 years | M/F | SBP, Strafacci et al. | External charts | No locally reconciled coefficients |

The 2,292 LMS rows were compared on 2026-11-21 against the official files below and the Zemel supplement (6,876 coefficients). Down weight, height and head circumference use one cohort through age 35 completed months, then the older cohort from 36 months. BMI starts at 24 months in the older cohort.

## Current Code-Backed Rules

- BMI formula: `weightKg / (heightCm / 100) ** 2`.
- Public evaluation parses the schema before calculation; negative, non-integer age, unsupported sex, and invalid preterm gestational-age inputs fail instead of reaching the growth engine.
- Age <240 months uses standard pediatric growth references when a compatible measurement is available.
- Age >=240 months uses adult BMI classification.
- Standard adult BMI now accepts ages beyond 240 months; the prior schema ceiling made the advertised adult path fail whenever an adult birth date was supplied.
- The active standard pediatric path is explicitly WHO through 23 months and CDC from 24 through 239 months. This is not the Brazilian SISVAN pathway: SISVAN adopts WHO 2006 for children under 5 and WHO 2007 from 5 through 19 years. The divergence is visible in the interpretation and those percentiles/categories must not be interchanged.
- Down syndrome output stops at the source-backed 240-month boundary and never falls through to a standard adult classification.
- Active populations: `standard`, `down-syndrome`.
- Unsupported populations (`turner-syndrome`, `achondroplasia`, `preterm`, `williams-beuren`) return an explicit source-pending invalid growth result and no classification.
- Down syndrome BMI uses Zemel 2015 LMS tables from 24-240 months. Down syndrome height/head circumference require age >=1 month; weight supports birth-240 months.
- Supported measures include BMI, height, weight, head circumference, and recumbent length. For the standard population, `length` selects WHO length-for-age through 23 completed months.

## Current Classification

Pediatric BMI percentile classification in `BmiUniversal.lean` follows CDC child/teen BMI categories for age 2-19 years:

- BMI before 24 months: percentile may be displayed, but no CDC child/teen BMI category is assigned.
- BMI age 24-239 months: <P5 underweight, P5-<P85 healthy weight, P85-<P95 overweight, >=P95 obesity.
- Height: <P3, P3-P97, >P97.
- Weight: <P3, P3-P9, P10-P97, >P97.
- Head circumference: <P3, P3-P97, >P97.
- Down syndrome curves return percentile and z-score against the CDC/Zemel reference; the app does not assign an automatic nutritional category from those special-population percentiles.

Adult BMI classification in `BmiUniversal.lean` follows CDC adult categories:

- <18.5: underweight.
- 18.5-24.99: normal range.
- 25-29.99: overweight.
- >=30: obese.

## Implementation Files

- Growth engine, chart data and interpretation: `lean/MedCalc/Calculators/BmiUniversal.lean`
- LMS data: `lean/MedCalc/Calculators/BmiUniversalData.lean`
- Async adapter: `src/apps/neonatal-pediatrics/bmi-universal/calculate.ts`
- Schema: `src/apps/neonatal-pediatrics/bmi-universal/schema.ts`
- Metadata: `src/apps/neonatal-pediatrics/bmi-universal/metadata.ts`
- Fixtures/tests: `src/apps/neonatal-pediatrics/bmi-universal/fixtures.ts`, `src/apps/neonatal-pediatrics/bmi-universal/calculate.test.ts`

## Limitations And Non-Goals

- The app does not diagnose endocrine, genetic, nutritional, or chronic disease causes of growth variation.
- The app does not provide treatment plans, growth hormone eligibility, feeding plans, or specialist referral thresholds beyond current interpretation copy.
- Standard WHO/CDC LMS arrays were reconciled to the primary data files on 2026-09-13. Published median and tail fixtures protect sex, age, percentile and chart mapping; this does not make growth charts a diagnostic instrument.

## Changes From This Audit

- Restored special-population discovery and selector visibility.
- Replaced the legacy Down syndrome arrays with LMS rows extracted from the CDC/Pediatrics supplemental tables and re-enabled Down syndrome percentile/z-score output.
- Kept Turner, achondroplasia, preterm, and Williams-Beuren modes source-pending instead of reactivating unreconciled arrays.

## Adult pathways and interpretation

When a user selects the adult CDC pathway, the result identifies the absolute BMI category and actual reported age is omitted if unknown. For SISVAN older adults (≥60 years), BMI ≤22 is low weight, BMI >22 and <27 is eutrophic, and BMI ≥27 is overweight. The prepregnancy pathway requires weight before pregnancy, uses the standard adult baseline cutoffs, and refers gestational monitoring to the appropriate weight-gain chart. It does not classify current pregnancy weight with the adult BMI thresholds.

For WHO weight and BMI, extreme z-scores follow the linear extension outside ±3 SD described in the WHO methods manual. Weight, stature and head circumference report reference percentiles without assigning obesity, undernutrition, microcephaly or macrocephaly from one measurement alone. Before age 2, the CDC recommends weight-for-length for nutritional assessment. The infant WHO BMI percentile in this tool is descriptive.

## Remaining Gaps

- Reconcile Turner, achondroplasia, Williams-Beuren, and preterm LMS arrays against a primary source or replace them with traceable extracted data.
- Implement the Brazilian WHO 2006/2007 standard path (or expose a separately sourced reference selector) before describing pediatric results from 24 months onward as SISVAN-compatible. The current visible CDC path remains available only as an explicitly identified international reference.
- Preterm numerical output locally requires compatible postmenstrual-age data and authorized published parameters. The online INTERGROWTH reference is available from its authors.
- Replace sparse local Turner, achondroplasia, and Williams-Beuren arrays if more complete public/authorized datasets are available.

## Source Links

- WHO Child Growth Standards: https://www.who.int/tools/child-growth-standards
- Ministério da Saúde/SISVAN anthropometry guidance: https://www.gov.br/saude/pt-br/composicao/saps/vigilancia-alimentar-e-nutricional/arquivos/orientacoes-para-a-coleta-e-analise-de-dados-antropometricos-em-servicos-de-saude
- WHO 2007 growth reference (5-19 years): https://www.who.int/tools/growth-reference-data-for-5to19-years
- CDC Growth Charts: https://www.cdc.gov/growthcharts/cdc-growth-charts.htm
- CDC Growth Charts LMS data files: https://www.cdc.gov/growthcharts/cdc-data-files.htm
- CDC child and teen BMI categories: https://www.cdc.gov/bmi/child-teen-calculator/bmi-categories.html
- CDC adult BMI categories: https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html
- [Older-adult BMI, Ministry of Health](https://linhasdecuidado.saude.gov.br/portal/obesidade-no-adulto/unidade-de-atencao-primaria/rastreamento-diagnostico/)
- [Prepregnancy classification, Ministry of Health, Quadro 7](https://bvsms.saude.gov.br/bvs/publicacoes/guia_organizacao_vigilancia_alimentar_nutricional.pdf)
- [Sociedade Brasileira de Pediatria, clinical charts for Turner syndrome, achondroplasia and Williams–Beuren syndrome](https://www.sbp.com.br/departamentos/endocrinologia/graficos-de-crescimento/).
- [Chou et al. 2023, Fenton data access](https://pmc.ncbi.nlm.nih.gov/articles/PMC10509139/)
- [Official INTERGROWTH-21st preterm calculation](https://intergrowth21.ndog.ox.ac.uk/preterm/en/ManualEntry)
- INTERGROWTH-21st DOI: https://doi.org/10.1016/S2214-109X(15)00163-1
- CDC Down syndrome growth charts: https://www.cdc.gov/birth-defects/hcp/down-syndrome-growth-charts/index.html
- CDC Stacks Zemel supplemental tables: https://stacks.cdc.gov/view/cdc/45951
- Zemel Down syndrome PubMed/DOI: https://pubmed.ncbi.nlm.nih.gov/26504127/
- Williams-Beuren Brazilian charts PubMed/DOI: https://pubmed.ncbi.nlm.nih.gov/38182127/
- Achondroplasia CLARITY growth article DOI: https://doi.org/10.1186/s13023-021-02141-4
- Turner syndrome clinical guideline: https://kinder-jugendheilkunde.meduniwien.ac.at/fileadmin/content/OE/kinder-jugendheilkunde/dokumente/spezialambulanzen/endokrinologie/turnersyndrom/Guidelines_Gravholt_et_al.pdf

## Standard growth data correction — 2026-09-13

The previous local WHO/CDC arrays contained incorrect LMS parameters. This changed percentiles and could change clinical categories: a boy aged 120 completed months, weighing 35 kg and measuring 140 cm (BMI 17.8571), previously displayed approximately P96 / obesity; the reconciled CDC data give P70.59293, z=0.54153134, healthy weight. The existing CDC category cutoffs (<P5, P85 and P95) are unchanged. The 6-month male infant fixture (7.5 kg, 67 cm) changes from P37.47 to P32.48 against the official WHO BMI table.

All 218 source rows per sex (24, 24.5, ..., 239.5, 240 months) are retained for each CDC measurement. The existing linear interpolation of LMS parameters is retained for ages between source rows, as permitted by CDC; source ages are not rounded or shifted. All 61 monthly WHO rows per sex are retained for BMI, length/height, weight and head circumference. At 24 months WHO BMI/height use the standing-height table; the active app already changes BMI/height/weight to CDC at 24 months. The old unused WHO 5–19-year height and 5–10-year weight approximations were removed.

The chart now restricts infant BMI/height/weight curves to 0–23 months (WHO) and starts the older-child curves at 24 months (CDC), avoiding a line assembled from two references under a WHO label. Head circumference retains WHO through 60 months. Fifty independent published median/tail fixtures cover all seven measurements for both sexes and different ages; the public evaluator and the chart are also checked. WHO printed tail values are rounded to 0.1 unit, so tests bracket the published measurement by 0.05 rather than assuming unrounded z-scores.

Source files (retrieved 2026-09-13; SHA-256 records extraction provenance):

| File | SHA-256 |
| --- | --- |
| [bmi_boys_2-to-5-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/body-mass-index-for-age/bmi_boys_2-to-5-years_zscores.xlsx?sfvrsn=73010c9b_5) | `874063e82b4592e4d2dc8b7534861d759541548abe38269fba50ba3861e9aff1` |
| [bmi_girls_0-to-2-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/body-mass-index-for-age/bmi_girls_0-to-2-years_zscores.xlsx?sfvrsn=2be9859c_7) | `daf06e553ef31c7100cbb7f27fa9ddc8a9e9326167865b07ee8c1268931e1eb6` |
| [bmi_girls_2-to-5-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/body-mass-index-for-age/bmi_girls_2-to-5-years_zscores.xlsx?sfvrsn=452aca36_7) | `9e27264b319e9290fc32b7896894da6c5b41b4f471695f2e13016cae8f329973` |
| [bmi_boys_0-to-2-years_zcores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/body-mass-index-for-age/bmi_boys_0-to-2-years_zcores.xlsx?sfvrsn=df725cc9_7) | `1d5e9e0062795ec5e7b06f1e36c23bea32d6f554840bef5a755cc0b47858e1b0` |
| [lhfa_boys_0-to-2-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/length-height-for-age/lhfa_boys_0-to-2-years_zscores.xlsx?sfvrsn=30e044c_9) | `ccfd8e455141c9a39dd728d99b7d7e080a925b06ea4a4d7592229665713dba54` |
| [lhfa_boys_2-to-5-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/length-height-for-age/lhfa_boys_2-to-5-years_zscores.xlsx?sfvrsn=17e5ad91_9) | `a44ed06039e0a9dd6920e4a4d928395c541c9732662e49eacd489d2194ccc80d` |
| [lhfa_girls_0-to-2-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/length-height-for-age/lhfa_girls_0-to-2-years_zscores.xlsx?sfvrsn=e9e66a95_11) | `6757f5eb96b51ab5cdb4828105929c78b1fb3d73b0fd8fa65682ad9f60f8c083` |
| [lhfa_girls_2-to-5-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/length-height-for-age/lhfa_girls_2-to-5-years_zscores.xlsx?sfvrsn=2ec187b9_11) | `a976c56a6d36885cc32bf77c5539ca066e396ef2adad06011cd71d9eb0f0eb5c` |
| [wfa_boys_0-to-5-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/weight-for-age/wfa_boys_0-to-5-years_zscores.xlsx?sfvrsn=97a05331_9) | `f8f5a77b944ff7a8c1524e76f9d33f8a93cc423d23c2e7f2b10ba6b96a428e69` |
| [wfa_girls_0-to-5-years_zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/weight-for-age/wfa_girls_0-to-5-years_zscores.xlsx?sfvrsn=4c03b8db_7) | `01e9a6fda2f3723dbc74d3c86bfbfcb9f6d474367d1d7b4a804501a2debd2ef1` |
| [hcfa-boys-0-5-zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/head-circumference-for-age/hcfa-boys-0-5-zscores.xlsx?sfvrsn=adf57aa4_8) | `296038a15de807ee74940627bd1ddc638e68b223b410b4ca3ccf1ff4a8b5770a` |
| [hcfa-girls-0-5-zscores.xlsx](https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/indicators/head-circumference-for-age/hcfa-girls-0-5-zscores.xlsx?sfvrsn=8f959f88_6) | `134cd53ca39f0f55b0b3c2bc6c94278c83d9945842bc64088464f73effcd12e7` |
| [bmiagerev.csv](https://www.cdc.gov/growthcharts/data/zscore/bmiagerev.csv) | `cbeea0e8d500ee15c652f3fdc45bcd02cb9c15d4d1e86f4d8048bbfea8d166e5` |
| [statage.csv](https://www.cdc.gov/growthcharts/data/zscore/statage.csv) | `45130d2a9d7c50c54a47e7ba626b66c61d4554bc2d901198cedd9419a53f7251` |
| [wtage.csv](https://www.cdc.gov/growthcharts/data/zscore/wtage.csv) | `3406c9d125bcb69c062a9e84eb8c0209bfe9346542bdc1d308643750dcc241b7` |

The CDC BMI chart plots P3, P5, P10, P50, P85, P95 and P97, the published range of the original LMS curves. It no longer extrapolates a Z+3 line that can produce extreme BMI values. Percentile labels preserve decimal values where needed instead of rounding to P0 or P100. Chart animations are disabled so a new measurement cannot briefly display the preceding curve. This does not implement the separate CDC 2022 extended-BMI method.
