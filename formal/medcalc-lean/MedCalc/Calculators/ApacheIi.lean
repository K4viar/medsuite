module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.ApacheIi

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "apache-ii"
def clinicalVersion : String := "2.1.1"

inductive AdmissionType where
  | elective | other
  deriving DecidableEq

def AdmissionType.code : AdmissionType → String
  | .elective => "elective-postoperative"
  | .other => "nonoperative-or-emergency-postoperative"

def admissionTypes : Array AdmissionType := #[.elective, .other]

inductive Oxygenation where
  | aaGradient (value : JsonNum)
  | pao2 (value : JsonNum)

inductive AcidBase where
  | arterialPh (value : JsonNum)
  | venousBicarbonate (value : JsonNum)

structure Glasgow where
  value : Nat
  minimum : 3 ≤ value
  maximum : value ≤ 15

structure Input where
  temperatureC : JsonNum
  meanArterialPressureMmHg : JsonNum
  heartRateBpm : JsonNum
  respiratoryRateBpm : JsonNum
  oxygenation : Oxygenation
  acidBase : AcidBase
  sodiumMmolL : JsonNum
  potassiumMmolL : JsonNum
  creatinineMgDl : JsonNum
  hematocritPercent : JsonNum
  wbc10e3uL : JsonNum
  gcs : Glasgow
  ageYears : Nat
  hasAcuteRenalFailure : Bool
  chronicHealth : Option AdmissionType

structure NumericField where
  key : String
  label : String
  range : NumberRange
  integer : Bool := false

def temp : NumericField := ⟨"temperatureC", "temperatura retal", .fromNats 0 50, false⟩
def pressure : NumericField := ⟨"meanArterialPressureMmHg", "pressão arterial média", .fromNats 0 500, false⟩
def heart : NumericField := ⟨"heartRateBpm", "frequência cardíaca", .fromNats 0 500, true⟩
def respiration : NumericField := ⟨"respiratoryRateBpm", "frequência respiratória", .fromNats 0 200, true⟩
def fio2 : NumericField := ⟨"fio2Fraction", "FiO2", ⟨JsonNum.ofScaled 21 2, JsonNum.ofNat 1⟩, false⟩
def pao2 : NumericField := ⟨"pao2MmHg", "PaO2", .fromNats 0 800, false⟩
def gradient : NumericField := ⟨"aaGradientMmHg", "gradiente A-a", .fromNats 0 1000, false⟩
def ph : NumericField := ⟨"arterialPh", "pH arterial", ⟨JsonNum.ofNat 6, JsonNum.ofScaled 85 1⟩, false⟩
def bicarbonate : NumericField := ⟨"serumBicarbonateMEqL", "bicarbonato sérico", .fromNats 0 150, false⟩
def sodium : NumericField := ⟨"sodiumMmolL", "sódio", .fromNats 50 250, false⟩
def potassium : NumericField := ⟨"potassiumMmolL", "potássio", .fromNats 0 15, false⟩
def creatinine : NumericField := ⟨"creatinineMgDl", "creatinina", .fromNats 0 50, false⟩
def hematocrit : NumericField := ⟨"hematocritPercent", "hematócrito", .fromNats 0 100, false⟩
def wbc : NumericField := ⟨"wbc10e3uL", "leucócitos", .fromNats 0 1000, false⟩
def glasgow : NumericField := ⟨"gcs", "Glasgow", .fromNats 3 15, true⟩
def age : NumericField := ⟨"ageYears", "idade", .fromNats 16 130, true⟩

def missingField (label : String) : String := s!"Revise {label}: valor ausente, inválido ou fora da faixa aceita."

def requireValue (number : Option α) (reason : String) : Except String α :=
  match number with
  | some value => .ok value
  | none => .error reason

def NumericField.read (field : NumericField) (json : Value) : Except String JsonNum := do
  let number ← requireValue (field.range.read json field.key) (missingField field.label)
  if field.integer && number.toInt?.isNone then throw (missingField field.label)
  return number

def NumericField.readOptional (field : NumericField) (json : Value) : Except String (Option JsonNum) :=
  if (json.getField? field.key).isNone then .ok none else (field.read json).map some

def NumericField.toSchema (field : NumericField) : String × Value :=
  (field.key, field.range.schema field.integer)

def readGlasgow (json : Value) : Except String Glasgow := do
  let number ← glasgow.read json
  let integer ← requireValue number.toInt? (missingField glasgow.label)
  let value := integer.toNat
  if h : 3 ≤ value ∧ value ≤ 15 then return ⟨value, h.1, h.2⟩
  else throw (missingField glasgow.label)

def fio2Cutoff : ExactRat := ExactRat.ofJsonNum (JsonNum.ofScaled 5 1)

def selectOxygenation (fraction : JsonNum) (pao2 gradient : Option JsonNum) : Except String Oxygenation :=
  if (ExactRat.ofJsonNum fraction).ge fio2Cutoff then
    requireValue (gradient.map Oxygenation.aaGradient) "Informe o gradiente A-a quando a FiO2 for maior ou igual a 0,50."
  else
    requireValue (pao2.map Oxygenation.pao2) "Informe a PaO2 quando a FiO2 for menor que 0,50."

def selectAcidBase (ph bicarbonate : Option JsonNum) : Except String AcidBase :=
  requireValue (ph.map AcidBase.arterialPh |>.orElse (fun _ => bicarbonate.map AcidBase.venousBicarbonate))
    "Informe o pH arterial ou, se não houver gasometria arterial, o bicarbonato sérico venoso."

def selectChronicHealth (present : Bool) (admission : Option AdmissionType) :
    Except String (Option AdmissionType) :=
  if present then
    (requireValue admission "Informe o tipo de admissão quando houver critério de saúde crônica do APACHE-II.").map some
  else .ok none

def parseInput (json : Value) : Except String Input := do
  if let .obj _ := json then pure ()
  else throw "Revise os dados obrigatórios e as faixas aceitas pelo APACHE-II."
  let temperatureC ← temp.read json
  let meanArterialPressureMmHg ← pressure.read json
  let heartRateBpm ← heart.read json
  let respiratoryRateBpm ← respiration.read json
  let fraction ← fio2.read json
  let po2 ← pao2.readOptional json
  let aa ← gradient.readOptional json
  let arterial ← ph.readOptional json
  let venous ← bicarbonate.readOptional json
  let sodiumMmolL ← sodium.read json
  let potassiumMmolL ← potassium.read json
  let creatinineMgDl ← creatinine.read json
  let hematocritPercent ← hematocrit.read json
  let wbc10e3uL ← wbc.read json
  let gcs ← readGlasgow json
  let ageYears := (← requireValue (← age.read json).toInt? (missingField age.label)).toNat
  let hasAcuteRenalFailure ← requireValue (json.getBool? "hasAcuteRenalFailure") (missingField "insuficiência renal aguda")
  let hasChronic ← requireValue (json.getBool? "hasSevereChronicOrganInsufficiency") (missingField "critério crônico")
  let admissionType ←
    if (json.getField? "admissionType").isNone then pure none else
      let status := json.getStr? "admissionType" |>.bind (fun code => admissionTypes.find? (·.code == code))
      (requireValue status (missingField "tipo de admissão")).map some
  return {
    temperatureC, meanArterialPressureMmHg, heartRateBpm, respiratoryRateBpm
    oxygenation := ← selectOxygenation fraction po2 aa
    acidBase := ← selectAcidBase arterial venous
    sodiumMmolL, potassiumMmolL, creatinineMgDl, hematocritPercent, wbc10e3uL, gcs, ageYears, hasAcuteRenalFailure
    chronicHealth := ← selectChronicHealth hasChronic admissionType }

abbrev AcutePoints := Fin 5

def scoreAtLeast (value : JsonNum) (bands : List (JsonNum × AcutePoints)) (fallback : AcutePoints) : AcutePoints :=
  let number := ExactRat.ofJsonNum value
  (bands.find? (fun band => number.ge (ExactRat.ofJsonNum band.1))).map Prod.snd |>.getD fallback

def whole (n : Nat) : JsonNum := JsonNum.ofNat n
def tenth (n : Int) : JsonNum := JsonNum.ofScaled n 1
def hundredth (n : Int) : JsonNum := JsonNum.ofScaled n 2

def temperaturePoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(whole 41, 4), (whole 39, 3), (tenth 385, 1), (whole 36, 0),
    (whole 34, 1), (whole 32, 2), (whole 30, 3)] 4

def pressurePoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(whole 160, 4), (whole 130, 3), (whole 110, 2), (whole 70, 0), (whole 50, 2)] 4

def heartRatePoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(whole 180, 4), (whole 140, 3), (whole 110, 2), (whole 70, 0), (whole 55, 2), (whole 40, 3)] 4

def respiratoryRatePoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(whole 50, 4), (whole 35, 3), (whole 25, 1), (whole 12, 0), (whole 10, 1), (whole 6, 2)] 4

def Oxygenation.points : Oxygenation → AcutePoints
  | .aaGradient value => scoreAtLeast value [(whole 500, 4), (whole 350, 3), (whole 200, 2)] 0
  | .pao2 value =>
    if (ExactRat.ofJsonNum value).gt (ExactRat.ofNat 70) then 0
    else scoreAtLeast value [(whole 61, 1), (whole 55, 3)] 4

def AcidBase.points : AcidBase → AcutePoints
  | .arterialPh value =>
    scoreAtLeast value [(hundredth 770, 4), (hundredth 760, 3), (hundredth 750, 1),
      (hundredth 733, 0), (hundredth 725, 2), (hundredth 715, 3)] 4
  | .venousBicarbonate value =>
    scoreAtLeast value [(whole 52, 4), (whole 41, 3), (whole 32, 1), (whole 22, 0), (whole 18, 2), (whole 15, 3)] 4

def sodiumPoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(whole 180, 4), (whole 160, 3), (whole 155, 2), (whole 150, 1),
    (whole 130, 0), (whole 120, 2), (whole 111, 3)] 4

def potassiumPoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(whole 7, 4), (whole 6, 3), (tenth 55, 1), (tenth 35, 0),
    (whole 3, 1), (tenth 25, 2)] 4

def creatinineBasePoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(tenth 35, 4), (whole 2, 3), (tenth 15, 2), (tenth 6, 0)] 2

def creatininePoints (number : JsonNum) (acuteRenalFailure : Bool) : Nat :=
  (creatinineBasePoints number).val * (if acuteRenalFailure then 2 else 1)

def hematocritPoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(whole 60, 4), (whole 50, 2), (whole 46, 1), (whole 30, 0), (whole 20, 2)] 4

def wbcPoints (number : JsonNum) : AcutePoints :=
  scoreAtLeast number [(whole 40, 4), (whole 20, 2), (whole 15, 1), (whole 3, 0), (whole 1, 2)] 4

def glasgowPoints (input : Glasgow) : Nat := 15 - input.value

def agePoints (value : Nat) : Fin 7 :=
  if 75 ≤ value then 6 else if 65 ≤ value then 5 else if 55 ≤ value then 3 else if 45 ≤ value then 2 else 0

def chronicPoints : Option AdmissionType → Fin 6
  | none => 0
  | some .elective => 2
  | some .other => 5

structure Detail (bound : Nat) where
  label : String
  value : DisplayValue
  points : Fin bound
  unit : Option String := none

def Detail.toBreakdown (row : Detail bound) : BreakdownItem :=
  { label := row.label, value := row.value, points := some (JsonNum.ofNat row.points.val), unit := row.unit }

def inputText (number : JsonNum) : String := (FloatDecimal.formatInputNumber number).replace "." ","

def Oxygenation.detail (result : Oxygenation) : Detail 5 :=
  match result with
  | .aaGradient value => ⟨"Gradiente A-a O2 (FiO2 >=0,50)", .str s!"{inputText value} mmHg", result.points, none⟩
  | .pao2 value => ⟨"PaO2 (FiO2 <0,50)", .str s!"{inputText value} mmHg", result.points, none⟩

def AcidBase.detail (result : AcidBase) : Detail 5 :=
  match result with
  | .arterialPh value => ⟨"pH arterial", .str (inputText value), result.points, none⟩
  | .venousBicarbonate value =>
    ⟨"Bicarbonato sérico venoso (sem gasometria arterial)", .str (inputText value), result.points, some "mEq/L"⟩

def mainDetails (input : Input) : List (Detail 5) :=
  [ ⟨"Temperatura retal", .str s!"{inputText input.temperatureC} °C", temperaturePoints input.temperatureC, none⟩
  , ⟨"Pressão arterial média", .str s!"{inputText input.meanArterialPressureMmHg} mmHg",
      pressurePoints input.meanArterialPressureMmHg, none⟩
  , ⟨"Frequência cardíaca", .str s!"{inputText input.heartRateBpm}/min", heartRatePoints input.heartRateBpm, none⟩
  , ⟨"Frequência respiratória", .str s!"{inputText input.respiratoryRateBpm}/min",
      respiratoryRatePoints input.respiratoryRateBpm, none⟩
  , input.oxygenation.detail
  , input.acidBase.detail
  , ⟨"Sódio", .str s!"{inputText input.sodiumMmolL} mmol/L", sodiumPoints input.sodiumMmolL, none⟩
  , ⟨"Potássio", .str s!"{inputText input.potassiumMmolL} mmol/L", potassiumPoints input.potassiumMmolL, none⟩ ]

def bloodDetails (input : Input) : List (Detail 5) :=
  [ ⟨"Hematócrito", .str s!"{inputText input.hematocritPercent}%", hematocritPoints input.hematocritPercent, none⟩
  , ⟨"Leucócitos", .str s!"{inputText input.wbc10e3uL} ×10³/µL", wbcPoints input.wbc10e3uL, none⟩ ]

def sumDetails (rows : List (Detail 5)) : Nat := (rows.map (·.points.val)).sum

def acutePhysiology (input : Input) : Nat :=
  sumDetails (mainDetails input) + creatininePoints input.creatinineMgDl input.hasAcuteRenalFailure
    + sumDetails (bloodDetails input) + glasgowPoints input.gcs

def score (input : Input) : Nat := acutePhysiology input + (agePoints input.ageYears).val + (chronicPoints input.chronicHealth).val

def calculate (input : Input) : SimpleClinicalResult :=
  let aps := acutePhysiology input
  let years := (agePoints input.ageYears).val
  let chronic := (chronicPoints input.chronicHealth).val
  let total := JsonNum.ofNat (score input)
  let metric (label : String) (value : Nat) : ResultMetric :=
    { label, value := .num (JsonNum.ofNat value), unit := some "pontos" }
  let renalSuffix := if input.hasAcuteRenalFailure then " com IRA" else ""
  let renal : BreakdownItem :=
    { label := "Creatinina", value := .str s!"{inputText input.creatinineMgDl} mg/dL{renalSuffix}"
      points := some (JsonNum.ofNat (creatininePoints input.creatinineMgDl input.hasAcuteRenalFailure)) }
  let neurologic : BreakdownItem :=
    { label := "Glasgow", value := .num (JsonNum.ofNat input.gcs.value)
      points := some (JsonNum.ofNat (glasgowPoints input.gcs)) }
  { title := "APACHE-II"
    value := .num total
    unit := some "pontos"
    tone := .neutral
    metrics := some #[metric "Fisiologia aguda" aps, metric "Idade" years, metric "Saúde crônica" chronic]
    breakdown := some (((mainDetails input).map Detail.toBreakdown ++ [renal] ++
      (bloodDetails input).map Detail.toBreakdown ++ [neurologic]).toArray)
    interpretation :=
      { severity := .none
        summary := s!"APACHE-II {total.toString} pontos."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use o total para estratificação prognóstica de grupos; não como decisão isolada de tratamento, limitação de suporte ou prognóstico individual."
        ]
        warnings := #[
          { level := .caution
            message := "Use o valor que produz mais pontos em cada domínio nas primeiras 24 horas após a admissão na UTI, temperatura retal e Glasgow confiável anterior à sedação ou paralisia." },
          { level := .caution
            message := "O Anexo 2C do Ministério da Saúde imprime FiO2 >=0,50 e <=0,50 no mesmo limiar e PaO2 56-60/<56. Este módulo preserva o instrumento original: gradiente A-a quando FiO2 >=0,50, PaO2 quando FiO2 <0,50 e faixas 55-60/<55 mmHg." },
          { level := .caution
            message := "O critério crônico só vale se já existia antes desta internação e atender às definições originais; doença renal crônica conta apenas com diálise crônica." },
          { level := .info
            message := "No Brasil, a Conitec recomenda APACHE-II especificamente para prognóstico de adultos com intoxicação por organofosforados em UTI; o Manual do Ministério da Saúde usa SAPS-3 e SOFA como exemplos gerais atuais. A IDSA 2024 sugere APACHE-II na infecção intra-abdominal complicada, de forma condicional e com baixa certeza." },
          { level := .info
            message := "O módulo calcula apenas o escore bruto. Não há faixas universais de gravidade ou mortalidade para o total isolado: a estimativa original depende do diagnóstico e a calibração varia entre populações e UTIs." }
        ] }
    extraFields := #[("score", .num total), ("acutePhysiologyScore", Value.ofNat aps),
      ("agePoints", Value.ofNat years), ("chronicHealthPoints", Value.ofNat chronic)] }

theorem fio2_at_half_requires_aa_gradient (paO2 gradient : Option JsonNum) :
    selectOxygenation (tenth 5) paO2 gradient =
      requireValue (gradient.map Oxygenation.aaGradient)
        "Informe o gradiente A-a quando a FiO2 for maior ou igual a 0,50." := rfl

theorem fio2_below_half_requires_pao2 (fraction : JsonNum) (paO2 gradient : Option JsonNum)
    (low : (ExactRat.ofJsonNum fraction).ltProp fio2Cutoff) :
    selectOxygenation fraction paO2 gradient =
      requireValue (paO2.map Oxygenation.pao2)
        "Informe a PaO2 quando a FiO2 for menor que 0,50." := by
  simp [selectOxygenation, ExactRat.ge, ExactRat.le_iff_leProp, ExactRat.leProp,
    Int.not_le.mpr low]

theorem arterial_ph_takes_precedence (arterial : JsonNum) (venous : Option JsonNum) :
    selectAcidBase (some arterial) venous = .ok (.arterialPh arterial) := rfl

theorem acute_renal_failure_doubles_creatinine_points (number : JsonNum) :
    creatininePoints number true = 2 * creatininePoints number false := by simp [creatininePoints, Nat.mul_comm]

theorem glasgow_offset (glasgow : Glasgow) : glasgowPoints glasgow + glasgow.value = 15 := by
  have := glasgow.maximum
  unfold glasgowPoints
  omega

theorem missing_admission_blocks_positive_chronic_criterion :
    selectChronicHealth true none = .error
      "Informe o tipo de admissão quando houver critério de saúde crônica do APACHE-II." := rfl

theorem chronic_offsets :
    (chronicPoints none).val = 0 ∧ (chronicPoints (some .elective)).val = 2 ∧
      (chronicPoints (some .other)).val = 5 := by decide

private theorem sumDetails_bound (rows : List (Detail 5)) : sumDetails rows ≤ 4 * rows.length := by
  induction rows with
  | nil => decide
  | cons head tail ih =>
    have pointBound := head.points.isLt
    simp only [sumDetails, List.map_cons, List.sum_cons, List.length_cons] at ih ⊢
    omega

theorem acute_physiology_at_most_60 (input : Input) : acutePhysiology input ≤ 60 := by
  have main : sumDetails (mainDetails input) ≤ 32 := sumDetails_bound _
  have blood : sumDetails (bloodDetails input) ≤ 8 := sumDetails_bound _
  have baseCreatinine := (creatinineBasePoints input.creatinineMgDl).isLt
  have renal : creatininePoints input.creatinineMgDl input.hasAcuteRenalFailure ≤ 8 := by
    cases input.hasAcuteRenalFailure <;> simp [creatininePoints] <;> omega
  have minGlasgow := input.gcs.minimum
  unfold acutePhysiology glasgowPoints
  omega

theorem apache_total_at_most_71 (input : Input) : score input ≤ 71 := by
  have aps := acute_physiology_at_most_60 input
  have ageBound := (agePoints input.ageYears).isLt
  have chronicBound := (chronicPoints input.chronicHealth).isLt
  unfold score
  omega

theorem raw_score_issues_no_treatment_level (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := rfl

theorem pao2_at_55_scores_three :
    (Oxygenation.pao2 (whole 55)).points.val = 3 := by decide

theorem pao2_at_70_scores_one :
    (Oxygenation.pao2 (whole 70)).points.val = 1 := by decide

theorem venous_bicarbonate_is_fallback (venous : JsonNum) :
    selectAcidBase none (some venous) = .ok (.venousBicarbonate venous) := rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["oxygenation_requires_aa_gradient_at_0_5_and_pao2_below_0_5",
      "arterial_ph_takes_precedence_over_venous_bicarbonate", "venous_bicarbonate_is_fallback",
      "pao2_at_55_scores_three_and_at_70_scores_one",
      "acute_renal_failure_doubles_creatinine_points", "glasgow_offset_fifteen_minus_score",
      "requires_admission_for_positive_chronic_criterion_and_offsets_zero_two_five",
      "acute_physiology_at_most_60_and_apache_total_at_most_71", "no_treatment_recommendation"]
    unverifiedScope := #[
      "The instrument requires the most abnormal measurements by points in the first 24 hours and a reliable pre-sedation Glasgow score. Clinicians confirm chronic eligibility, acute renal failure and applicable oxygenation observations.",
      "This is the 1985 raw score. Disease-specific mortality, treatment decisions, selection of worst bedside observations and transportability are outside scope.",
      "Source tables are expressed in clinical measurement units and commonly show rounded bands. Existing app behavior preserves contiguous cutoffs on unrounded validated decimal inputs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | .error reason => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason
  | .ok input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def requiredKeys (keys : Array String) : Value :=
  .obj #[("required", .arr (keys.map Value.str))]

def inputSchema : Value :=
  let base := (#[temp, pressure, heart, respiration, fio2, sodium, potassium, creatinine, hematocrit, wbc,
    glasgow, age].map NumericField.toSchema) ++ #[
      ("hasAcuteRenalFailure", Schema.boolean), ("hasSevereChronicOrganInsufficiency", Schema.boolean)]
  let optional := (#[pao2, gradient, ph, bicarbonate].map NumericField.toSchema).push
    ("admissionType", Schema.stringEnum (admissionTypes.map AdmissionType.code))
  let conditions := .arr #[
    .obj #[
      ("if", Schema.object #[(fio2.key, .obj #[("type", .str "number"), ("minimum", .num (tenth 5))])]),
      ("then", requiredKeys #[gradient.key]), ("else", requiredKeys #[pao2.key])],
    .obj #[("anyOf", .arr #[requiredKeys #[ph.key], requiredKeys #[bicarbonate.key]])],
    .obj #[
      ("if", Schema.object #[("hasSevereChronicOrganInsufficiency", .obj #[("const", .bool true)])]),
      ("then", requiredKeys #["admissionType"])]
  ]
  match Schema.object base optional with
  | .obj fields => .obj (fields.push ("allOf", conditions))
  | schema => schema

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Knaus WA, et al. Crit Care Med. 1985;13(10):818-829. DOI: 10.1097/00003246-198510000-00009. Figura 1."
        url := "https://doi.org/10.1097/00003246-198510000-00009"
        version := "1985" },
      { id := "reference-2"
        citation := "Brasil. Ministério da Saúde/Conitec. Diretrizes Brasileiras para diagnóstico e tratamento das intoxicações por agrotóxicos, capítulo 2. Portaria nº 79/2018, Anexo 2C."
        url := "https://www.gov.br/conitec/pt-br/midias/protocolos/diretrizagrotoxico.pdf/@@display-file/file"
        version := "Portaria nº 79/2018, capítulo 2, Anexo 2C" },
      { id := "reference-3"
        citation := "IDSA. 2024 Guideline Update on Complicated Intra-abdominal Infections: Risk Assessment."
        url := "https://www.idsociety.org/practice-guideline/intra-abdominal-infections/"
        version := "IDSA, atualização 2024" },
      { id := "reference-4"
        citation := "Istituto Superiore di Sanità. SPIN-UTI 2022–2023. Allegato 3: APACHE 2 Score."
        url := "https://www.epicentro.iss.it/sorveglianza-ica/pdf/Allegato%203.%20APACHE%202%20SCORE.pdf"
        version := "SPIN-UTI 2022–2023; Allegato 3, p. 30 impressa" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "APACHE II soma fisiologia aguda, idade e saúde crônica. Seleciona gradiente A–a quando FiO₂ ≥0,5; pH arterial tem precedência sobre bicarbonato; insuficiência renal aguda duplica os pontos de creatinina."
        sources := #[{ sourceId := "reference-4", locator := "Allegato 3, p. 30 impressa, blocos A–C e campo HCO₃" }, { sourceId := "reference-2", locator := "Anexo 2C, pp. 39–40, temperatura e potássio" }]
        declarations := #["MedCalc.Calculators.ApacheIi.selectOxygenation", "MedCalc.Calculators.ApacheIi.selectAcidBase", "MedCalc.Calculators.ApacheIi.Oxygenation.points", "MedCalc.Calculators.ApacheIi.AcidBase.points", "MedCalc.Calculators.ApacheIi.temperaturePoints", "MedCalc.Calculators.ApacheIi.pressurePoints", "MedCalc.Calculators.ApacheIi.heartRatePoints", "MedCalc.Calculators.ApacheIi.respiratoryRatePoints", "MedCalc.Calculators.ApacheIi.sodiumPoints", "MedCalc.Calculators.ApacheIi.potassiumPoints", "MedCalc.Calculators.ApacheIi.creatininePoints", "MedCalc.Calculators.ApacheIi.hematocritPoints", "MedCalc.Calculators.ApacheIi.wbcPoints", "MedCalc.Calculators.ApacheIi.glasgowPoints", "MedCalc.Calculators.ApacheIi.agePoints", "MedCalc.Calculators.ApacheIi.chronicPoints", "MedCalc.Calculators.ApacheIi.acutePhysiology", "MedCalc.Calculators.ApacheIi.score"]
        theorems := #["MedCalc.Calculators.ApacheIi.fio2_at_half_requires_aa_gradient", "MedCalc.Calculators.ApacheIi.fio2_below_half_requires_pao2", "MedCalc.Calculators.ApacheIi.arterial_ph_takes_precedence", "MedCalc.Calculators.ApacheIi.venous_bicarbonate_is_fallback", "MedCalc.Calculators.ApacheIi.acute_renal_failure_doubles_creatinine_points", "MedCalc.Calculators.ApacheIi.glasgow_offset", "MedCalc.Calculators.ApacheIi.chronic_offsets", "MedCalc.Calculators.ApacheIi.apache_total_at_most_71", "MedCalc.Calculators.ApacheIi.pao2_at_55_scores_three", "MedCalc.Calculators.ApacheIi.pao2_at_70_scores_one"]
        support := .sourceVerified
        notes := "Os 12 itens, idade e saúde crônica foram comparados com a ficha ISS; os limites de 32 °C e 5,5 mmol/L foram cotejados com a Conitec por erros tipográficos no ISS. A Figura 1 original não estava disponível na cópia consultada. A extensão entre os extremos decimais impressos é uma convenção do aplicativo." },
      { id := "domain-1"
        kind := .domain
        statement := "O cálculo requer o tipo de admissão quando existe doença crônica grave; produz escore bruto, sem converter APACHE II isolado em mortalidade individual ou conduta."
        sources := #[{ sourceId := "reference-4", locator := "Allegato 3, p. 30, bloco C Chronic health points e caixa de total A+B+C" }, { sourceId := "reference-1", locator := "Resumo, relação entre pontuação, diagnóstico preciso e estimativas de mortalidade em grupos" }]
        declarations := #["MedCalc.Calculators.ApacheIi.selectChronicHealth", "MedCalc.Calculators.ApacheIi.parseInput", "MedCalc.Calculators.ApacheIi.calculate"]
        theorems := #["MedCalc.Calculators.ApacheIi.missing_admission_blocks_positive_chronic_criterion", "MedCalc.Calculators.ApacheIi.raw_score_issues_no_treatment_level"]
        support := .sourceVerified
        notes := "Na presença de doença crônica grave, a ficha distingue o pós-operatório eletivo (2) da clínica ou pós-operatório de emergência (5). O quadro fornece o total bruto; o artigo de derivação exige contexto diagnóstico para prognóstico." }
    ]
    publicDocs := #[
      { method := "APACHE-II bruto com piores valores que geram mais pontos nas primeiras 24 h de UTI."
        population := "UTI adulta; schema exige ≥16 anos. Não usar em populações excluídas do modelo sem avaliação de aplicabilidade."
        variant := "APACHE-II 1985, apenas escore; não APACHE III/IV."
        calculation := "Fisiologia aguda + idade + saúde crônica; GCS contribui 15−GCS. Dobra apenas pontos da creatinina na IRA. pH prevalece sobre bicarbonato quando ambos disponíveis."
        thresholds := "FiO₂ ≥0,50 usa gradiente A–a; abaixo usa PaO₂. Total 0–71. Não há bandas locais de mortalidade ou gravidade."
        interpretation := "Pontuação de gravidade populacional, sem equação de mortalidade por diagnóstico nem indicação de limitar suporte."
        limitations := "Critério crônico renal é diálise crônica, não qualquer DRC. Dados necessários não viram normais. A fórmula histórica não assegura calibração local."
        inputs := #[
          { label := "Temperatura retal", unit := "°C" },
          { label := "PAM/PaO₂/gradiente A–a", unit := "mmHg" },
          { label := "FC/FR", unit := "bpm/min" },
          { label := "FiO₂", unit := "fração" },
          { label := "pH ou bicarbonato venoso", unit := "pH/mEq/L" },
          { label := "Na/K", unit := "mmol/L" },
          { label := "Creatinina", unit := "mg/dL" },
          { label := "Hematócrito", unit := "%" },
          { label := "Leucócitos", unit := "10³/µL" },
          { label := "GCS/idade", unit := "pontos/anos" },
          { label := "IRA, doença crônica grave, admissão", unit := "categorias explícitas" }
        ]
        sources := #[
          { id := "apache-official"
            reference := .evidence "reference-4" (some "Istituto Superiore di Sanità. SPIN-UTI 2022–2023. Allegato 3: APACHE 2 Score; reprodução de Knaus et al. 1985.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Ficha ISS, p. 30 impressa, conferida linha por linha. O Anexo 2C corrobora os limites de 32 °C e 5,5 mmol/L onde a ficha ISS tem erros tipográficos." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Tabela operacional oficial corroborada; não houve releitura integral da derivação original." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 71).schema true
  { id := calculatorId
    name := "Escore APACHE-II"
    category := "critical-care-sepsis"
    description := "Calcula o escore bruto APACHE-II com os piores valores das primeiras 24 h de UTI adulta"
    clinicalVersion := clinicalVersion
    references := #[
      "Knaus WA, et al. Crit Care Med. 1985;13(10):818-829. DOI: 10.1097/00003246-198510000-00009. Figura 1.",
      "Brasil. Ministério da Saúde/Conitec. Diretrizes Brasileiras para diagnóstico e tratamento das intoxicações por agrotóxicos, capítulo 2. Portaria nº 79/2018, Anexo 2C.",
      "IDSA. 2024 Guideline Update on Complicated Intra-abdominal Infections: Risk Assessment.",
      "Istituto Superiore di Sanità. SPIN-UTI 2022–2023. Allegato 3: APACHE 2 Score."
    ]
    verification := verification
    inputSchemaJson := inputSchema
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("acutePhysiologyScore", (NumberRange.fromNats 0 60).schema true),
      ("agePoints", (NumberRange.fromNats 0 6).schema true),
      ("chronicHealthPoints", (NumberRange.fromNats 0 5).schema true)] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.ApacheIi
