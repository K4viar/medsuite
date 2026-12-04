module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.HasBled

open MedCalc.Json MedCalc.Types

attribute [local simp] okEnvelope_getBool_ok errorEnvelope_getBool_ok

def calculatorId : String := "has-bled"
def clinicalVersion : String := "1.1.0"

structure Input where
  hypertension : Bool
  abnormalRenalFunction : Bool
  abnormalLiverFunction : Bool
  priorStroke : Bool
  bleedingHistoryOrPredisposition : Bool
  labileInr : Bool
  ageOver65 : Bool
  drugsPredisposingBleeding : Bool
  alcoholUse : Bool

def parseInput (json : Value) : Option Input := do
  let hypertension ← json.getBool? "hypertension"
  let abnormalRenalFunction ← json.getBool? "abnormalRenalFunction"
  let abnormalLiverFunction ← json.getBool? "abnormalLiverFunction"
  let priorStroke ← json.getBool? "priorStroke"
  let bleedingHistoryOrPredisposition ← json.getBool? "bleedingHistoryOrPredisposition"
  let labileInr ← json.getBool? "labileInr"
  let ageOver65 ← json.getBool? "ageOver65"
  let drugsPredisposingBleeding ← json.getBool? "drugsPredisposingBleeding"
  let alcoholUse ← json.getBool? "alcoholUse"
  return {
    hypertension
    abnormalRenalFunction
    abnormalLiverFunction
    priorStroke
    bleedingHistoryOrPredisposition
    labileInr
    ageOver65
    drugsPredisposingBleeding
    alcoholUse }

def factors (input : Input) : List (Bool × String) :=
  [(input.hypertension, "Hipertensão"),
   (input.abnormalRenalFunction, "Função renal anormal"),
   (input.abnormalLiverFunction, "Função hepática anormal"),
   (input.priorStroke, "AVC prévio"),
   (input.bleedingHistoryOrPredisposition, "Sangramento prévio/predisposição"),
   (input.labileInr, "INR lábil"),
   (input.ageOver65, "Idade > 65 anos"),
   (input.drugsPredisposingBleeding, "Drogas predisponentes a sangramento"),
   (input.alcoholUse, "Uso de álcool")]

def contributingFactors (input : Input) : List String :=
  ((factors input).filter Prod.fst).map Prod.snd

def historicalRate (score : Nat) : Option Nat :=
  [113, 102, 188, 374, 870, 1250][score]?

def annualBleedingRisk (score : Nat) : String :=
  match historicalRate score with
  | none => "dados insuficientes para escores 6-9 no estudo original"
  | some rate =>
    let fraction := rate % 100
    let fractionalText := if fraction < 10 then "0" ++ toString fraction else toString fraction
    let sampleNote := if score = 5 then " (score 5; n=8 no estudo original)" else ""
    "~" ++ toString (rate / 100) ++ "," ++ fractionalText ++ "% ao ano" ++ sampleNote

def highRiskMinimum : Nat := 3

def interpret (score : Nat) : ClinicalInterpretation :=
  let (severity, summary, recommendation) : Severity × String × String :=
    if highRiskMinimum ≤ score then
      (.high, "≥3: alto risco pela SBC 2025",
        "Alto risco hemorrágico. Revisar fatores modificáveis, intensificar seguimento e não usar o escore isoladamente para decidir contra anticoagulação.")
    else if score = 0 then
      (.low, "0: abaixo do limiar de alto risco",
        "Nenhum fator do HAS-BLED foi identificado; manter reavaliação periódica porque o risco hemorrágico é dinâmico.")
    else
      (.moderate, "1–2: abaixo do limiar de alto risco",
        "Há fatores de risco abaixo do limiar de alto risco; rever os modificáveis e reavaliar periodicamente.")
  { severity
    summary
    recommendationLevel := if severity = .high then .recommend else .consider
    recommendations := #[recommendation]
    warnings := #[
      { level := if severity = .high then .caution else .info
        message := "SBC 2025: o HAS-BLED pode auxiliar a identificar fatores modificáveis; ≥3 indica alto risco, mas a estimativa de sangramento isolada não deve guiar a decisão antitrombótica." }
    ] }

def calculate (input : Input) : Value :=
  let contributing := contributingFactors input
  let score := contributing.length
  let interpretation := interpret score
  .obj #[
    ("score", Value.ofNat score),
    ("riskLevel", .str interpretation.severity.toString),
    ("annualBleedingRisk", .str (annualBleedingRisk score)),
    ("contributingFactors", .arr (contributing.toArray.map Value.str)),
    ("interpretation", interpretation.toJson)
  ]

theorem parseInput_iff_confirmed_booleans (json : Value) (input : Input) :
    parseInput json = some input ↔
      json.getBool? "hypertension" = some input.hypertension ∧
      json.getBool? "abnormalRenalFunction" = some input.abnormalRenalFunction ∧
      json.getBool? "abnormalLiverFunction" = some input.abnormalLiverFunction ∧
      json.getBool? "priorStroke" = some input.priorStroke ∧
      json.getBool? "bleedingHistoryOrPredisposition" = some input.bleedingHistoryOrPredisposition ∧
      json.getBool? "labileInr" = some input.labileInr ∧
      json.getBool? "ageOver65" = some input.ageOver65 ∧
      json.getBool? "drugsPredisposingBleeding" = some input.drugsPredisposingBleeding ∧
      json.getBool? "alcoholUse" = some input.alcoholUse := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff, and_assoc, and_left_comm, and_comm]

private theorem length_filter_eq_points (answers : List (Bool × String)) :
    (answers.filter Prod.fst).length = (answers.map fun pair => pair.1.toNat).sum := by
  induction answers with
  | nil => rfl
  | cons term rest ih =>
    rcases term with ⟨answer, label⟩
    cases answer <;> simp [Bool.toNat, ih, Nat.add_comm]

theorem score_counts_nine_independent_factors (input : Input) :
    (contributingFactors input).length =
      input.hypertension.toNat + input.abnormalRenalFunction.toNat +
      input.abnormalLiverFunction.toNat + input.priorStroke.toNat +
      input.bleedingHistoryOrPredisposition.toNat + input.labileInr.toNat +
      input.ageOver65.toNat + input.drugsPredisposingBleeding.toNat + input.alcoholUse.toNat := by
  simp [contributingFactors, length_filter_eq_points, factors, Nat.add_assoc]

theorem score_at_most_nine (input : Input) : (contributingFactors input).length ≤ 9 := by
  simpa [contributingFactors, factors] using List.length_filter_le Prod.fst (factors input)

theorem high_risk_iff_score_at_least_three (score : Nat) :
    (interpret score).severity = .high ↔ 3 ≤ score := by
  unfold interpret highRiskMinimum
  by_cases high : 3 ≤ score
  · simp [high]
  · by_cases zero : score = 0 <;> simp [high, zero]

theorem recommends_review_iff_score_at_least_three (score : Nat) :
    (interpret score).recommendationLevel = .recommend ↔ 3 ≤ score := by
  unfold interpret highRiskMinimum
  by_cases high : 3 ≤ score
  · simp [high]
  · by_cases zero : score = 0 <;> simp [high, zero]

theorem historical_rate_matches_table (score : Fin 6) :
    historicalRate score.val =
      some (if score.val = 0 then 113 else if score.val = 1 then 102 else
        if score.val = 2 then 188 else if score.val = 3 then 374 else
        if score.val = 4 then 870 else 1250) := by
  have bound := score.isLt
  have possible : score.val = 0 ∨ score.val = 1 ∨ score.val = 2 ∨ score.val = 3 ∨
      score.val = 4 ∨ score.val = 5 := by omega
  rcases possible with h | h | h | h | h | h <;> simp [historicalRate, h]

theorem higher_scores_have_no_rate (score : Nat) (higher : 6 ≤ score) :
    historicalRate score = none := by
  apply List.getElem?_eq_none
  simpa using higher

theorem published_result_matches_has_bled (input : Input) :
    let positive := (factors input).filter Prod.fst
    let score := (factors input).map (fun pair => pair.1.toNat) |>.sum
    let result := calculate input
    result.getField? "contributingFactors" = some (.arr (positive.toArray.map fun pair => .str pair.2)) ∧
    result.getField? "score" = some (Value.ofNat score) ∧
    result.getField? "riskLevel" = some (.str
      (if score = 0 then Severity.low else if score < 3 then .moderate else .high).toString) ∧
    (result.getField? "interpretation" >>= fun value => value.getStr? "recommendationLevel") =
      some ((if 3 ≤ score then RecommendationLevel.recommend else .consider).toString) := by
  dsimp only
  rw [← length_filter_eq_points]
  have labels : ((factors input).filter Prod.fst |>.map Prod.snd).toArray.map Value.str =
      ((factors input).filter Prod.fst).toArray.map (fun pair => .str pair.2) := by
    simp [List.map_toArray, List.map_map, Function.comp_def]
  simp only [calculate, contributingFactors, List.length_map]
  let score := ((factors input).filter Prod.fst).length
  refine ⟨?_, rfl, ?_, ?_⟩
  · change some (Value.arr (((factors input).filter Prod.fst |>.map Prod.snd).toArray.map Value.str)) = _
    rw [labels]
  · change some (Value.str (interpret score).severity.toString) = some (Value.str (if score = 0 then Severity.low else if score < 3 then .moderate else .high).toString)
    by_cases h : 3 ≤ score
    · have nonzero : score ≠ 0 := by omega
      simp [interpret, highRiskMinimum, h, nonzero, Nat.not_lt.mpr h]
    · simp [interpret, highRiskMinimum, h, Nat.lt_of_not_ge h]
      split <;> rfl
  · change some (interpret score).recommendationLevel.toString = some ((if 3 ≤ score then RecommendationLevel.recommend else .consider).toString)
    by_cases h : 3 ≤ score <;> by_cases z : score = 0 <;> simp [interpret, highRiskMinimum, h, z] <;> omega

theorem historical_risk_text_matches_pisters : ∀ score : Fin 6,
    annualBleedingRisk score.val =
      match score.val with
      | 0 => "~1,13% ao ano"
      | 1 => "~1,02% ao ano"
      | 2 => "~1,88% ao ano"
      | 3 => "~3,74% ao ano"
      | 4 => "~8,70% ao ano"
      | _ => "~12,50% ao ano (score 5; n=8 no estudo original)" := by
  intro score
  have bound := score.isLt
  have indices : score.val = 0 ∨ score.val = 1 ∨ score.val = 2 ∨ score.val = 3 ∨
      score.val = 4 ∨ score.val = 5 := by omega
  rcases indices with h | h | h | h | h | h <;> rw [h] <;> apply String.toList_injective <;>
    simp (disch := decide) [annualBleedingRisk, historicalRate, Nat.toString_eq_repr,
      String.toList_append, Nat.toList_repr, Nat.toDigits_of_lt_base, Nat.toDigits_of_base_le] <;> decide

theorem encoded_risk_uses_pisters_text (input : Input) :
    let score := (contributingFactors input).length
    (calculate input).getStr? "annualBleedingRisk" =
      some (if score < 6 then annualBleedingRisk score
        else "dados insuficientes para escores 6-9 no estudo original") := by
  dsimp only
  change some (annualBleedingRisk (contributingFactors input).length) = _
  split
  · rfl
  · rename_i unknown
    simp [annualBleedingRisk, higher_scores_have_no_rate _ (Nat.le_of_not_gt unknown)]

def verification : VerificationReport :=
  { status := .domainVerified
    provenProperties := #[
      "parse_requires_every_boolean_criterion",
      "score_equals_sum_of_nine_independent_criteria",
      "score_at_most_nine",
      "high_risk_and_intensified_review_iff_score_at_least_three",
      "pisters_table_5_rates_scores_0_to_5",
      "historical_rates_unavailable_from_score_6",
      "public_envelope_and_result_match_confirmed_factors_and_historical_rate_text"
    ]
    unverifiedScope := #[
      "The caller determines criterion status and applicability in atrial fibrillation. The Boolean inputs retain the original Pisters definitions. SBC 2025 supplies the risk interpretation.",
      "Historical event rates describe the Euro Heart Survey. Source transcription, calibration for individual patients, and clinical judgment remain outside the formal proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Entrada inválida para HAS-BLED."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input)

theorem evaluate_success_iff_nine_confirmed_booleans (json : Value) :
    (evaluateJson json).getBool? "ok" = some true ↔
      ∃ input : Input,
        json.getBool? "hypertension" = some input.hypertension ∧
        json.getBool? "abnormalRenalFunction" = some input.abnormalRenalFunction ∧
        json.getBool? "abnormalLiverFunction" = some input.abnormalLiverFunction ∧
        json.getBool? "priorStroke" = some input.priorStroke ∧
        json.getBool? "bleedingHistoryOrPredisposition" = some input.bleedingHistoryOrPredisposition ∧
        json.getBool? "labileInr" = some input.labileInr ∧
        json.getBool? "ageOver65" = some input.ageOver65 ∧
        json.getBool? "drugsPredisposingBleeding" = some input.drugsPredisposingBleeding ∧
        json.getBool? "alcoholUse" = some input.alcoholUse := by
  simp only [← parseInput_iff_confirmed_booleans]
  cases parsed : parseInput json <;> simp [evaluateJson, parsed, Value.getBool?, Value.getField?, okEnvelope, errorEnvelope]

private def criterion (description : String) : Value :=
  .obj #[("type", .str "boolean"), ("description", .str description)]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Pisters R, et al. Chest. 2010;138(5):1093-1100. Tabelas 2 e 5. DOI: 10.1378/chest.10-0134"
      url := "https://doi.org/10.1378/chest.10-0134"
      version := "Ano(s) explicitado(s) na referência: 2010" },
    { id := "reference-2"
      citation := "Cintra FD, et al. Diretriz Brasileira de Fibrilação Atrial – 2025. Arq Bras Cardiol. 2025;122(9):e20250618. Seção 6.2. DOI: 10.36660/abc.20250618"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC13400077/"
      version := "SBC, 2025" },
    { id := "reference-3"
      citation := "Van Gelder IC, et al. Eur Heart J. 2024;45(36):3314-3414. DOI: 10.1093/eurheartj/ehae176"
      url := "https://doi.org/10.1093/eurheartj/ehae176"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-4"
      citation := "Joglar JA, et al. Circulation. 2024;149:e1-e156. DOI: 10.1161/CIR.0000000000001193"
      url := "https://doi.org/10.1161/CIR.0000000000001193"
      version := "Ano(s) explicitado(s) na referência: 2024" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "HAS-BLED conta nove fatores independentes; funções renal/hepática e fármacos/álcool podem somar separadamente, até nove pontos."
      sources := #[{ sourceId := "reference-1", locator := "Pisters et al., Methods e Tabela 2, nove fatores em sete letras e dois fatores calculados em separado" }]
      declarations := #["MedCalc.Calculators.HasBled.factors", "MedCalc.Calculators.HasBled.contributingFactors"]
      theorems := #[
        "MedCalc.Calculators.HasBled.score_counts_nine_independent_factors",
        "MedCalc.Calculators.HasBled.score_at_most_nine",
        "MedCalc.Calculators.HasBled.evaluate_success_iff_nine_confirmed_booleans",
        "MedCalc.Types.okEnvelope_getBool_ok",
        "MedCalc.Types.errorEnvelope_getBool_ok",
        "MedCalc.Calculators.HasBled.published_result_matches_has_bled"
      ]
      support := .sourceVerified
      notes := "Conferidos os nove pontos possíveis. Hipertensão não controlada usa PAS >160 mmHg e idade >65 anos. A definição de excesso alcoólico da derivação foi ≥8 unidades/semana." },
    { id := "classification-2"
      kind := .classification
      statement := "A tabela histórica de sangramento é exibida apenas para escores 0–5; ≥3 aciona revisão de fatores modificáveis e não suspensão automática de anticoagulação."
      sources := #[{ sourceId := "reference-1", locator := "Pisters et al., Tabela 5, coluna HAS-BLED, total de eventos por 100 pacientes-ano" }, { sourceId := "reference-2", locator := "SBC 2025, seção 6.2, Tabela 6 e Quadro 5, revisão de fatores de sangramento" }]
      declarations := #["MedCalc.Calculators.HasBled.historicalRate", "MedCalc.Calculators.HasBled.annualBleedingRisk", "MedCalc.Calculators.HasBled.interpret"]
      theorems := #[
        "MedCalc.Calculators.HasBled.historical_rate_matches_table",
        "MedCalc.Calculators.HasBled.higher_scores_have_no_rate",
        "MedCalc.Calculators.HasBled.high_risk_iff_score_at_least_three",
        "MedCalc.Calculators.HasBled.recommends_review_iff_score_at_least_three",
        "MedCalc.Calculators.HasBled.historical_risk_text_matches_pisters",
        "MedCalc.Calculators.HasBled.encoded_risk_uses_pisters_text"
      ]
      support := .sourceVerified
      notes := "As taxas de 0 a 5 são 1,13, 1,02, 1,88, 3,74, 8,70 e 12,50 por 100 pacientes-ano. Acima disso a derivação tem só dois pacientes com 6 e nenhum com 7–9. Com ≥3 orienta-se atenção aos fatores modificáveis." }
  ]
  publicDocs := #[
    { toolId := some "has-bled"
      method := "Soma dos nove componentes do HAS-BLED."
      population := "FA, avaliação de risco de sangramento maior em um ano e fatores modificáveis."
      variant := "HAS-BLED original com foco interpretativo da SBC2025."
      calculation := "Cada item vale 1, máximo 9; disfunção renal/hepática e drogas/álcool pontuam separadamente. Riscos históricos no código para 0–5:1,13/1,02/1,88/3,74/8,70/12,50% ao ano;6–9 sem estimativa por dados insuficientes."
      thresholds := "≥3 alto risco;0 e 1–2 abaixo do limiar de alto risco."
      interpretation := "Revisar fatores modificáveis e intensificar seguimento; não negar anticoagulação pelo escore isolado."
      limitations := "Exige definição clínica de cada booleano. Percentuais históricos, especialmente escore 5 n=8, são imprecisos; não extrapolar 6–9."
      inputs := #[
        { label := "Nove critérios HAS-BLED", unit := "sim/não", notes := some "HAS; renal; hepático; AVC; sangramento/predisposição; INR lábil; idade>65; drogas; álcool" }
      ]
      sources := #[
        { id := "pisters2010"
          reference := .publicContext "Pisters R, et al. Chest. 2010;138:1093–1100." (some "https://pubmed.ncbi.nlm.nih.gov/20299623/")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Pisters et al., Tabelas 2 e 5. Nove fatores possíveis; seis taxas de 0 a 5 conferidas e baixa representação nos escores maiores." },
        { id := "sbc-fa2025"
          reference := .evidence "reference-2" (some "Cintra FD, et al. Diretriz Brasileira de Fibrilação Atrial 2025. DOI:10.36660/abc.20250618.") (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC13400077")
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Tabela 5 CHA₂DS₂-VA e Quadro 5 de prevenção tromboembólica conferidos, inclusive cortes 0/1/≥2 e papel auxiliar do HAS-BLED. Percentuais históricos VASc não foram comparados a essa diretriz." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Fatores e taxas históricas confirmados em Pisters. A SBC 2025 orienta identificar e corrigir fatores modificáveis de sangramento." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore HAS-BLED"
    category := "cardiovascular"
    description := "Risco hemorrágico na fibrilação atrial, com limiar ≥3 e foco nos fatores modificáveis"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Pisters R, et al. Chest. 2010;138(5):1093-1100. Tabelas 2 e 5. DOI: 10.1378/chest.10-0134",
      "Cintra FD, et al. Diretriz Brasileira de Fibrilação Atrial – 2025. Arq Bras Cardiol. 2025;122(9):e20250618. Seção 6.2. DOI: 10.36660/abc.20250618",
      "Van Gelder IC, et al. Eur Heart J. 2024;45(36):3314-3414. DOI: 10.1093/eurheartj/ehae176",
      "Joglar JA, et al. Circulation. 2024;149:e1-e156. DOI: 10.1161/CIR.0000000000001193"
    ]
    inputSchemaJson := Schema.object #[
      ("hypertension", criterion "PAS não controlada >160 mmHg"),
      ("abnormalRenalFunction", criterion "Diálise, transplante renal ou creatinina ≥200 μmol/L"),
      ("abnormalLiverFunction", criterion "Cirrose ou bilirrubina >2× LSN junto com AST, ALT ou fosfatase alcalina >3× LSN"),
      ("priorStroke", criterion "História documentada de acidente vascular cerebral"),
      ("bleedingHistoryOrPredisposition", criterion "Sangramento maior prévio ou predisposição, como anemia"),
      ("labileInr", criterion "INR instável ou alto, ou tempo em faixa terapêutica <60%"),
      ("ageOver65", criterion "Idade acima de 65 anos"),
      ("drugsPredisposingBleeding", criterion "Uso concomitante de antiagregante plaquetário ou AINE"),
      ("alcoholUse", criterion "Consumo de ≥8 doses por semana conforme o escore original")
    ]
    resultSchemaJson := Schema.object #[
      ("score", .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat 9)]),
      ("riskLevel", Schema.stringEnum #["low", "moderate", "high"]),
      ("annualBleedingRisk", Schema.string),
      ("contributingFactors", Schema.array Schema.string),
      ("interpretation", ClinicalInterpretation.schema)
    ]
    scoreBands := #[
      { key := "low", label := "Sem fatores", shortLabel := some "Nenhum", min := 0, max := 0, tone := .success },
      { key := "moderate", label := "Abaixo do alto", shortLabel := some "Não alto",
        min := 1, max := highRiskMinimum - 1, tone := .warning },
      { key := "high", label := "Alto", min := highRiskMinimum, max := 9, tone := .danger } ]
    evaluate := evaluateJson }

end MedCalc.Calculators.HasBled
