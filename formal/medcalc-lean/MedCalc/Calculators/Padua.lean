module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Padua

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "padua"
def clinicalVersion := "1.1.0"

private def ageRange := NumberRange.fromNats 18 120
private def bmiRange := NumberRange.fromNats 5 80

structure Input where
  activeCancer : Bool
  previousVte : Bool
  reducedMobility : Bool
  thrombophilia : Bool
  recentTraumaOrSurgery : Bool
  ageYears : Nat
  heartOrRespFailure : Bool
  acuteMiOrStroke : Bool
  acuteInfectionOrRheum : Bool
  bmi : JsonNum
  hormonalTherapy : Bool

def parseInput (json : Value) : Option Input := do
  let activeCancer ← json.getBool? "activeCancer"
  let previousVte ← json.getBool? "previousVte"
  let reducedMobility ← json.getBool? "reducedMobility"
  let thrombophilia ← json.getBool? "thrombophilia"
  let recentTraumaOrSurgery ← json.getBool? "recentTraumaOrSurgery"
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let heartOrRespFailure ← json.getBool? "heartOrRespFailure"
  let acuteMiOrStroke ← json.getBool? "acuteMiOrStroke"
  let acuteInfectionOrRheum ← json.getBool? "acuteInfectionOrRheum"
  let bmi ← bmiRange.read json "bmi"
  let hormonalTherapy ← json.getBool? "hormonalTherapy"
  return {
    activeCancer := activeCancer
    previousVte := previousVte
    reducedMobility := reducedMobility
    thrombophilia := thrombophilia
    recentTraumaOrSurgery := recentTraumaOrSurgery
    ageYears := age.toNat
    heartOrRespFailure := heartOrRespFailure
    acuteMiOrStroke := acuteMiOrStroke
    acuteInfectionOrRheum := acuteInfectionOrRheum
    bmi := bmi
    hormonalTherapy := hormonalTherapy
  }

def olderAge (ageYears : Nat) : Bool := decide (70 ≤ ageYears)

def obesity (bmi : JsonNum) : Bool := (ExactRat.ofNat 30).le (ExactRat.ofJsonNum bmi)

structure Criterion where
  label : String
  value : String
  present : Bool
  weight : Nat

def Criterion.points (criterion : Criterion) : Nat :=
  if criterion.present then criterion.weight else 0

private def boolCriterion (label : String) (weight : Nat) (present : Bool) : Criterion :=
  ⟨label, if present then "sim" else "não", present, weight⟩

def criteria (input : Input) : List Criterion := [
  boolCriterion "Câncer ativo" 3 input.activeCancer,
  boolCriterion "TEV prévio" 3 input.previousVte,
  boolCriterion "Mobilidade reduzida" 3 input.reducedMobility,
  boolCriterion "Trombofilia conhecida" 3 input.thrombophilia,
  boolCriterion "Trauma/cirurgia recente" 2 input.recentTraumaOrSurgery,
  ⟨"Idade ≥70 anos", s!"{input.ageYears} anos", olderAge input.ageYears, 1⟩,
  boolCriterion "Insuficiência cardíaca/respiratória" 1 input.heartOrRespFailure,
  boolCriterion "IAM ou AVC agudo" 1 input.acuteMiOrStroke,
  boolCriterion "Infecção/reumatologia aguda" 1 input.acuteInfectionOrRheum,
  ⟨"IMC ≥30 kg/m²", s!"{formatInputNumber input.bmi} kg/m²", obesity input.bmi, 1⟩,
  boolCriterion "Terapia hormonal" 1 input.hormonalTherapy
]

def score (input : Input) : Nat := ((criteria input).map Criterion.points).sum

theorem present_and_absent_point_weights (criterion : Criterion) :
    (criterion.present = true → criterion.points = criterion.weight) ∧
    (criterion.present = false → criterion.points = 0) := by
  cases present : criterion.present <;> simp [Criterion.points, present]

theorem published_weights (input : Input) :
    score input = (if input.activeCancer then 3 else 0) +
      (if input.previousVte then 3 else 0) +
      (if input.reducedMobility then 3 else 0) +
      (if input.thrombophilia then 3 else 0) +
      (if input.recentTraumaOrSurgery then 2 else 0) +
      (if olderAge input.ageYears then 1 else 0) +
      (if input.heartOrRespFailure then 1 else 0) +
      (if input.acuteMiOrStroke then 1 else 0) +
      (if input.acuteInfectionOrRheum then 1 else 0) +
      (if obesity input.bmi then 1 else 0) +
      (if input.hormonalTherapy then 1 else 0) := by
  simp [score, criteria, Criterion.points, boolCriterion, Nat.add_assoc]

private theorem points_le_weights_sum (items : List Criterion) :
    (items.map Criterion.points).sum ≤ (items.map Criterion.weight).sum := by
  induction items with
  | nil => exact Nat.le_refl 0
  | cons item rest inductiveBound =>
    have itemBound : item.points ≤ item.weight := by
      cases present : item.present <;> simp [Criterion.points, present]
    exact Nat.add_le_add itemBound inductiveBound

theorem score_le_twenty (input : Input) : score input ≤ 20 := by
  have weights : ((criteria input).map Criterion.weight).sum = 20 := by rfl
  exact weights ▸ points_le_weights_sum (criteria input)

theorem numeric_cutoffs (ageYears : Nat) (bmi : JsonNum) :
    (olderAge ageYears = true ↔ 70 ≤ ageYears) ∧
    (obesity bmi = true ↔ (ExactRat.ofNat 30).leProp (ExactRat.ofJsonNum bmi)) := by
  simp [olderAge, obesity, ExactRat.le_iff_leProp]

def isHighRisk (points : Nat) : Bool := decide (4 ≤ points)

theorem high_risk_iff (points : Nat) : isHighRisk points = true ↔ 4 ≤ points := by
  simp [isHighRisk]

def calculate (input : Input) : SimpleClinicalResult :=
  let scored := criteria input
  let points := (scored.map Criterion.points).sum
  let high := isHighRisk points
  { title := "Padua"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := if high then .danger else .info
    metrics := some #[{
      label := "Estrato"
      value := .str (if high then "alto risco (≥4)" else "baixo risco (<4)") }]
    breakdown := some (scored.toArray.map fun item =>
      { label := item.label
        value := .str item.value
        points := some (JsonNum.ofNat item.points) })
    interpretation :=
      { severity := if high then .high else .low
        summary :=
          if high then "Padua ≥4: alto risco de TEV em paciente clínico internado."
          else "Padua <4: baixo risco pelo escore."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use com avaliação formal de risco de sangramento, contraindicações e protocolo institucional de profilaxia de TEV."
        ]
        warnings := #[
          { level := .info
            message := "O escore se aplica a pacientes clínicos hospitalizados e não substitui julgamento clínico." }
        ] }
    extraFields := #[("score", Value.ofNat points), ("isHighRisk", .bool high)] }

theorem score_never_assigns_prophylaxis (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "weighted_score_bound_at_twenty",
      "present_factors_contribute_their_weight_and_absent_factors_contribute_zero",
      "inclusive_age_70_and_bmi_30_cutoffs",
      "high_risk_starts_at_four",
      "no_direct_prophylaxis_recommendation"
    ]
    unverifiedScope := #[
      "The caller confirms the adult medical inpatient setting and the reported clinical criteria.",
      "The original cohort excluded pregnancy, therapeutic anticoagulation or its indication, and contraindications to pharmacologic prophylaxis. Individual prophylaxis requires assessment of bleeding risk and local protocols."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe os fatores de risco do escore de Padua."

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Barbar S, et al. J Thromb Haemost. 2010;8(11):2450-2457, Table 1. DOI: 10.1111/j.1538-7836.2010.04044.x"
      url := "https://doi.org/10.1111/j.1538-7836.2010.04044.x"
      version := "Ano(s) explicitado(s) na referência: 2010" },
    { id := "reference-2"
      citation := "EBSERH HC-UFMG. Protocolo 304 de profilaxia de TEV na UTI do adulto, 2022, Tabela 1."
      url := "https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-sudeste/hc-ufmg/saude/protocolos-assistenciais-hc-ufmg-ebserh/PR_304_Profilaxia_tromboembolismo_venoso_pacientes_clinicos_cirurgicos_UTI_V01.pdf"
      version := "Ano(s) explicitado(s) na referência: 2022" },
    { id := "documentation-1"
      citation := "Registro interno MedCalc: Escore de Padua. Não equivale a conferência independente das fontes citadas."
      url := ""
      version := "Nota interna do repositório (integridade conferida por SHA-256)"
      artifact := some { path := "docs/clinical-references/medcalc/references/padua.md", sha256 := "6a579490caea5e89ea6e77697f83794b2ee8e678b452e8f52466e5a9b2c02c17" } }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Padua soma fatores de 3, 2 ou 1 ponto em adultos clínicos hospitalizados; idade ≥70 e IMC ≥30 recebem um ponto cada, com máximo 20."
      sources := #[{ sourceId := "reference-1", locator := "Tabela 1" }]
      declarations := #["MedCalc.Calculators.Padua.criteria", "MedCalc.Calculators.Padua.Criterion.points", "MedCalc.Calculators.Padua.olderAge", "MedCalc.Calculators.Padua.obesity", "MedCalc.Calculators.Padua.score"]
      theorems := #["MedCalc.Calculators.Padua.published_weights", "MedCalc.Calculators.Padua.present_and_absent_point_weights", "MedCalc.Calculators.Padua.score_le_twenty", "MedCalc.Calculators.Padua.numeric_cutoffs"]
      support := .sourceVerified
      notes := "A Tabela 1 de Barbar confirma os onze pesos, idade ≥70 e IMC ≥30 kg/m², inclusive 30. A Tabela 1 do HC-UFMG reproduz os pesos e lista obesidade sem especificar o IMC." },
    { id := "classification-2"
      kind := .classification
      statement := "≥4 define alto risco no escore; profilaxia exige avaliação separada de sangramento, contraindicações e protocolo local."
      sources := #[{ sourceId := "reference-1", locator := "Métodos e Tabela 1" }, { sourceId := "reference-2", locator := "Tabela 1 e avaliação de risco hemorrágico" }]
      declarations := #["MedCalc.Calculators.Padua.isHighRisk", "MedCalc.Calculators.Padua.calculate"]
      theorems := #["MedCalc.Calculators.Padua.high_risk_iff", "MedCalc.Calculators.Padua.score_never_assigns_prophylaxis"]
      support := .sourceVerified
      notes := "Barbar e o protocolo HC-UFMG classificam ≥4 como alto risco. A avaliação de sangramento no protocolo pertence à UTI adulta do HC-UFMG." },
    { id := "explicit-input"
      kind := .domain
      statement := "A aplicação exige resposta explícita para cada componente do escore."
      sources := #[{ sourceId := "documentation-1", locator := "Implemented scope" }]
      declarations := #["MedCalc.Calculators.Padua.parseInput"]
      theorems := #["MedCalc.Calculators.Padua.parseInput_rejects_missing_required_field"]
      support := .projectDecision
      notes := "Os onze campos obrigatórios do esquema incluem as respostas clínicas, a idade e o IMC. A omissão de qualquer um deles ou um valor JSON nulo impede o cálculo." }
  ]
  publicDocs := #[
    { toolId := some "padua"
      method := "Soma dos 11 fatores do Padua Prediction Score."
      population := "Adultos clínicos hospitalizados; não é instrumento cirúrgico."
      variant := "Padua original; corte ≥4 preservado."
      calculation := "3 por câncer ativo, TEV prévio, mobilidade reduzida e trombofilia; 2 por trauma/cirurgia ≤1 mês; 1 por idade≥70, IC/IR, IAM/AVC isquêmico, infecção/reumatologia aguda, IMC≥30 e hormônios."
      thresholds := "<4 baixo; ≥4 alto risco."
      interpretation := "Apoia avaliação de profilaxia junto ao risco de sangramento e contraindicações."
      limitations := "TEV prévio original exclui trombose superficial; mobilidade significa repouso com saídas ao banheiro por ≥3 dias. Protocolo EBSERH é institucional."
      inputs := #[
        { label := "Idade e IMC", unit := "anos; kg/m²", notes := some "18–120; IMC 5–80" },
        { label := "Nove domínios clínicos", unit := "sim/não", notes := some "Câncer, TEV prévio, mobilidade, trombofilia, trauma/cirurgia, IC/IR, IAM/AVC, infecção/reumatologia e hormônios" }
      ]
      sources := #[
        { id := "barbar2010"
          reference := .evidence "reference-1" (some "Barbar S, et al. J Thromb Haemost. 2010;8:2450–2457.") (some "https://onlinelibrary.wiley.com/doi/10.1111/j.1538-7836.2010.04044.x")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Texto integral, população e Tabela 1 conferidos, incluindo definição de mobilidade ≥3 dias, exclusão de trombose superficial do TEV prévio e corte ≥4." },
        { id := "ebserh304"
          reference := .evidence "reference-2" (some "HC-UFMG/Ebserh. Protocolo 304, profilaxia de TEV, 2022.") none
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "A Tabela 1 do protocolo institucional confirma os pesos e os estratos. O corte inclusivo IMC ≥30 consta da Tabela 1 de Barbar. O protocolo registra obesidade sem indicar o valor de IMC." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Código e trechos especificados da fonte coincidem nos componentes e limites descritos; não constitui revisão clínica independente." } }
  ] }

def requiredInputFields : Array (String × Value) := #[
  ("activeCancer", Schema.boolean),
  ("previousVte", Schema.boolean),
  ("reducedMobility", Schema.boolean),
  ("thrombophilia", Schema.boolean),
  ("recentTraumaOrSurgery", Schema.boolean),
  ("ageYears", ageRange.schema true),
  ("heartOrRespFailure", Schema.boolean),
  ("acuteMiOrStroke", Schema.boolean),
  ("acuteInfectionOrRheum", Schema.boolean),
  ("bmi", bmiRange.schema),
  ("hormonalTherapy", Schema.boolean)
]

theorem parseInput_rejects_missing_required_field (json : Value) (key : String)
    (required : key ∈ (requiredInputFields.map Prod.fst).toList)
    (missing : json.getField? key = none ∨ json.getField? key = some .null) : parseInput json = none := by
  simp [requiredInputFields] at required
  repeat' rcases required with rfl | required
  all_goals try subst key
  all_goals rcases missing with missing | missing <;>
    simp [parseInput, NumberRange.read, Value.getBool?, Value.getNum?, missing]

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 20).schema true
  { id := calculatorId
    name := "Escore de Padua"
    category := "thrombosis-bleeding"
    description := "Estratifica risco de tromboembolismo venoso em pacientes clínicos hospitalizados"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Barbar S, et al. J Thromb Haemost. 2010;8(11):2450-2457, Table 1. DOI: 10.1111/j.1538-7836.2010.04044.x",
      "EBSERH HC-UFMG. Protocolo 304 de profilaxia de TEV na UTI do adulto, 2022, Tabela 1."
    ]
    inputSchemaJson := Schema.object requiredInputFields
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema), ("isHighRisk", Schema.boolean)] scoreSchema
    scoreBands := #[
      { key := "low", label := "Baixo risco",
        shortLabel := some "Baixo", min := 0, max := 3, tone := .info },
      { key := "high", label := "Alto risco",
        shortLabel := some "Alto", min := 4, max := 20, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Padua
