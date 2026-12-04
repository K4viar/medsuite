module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.ChadsVasc

open MedCalc.Json MedCalc.Types

attribute [local simp] okEnvelope_getBool_ok errorEnvelope_getBool_ok

def calculatorId := "chads-vasc"
def clinicalVersion := "2.0.0"

inductive AgeGroup where
  | under65 | from65to74 | atLeast75
  deriving DecidableEq

inductive Sex where
  | male | female
  deriving DecidableEq

structure Input where
  congestiveHeartFailure : Bool
  hypertension : Bool
  ageGroup : AgeGroup
  diabetes : Bool
  vascularDisease : Bool
  strokeTia : Bool
  sex : Sex

def parseAgeGroup : String → Option AgeGroup
  | "<65" => some .under65
  | "65-74" => some .from65to74
  | "≥75" => some .atLeast75
  | _ => none

def parseSex : String → Option Sex
  | "male" => some .male
  | "female" => some .female
  | _ => none

def parseInput (json : Value) : Option Input := do
  let congestiveHeartFailure ← json.getBool? "congestiveHeartFailure"
  let hypertension ← json.getBool? "hypertension"
  let ageGroup ← (json.getStr? "ageGroup").bind parseAgeGroup
  let diabetes ← json.getBool? "diabetes"
  let vascularDisease ← json.getBool? "vascularDisease"
  let strokeTia ← json.getBool? "strokeTia"
  let sex ← (json.getStr? "sex").bind parseSex
  return { congestiveHeartFailure, hypertension, ageGroup, diabetes, vascularDisease, strokeTia, sex }

theorem parseInput_iff_confirmed_factors_and_valid_categories (json : Value) (input : Input) :
    parseInput json = some input ↔
      json.getBool? "congestiveHeartFailure" = some input.congestiveHeartFailure ∧
      json.getBool? "hypertension" = some input.hypertension ∧
      json.getStr? "ageGroup" = some (match input.ageGroup with
        | .under65 => "<65" | .from65to74 => "65-74" | .atLeast75 => "≥75") ∧
      json.getBool? "diabetes" = some input.diabetes ∧
      json.getBool? "vascularDisease" = some input.vascularDisease ∧
      json.getBool? "strokeTia" = some input.strokeTia ∧
      json.getStr? "sex" = some (match input.sex with | .male => "male" | .female => "female") := by
  have age (value : String) (group : AgeGroup) :
      parseAgeGroup value = some group ↔
        value = (match group with | .under65 => "<65" | .from65to74 => "65-74" | .atLeast75 => "≥75") := by
    by_cases a : value = "<65" <;> by_cases b : value = "65-74" <;> by_cases c : value = "≥75" <;>
      cases group <;> simp_all [parseAgeGroup]
  have sex (value : String) (category : Sex) :
      parseSex value = some category ↔ value = (match category with | .male => "male" | .female => "female") := by
    by_cases a : value = "male" <;> by_cases b : value = "female" <;>
      cases category <;> simp_all [parseSex]
  cases input
  simp [parseInput, Option.bind_eq_some_iff, age, sex, and_assoc, and_left_comm, and_comm]

inductive Factor where
  | congestiveHeartFailure | hypertension | age75plus | age65to74
  | diabetes | vascularDisease | strokeTia | female

def Factor.key : Factor → String
  | .congestiveHeartFailure => "congestiveHeartFailure"
  | .hypertension => "hypertension"
  | .age75plus => "age75plus"
  | .age65to74 => "age65to74"
  | .diabetes => "diabetes"
  | .vascularDisease => "vascularDisease"
  | .strokeTia => "strokeTia"
  | .female => "female"

def Factor.points (input : Input) : Factor → Nat
  | .congestiveHeartFailure => if input.congestiveHeartFailure then 1 else 0
  | .hypertension => if input.hypertension then 1 else 0
  | .age75plus => if input.ageGroup = .atLeast75 then 2 else 0
  | .age65to74 => if input.ageGroup = .from65to74 then 1 else 0
  | .diabetes => if input.diabetes then 1 else 0
  | .vascularDisease => if input.vascularDisease then 1 else 0
  | .strokeTia => if input.strokeTia then 2 else 0
  | .female => if input.sex = .female then 1 else 0

def vaFactors : List Factor :=
  [.congestiveHeartFailure, .hypertension, .age75plus, .age65to74, .diabetes, .vascularDisease, .strokeTia]

def vascFactors : List Factor := vaFactors ++ [.female]

def vaScore (input : Input) : Nat := (vaFactors.map (Factor.points input)).sum

def vascScore (input : Input) : Nat := vaScore input + Factor.points input .female

theorem age_points (input : Input) :
    Factor.points input .age75plus + Factor.points input .age65to74 =
      match input.ageGroup with
      | .under65 => 0
      | .from65to74 => 1
      | .atLeast75 => 2 := by
  cases age : input.ageGroup <;> simp [Factor.points, age]

theorem age_factors_mutually_exclusive (input : Input) :
    Factor.points input .age75plus = 0 ∨ Factor.points input .age65to74 = 0 := by
  cases age : input.ageGroup <;> simp [Factor.points, age]

theorem prior_stroke_or_tia_points (input : Input) (prior : input.strokeTia = true) :
    Factor.points input .strokeTia = 2 := by
  simp [Factor.points, prior]

private theorem awarded_points_bounded (condition : Prop) [Decidable condition] (points : Nat) :
    (if condition then points else 0) ≤ points := by
  split <;> omega

theorem va_score_bounded (input : Input) : vaScore input ≤ 8 := by
  have ageBound : Factor.points input .age75plus + Factor.points input .age65to74 ≤ 2 := by
    rw [age_points]
    cases input.ageGroup <;> decide
  have heartFailureBound := awarded_points_bounded (input.congestiveHeartFailure = true) 1
  have hypertensionBound := awarded_points_bounded (input.hypertension = true) 1
  have diabetesBound := awarded_points_bounded (input.diabetes = true) 1
  have vascularDiseaseBound := awarded_points_bounded (input.vascularDisease = true) 1
  have strokeTiaBound := awarded_points_bounded (input.strokeTia = true) 2
  simp only [vaScore, vaFactors, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil]
  simp only [Factor.points] at ageBound ⊢
  omega

theorem vasc_score_bounded (input : Input) : vascScore input ≤ 9 := by
  have vaBound := va_score_bounded input
  have sexBound := awarded_points_bounded (input.sex = .female) 1
  unfold vascScore
  simp only [Factor.points]
  omega

theorem historical_score_matches_breakdown (input : Input) :
    vascScore input = (vascFactors.map (Factor.points input)).sum := by
  simp [vascScore, vaScore, vascFactors, List.map_append, List.sum_append]

theorem sex_has_no_effect_on_va (input : Input) (sex : Sex) :
    vaScore { input with sex } = vaScore input := by rfl

theorem female_adds_one_to_historical_score (input : Input) :
    vascScore { input with sex := .female } = vascScore { input with sex := .male } + 1 := by
  simp [vascScore, sex_has_no_effect_on_va, Factor.points]

def femaleSexOnly (input : Input) : Bool := decide (input.sex = .female ∧ vaScore input = 0)

theorem female_sex_only_iff (input : Input) :
    femaleSexOnly input = true ↔ input.sex = .female ∧ vascScore input = 1 := by
  simp only [femaleSexOnly, decide_eq_true_eq]
  apply and_congr_right
  intro female
  simp [vascScore, Factor.points, female]

def historicalRates : Vector (Nat × Nat) 10 := #v[
  (2, 3), (6, 9), (22, 29), (32, 46), (48, 67),
  (72, 100), (97, 136), (112, 157), (108, 152), (122, 174)
]

def historicalRate (input : Input) : Nat × Nat :=
  historicalRates[vascScore input]'(by have := vasc_score_bounded input; omega)

theorem historical_rate_matches_friberg : ∀ score : Fin 10,
    historicalRates[score.val] =
      match score.val with
      | 0 => (2, 3)
      | 1 => (6, 9)
      | 2 => (22, 29)
      | 3 => (32, 46)
      | 4 => (48, 67)
      | 5 => (72, 100)
      | 6 => (97, 136)
      | 7 => (112, 157)
      | 8 => (108, 152)
      | _ => (122, 174) := by decide

inductive TreatmentBand where
  | low | moderate | high
  deriving DecidableEq

def considerMinimum : Nat := 1
def recommendMinimum : Nat := 2
def vaMaximum : Nat := 8

def treatmentBand (score : Nat) : TreatmentBand :=
  if score < considerMinimum then .low else if score < recommendMinimum then .moderate else .high

def treatmentBands : Array TreatmentBand := #[.low, .moderate, .high]

def TreatmentBand.threshold : TreatmentBand → String
  | .low => "va-0"
  | .moderate => "va-1"
  | .high => "va-2+"

def TreatmentBand.severity : TreatmentBand → Severity
  | .low => .low
  | .moderate => .moderate
  | .high => .high

def TreatmentBand.recommendation : TreatmentBand → RecommendationLevel
  | .low => .none
  | .moderate => .consider
  | .high => .recommend

theorem sbc_treatment_recommendations (score : Nat) :
    ((treatmentBand score).recommendation = .none ↔ score = 0) ∧
    ((treatmentBand score).recommendation = .consider ↔ score = 1) ∧
    ((treatmentBand score).recommendation = .recommend ↔ 2 ≤ score) := by
  by_cases low : score < 1 <;> by_cases middle : score < 2 <;>
    simp [treatmentBand, considerMinimum, recommendMinimum, TreatmentBand.recommendation, low, middle] <;> omega

def interpret (input : Input) : ClinicalInterpretation :=
  let score := vaScore input
  let band := treatmentBand score
  let (summary, recommendation) := match band with
    | .low =>
      ("CHA₂DS₂-VA 0: baixo risco tromboembólico",
        "Não indicar terapia antitrombótica para prevenção de eventos embólicos com base neste escore, salvo indicação clínica independente.")
    | .moderate =>
      ("CHA₂DS₂-VA 1: anticoagulação pode ser considerada de forma individualizada",
        "A anticoagulação oral pode ser instituída após individualizar benefício clínico, risco de sangramento, apresentação da FA e preferência do paciente.")
    | .high =>
      (s!"CHA₂DS₂-VA {score}: anticoagulação oral recomendada",
        "Anticoagulação oral é recomendada para prevenção tromboembólica quando o paciente for elegível; confirme contraindicações, escolha e dose do anticoagulante.")
  let warnings : Array ClinicalWarning := #[
    { level := if band = .high then .caution else .info
      message := "A decisão baseada no CHA₂DS₂-VA deve considerar elegibilidade, risco hemorrágico, preferências e reavaliação periódica." },
    { level := .info
      message := s!"CHA₂DS₂-VASc {vascScore input} e as estimativas percentuais exibidas são contexto histórico; não definem a recomendação atual, que usa CHA₂DS₂-VA {score}." },
    { level := .caution
      message := "Divergência internacional: a diretriz ACC/AHA/ACCP/HRS 2023 mantém o CHA₂DS₂-VASc e ancora a anticoagulação no risco anual (≥2%/ano, exemplificado por ≥2 em homens e ≥3 em mulheres). Não misture os limiares dos dois modelos." },
    { level := .caution
      message := "O escore não substitui indicações independentes de anticoagulação; a SBC 2025 recomenda anticoagulação na FA associada a cardiomiopatia hipertrófica, amiloidose cardíaca ou hipertireoidismo, independentemente da pontuação." }
  ]
  let warnings :=
    if input.sex = .female then
      warnings.push {
        level := .info
        message := "Sexo feminino soma 1 ponto apenas no CHA₂DS₂-VASc histórico e não altera o CHA₂DS₂-VA nem a recomendação SBC 2025."
      }
    else warnings
  { severity := band.severity
    summary
    recommendationLevel := band.recommendation
    recommendations := #[recommendation]
    warnings }

theorem recommendation_independent_of_sex (input : Input) (sex : Sex) :
    (interpret { input with sex }).recommendationLevel = (interpret input).recommendationLevel := by
  simp only [interpret, sex_has_no_effect_on_va]

def activeKeys (input : Input) (factors : List Factor) : Value :=
  .arr (factors.toArray.filter (fun factor => factor.points input > 0) |>.map fun factor => .str factor.key)

def calculate (input : Input) : Value :=
  let currentScore := vaScore input
  let band := treatmentBand currentScore
  let (stroke, thromboembolism) := historicalRate input
  .obj #[
    ("cha2ds2VaScore", Value.ofNat currentScore),
    ("score", Value.ofNat (vascScore input)),
    ("riskLevel", .str band.severity.toString),
    ("recommendationLevel", .str band.recommendation.toString),
    ("strokeRisk", .num (JsonNum.ofScaled (Int.ofNat stroke) 1)),
    ("thromboembolismRisk", .num (JsonNum.ofScaled (Int.ofNat thromboembolism) 1)),
    ("breakdown", .obj (vascFactors.toArray.map fun factor => (factor.key, Value.ofNat (factor.points input)))),
    ("activeFactorKeys", activeKeys input vascFactors),
    ("cha2ds2VaActiveFactorKeys", activeKeys input vaFactors),
    ("treatmentThreshold", .str band.threshold),
    ("femaleSexOnly", .bool (femaleSexOnly input)),
    ("interpretation", (interpret input).toJson)
  ]

theorem va_factor_weights (input : Input) :
    vaScore input =
      input.congestiveHeartFailure.toNat + input.hypertension.toNat +
      (match input.ageGroup with | .under65 => 0 | .from65to74 => 1 | .atLeast75 => 2) +
      input.diabetes.toNat + input.vascularDisease.toNat + 2 * input.strokeTia.toNat := by
  rw [← age_points]
  cases h : input.congestiveHeartFailure <;> cases p : input.hypertension <;>
    cases d : input.diabetes <;> cases v : input.vascularDisease <;> cases s : input.strokeTia <;>
    simp [vaScore, vaFactors, Factor.points, h, p, d, v, s] <;> omega

theorem published_result_matches_factors (input : Input) :
    let result := calculate input
    result.getField? "cha2ds2VaScore" = some (Value.ofNat (vaScore input)) ∧
    result.getField? "score" = some (Value.ofNat ((vascFactors.map (Factor.points input)).sum)) ∧
    result.getField? "breakdown" =
      some (.obj (vascFactors.toArray.map fun factor => (factor.key, Value.ofNat (factor.points input)))) ∧
    result.getField? "activeFactorKeys" =
      some (.arr (vascFactors.toArray.filter (fun factor => factor.points input > 0) |>.map fun f => .str f.key)) ∧
    result.getField? "cha2ds2VaActiveFactorKeys" =
      some (.arr (vaFactors.toArray.filter (fun factor => factor.points input > 0) |>.map fun f => .str f.key)) := by
  rw [← historical_score_matches_breakdown]
  exact ⟨rfl, rfl, rfl, rfl, rfl⟩

theorem published_treatment_matches_va (input : Input) :
    let points := vaScore input
    let result := calculate input
    result.getStr? "treatmentThreshold" =
      some (if points = 0 then "va-0" else if points = 1 then "va-1" else "va-2+") ∧
    result.getStr? "riskLevel" = some (interpret input).severity.toString ∧
    result.getStr? "recommendationLevel" = some (interpret input).recommendationLevel.toString ∧
    result.getField? "interpretation" = some (interpret input).toJson := by
  have threshold : (treatmentBand (vaScore input)).threshold =
      (if vaScore input = 0 then "va-0" else if vaScore input = 1 then "va-1" else "va-2+") := by
    by_cases zero : vaScore input = 0
    · simp [zero, treatmentBand, considerMinimum, TreatmentBand.threshold]
    by_cases one : vaScore input = 1
    · simp [one, treatmentBand, considerMinimum, recommendMinimum, TreatmentBand.threshold]
    have low : ¬vaScore input < 1 := by omega
    have medium : ¬vaScore input < 2 := by omega
    simp [treatmentBand, considerMinimum, recommendMinimum, TreatmentBand.threshold, zero, one, low, medium]
  exact ⟨congrArg some threshold, rfl, rfl, rfl⟩

theorem encoded_rates_match_friberg (input : Input) :
    let row := historicalRates[vascScore input]'(by have := vasc_score_bounded input; omega)
    (calculate input).getNum? "strokeRisk" = some (JsonNum.ofScaled row.1 1) ∧
    (calculate input).getNum? "thromboembolismRisk" = some (JsonNum.ofScaled row.2 1) :=
  ⟨rfl, rfl⟩

def verification : VerificationReport :=
  { status := .domainVerified
    provenProperties := #[
      "age_factors_are_mutually_exclusive_with_0_1_2_points",
      "prior_stroke_tia_or_embolism_gives_two_points",
      "current_and_historical_scores_are_bounded_by_8_and_9",
      "historical_score_matches_breakdown_total",
      "female_adds_one_historical_point_without_changing_current_score_or_recommendation",
      "female_sex_only_indicator_matches_historical_score",
      "sbc_0_1_2_plus_treatment_thresholds",
      "confirmed_input_and_encoded_scores_factors_treatment_and_historical_rates"
    ]
    unverifiedScope := #[
      "Historical rates apply only to the cited cohort and do not determine current treatment.",
      "Independent indications, patient eligibility, source transcription, diagnosis and clinical judgment are outside the formal proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Entrada inválida para CHA₂DS₂-VA com contexto CHA₂DS₂-VASc histórico."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input)

theorem evaluate_success_iff_confirmed_factors_and_categories (json : Value) :
    (evaluateJson json).getBool? "ok" = some true ↔ (parseInput json).isSome = true := by
  cases parsed : parseInput json <;> simp [evaluateJson, parsed]

def TreatmentBand.scale (band : TreatmentBand) : ScoreBand :=
  let key := band.severity.toString
  match band with
  | .low => { key, label := "Sem indicação pelo escore", min := 0, max := considerMinimum - 1, tone := .success }
  | .moderate => { key, label := "Considerar", min := considerMinimum, max := recommendMinimum - 1, tone := .warning }
  | .high => { key, label := "Recomendar", min := recommendMinimum, max := vaMaximum, tone := .danger }

def TreatmentBand.guideText : TreatmentBand → String
  | .low => "não indicar pelo escore."
  | .moderate => "considerar de forma individualizada."
  | .high => "recomendar anticoagulação oral quando elegível."

private def choiceSchema (choices : Array Value) : Value :=
  .obj #[("type", .str "string"), ("enum", .arr (choices.map (fun choice => (choice.getField? "const").getD .null))),
    ("oneOf", .arr choices)]

def treatmentThresholdSchema : Value :=
  choiceSchema (treatmentBands.map fun band =>
    let sign := if band = .high then "≥" else ""
    Value.obj #[("const", .str band.threshold), ("description", .str band.guideText),
      ("x-medcalc-display", .obj #[("range", .str (sign ++ toString band.scale.min))])])

private def displayChoice (code title badge : String) : Value :=
  .obj #[("const", .str code), ("title", .str title),
    ("x-medcalc-display", .obj #[("badge", .str badge)])]

private def baselineInput : Input :=
  { congestiveHeartFailure := false, hypertension := false, ageGroup := .under65, diabetes := false
    vascularDisease := false, strokeTia := false, sex := .male }

private def ageChoice (code : String) (group : AgeGroup) : Value :=
  displayChoice code code s!"+{vaScore { baselineInput with ageGroup := group }}"

private def sexChoice (code label : String) (sex : Sex) : Value :=
  let points := Factor.points { baselineInput with sex } .female
  let badge := if points = 0 then s!"VA +{vaScore baselineInput}" else s!"VASc hist. +{points}"
  displayChoice code label badge

def inputSchema : Value :=
  Schema.object #[
    ("congestiveHeartFailure", Schema.boolean),
    ("hypertension", Schema.boolean),
    ("ageGroup", choiceSchema #[
      ageChoice "<65" .under65, ageChoice "65-74" .from65to74, ageChoice "≥75" .atLeast75]),
    ("diabetes", Schema.boolean),
    ("vascularDisease", Schema.boolean),
    ("strokeTia", Schema.boolean),
    ("sex", choiceSchema #[sexChoice "male" "M" .male, sexChoice "female" "F" .female])
  ]

def resultSchema : Value :=
  Schema.object #[
    ("cha2ds2VaScore", Schema.integer),
    ("score", Schema.integer),
    ("riskLevel", Schema.stringEnum #["low", "moderate", "high"]),
    ("recommendationLevel", Schema.stringEnum #["none", "consider", "recommend"]),
    ("strokeRisk", Schema.number),
    ("thromboembolismRisk", Schema.number),
    ("breakdown", Schema.object (vascFactors.toArray.map fun factor => (factor.key, Schema.integer))),
    ("activeFactorKeys", Schema.array (Schema.stringEnum (vascFactors.toArray.map Factor.key))),
    ("cha2ds2VaActiveFactorKeys", Schema.array (Schema.stringEnum (vaFactors.toArray.map Factor.key))),
    ("treatmentThreshold", treatmentThresholdSchema),
    ("femaleSexOnly", Schema.boolean),
    ("interpretation", ClinicalInterpretation.schema)
  ]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Cintra FD, et al. Arq Bras Cardiol. 2025;122(9):e20250618, Tabela 5 e Quadro 5. DOI: 10.36660/abc.20250618"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC13400077/"
        version := "SBC, 2025" },
      { id := "reference-2"
        citation := "Van Gelder IC, et al. Eur Heart J. 2024;45(36):3314-3414, Table 10. DOI: 10.1093/eurheartj/ehae176"
        url := "https://doi.org/10.1093/eurheartj/ehae176"
        version := "2024" },
      { id := "reference-3"
        citation := "Joglar JA, et al. Circulation. 2024;149:e1-e156, Section 6.3.1. DOI: 10.1161/CIR.0000000000001193"
        url := "https://doi.org/10.1161/CIR.0000000000001193"
        version := "2024" },
      { id := "reference-4"
        citation := "Lip GYH, et al. Chest. 2010;137(2):263-272. DOI: 10.1378/chest.09-1584"
        url := "https://doi.org/10.1378/chest.09-1584"
        version := "2010" },
      { id := "reference-5"
        citation := "Friberg L, et al. Eur Heart J. 2012;33(12):1500-1510, Table 2. DOI: 10.1093/eurheartj/ehr488"
        url := "https://doi.org/10.1093/eurheartj/ehr488"
        version := "2012" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "CHA2DS2-VA usa IC, hipertensão, diabetes e doença vascular (1 cada), idade 65–74 (1) ou ≥75 (2) e AVC/AIT/embolia (2); sexo feminino acrescenta 1 apenas ao VASc histórico."
        sources := #[{ sourceId := "reference-1", locator := "SBC 2025, Tabela 5, sete componentes e faixas de idade" }, { sourceId := "reference-4", locator := "Lip et al., Chest 2010, descrição do acrônimo CHA2DS2-VASc e atribuição de um ponto ao sexo feminino" }]
        declarations := #["MedCalc.Calculators.ChadsVasc.Factor.points", "MedCalc.Calculators.ChadsVasc.vaFactors", "MedCalc.Calculators.ChadsVasc.vascFactors", "MedCalc.Calculators.ChadsVasc.vaScore", "MedCalc.Calculators.ChadsVasc.vascScore"]
        theorems := #[
          "MedCalc.Calculators.ChadsVasc.age_points",
          "MedCalc.Calculators.ChadsVasc.age_factors_mutually_exclusive",
          "MedCalc.Calculators.ChadsVasc.prior_stroke_or_tia_points",
          "MedCalc.Calculators.ChadsVasc.va_score_bounded",
          "MedCalc.Calculators.ChadsVasc.vasc_score_bounded",
          "MedCalc.Calculators.ChadsVasc.sex_has_no_effect_on_va",
          "MedCalc.Calculators.ChadsVasc.female_adds_one_to_historical_score"
        ]
        support := .sourceVerified
        notes := "Conferidos os componentes do VA na Tabela 5 da SBC. O fator sexo pertence apenas à apresentação histórica do VASc." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "SBC 2025 usa VA 0 sem indicação pelo escore isolado, 1 considerar anticoagulação e ≥2 recomendar para elegíveis, independentemente do sexo; condições clínicas podem criar indicação independente."
        sources := #[{ sourceId := "reference-1", locator := "SBC 2025, Quadro 5, linhas CHA2DS2-VA ≥2, =0, =1 e anticoagulação independente do escore" }]
        declarations := #["MedCalc.Calculators.ChadsVasc.considerMinimum", "MedCalc.Calculators.ChadsVasc.recommendMinimum", "MedCalc.Calculators.ChadsVasc.treatmentBand", "MedCalc.Calculators.ChadsVasc.interpret"]
        theorems := #[
          "MedCalc.Calculators.ChadsVasc.sbc_treatment_recommendations",
          "MedCalc.Calculators.ChadsVasc.recommendation_independent_of_sex",
          "MedCalc.Calculators.ChadsVasc.published_treatment_matches_va"
        ]
        support := .sourceVerified
        notes := "O quadro recomenda anticoagulação nos elegíveis com ≥2, permite considerá-la com 1 e explicita miocardiopatia hipertrófica, amiloidose cardíaca e hipertireoidismo como indicações independentes na FA." },
      { id := "classification-1"
        kind := .classification
        statement := "As taxas anuais exibidas conservam o VASc da coorte Friberg e são rotuladas históricas; não selecionam o caminho terapêutico VA."
        sources := #[{ sourceId := "reference-5", locator := "Friberg et al., Tabela 2, coluna ischaemic stroke e coluna stroke/TIA/peripheral emboli, ambas sem ajuste para aspirina" }]
        declarations := #["MedCalc.Calculators.ChadsVasc.historicalRates", "MedCalc.Calculators.ChadsVasc.historicalRate", "MedCalc.Calculators.ChadsVasc.calculate"]
        theorems := #[
          "MedCalc.Calculators.ChadsVasc.historical_score_matches_breakdown",
          "MedCalc.Calculators.ChadsVasc.parseInput_iff_confirmed_factors_and_valid_categories",
          "MedCalc.Calculators.ChadsVasc.evaluate_success_iff_confirmed_factors_and_categories",
          "MedCalc.Calculators.ChadsVasc.va_factor_weights",
          "MedCalc.Calculators.ChadsVasc.published_result_matches_factors",
          "MedCalc.Calculators.ChadsVasc.historical_rate_matches_friberg",
          "MedCalc.Calculators.ChadsVasc.encoded_rates_match_friberg"
        ]
        support := .sourceVerified
        notes := "Conferidas as 20 células publicadas para CHA₂DS₂-VASc 0–9 em 90.490 pessoas sem varfarina no seguimento. No escore 9 a publicação traz 12,23 para AVC e 17,4 para o composto por 100 pessoas-ano; a tela arredonda o primeiro a 12,2. A coorte não fornece o algoritmo de anticoagulação do VA." }
    ]
    publicDocs := #[
      { toolId := some "chads-vasc"
        method := "Pontua CHA₂DS₂-VA atual e apresenta CHA₂DS₂-VASc apenas como contexto histórico."
        population := "Pessoas com FA em avaliação de prevenção tromboembólica; elegibilidade e indicações independentes devem ser verificadas."
        variant := "CHA₂DS₂-VA SBC2025/ESC2024; VASc histórico preservado."
        calculation := "VA soma IC1, HAS1, DM1, vascular 1, AVC/AIT2 e idade 0/1/2 (máximo 8). VASc acrescenta 1 para sexo feminino (máximo 9); tabela histórica VASc de AVC/TE não determina conduta."
        thresholds := "VA0 sem indicação pelo escore; VA1 considerar individualmente; VA≥2 anticoagulação recomendada quando elegível."
        interpretation := "Segue recomendação SBC2025, com avaliação de contraindicações e preferências."
        limitations := "Não usar limiares VASc e VA de forma intercambiável; FA com CMH/amiloidose/hipertireoidismo tem indicações independentes segundo a fonte. As taxas históricas são as colunas sem ajuste para aspirina da coorte sueca."
        inputs := #[
          { label := "IC, HAS, DM, doença vascular e AVC/AIT", unit := "sim/não" },
          { label := "Idade", unit := "<65;65–74;≥75 anos" },
          { label := "Sexo", unit := "masculino/feminino", notes := some "Altera somente VASc histórico" }
        ]
        sources := #[
          { id := "friberg2012"
            reference := .evidence "reference-5" (some "Friberg L, et al. Swedish Atrial Fibrillation Cohort Study. Eur Heart J. 2012;33:1500–1510.") none
            role := "definition"
            supports := #["calculation", "thresholds", "interpretation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 2, dez escores e duas colunas sem ajuste para aspirina em 90.490 pessoas sem varfarina no seguimento." },
          { id := "sbc-fa2025"
            reference := .evidence "reference-1" (some "Cintra FD, et al. Diretriz Brasileira de Fibrilação Atrial 2025. DOI:10.36660/abc.20250618.") (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC13400077")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabela 5 CHA₂DS₂-VA e Quadro 5 de prevenção tromboembólica conferidos, inclusive cortes 0/1/≥2 e papel auxiliar do HAS-BLED. Percentuais históricos VASc não foram comparados a essa diretriz." }
        ]
        correspondence :=
          { status := "matched"
            summary := "O tratamento usa o VA pela SBC 2025. As vinte taxas de Friberg exibidas para o VASc histórico foram comparadas à Tabela 2." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "CHA₂DS₂-VA (com VASc histórico)"
    category := "cardiovascular"
    description := "Decisão antitrombótica pelo CHA₂DS₂-VA da SBC 2025, preservando o CHA₂DS₂-VASc apenas como contexto histórico."
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Cintra FD, et al. Arq Bras Cardiol. 2025;122(9):e20250618, Tabela 5 e Quadro 5. DOI: 10.36660/abc.20250618",
      "Van Gelder IC, et al. Eur Heart J. 2024;45(36):3314-3414, Table 10. DOI: 10.1093/eurheartj/ehae176",
      "Joglar JA, et al. Circulation. 2024;149:e1-e156, Section 6.3.1. DOI: 10.1161/CIR.0000000000001193",
      "Lip GYH, et al. Chest. 2010;137(2):263-272. DOI: 10.1378/chest.09-1584",
      "Friberg L, et al. Eur Heart J. 2012;33(12):1500-1510, Table 2. DOI: 10.1093/eurheartj/ehr488"
    ]
    inputSchemaJson := inputSchema
    resultSchemaJson := resultSchema
    scoreBands := treatmentBands.map TreatmentBand.scale
    evaluate := evaluateJson }

end MedCalc.Calculators.ChadsVasc
