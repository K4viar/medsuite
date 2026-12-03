module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Ranson

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "ranson-pancreatite"
def clinicalVersion := "2.1.0"

inductive Direction where
  | above | below

structure Criterion where
  key : String
  label : String
  displayUnit : String
  range : NumberRange
  cutoff : Nat
  direction : Direction := .above
  integer : Bool := false

private def adultAgeRange := NumberRange.fromNats 18 120

def criteria : Vector Criterion 11 := #v[
  { key := "ageYears", label := "Admissão: idade >55 anos", displayUnit := " anos"
    range := adultAgeRange, cutoff := 55, integer := true },
  { key := "wbcPerMm3", label := "Admissão: leucócitos >16.000/mm3", displayUnit := "/mm3"
    range := NumberRange.fromNats 0 500000, cutoff := 16000, integer := true },
  { key := "glucoseMgDl", label := "Admissão: glicose >200 mg/dL", displayUnit := " mg/dL"
    range := NumberRange.fromNats 0 2000, cutoff := 200 },
  { key := "ldhUPerL", label := "Admissão: LDH >350 U/L", displayUnit := " U/L"
    range := NumberRange.fromNats 0 100000, cutoff := 350 },
  { key := "astUPerL", label := "Admissão: AST >250 U/L", displayUnit := " U/L"
    range := NumberRange.fromNats 0 100000, cutoff := 250 },
  { key := "hematocritFallPercentagePoints", label := "Primeiras 48 h: queda do hematócrito >10 pontos percentuais"
    displayUnit := " pontos percentuais", range := NumberRange.fromNats 0 100, cutoff := 10 },
  { key := "bunChangeMgDl", label := "Primeiras 48 h: aumento do BUN >5 mg/dL após hidratação"
    displayUnit := " mg/dL", range := ⟨JsonNum.ofInt (-250), JsonNum.ofNat 250⟩, cutoff := 5 },
  { key := "calciumMgDl", label := "Primeiras 48 h: cálcio <8 mg/dL", displayUnit := " mg/dL"
    range := NumberRange.fromNats 0 30, cutoff := 8, direction := .below },
  { key := "pao2MmHg", label := "Primeiras 48 h: PaO2 <60 mmHg", displayUnit := " mmHg"
    range := NumberRange.fromNats 0 800, cutoff := 60, direction := .below },
  { key := "baseDeficitMEqL", label := "Primeiras 48 h: déficit de base >4 mEq/L", displayUnit := " mEq/L"
    range := NumberRange.fromNats 0 50, cutoff := 4 },
  { key := "fluidSequestrationLiters", label := "Primeiras 48 h: sequestro de fluidos >6 L", displayUnit := " L"
    range := NumberRange.fromNats 0 50, cutoff := 6 }
]

abbrev Input := Vector JsonNum 11

def etiology := "non-gallstone"

def parseInput (json : Value) : Option Input := do
  if json.getStr? "etiology" != some etiology then none
  else criteria.mapM fun criterion => do
    let number ← criterion.range.read json criterion.key
    if criterion.integer && number.toInt?.isNone then none else some number

theorem parseInput_rejects_other_etiologies (json : Value)
    (unconfirmedScope : json.getStr? "etiology" ≠ some etiology) : parseInput json = none := by
  simp [parseInput, unconfirmedScope]

def Criterion.isPositive (criterion : Criterion) (value : JsonNum) : Bool :=
  let actual := ExactRat.ofJsonNum value
  let cutoff := ExactRat.ofNat criterion.cutoff
  match criterion.direction with
  | .above => cutoff.lt actual
  | .below => actual.lt cutoff

theorem above_iff (criterion : Criterion) (value : JsonNum) (direction : criterion.direction = .above) :
    criterion.isPositive value = true ↔ (ExactRat.ofNat criterion.cutoff).ltProp (ExactRat.ofJsonNum value) := by
  simp [Criterion.isPositive, direction, ExactRat.lt_iff_ltProp]

theorem below_iff (criterion : Criterion) (value : JsonNum) (direction : criterion.direction = .below) :
    criterion.isPositive value = true ↔ (ExactRat.ofJsonNum value).ltProp (ExactRat.ofNat criterion.cutoff) := by
  simp [Criterion.isPositive, direction, ExactRat.lt_iff_ltProp]

def flags (input : Input) : Vector Bool 11 :=
  criteria.zipWith Criterion.isPositive input

def score (input : Input) : Nat := (flags input).count true

theorem score_le_eleven (input : Input) : score input ≤ 11 :=
  Vector.count_le_size

theorem each_new_criterion_adds_one (input : Input) (index : Nat) (inRange : index < 11)
    (notPresent : (flags input)[index] = false) :
    ((flags input).set index true).count true = score input + 1 := by
  simp [score, Vector.count_set inRange, notPresent]

theorem equality_at_cutoff_scores_zero (criterion : Criterion) (value : JsonNum)
    (atCutoff : (ExactRat.ofJsonNum value).eqVal (ExactRat.ofNat criterion.cutoff)) :
    criterion.isPositive value = false := by
  unfold ExactRat.eqVal at atCutoff
  cases direction : criterion.direction <;> simp [Criterion.isPositive, direction, ExactRat.lt, atCutoff]

inductive RiskBand where
  | low | increased | high | veryHigh
  deriving DecidableEq

def classify (points : Nat) : RiskBand :=
  if points ≤ 2 then .low
  else if points ≤ 4 then .increased
  else if points ≤ 6 then .high
  else .veryHigh

def RiskBand.key : RiskBand → String
  | .low => "low"
  | .increased => "increased"
  | .high => "high"
  | .veryHigh => "very-high"

def RiskBand.label : RiskBand → String
  | .low => "faixa histórica 0-2"
  | .increased => "faixa histórica 3-4"
  | .high => "faixa histórica 5-6"
  | .veryHigh => "faixa histórica >=7"

def historicalMortality (points : Nat) : String :=
  if points > 8 then "não informada na tabela para 9–11 pontos"
  else match classify points with
    | .low => "~2%"
    | .increased => "~15%"
    | .high => "~40%"
    | .veryHigh => "~100%"

theorem no_mortality_extrapolation (points : Nat) (above : 8 < points) :
    historicalMortality points = "não informada na tabela para 9–11 pontos" := by
  simp [historicalMortality, above]

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .increased => .moderate
  | .high => .high
  | .veryHigh => .critical

def RiskBand.tone : RiskBand → Tone
  | .low => .success
  | .increased => .warning
  | .high | .veryHigh => .danger

theorem historical_bands (points : Nat) :
    (classify points = .low ↔ points ≤ 2) ∧
    (classify points = .increased ↔ 3 ≤ points ∧ points ≤ 4) ∧
    (classify points = .high ↔ 5 ≤ points ∧ points ≤ 6) ∧
    (classify points = .veryHigh ↔ 7 ≤ points) := by
  unfold classify
  split <;> (try split) <;> (try split) <;> (simp <;> omega)

def calculate (input : Input) : SimpleClinicalResult :=
  let scoreFlags := flags input
  let points := score input
  let band := classify points
  let historicalEstimate := historicalMortality points
  let rows := (criteria.zip input).zipWith (fun (criterion, value) present =>
    { label := criterion.label
      value := .str (formatInputNumber value ++ criterion.displayUnit)
      points := some (JsonNum.ofNat present.toNat) : BreakdownItem }) scoreFlags
  { title := "Ranson"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Critérios positivos", value := .num (JsonNum.ofNat points), unit := some "/11" },
      { label := "Mortalidade na série histórica", value := .str historicalEstimate },
      { label := "Escopo", value := .str "adulto, pancreatite não relacionada a cálculos biliares" }
    ]
    breakdown := some rows.toArray
    interpretation :=
      { severity := band.severity
        summary := s!"{points} critério(s) de Ranson: {band.label}; mortalidade {historicalEstimate} na série histórica."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Avalie imediatamente falência orgânica e evolução clínica; não aguarde completar 48 horas para escalar suporte quando houver deterioração.",
          "Para predição precoce rotineira, a diretriz iLATAM-AP 2026 recomenda BISAP e SIRS persistente por sua simplicidade, embora a acurácia também seja limitada."
        ]
        warnings := #[
          { level := .caution
            message := "A mortalidade por faixa é histórica, deriva de cuidados da década de 1970 e não representa probabilidade individual contemporânea." },
          { level := .caution
            message := "O escore completo exige os dados de admissão e das primeiras 48 horas; dado ausente não pode ser tratado como critério negativo." },
          { level := .caution
            message := "Use estes 11 critérios somente em adultos com pancreatite não relacionada a cálculos biliares; a variante biliar tem limiares diferentes." },
          { level := .info
            message := "As diretrizes iLATAM-AP (2026) e IAP/APA (2025) ancoram a gravidade atual em falência orgânica e complicações, não no Ranson isolado." }
        ] }
    extraFields := #[
      ("score", Value.ofNat points),
      ("riskBand", .str band.key),
      ("historicalMortalityEstimate", .str historicalEstimate)
    ] }

theorem no_recommendation_level_based_on_score (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "eleven_point_score_bound",
      "requires_explicit_non_gallstone_etiology",
      "strict_criteria_and_no_points_at_exact_cutoffs",
      "each_new_criterion_adds_one_point",
      "historical_strata_0_to_2_3_to_4_5_to_6_and_7_or_more",
      "no_treatment_recommendation_level_based_on_the_score", "no_mortality_extrapolation_above_eight"
    ]
    unverifiedScope := #[
      "The instrument assumes adult non-gallstone acute pancreatitis and documented admission and first-48-hour measurements.",
      "Gallstone pancreatitis uses a separate ten-criterion variant.",
      "The handbook reports 100% for scores 7–8 only. Scores 9–11 are displayed without a numerical mortality estimate. Contemporary or individual risk calibration is outside the proofs."
    ] }

private def invalidReason (json : Value) : String :=
  let missing := "Informe todos os valores de admissão e das primeiras 48 horas para calcular Ranson sem presumir dados ausentes."
  match json with
  | .obj _ =>
    if (json.getInt? "ageYears").any (· < 18) then
      "Ranson não aplicável a menores de 18 anos nesta implementação adulta."
    else if json.getStr? "etiology" != some etiology then
      "Use este módulo somente para pancreatite não relacionada a cálculos biliares."
    else missing
  | _ => missing

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" (invalidReason json)

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Ranson JH, et al. Surg Gynecol Obstet. 1974;139(1):69-81. https://pubmed.ncbi.nlm.nih.gov/4834279/"
        url := "https://pubmed.ncbi.nlm.nih.gov/4834279/"
        version := "1974" },
      { id := "ref-2"
        citation := "Ranson JH, et al. Surg Gynecol Obstet. 1976;143(2):209-219. https://pubmed.ncbi.nlm.nih.gov/941075/"
        url := "https://pubmed.ncbi.nlm.nih.gov/941075/"
        version := "1976" },
      { id := "ref-3"
        citation := "Ranson JH. Am J Gastroenterol. 1982;77(9):633-638. https://pubmed.ncbi.nlm.nih.gov/7051819/"
        url := "https://pubmed.ncbi.nlm.nih.gov/7051819/"
        version := "1982" },
      { id := "ref-4"
        citation := "Meek K, et al. Arch Surg. 2000;135(9):1048-1052, Table 4. DOI: 10.1001/archsurg.135.9.1048"
        url := "https://doi.org/10.1001/archsurg.135.9.1048"
        version := "2000" },
      { id := "ref-5"
        citation := "Canadian Association of General Surgeons, Committee on Acute Care Surgery. Dynamic Practice Guidelines for Emergency General Surgery, chapter 5, 2018. https://cags-accg.ca/wp-content/uploads/2019/07/ACS-Handbook-CPG-Ch-5-Risk-Prediction.pdf"
        url := "https://cags-accg.ca/wp-content/uploads/2019/07/ACS-Handbook-CPG-Ch-5-Risk-Prediction.pdf"
        version := "2018, capítulo 5" },
      { id := "ref-6"
        citation := "Cárdenas-Jaén K, et al. iLATAM-AP. United European Gastroenterol J. 2026;14(5):e70190. DOI: 10.1002/ueg2.70190"
        url := "https://doi.org/10.1002/ueg2.70190"
        version := "2026" },
      { id := "ref-7"
        citation := "IAP/APA/EPC/IPC/JPS Working Group. Pancreatology. 2025;25(6):770-814. DOI: 10.1016/j.pan.2025.04.020"
        url := "https://doi.org/10.1016/j.pan.2025.04.020"
        version := "2025" }
    ]
    claims := #[
      { id := "non-gallstone-criteria"
        kind := .formula
        statement := "A variante não biliar usa onze critérios, na admissão e até 48 horas, com operadores estritos; igualdade ao corte não pontua."
        sources := #[{ sourceId := "ref-2", locator := "Ranson et al. 1976, resumo, cinco dados da admissão e seis das primeiras 48 horas" }, { sourceId := "ref-4", locator := "Meek et al. 2000, Tabela 4, coluna All Causes, critérios da admissão e das primeiras 48 horas, AST em U/L" }]
        declarations := #["MedCalc.Calculators.Ranson.criteria", "MedCalc.Calculators.Ranson.Criterion.isPositive", "MedCalc.Calculators.Ranson.score"]
        theorems := #["MedCalc.Calculators.Ranson.score_le_eleven", "MedCalc.Calculators.Ranson.equality_at_cutoff_scores_zero"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: o artigo de 1976 lista os onze critérios, inclusive queda do hematócrito em pontos percentuais e LDH >350. A transaminase da publicação original é expressa em unidades Sigma-Frankel; usa-se AST >250 U/L conforme a tabela clínica citada." },
      { id := "variant-domain"
        kind := .domain
        statement := "O cálculo exige pancreatite aguda não biliar e o conjunto de 48 horas; a variante de pancreatite biliar tem critérios diferentes e não é misturada."
        sources := #[{ sourceId := "ref-2", locator := "Ranson 1976, resumo, admissão e 48 horas" }, { sourceId := "ref-4", locator := "Meek et al. 2000, Tabela 4, colunas All Causes e Biliary Origin" }]
        declarations := #["MedCalc.Calculators.Ranson.etiology", "MedCalc.Calculators.Ranson.parseInput"]
        theorems := #["MedCalc.Calculators.Ranson.parseInput_rejects_other_etiologies"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: os seis achados de seguimento exigem observação até 48 horas. A comparação de critérios documenta fórmulas distintas por etiologia. O bloqueio de avaliação incompleta é uma decisão do aplicativo." },
      { id := "historical-mortality"
        kind := .classification
        statement := "O manual informa mortalidade histórica de cerca de 2%, 15%, 40% e 100% para 0–2, 3–4, 5–6 e 7–8 critérios. Para 9–11, a tabela não fornece estimativa."
        sources := #[{ sourceId := "ref-5", locator := "Canadian Association of General Surgeons, Risk Prediction, PDF p. 17, tabela Ranson em pancreatite não biliar" }]
        declarations := #["MedCalc.Calculators.Ranson.classify", "MedCalc.Calculators.Ranson.historicalMortality", "MedCalc.Calculators.Ranson.calculate"]
        theorems := #["MedCalc.Calculators.Ranson.historical_bands", "MedCalc.Calculators.Ranson.no_mortality_extrapolation", "MedCalc.Calculators.Ranson.no_recommendation_level_based_on_score"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: a tabela fornece 2%, 15%, 40% e 100% para 0–2, 3–4, 5–6 e 7–8, respectivamente. O programa não extrapola uma taxa para 9–11. São estimativas históricas." }
    ]
    publicDocs := #[
      { toolId := some "ranson-pancreatite"
        method := "Onze critérios clássicos de Ranson divididos entre admissão e 48 horas."
        population := "Adultos com pancreatite não relacionada a cálculos biliares."
        variant := "Ranson clássico não biliar de 11 critérios; não calcula versão biliar."
        calculation := "Um ponto cada: idade >55, leucócitos >16000, glicose >200, LDH >350, AST >250; em 48h, queda de Ht >10, aumento BUN >5, cálcio <8, PaO₂ <60, déficit de base >4 e sequestro >6 L."
        thresholds := "Mortalidade histórica aproximada de 2% com 0–2 pontos, 15% com 3–4, 40% com 5–6 e 100% com 7–8. Para 9–11 a tabela não informa mortalidade."
        interpretation := "Prognóstico complementar; não esperar completar 48 horas para tratar deterioração."
        limitations := "Todos os valores são obrigatórios. Variante biliar tem critérios diferentes; percentuais da década de 1970 não representam risco atual individual."
        inputs := #[
          { label := "Etiologia e idade", unit := "não biliar; anos" },
          { label := "Leucócitos, glicose, LDH e AST na admissão", unit := "/mm³; mg/dL; U/L" },
          { label := "Queda de hematócrito e aumento de BUN após hidratação", unit := "pontos percentuais; mg/dL" },
          { label := "Cálcio, PaO₂, déficit de base e sequestro de fluidos", unit := "mg/dL; mmHg; mEq/L; L" }
        ]
        sources := #[
          { id := "ranson1974"
            reference := .evidence "ref-1" (some "Ranson JH, et al. Surg Gynecol Obstet. 1974;139:69–81.") none
            role := "context"
            supports := #["method", "variant"]
            checkStatus := "metadata-checked"
            checkedOn := "2026-10-02"
            checkNote := "Referência primária localizada; PubMed não oferece resumo. Os 11 pesos e percentuais não foram conferidos na publicação integral." },
          { id := "ilatam2026"
            reference := .evidence "ref-6" (some "Cárdenas-Jaén K, et al. iLATAM-AP. United European Gastroenterol J. 2026;14:e70190.") (some "https://onlinelibrary.wiley.com/doi/10.1002/ueg2.70190")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Seções 3.1.6–3.1.7 conferidas: limitações dos escores, BISAP/SIRS na rotina e BISAP ≥3 para cuidado intermediário; falência orgânica prevalece." },
          { id := "meek2000"
            reference := .publicContext "Meek K, et al. Arch Surg. 2000;135:1048–1052. Tabela 4." (some "https://jamanetwork.com/journals/jamasurgery/fullarticle/390699")
            role := "definition"
            supports := #["inputs", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Os cinco critérios da admissão e os seis das primeiras 48 horas conferem com a coluna All Causes. A coluna Biliary Origin documenta a outra variante." },
          { id := "ranson1976"
            reference := .evidence "ref-2" (some "Ranson JH, et al. Surg Gynecol Obstet. 1976;143:209–219.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "O resumo lista os onze critérios, sua direção e o período de seguimento. O artigo expressa a transaminase em unidades históricas." },
          { id := "cags2018"
            reference := .publicContext "Canadian Association of General Surgeons. Dynamic Practice Guidelines for Emergency General Surgery, cap. 5." (some "https://cags-accg.ca/wp-content/uploads/2019/07/ACS-Handbook-CPG-Ch-5-Risk-Prediction.pdf#page=17")
            role := "definition"
            supports := #["thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A tabela não biliar dá mortalidade de 2%, 15%, 40% e 100% para 0–2, 3–4, 5–6 e 7–8. Usada apenas para os percentuais." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os onze critérios e o horizonte de 48 horas seguem a variante não biliar. A mortalidade reproduz as quatro faixas numéricas do manual canadense até oito pontos." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.low, .increased, .high, .veryHigh]
  { id := calculatorId
    name := "Escore de Ranson (Pancreatite Aguda Não Relacionada a Cálculos Biliares)"
    category := "gastro-hepatology"
    description := "Estratifica prognóstico histórico em adultos pelos 11 critérios clássicos de admissão e 48 horas"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Ranson JH, et al. Surg Gynecol Obstet. 1974;139(1):69-81. https://pubmed.ncbi.nlm.nih.gov/4834279/",
      "Ranson JH, et al. Surg Gynecol Obstet. 1976;143(2):209-219. https://pubmed.ncbi.nlm.nih.gov/941075/",
      "Ranson JH. Am J Gastroenterol. 1982;77(9):633-638. https://pubmed.ncbi.nlm.nih.gov/7051819/",
      "Meek K, et al. Arch Surg. 2000;135(9):1048-1052, Table 4. DOI: 10.1001/archsurg.135.9.1048",
      "Canadian Association of General Surgeons, Committee on Acute Care Surgery. Dynamic Practice Guidelines for Emergency General Surgery, chapter 5, 2018. https://cags-accg.ca/wp-content/uploads/2019/07/ACS-Handbook-CPG-Ch-5-Risk-Prediction.pdf",
      "Cárdenas-Jaén K, et al. iLATAM-AP. United European Gastroenterol J. 2026;14(5):e70190. DOI: 10.1002/ueg2.70190",
      "IAP/APA/EPC/IPC/JPS Working Group. Pancreatology. 2025;25(6):770-814. DOI: 10.1016/j.pan.2025.04.020"
    ]
    inputSchemaJson := Schema.object (#[("etiology", Schema.stringEnum #[etiology])] ++
      criteria.toArray.map fun criterion => (criterion.key, criterion.range.schema criterion.integer))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 11).schema true),
      ("riskBand", Schema.stringEnum (bands.map RiskBand.key)),
      ("historicalMortalityEstimate", Schema.stringEnum (#[0, 3, 5, 7, 9].map historicalMortality))
    ]
    scoreBands := #[
      { key := RiskBand.low.key, label := RiskBand.low.label,
        shortLabel := some "0–2", min := 0, max := 2, tone := RiskBand.low.tone },
      { key := RiskBand.increased.key, label := RiskBand.increased.label,
        shortLabel := some "3–4", min := 3, max := 4, tone := RiskBand.increased.tone },
      { key := RiskBand.high.key, label := RiskBand.high.label,
        shortLabel := some "5–6", min := 5, max := 6, tone := RiskBand.high.tone },
      { key := RiskBand.veryHigh.key, label := RiskBand.veryHigh.label,
        shortLabel := some "≥7", min := 7, max := 11, tone := RiskBand.veryHigh.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Ranson
