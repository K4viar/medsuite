module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Pesi

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "gravidade-do-tep-pesi"
def clinicalVersion := "1.2.0"

private def ageRange := NumberRange.fromNats 18 120
private def heartRateRange := NumberRange.fromNats 20 260
private def systolicRange := NumberRange.fromNats 40 300
private def respiratoryRange := NumberRange.fromNats 4 80
private def temperatureRange := NumberRange.fromNats 25 45
private def oxygenRange := NumberRange.fromNats 30 100

structure Input where
  ageYears : Nat
  male : Bool
  cancer : Bool
  heartFailure : Bool
  chronicLungDisease : Bool
  heartRate : JsonNum
  systolicBp : JsonNum
  respiratoryRate : JsonNum
  temperatureC : JsonNum
  alteredMentalStatus : Bool
  oxygenSaturationPercent : JsonNum

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let male ← match json.getStr? "sex" with
    | some "female" => some false
    | some "male" => some true
    | _ => none
  let cancer ← json.getBool? "cancer"
  let heartFailure ← json.getBool? "heartFailure"
  let chronicLungDisease ← json.getBool? "chronicLungDisease"
  let heartRate ← heartRateRange.read json "heartRate"
  let systolicBp ← systolicRange.read json "systolicBp"
  let respiratoryRate ← respiratoryRange.read json "respiratoryRate"
  let temperatureC ← temperatureRange.read json "temperatureC"
  let alteredMentalStatus ← json.getBool? "alteredMentalStatus"
  let oxygenSaturationPercent ← oxygenRange.read json "oxygenSaturationPercent"
  return ⟨age.toNat, male, cancer, heartFailure, chronicLungDisease, heartRate, systolicBp,
    respiratoryRate, temperatureC, alteredMentalStatus, oxygenSaturationPercent⟩

structure Factor where
  label : String
  value : String
  present : Bool
  weight : Nat

def Factor.points (factor : Factor) : Nat :=
  if factor.present then factor.weight else 0

private def reported (label : String) (present : Bool) (weight : Nat) : Factor :=
  ⟨label, if present then "sim" else "não", present, weight⟩

def tachycardia (heartRate : JsonNum) : Bool := (ExactRat.ofNat 110).le (ExactRat.ofJsonNum heartRate)
def hypotension (systolicBp : JsonNum) : Bool := (ExactRat.ofJsonNum systolicBp).lt (ExactRat.ofNat 100)
def tachypnea (respiratoryRate : JsonNum) : Bool := (ExactRat.ofNat 30).le (ExactRat.ofJsonNum respiratoryRate)
def hypothermia (temperatureC : JsonNum) : Bool := (ExactRat.ofJsonNum temperatureC).lt (ExactRat.ofNat 36)
def lowOxygen (saturation : JsonNum) : Bool := (ExactRat.ofJsonNum saturation).lt (ExactRat.ofNat 90)

def factors (input : Input) : List Factor := [
  reported "Sexo masculino" input.male 10,
  reported "História de câncer" input.cancer 30,
  reported "História de insuficiência cardíaca" input.heartFailure 10,
  reported "História de doença pulmonar crônica" input.chronicLungDisease 10,
  ⟨"FC ≥110 bpm", s!"{formatInputNumber input.heartRate} bpm", tachycardia input.heartRate, 20⟩,
  ⟨"PAS <100 mmHg", s!"{formatInputNumber input.systolicBp} mmHg", hypotension input.systolicBp, 30⟩,
  ⟨"FR ≥30 irpm", s!"{formatInputNumber input.respiratoryRate} irpm", tachypnea input.respiratoryRate, 20⟩,
  ⟨"Temperatura <36°C", s!"{formatInputNumber input.temperatureC} °C", hypothermia input.temperatureC, 20⟩,
  reported "Estado mental alterado" input.alteredMentalStatus 60,
  ⟨"SpO₂ <90%", s!"{formatInputNumber input.oxygenSaturationPercent}%", lowOxygen input.oxygenSaturationPercent, 20⟩
]

def score (input : Input) : Nat :=
  input.ageYears + ((factors input).map Factor.points).sum

theorem published_weights (input : Input) :
    score input = input.ageYears + (if input.male then 10 else 0) +
      (if input.cancer then 30 else 0) +
      (if input.heartFailure then 10 else 0) +
      (if input.chronicLungDisease then 10 else 0) +
      (if tachycardia input.heartRate then 20 else 0) +
      (if hypotension input.systolicBp then 30 else 0) +
      (if tachypnea input.respiratoryRate then 20 else 0) +
      (if hypothermia input.temperatureC then 20 else 0) +
      (if input.alteredMentalStatus then 60 else 0) +
      (if lowOxygen input.oxygenSaturationPercent then 20 else 0) := by
  simp [score, factors, Factor.points, reported, Nat.add_assoc]

private theorem points_le_weights_sum (items : List Factor) :
    (items.map Factor.points).sum ≤ (items.map Factor.weight).sum := by
  induction items with
  | nil => exact Nat.le_refl 0
  | cons item rest inductiveBound =>
    have itemBound : item.points ≤ item.weight := by
      cases present : item.present <;> simp [Factor.points, present]
    exact Nat.add_le_add itemBound inductiveBound

theorem score_bounds (input : Input) : input.ageYears ≤ score input ∧ score input ≤ input.ageYears + 230 := by
  have weights : ((factors input).map Factor.weight).sum = 230 := by rfl
  have bound := weights ▸ points_le_weights_sum (factors input)
  unfold score
  omega

theorem another_year_adds_one (input : Input) :
    score { input with ageYears := input.ageYears + 1 } = score input + 1 := by
  have sameFactors : factors { input with ageYears := input.ageYears + 1 } = factors input := rfl
  simp only [score, sameFactors]
  omega

theorem published_vital_sign_cutoffs (input : Input) :
    (tachycardia input.heartRate = true ↔ (ExactRat.ofNat 110).leProp (ExactRat.ofJsonNum input.heartRate)) ∧
    (hypotension input.systolicBp = true ↔ (ExactRat.ofJsonNum input.systolicBp).ltProp (ExactRat.ofNat 100)) ∧
    (tachypnea input.respiratoryRate = true ↔ (ExactRat.ofNat 30).leProp (ExactRat.ofJsonNum input.respiratoryRate)) ∧
    (hypothermia input.temperatureC = true ↔ (ExactRat.ofJsonNum input.temperatureC).ltProp (ExactRat.ofNat 36)) ∧
    (lowOxygen input.oxygenSaturationPercent = true ↔
      (ExactRat.ofJsonNum input.oxygenSaturationPercent).ltProp (ExactRat.ofNat 90)) := by
  simp [tachycardia, hypotension, tachypnea, hypothermia, lowOxygen, ExactRat.lt_iff_ltProp, ExactRat.le_iff_leProp]

inductive RiskClass where
  | i | ii | iii | iv | v
  deriving DecidableEq

def classify (points : Nat) : RiskClass :=
  if points ≤ 65 then .i
  else if points ≤ 85 then .ii
  else if points ≤ 105 then .iii
  else if points ≤ 125 then .iv
  else .v

def RiskClass.key : RiskClass → String
  | .i => "I" | .ii => "II" | .iii => "III" | .iv => "IV" | .v => "V"

def RiskClass.tone : RiskClass → Tone
  | .i | .ii => .info
  | .iii => .warning
  | .iv | .v => .danger

def RiskClass.severity : RiskClass → Severity
  | .i | .ii => .low
  | .iii => .moderate
  | .iv => .high
  | .v => .critical

theorem original_risk_classes (points : Nat) :
    (classify points = .i ↔ points ≤ 65) ∧
    (classify points = .ii ↔ 66 ≤ points ∧ points ≤ 85) ∧
    (classify points = .iii ↔ 86 ≤ points ∧ points ≤ 105) ∧
    (classify points = .iv ↔ 106 ≤ points ∧ points ≤ 125) ∧
    (classify points = .v ↔ 126 ≤ points) := by
  unfold classify
  split <;> (try split) <;> (try split) <;> (try split) <;> (simp_all <;> omega)

private def row (label value : String) (points : Nat) : BreakdownItem :=
  { label, value := .str value, points := some (JsonNum.ofNat points) }

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let risk := classify points
  let label := "classe " ++ risk.key
  let age := row "Idade" s!"{input.ageYears} anos" input.ageYears
  { title := "PESI"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := risk.tone
    metrics := some #[{ label := "Classe", value := .str label }]
    breakdown := some (#[age] ++ ((factors input).map fun factor => row factor.label factor.value factor.points).toArray)
    interpretation :=
      { severity := risk.severity
        summary := s!"PESI {points}: {label} de risco em embolia pulmonar."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use com avaliação de estabilidade hemodinâmica, marcadores de disfunção ventricular, troponina, sangramento e contexto social antes de decidir manejo ambulatorial."
        ]
        warnings := #[
          { level := .info
            message := "A diretriz AHA/ACC 2026 integra PESI/sPESI a estabilidade hemodinâmica e respiratória, disfunção de VD, biomarcadores e contexto social; escore baixo isolado não define manejo ambulatorial." }
        ] }
    extraFields := #[("score", Value.ofNat points), ("riskClass", .str risk.key)] }

theorem score_never_assigns_disposition (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "score_is_bounded_by_age_plus_two_hundred_thirty",
      "each_additional_year_adds_one_point",
      "original_inclusive_and_strict_vital_sign_cutoffs",
      "five_original_prognostic_classes",
      "no_direct_disposition_recommendation"
    ]
    unverifiedScope := #[
      "The original derivation treated missing prognostic data as normal. The calculator requires explicit data for every component.",
      "The original cancer predictor is a history of cancer. The person completing the score reports any history of cancer. Prognostic calibration and treatment decisions are outside the proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe dados clínicos, comorbidades e sinais vitais do PESI."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Aujesky D, et al. Am J Respir Crit Care Med. 2005;172(8):1041-1046, Table 2. DOI: 10.1164/rccm.200506-862OC"
        url := "https://doi.org/10.1164/rccm.200506-862OC"
        version := "2005" },
      { id := "ref-2"
        citation := "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism. DOI: 10.1016/j.jacc.2025.11.005"
        url := "https://doi.org/10.1016/j.jacc.2025.11.005"
        version := "2026" }
    ]
    claims := #[
      { id := "weighted-score"
        kind := .formula
        statement := "O PESI original soma idade em anos e dez fatores adicionais de sexo, comorbidades e sinais vitais; não é o sPESI de seis itens."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 2, pesos e operadores dos onze preditores" }, { sourceId := "ref-2", locator := "Tabela 6, Acute PE Clinical Risk Prediction Scores, coluna história de câncer" }]
        declarations := #["MedCalc.Calculators.Pesi.factors", "MedCalc.Calculators.Pesi.score", "MedCalc.Calculators.Pesi.tachycardia", "MedCalc.Calculators.Pesi.hypotension", "MedCalc.Calculators.Pesi.tachypnea", "MedCalc.Calculators.Pesi.hypothermia", "MedCalc.Calculators.Pesi.lowOxygen"]
        theorems := #["MedCalc.Calculators.Pesi.published_weights", "MedCalc.Calculators.Pesi.score_bounds", "MedCalc.Calculators.Pesi.another_year_adds_one", "MedCalc.Calculators.Pesi.published_vital_sign_cutoffs"]
        support := .sourceVerified
        notes := "Conferidos os onze pesos e suas desigualdades. História de câncer, inclusive prévia, acrescenta 30 pontos. O total soma idade em anos aos demais componentes." },
      { id := "risk-classes"
        kind := .classification
        statement := "Classes I–V seguem os limites ≤65, 66–85, 86–105, 106–125 e >125 pontos."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 2, classes de risco PESI" }, { sourceId := "ref-2", locator := "Tabela 6" }]
        declarations := #["MedCalc.Calculators.Pesi.classify", "MedCalc.Calculators.Pesi.calculate"]
        theorems := #["MedCalc.Calculators.Pesi.original_risk_classes"]
        support := .sourceVerified
        notes := "As cinco faixas da nota da Tabela 2 coincidem com as da Tabela 6 AHA/ACC." },
      { id := "population-and-disposition"
        kind := .domain
        statement := "PESI estratifica prognóstico de adultos com embolia pulmonar confirmada; uma classe baixa isolada não determina tratamento ambulatorial."
        sources := #[{ sourceId := "ref-1", locator := "Métodos, população de derivação/validação" }, { sourceId := "ref-2", locator := "Tabela 6 e seções 4.1.1–4.1.3" }]
        declarations := #["MedCalc.Calculators.Pesi.parseInput", "MedCalc.Calculators.Pesi.calculate"]
        theorems := #["MedCalc.Calculators.Pesi.score_never_assigns_disposition"]
        support := .sourceVerified
        notes := "Aujesky avaliou mortalidade por todas as causas em 30 dias. As seções 4.1.1–4.1.3 e a Tabela 6 AHA/ACC situam o escore na avaliação do TEP agudo, com estabilidade e viabilidade de manejo ambulatorial." }
    ]
    publicDocs := #[
      { toolId := some "gravidade-do-tep-pesi"
        method := "PESI original para prognóstico de TEP agudo."
        population := "Adultos com TEP agudo; desfecho original mortalidade por todas as causas em 30 dias."
        variant := "PESI original de 11 variáveis, sem converter classe em probabilidade individual local."
        calculation := "Idade +10 masculino +30 câncer +10 IC +10 doença pulmonar +20 FC≥110 +30 PAS<100 +20 FR≥30 +20 temperatura<36 +60 alteração mental +20 saturação<90%."
        thresholds := "I ≤65; II 66–85; III 86–105; IV 106–125; V >125."
        interpretation := "Classe prognóstica; baixo escore não estabelece manejo ambulatorial isoladamente."
        limitations := "Integre estabilidade respiratória/hemodinâmica, VD, biomarcadores, sangramento e acesso a tratamento/seguimento."
        inputs := #[
          { label := "Idade e sexo", unit := "anos; feminino/masculino", notes := some "18–120" },
          { label := "Câncer, IC, doença pulmonar crônica e alteração mental", unit := "sim/não" },
          { label := "Frequências cardíaca e respiratória", unit := "bpm; irpm" },
          { label := "PAS, temperatura e saturação", unit := "mmHg; °C; %" }
        ]
        sources := #[
          { id := "aujesky2005"
            reference := .publicContext "Aujesky D, et al. Am J Respir Crit Care Med. 2005;172:1041–1046." (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC2718410/")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Texto integral, métodos e Tabela 2 conferidos: 11 componentes, todos os pesos e cinco faixas; desfecho mortalidade em 30 dias." },
          { id := "aha-acc2026"
            reference := .evidence "ref-2" (some "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism.") (some "https://www.jacc.org/doi/10.1016/j.jacc.2025.11.005")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabela 6 e seções 4.1.1–4.1.3 conferidas quanto aos itens, cortes, estratos e condições para manejo ambulatorial." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os critérios e os pontos do PESI correspondem à Tabela 2 de Aujesky e à Tabela 6 da diretriz AHA/ACC. O critério oncológico inclui história de câncer." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let riskClasses : Array RiskClass := #[.i, .ii, .iii, .iv, .v]
  let scoreSchema := (NumberRange.fromNats 18 350).schema true
  { id := calculatorId
    name := "Gravidade do TEP (PESI)"
    category := "thrombosis-bleeding"
    description := "Pulmonary Embolism Severity Index para estratificação de risco em TEP agudo"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Aujesky D, et al. Am J Respir Crit Care Med. 2005;172(8):1041-1046, Table 2. DOI: 10.1164/rccm.200506-862OC",
      "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism. DOI: 10.1016/j.jacc.2025.11.005"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true),
      ("sex", Schema.stringEnum #["female", "male"]),
      ("cancer", Schema.boolean),
      ("heartFailure", Schema.boolean),
      ("chronicLungDisease", Schema.boolean),
      ("heartRate", heartRateRange.schema),
      ("systolicBp", systolicRange.schema),
      ("respiratoryRate", respiratoryRange.schema),
      ("temperatureC", temperatureRange.schema),
      ("alteredMentalStatus", Schema.boolean),
      ("oxygenSaturationPercent", oxygenRange.schema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("riskClass", Schema.stringEnum (riskClasses.map RiskClass.key))
    ] scoreSchema
    scoreBands := #[
      { key := RiskClass.i.key, label := "Classe I",
        shortLabel := some "I", min := 18, max := 65, tone := RiskClass.i.tone },
      { key := RiskClass.ii.key, label := "Classe II",
        shortLabel := some "II", min := 66, max := 85, tone := RiskClass.ii.tone },
      { key := RiskClass.iii.key, label := "Classe III",
        shortLabel := some "III", min := 86, max := 105, tone := RiskClass.iii.tone },
      { key := RiskClass.iv.key, label := "Classe IV",
        shortLabel := some "IV", min := 106, max := 125, tone := RiskClass.iv.tone },
      { key := RiskClass.v.key, label := "Classe V",
        shortLabel := some "V", min := 126, max := 350, tone := RiskClass.v.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Pesi
