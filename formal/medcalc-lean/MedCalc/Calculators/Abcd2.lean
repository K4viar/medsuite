module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Abcd2

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "abcd2-ait"
def clinicalVersion := "1.0.2"

private def ageRange := NumberRange.fromNats 18 120
private def systolicRange := NumberRange.fromNats 40 300
private def diastolicRange := NumberRange.fromNats 20 200
private def durationRange := NumberRange.fromNats 0 1440

inductive ClinicalFeature where
  | unilateralWeakness | speechWithoutWeakness | other
  deriving DecidableEq

def ClinicalFeature.code : ClinicalFeature → String
  | .unilateralWeakness => "unilateral-weakness"
  | .speechWithoutWeakness => "speech-without-weakness"
  | .other => "other"

private def clinicalFeatures : Array ClinicalFeature := #[.unilateralWeakness, .speechWithoutWeakness, .other]

def ClinicalFeature.label : ClinicalFeature → String
  | .unilateralWeakness => "Fraqueza unilateral"
  | .speechWithoutWeakness => "Distúrbio de fala sem fraqueza"
  | .other => "Outro sintoma"

def ClinicalFeature.points : ClinicalFeature → Nat
  | .unilateralWeakness => 2
  | .speechWithoutWeakness => 1
  | .other => 0

structure Input where
  ageYears : Nat
  systolicBp : JsonNum
  diastolicBp : JsonNum
  clinicalFeature : ClinicalFeature
  durationMinutes : JsonNum
  diabetes : Bool

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let systolicBp ← systolicRange.read json "systolicBp"
  let diastolicBp ← diastolicRange.read json "diastolicBp"
  let feature ← json.getStr? "clinicalFeature"
  let clinicalFeature ← clinicalFeatures.find? (fun choice => choice.code == feature)
  let durationMinutes ← durationRange.read json "durationMinutes"
  let diabetes ← json.getBool? "diabetes"
  return ⟨age.toNat, systolicBp, diastolicBp, clinicalFeature, durationMinutes, diabetes⟩

def ageCriterion (age : Nat) : Bool := decide (60 ≤ age)

def pressureCriterion (input : Input) : Bool :=
  (ExactRat.ofJsonNum input.systolicBp).ge (ExactRat.ofNat 140) ||
  (ExactRat.ofJsonNum input.diastolicBp).ge (ExactRat.ofNat 90)

def durationPoints (minutes : ExactRat) : Nat :=
  if minutes.ge (ExactRat.ofNat 60) then 2
  else if minutes.ge (ExactRat.ofNat 10) then 1 else 0

def score (input : Input) : Nat :=
  (ageCriterion input.ageYears).toNat + (pressureCriterion input).toNat +
    input.clinicalFeature.points + durationPoints (ExactRat.ofJsonNum input.durationMinutes) +
    input.diabetes.toNat

inductive RiskBand where
  | low | moderate | high
  deriving DecidableEq

def riskForScore (points : Nat) : RiskBand :=
  if points ≤ 3 then .low else if points ≤ 5 then .moderate else .high

structure RiskDetails where
  code : String
  label : String
  riskTenths : Int
  tone : Tone
  severity : Severity

def RiskBand.details : RiskBand → RiskDetails
  | .low => ⟨"low", "baixo risco histórico", 10, .info, .low⟩
  | .moderate => ⟨"moderate", "risco moderado histórico", 41, .warning, .moderate⟩
  | .high => ⟨"high", "alto risco histórico", 81, .danger, .high⟩

private def booleanRow (label : String) (answer : Bool) : BreakdownItem :=
  { label, value := .str (if answer then "sim" else "não"), points := some (JsonNum.ofNat answer.toNat) }

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let band := (riskForScore points).details
  let risk := JsonNum.ofScaled band.riskTenths 1
  { title := "ABCD2"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Faixa", value := .str band.label },
      { label := "Estimativa histórica de AVC em 2 dias", value := .num risk, unit := some "%" }
    ]
    breakdown := some #[
      booleanRow "Idade ≥60 anos" (ageCriterion input.ageYears),
      booleanRow "PA inicial ≥140/90 mmHg" (pressureCriterion input),
      { label := "Clínica", value := .str input.clinicalFeature.label
        points := some (JsonNum.ofNat input.clinicalFeature.points) },
      { label := "Duração dos sintomas"
        value := .str s!"{MedCalc.FloatDecimal.formatInputNumber input.durationMinutes} min"
        points := some (JsonNum.ofNat (durationPoints (ExactRat.ofJsonNum input.durationMinutes))) },
      booleanRow "Diabetes" input.diabetes
    ]
    interpretation :=
      { severity := band.severity
        summary := s!"ABCD2 {points}: {band.label} de AVC precoce após AIT; a faixa não define a urgência isoladamente."
        recommendationLevel := .urgent
        recommendations := #[
          "Encaminhe todo AIT suspeito para avaliação urgente, investigação vascular/cerebral e prevenção secundária; não atrase por ABCD2 baixo."
        ]
        warnings := #[
          { level := .danger
            message := "ABCD2 não é teste diagnóstico nem regra segura de alta; não exclui estenose carotídea, fibrilação atrial, AIT recorrente ou lesão em imagem." },
          { level := .info
            message := "A linha de cuidado brasileira ainda apresenta o ABCD2 como apoio; a NICE recomenda não usar escores para determinar urgência e avaliar todo AIT suspeito em até 24 horas." }
        ] }
    extraFields := #[
      ("score", Value.ofNat points), ("riskBand", .str band.code), ("twoDayStrokeRiskPercent", .num risk)
    ] }

theorem source_age_and_pressure (input : Input) :
    (ageCriterion input.ageYears = true ↔ 60 ≤ input.ageYears) ∧
    (pressureCriterion input = true ↔
      (ExactRat.ofNat 140).leProp (ExactRat.ofJsonNum input.systolicBp) ∨
      (ExactRat.ofNat 90).leProp (ExactRat.ofJsonNum input.diastolicBp)) := by
  simp [ageCriterion, pressureCriterion, ExactRat.ge, ExactRat.le_iff_leProp]

theorem source_clinical_features :
    ClinicalFeature.unilateralWeakness.points = 2 ∧
    ClinicalFeature.speechWithoutWeakness.points = 1 ∧ ClinicalFeature.other.points = 0 := by decide

theorem source_duration (minutes : ExactRat) :
    (durationPoints minutes = 2 ↔ (ExactRat.ofNat 60).leProp minutes) ∧
    (durationPoints minutes = 1 ↔
      (ExactRat.ofNat 10).leProp minutes ∧ ¬ (ExactRat.ofNat 60).leProp minutes) := by
  by_cases sixty : (ExactRat.ofNat 60).leProp minutes
  · simp [durationPoints, ExactRat.ge, ExactRat.le_iff_leProp, sixty]
  · by_cases ten : (ExactRat.ofNat 10).leProp minutes <;>
      simp [durationPoints, ExactRat.ge, ExactRat.le_iff_leProp, sixty, ten]

theorem score_at_most_seven (input : Input) : score input ≤ 7 := by
  have age : (ageCriterion input.ageYears).toNat ≤ 1 := by cases ageCriterion input.ageYears <;> decide
  have pressure : (pressureCriterion input).toNat ≤ 1 := by cases pressureCriterion input <;> decide
  have feature : input.clinicalFeature.points ≤ 2 := by cases input.clinicalFeature <;> decide
  have duration : durationPoints (ExactRat.ofJsonNum input.durationMinutes) ≤ 2 := by
    unfold durationPoints
    split <;> simp_all
    split <;> decide
  have diabetes : input.diabetes.toNat ≤ 1 := by cases input.diabetes <;> decide
  unfold score
  omega

theorem historical_two_day_risk (points : Nat) :
    ((riskForScore points = .low ↔ points ≤ 3) ∧
     (riskForScore points = .moderate ↔ 4 ≤ points ∧ points ≤ 5) ∧
     (riskForScore points = .high ↔ 6 ≤ points)) ∧
    (RiskBand.low.details.riskTenths = 10 ∧ RiskBand.moderate.details.riskTenths = 41 ∧
     RiskBand.high.details.riskTenths = 81) := by
  unfold riskForScore
  split
  · simp [RiskBand.details]
    omega
  · split <;> (simp [RiskBand.details]; omega)

theorem every_suspected_tia_needs_urgent_assessment (input : Input) :
    (calculate input).interpretation.recommendationLevel = .urgent := by
  rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "johnston_age_pressure_clinical_features_and_duration_cutoffs",
      "score_at_most_seven",
      "johnston_historical_two_day_risk_bands_and_rates",
      "urgent_assessment_in_all_historical_risk_bands"
    ]
    unverifiedScope := #[
      "Historical cohort estimates do not establish present-day individual prognosis or disposition.",
      "Recognition of suspected TIA, measurement validity and the clinical wording are outside these proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade, pressão, clínica, duração e diabetes para calcular."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Johnston SC, et al. Lancet. 2007;369(9558):283-292. DOI: 10.1016/S0140-6736(07)60150-0"
        url := "https://doi.org/10.1016/S0140-6736(07)60150-0"
        version := "2007" },
      { id := "reference-2"
        citation := "NICE NG128, recommendations 1.1.5 and 1.1.6. https://www.nice.org.uk/guidance/NG128/chapter/recommendations"
        url := "https://www.nice.org.uk/guidance/ng128/chapter/recommendations"
        version := "NG128, atualizado em 2022-04-13; recomendações de 2019" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "ABCD2 soma idade ≥60, PA ≥140/90, manifestação clínica, duração e diabetes; déficit unilateral e duração ≥60 min valem 2; total 0–7."
        sources := #[{ sourceId := "reference-1", locator := "p. 283, Findings, e p. 286, resultados do modelo combinado, componentes do ABCD²" }]
        declarations := #["MedCalc.Calculators.Abcd2.ageCriterion", "MedCalc.Calculators.Abcd2.pressureCriterion", "MedCalc.Calculators.Abcd2.durationPoints", "MedCalc.Calculators.Abcd2.ClinicalFeature.points", "MedCalc.Calculators.Abcd2.score"]
        theorems := #["MedCalc.Calculators.Abcd2.source_age_and_pressure", "MedCalc.Calculators.Abcd2.source_clinical_features", "MedCalc.Calculators.Abcd2.source_duration", "MedCalc.Calculators.Abcd2.score_at_most_seven"]
        support := .sourceVerified
        notes := "O artigo original apresenta os cinco componentes e os pesos. Uma PAS ≥140 ou PAD ≥90 basta para o ponto da pressão, e a alteração da fala recebe 1 ponto apenas na ausência de fraqueza." },
      { id := "classification-1"
        kind := .classification
        statement := "As faixas 0–3, 4–5 e 6–7 exibem riscos históricos de AVC em dois dias de 1%, 4,1% e 8,1%; não são calibração individual contemporânea."
        sources := #[{ sourceId := "reference-1", locator := "p. 283, Findings, risco de AVC em dois dias nos três estratos" }]
        declarations := #["MedCalc.Calculators.Abcd2.riskForScore", "MedCalc.Calculators.Abcd2.RiskBand.details"]
        theorems := #["MedCalc.Calculators.Abcd2.historical_two_day_risk"]
        support := .sourceVerified
        notes := "Conferidos no artigo original os percentuais de 1,0%, 4,1% e 8,1%, referentes às coortes de 4.809 participantes. A avaliação especializada imediata segue a diretriz NICE." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "Suspeita de AIT exige avaliação especializada urgente em até 24 horas; ABCD2 não determina a urgência do encaminhamento."
        sources := #[{ sourceId := "reference-2", locator := "NG128, recomendações 1.1.5 e 1.1.6" }]
        declarations := #["MedCalc.Calculators.Abcd2.calculate"]
        theorems := #["MedCalc.Calculators.Abcd2.every_suspected_tia_needs_urgent_assessment"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Texto das duas recomendações na página oficial NICE, recuperado por busca; não confere a tabela histórica do ABCD2." }
    ]
    publicDocs := #[
      { method := "Pontuação histórica de risco precoce após suspeita de AIT."
        population := "Adultos com episódio focal transitório; não é teste diagnóstico."
        variant := "ABCD2 2007 sem imagem; não ABCD3-I."
        calculation := "Idade ≥60=1; PAS ≥140 OU PAD ≥90=1; fraqueza unilateral=2 ou fala sem fraqueza=1; duração ≥60=2 ou 10–<60=1; diabetes=1. Total 0–7."
        thresholds := "0–3/4–5/6–7 exibem risco histórico em 2 dias 1%/4,1%/8,1%."
        interpretation := "Todo AIT suspeito exige avaliação urgente; NICE não recomenda o escore para determinar urgência."
        limitations := "Não exclui estenose, FA, lesão em imagem ou diagnóstico alternativo. Estimativas de coorte não são risco individual nem regra de alta."
        inputs := #[
          { label := "Idade", unit := "anos" },
          { label := "PA inicial", unit := "mmHg" },
          { label := "Sintoma focal", unit := "categoria" },
          { label := "Duração", unit := "minutos" },
          { label := "Diabetes", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "abcd2007"
            reference := .evidence "reference-1" (some "Johnston et al. Validation and refinement of scores to predict very early stroke risk after TIA. Lancet. 2007;369:283–292.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "population"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Findings, p. 283. Escore de 0–7 e riscos de AVC em dois dias de 1,0%, 4,1% e 8,1% para os três grupos." },
          { id := "nice-ng128"
            reference := .publicContext "NICE. Stroke and transient ischaemic attack in over 16s. NG128." (some "https://www.nice.org.uk/guidance/NG128/chapter/recommendations")
            role := "context"
            supports := #["interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendações 1.1.5 e 1.1.6: avaliação em até 24 horas e urgência independente do ABCD2." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os componentes e os três riscos de AVC em dois dias conferem com a publicação original. O NICE orienta avaliação especializada de todo AIT suspeito em até 24 horas." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore ABCD2 (AIT)"
    category := "neurology-stroke-coma"
    description := "Estima o risco histórico de AVC precoce após AIT e mantém a avaliação urgente em todas as faixas"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Johnston SC, et al. Lancet. 2007;369(9558):283-292. DOI: 10.1016/S0140-6736(07)60150-0",
      "NICE NG128, recommendations 1.1.5 and 1.1.6. https://www.nice.org.uk/guidance/NG128/chapter/recommendations"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true), ("systolicBp", systolicRange.schema), ("diastolicBp", diastolicRange.schema),
      ("clinicalFeature", Schema.stringEnum (clinicalFeatures.map ClinicalFeature.code)),
      ("durationMinutes", durationRange.schema), ("diabetes", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 7).schema true),
      ("riskBand", Schema.stringEnum #["low", "moderate", "high"]),
      ("twoDayStrokeRiskPercent", (NumberRange.fromNats 0 100).schema)
    ] (valueSchema := Schema.integer)
    scoreBands := #[
      { key := RiskBand.low.details.code, label := RiskBand.low.details.label,
        shortLabel := some "Baixo", min := 0, max := 3, tone := RiskBand.low.details.tone },
      { key := RiskBand.moderate.details.code, label := RiskBand.moderate.details.label,
        shortLabel := some "Moderado", min := 4, max := 5, tone := RiskBand.moderate.details.tone },
      { key := RiskBand.high.details.code, label := RiskBand.high.details.label,
        shortLabel := some "Alto", min := 6, max := 7, tone := RiskBand.high.details.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Abcd2
