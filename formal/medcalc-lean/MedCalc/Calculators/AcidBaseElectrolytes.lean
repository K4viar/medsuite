module

public import MedCalc.AnionGap
public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.AcidBaseElectrolytes

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "acid-base-electrolytes"
def clinicalVersion := "2.2.0"

inductive Mode where
  | katz | hillier | serumOsmolality | effectiveOsmolality | anionGap | correctedAnionGap
  | deltaRatio | deltaGap | correctedCalcium | waterDeficit | fena | feurea | dka | hhs
  deriving DecidableEq

def Mode.key : Mode → String
  | .katz => "correctedSodiumKatz"
  | .hillier => "correctedSodiumHillier"
  | .serumOsmolality => "serumOsmolality"
  | .effectiveOsmolality => "effectiveOsmolality"
  | .anionGap => "anionGap"
  | .correctedAnionGap => "albuminCorrectedAnionGap"
  | .deltaRatio => "deltaRatio"
  | .deltaGap => "deltaGap"
  | .correctedCalcium => "albuminCorrectedCalcium"
  | .waterDeficit => "freeWaterDeficit"
  | .fena => "fractionalExcretionSodium"
  | .feurea => "fractionalExcretionUrea"
  | .dka => "dka"
  | .hhs => "hhs"

def Mode.label : Mode → String
  | .katz => "Sódio corrigido — Katz"
  | .hillier => "Sódio corrigido — Hillier"
  | .serumOsmolality => "Osmolalidade sérica"
  | .effectiveOsmolality => "Osmolalidade efetiva"
  | .anionGap => "Ânion gap"
  | .correctedAnionGap => "Ânion gap corrigido pela albumina"
  | .deltaRatio => "Delta ratio"
  | .deltaGap => "Delta gap"
  | .correctedCalcium => "Cálcio corrigido pela albumina"
  | .waterDeficit => "Déficit de água livre"
  | .fena => "FENa"
  | .feurea => "FEUrea"
  | .dka => "CAD — consenso internacional 2024"
  | .hhs => "EHH — consenso internacional 2024"

def modes : Array Mode := #[.katz, .hillier, .serumOsmolality, .effectiveOsmolality,
  .anionGap, .correctedAnionGap, .deltaRatio, .deltaGap, .correctedCalcium,
  .waterDeficit, .fena, .feurea, .dka, .hhs]

private def waterProfiles : Array (String × Float) :=
  #[("adult-male", 0.6), ("adult-female", 0.5), ("older-male", 0.55), ("older-female", 0.45)]

private def ketoneLevels : Array String := #["negative", "trace", "small", "moderate", "large"]

private inductive LabType where
  | bounded (range : NumberRange)
  | nonnegative
  | boolean
  | category (values : Array String)

private def LabType.schema : LabType → Value
  | .bounded range => range.schema
  | .nonnegative => .obj #[("type", .str "number"), ("minimum", Value.ofNat 0)]
  | .boolean => Schema.boolean
  | .category choices => Schema.stringEnum choices

private def LabType.accepts (kind : LabType) (value : Value) (name : String) : Bool :=
  match kind with
  | .bounded range => (range.read value name).isSome
  | .nonnegative =>
    (value.getNum? name).any (fun number => number.toFloat.isFinite && decide (number.toFloat ≥ 0))
  | .boolean => (value.getBool? name).isSome
  | .category choices => (value.getStr? name).any choices.contains

private def sodium : String × LabType := ("sodium", .bounded (.fromNats 80 200))
private def glucose : String × LabType := ("glucose", .bounded (.fromNats 0 2000))
private def bun : String × LabType := ("bun", .bounded (.fromNats 0 300))
private def bicarbonate : String × LabType := ("bicarbonate", .bounded (.fromNats 1 60))
private def albumin : String × LabType := ("albumin", .bounded (.fromNats 0 8))
private def adult : String × LabType := ("isAdult", .boolean)
private def serumCreatinine : String × LabType :=
  ("serumCreatinine", .bounded ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 30⟩)
private def urineCreatinine : String × LabType :=
  ("urineCreatinine", .bounded ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 1000⟩)
private def anionGapFields : Array (String × LabType) :=
  #[sodium, ("chloride", .bounded (.fromNats 40 160)), bicarbonate]
private def crisisFields : Array (String × LabType) := #[
  adult, glucose, ("betaHydroxybutyrate", .bounded (.fromNats 0 50)),
  ("urineKetones", .category ketoneLevels),
  ("ph", .bounded ⟨JsonNum.ofScaled 65 1, JsonNum.ofScaled 78 1⟩),
  bicarbonate
]

private def Mode.requiredFields : Mode → Array (String × LabType)
  | .katz | .hillier | .effectiveOsmolality => #[sodium, glucose]
  | .serumOsmolality => #[sodium, glucose, bun]
  | .anionGap | .deltaRatio | .deltaGap => anionGapFields
  | .correctedAnionGap => anionGapFields.push albumin
  | .correctedCalcium => #[("totalCalcium", .bounded (.fromNats 0 20)), albumin]
  | .waterDeficit => #[adult, sodium, ("weightKg", .bounded (.fromNats 20 350)),
      ("totalBodyWater", .category (waterProfiles.map Prod.fst)),
      ("targetSodium", .bounded (.fromNats 140 150))]
  | .fena => #[sodium, serumCreatinine, ("urineSodium", .nonnegative), urineCreatinine]
  | .feurea => #[("serumUrea", .nonnegative), serumCreatinine, ("urineUrea", .nonnegative), urineCreatinine]
  | .dka | .hhs => #[]

private def Mode.optionalFields : Mode → Array (String × LabType)
  | .deltaRatio | .deltaGap => #[albumin]
  | .dka => crisisFields.push ("knownDiabetes", .boolean)
  | .hhs => crisisFields ++ #[sodium, bun]
  | _ => #[]

private def Mode.validates (mode : Mode) (input : Value) : Bool :=
  mode.requiredFields.all (fun (key, kind) => kind.accepts input key) &&
  mode.optionalFields.all (fun (key, kind) => (input.getField? key).isNone || kind.accepts input key)

def Mode.inputSchema (mode : Mode) : Value :=
  Schema.object (#[
    ("mode", .obj #[("type", .str "string"), ("const", .str mode.key)])
  ] ++ mode.requiredFields.map (fun (field, kind) => (field, kind.schema)))
    (mode.optionalFields.map fun (field, kind) => (field, kind.schema))

private def readNumber (input : Value) (key : String) : Option Float :=
  (input.getNum? key).map JsonNum.toFloat

def orCriterion : Option Bool → Option Bool → Option Bool
  | some true, _ | _, some true => some true
  | some false, some false => some false
  | _, _ => none

def andCriterion : Option Bool → Option Bool → Option Bool
  | some false, _ | _, some false => some false
  | some true, some true => some true
  | _, _ => none

theorem observed_or_criterion (second : Option Bool) :
    orCriterion (some true) second = some true ∧ orCriterion (some false) none = none := by
  cases second <;> simp [orCriterion]

theorem observed_and_criterion (second : Option Bool) :
    andCriterion (some false) second = some false ∧ andCriterion (some true) none = none := by
  cases second <;> simp [andCriterion]

inductive CrisisStatus where
  | met | notMet | incomplete | notApplicable
  deriving DecidableEq

def CrisisStatus.key : CrisisStatus → String
  | .met => "criteria-met"
  | .notMet => "criteria-not-met"
  | .incomplete => "incomplete"
  | .notApplicable => "not-applicable"

def CrisisStatus.label : CrisisStatus → String
  | .met => "Critérios preenchidos"
  | .notMet => "Critérios não preenchidos"
  | .incomplete => "Avaliação incompleta"
  | .notApplicable => "Não aplicável nesta via"

private def criterionLabel : String → String
  | "adultPopulation" => "Confirmação de população adulta"
  | "hyperglycemiaOrDiabetes" => "Hiperglicemia ou diabetes conhecido"
  | "ketosis" => "Cetose"
  | "acidosis" => "Acidose"
  | "hyperglycemia" => "Hiperglicemia"
  | "hyperosmolality" => "Hiperosmolalidade"
  | "noSignificantKetosis" => "Ausência de cetose significativa"
  | "noAcidosis" => "Ausência de acidose"
  | other => other

structure Crisis where
  status : CrisisStatus
  missing : Array String
  criteria : Array (String × Option Bool)
  ketonesDiscordant : Bool := false
  possibleMixedCrisis : Bool := false

def assessCrisis (adult : Option Bool) (criteria : Array (String × Option Bool)) : Crisis :=
  let missing := (criteria.filter (·.2.isNone)).map Prod.fst
  match adult with
  | some false => { status := .notApplicable, missing := #[], criteria }
  | none => { status := .incomplete, missing := #["adultPopulation"] ++ missing, criteria }
  | some true =>
    if criteria.any (·.2 == some false) then { status := .notMet, missing := #[], criteria }
    else { status := if missing.isEmpty then .met else .incomplete, missing, criteria }

theorem adult_confirmation_is_required (criteria : Array (String × Option Bool)) :
    (assessCrisis none criteria).status = .incomplete ∧
    (assessCrisis (some false) criteria).status = .notApplicable := by
  exact ⟨rfl, rfl⟩

theorem negative_required_criterion_excludes_crisis (criteria : Array (String × Option Bool))
    (hasNegative : criteria.any (·.2 == some false) = true) :
    (assessCrisis (some true) criteria).status = .notMet := by
  simp [assessCrisis, hasNegative]

def Crisis.toJson (result : Crisis) : Value :=
  .obj #[("status", .str result.status.key), ("missing", .arr (result.missing.map Value.str)),
    ("criteria", .obj (result.criteria.map fun (key, measurement) =>
      (key, (measurement.map Value.bool).getD .null)))]

structure KetoneEvidence where
  blood : Option Bool
  urine : Option Bool

private def readKetones (input : Value) : KetoneEvidence :=
  { blood := (input.getNum? "betaHydroxybutyrate").map fun reading =>
      (ExactRat.ofJsonNum reading).ge (.ofNat 3)
    urine := (input.getStr? "urineKetones").map fun level => level == "moderate" || level == "large" }

def KetoneEvidence.significant (ketones : KetoneEvidence) : Option Bool :=
  ketones.blood.or ketones.urine

theorem quantitative_ketones_take_priority (blood : Bool) (urine : Option Bool) :
    (KetoneEvidence.mk (some blood) urine).significant = some blood ∧
    (KetoneEvidence.mk none urine).significant = urine := ⟨rfl, rfl⟩

private def KetoneEvidence.discordant (evidence : KetoneEvidence) : Bool :=
  match evidence.blood, evidence.urine with
  | some blood, some urine => blood != urine
  | _, _ => false

private def readExact (input : Value) (key : String) : Option ExactRat :=
  (input.getNum? key).map ExactRat.ofJsonNum

private def atLeast (input : Value) (key : String) (threshold : ExactRat) : Option Bool :=
  (readExact input key).map (threshold.le ·)

private def below (input : Value) (key : String) (threshold : ExactRat) : Option Bool :=
  (readExact input key).map (·.lt threshold)

private def crisisPhThreshold : ExactRat := ⟨73, 10, by decide⟩

def dkaAssessment (input : Value) : Crisis :=
  let adult := input.getBool? "isAdult"
  let ketones := readKetones input
  let assessment := assessCrisis adult #[
    ("hyperglycemiaOrDiabetes", orCriterion (atLeast input "glucose" (.ofNat 200)) (input.getBool? "knownDiabetes")),
    ("ketosis", ketones.significant),
    ("acidosis", orCriterion (below input "ph" crisisPhThreshold) (below input "bicarbonate" (.ofNat 18)))
  ]
  { assessment with ketonesDiscordant := adult == some true && ketones.discordant }

def effectiveOsmolality (sodium glucose : ExactRat) : ExactRat :=
  ((.ofNat 2 : ExactRat).mul sodium).add (glucose.divPosNat 18 (by decide))

def serumOsmolality (effective bun : ExactRat) : ExactRat :=
  effective.add ((bun.mul (.ofNat 5)).divPosNat 14 (by decide))

theorem osmolar_contributions (sodium glucose effective bun : ExactRat) :
    (effectiveOsmolality sodium glucose).num =
      36 * sodium.num * (glucose.den : Int) + glucose.num * (sodium.den : Int) ∧
    (effectiveOsmolality sodium glucose).den = sodium.den * (glucose.den * 18) ∧
    (serumOsmolality effective bun).num =
      14 * effective.num * (bun.den : Int) + 5 * bun.num * (effective.den : Int) ∧
    (serumOsmolality effective bun).den = effective.den * (bun.den * 14) := by
  simp [effectiveOsmolality, serumOsmolality, ExactRat.add, ExactRat.mul,
    ExactRat.divPosNat, ExactRat.ofNat, Int.mul_left_comm, Int.mul_comm, Int.mul_assoc]

def hhsAssessment (input : Value) : Crisis :=
  let adult := input.getBool? "isAdult"
  let effective := do
    return effectiveOsmolality (← readExact input "sodium") (← readExact input "glucose")
  let total := do
    return serumOsmolality (← effective) (← readExact input "bun")
  let hyperglycemia := atLeast input "glucose" (.ofNat 600)
  let hyperosmolality := orCriterion (effective.map ((.ofNat 300 : ExactRat).lt ·))
    (total.map ((.ofNat 320 : ExactRat).lt ·))
  let ketones := readKetones input
  let ketosis := ketones.significant
  let assessment := assessCrisis adult #[
    ("hyperglycemia", hyperglycemia),
    ("hyperosmolality", hyperosmolality),
    ("noSignificantKetosis", ketosis.map not),
    ("noAcidosis", andCriterion (atLeast input "ph" crisisPhThreshold) (atLeast input "bicarbonate" (.ofNat 15)))
  ]
  { assessment with
    ketonesDiscordant := adult == some true && ketones.discordant
    possibleMixedCrisis := adult == some true && hyperglycemia == some true &&
      hyperosmolality == some true && ketosis == some true }

def albuminAdjustedCalcium (calcium albumin : ExactRat) : ExactRat :=
  calcium.add (((.ofNat 4 : ExactRat).sub albumin).mul ⟨4, 5, by decide⟩)

theorem calcium_adjustment_matches_albumin_deficit (calcium albumin : ExactRat) :
    (albuminAdjustedCalcium calcium albumin).num =
      calcium.num * (5 * (albumin.den : Int)) +
        (4 * (albumin.den : Int) - albumin.num) * 4 * (calcium.den : Int) ∧
    (albuminAdjustedCalcium calcium albumin).den = calcium.den * (albumin.den * 5) := by
  simp [albuminAdjustedCalcium, ExactRat.add, ExactRat.sub, ExactRat.mul, ExactRat.ofNat,
    Int.mul_comm]

def sodiumCorrection (factor sodium glucose : Float) : Option Float :=
  if glucose > 100 then some (sodium + factor * ((glucose - 100) / 100)) else none

def deltaGapOrRatio (asRatio : Bool) (gap bicarbonate : Float) : Option Float :=
  if gap > 12 && bicarbonate < 24 then
    some (if asRatio then (gap - 12) / (24 - bicarbonate) else gap - 12 - (24 - bicarbonate))
  else none

theorem sodium_correction_requires_hyperglycemia (factor sodium glucose : Float) :
    (sodiumCorrection factor sodium glucose).isSome = true ↔ glucose > 100 := by
  by_cases elevated : glucose > 100 <;> simp [sodiumCorrection, elevated]

theorem delta_requires_high_gap_and_low_bicarbonate (asRatio : Bool) (gap bicarbonate : Float) :
    (deltaGapOrRatio asRatio gap bicarbonate).isSome = true ↔ gap > 12 ∧ bicarbonate < 24 := by
  by_cases elevated : gap > 12 <;> by_cases reduced : bicarbonate < 24 <;>
    simp [deltaGapOrRatio, elevated, reduced]

def waterDeficit (adult : Bool) (fraction weight sodium target : Float) : Option Float :=
  if adult && sodium > 145 && 140 ≤ target && sodium > target then
    some (fraction * weight * (sodium / target - 1)) else none

theorem water_deficit_requires_adult_and_sodium_above_target (adult : Bool)
    (fraction weight sodium target : Float) :
    waterDeficit adult fraction weight sodium target = some (fraction * weight * (sodium / target - 1)) ↔
    adult = true ∧ 145 < sodium ∧ 140 ≤ target ∧ target < sodium := by
  cases adult <;> by_cases hypernatremia : sodium > 145 <;> by_cases goal : 140 ≤ target <;>
    by_cases aboveTarget : sodium > target <;> simp [waterDeficit, hypernatremia, goal, aboveTarget]

theorem hillier_correction_value (sodium glucose : Float) (hyperglycemia : glucose > 100) :
    sodiumCorrection 2.4 sodium glucose = some (sodium + 2.4 * ((glucose - 100) / 100)) := by
  simp [sodiumCorrection, hyperglycemia]

private def Mode.unit : Mode → String
  | .serumOsmolality | .effectiveOsmolality => "mOsm/kg"
  | .deltaRatio => "razão"
  | .correctedCalcium => "mg/dL"
  | .waterDeficit => "L"
  | .fena | .feurea => "%"
  | _ => "mEq/L"

private def Mode.decimals : Mode → Nat
  | .deltaRatio | .fena => 2
  | _ => 1

inductive Measurement where
  | exact (number : ExactRat)
  | approximate (number : Float)

def Measurement.toJsonPair (measurement : Measurement) (digits : Nat) : Option (JsonNum × JsonNum) :=
  match measurement with
  | .exact value => some (value.roundToJsonNum 18, value.roundToJsonNum digits)
  | .approximate value =>
    let shown := roundFloatTo value digits
    if value.isFinite && shown.isFinite then
      some (FloatDecimal.toJsonNum value, FloatDecimal.toJsonNum shown)
    else none

private def calculateValue (mode : Mode) (input : Value) : Option Measurement := do
  match mode with
  | .katz | .hillier =>
    let sodium ← readNumber input "sodium"
    let glucose ← readNumber input "glucose"
    (sodiumCorrection (if mode = .katz then 1.6 else 2.4) sodium glucose).map Measurement.approximate
  | .serumOsmolality | .effectiveOsmolality =>
    let sodium ← readExact input "sodium"
    let glucose ← readExact input "glucose"
    let effective := effectiveOsmolality sodium glucose
    if mode = .serumOsmolality then
      (readExact input "bun").map (Measurement.exact ∘ serumOsmolality effective)
    else some (.exact effective)
  | .anionGap | .correctedAnionGap | .deltaGap | .deltaRatio =>
    let sodium ← input.getNum? "sodium"
    let chloride ← input.getNum? "chloride"
    let bicarbonate ← input.getNum? "bicarbonate"
    let gap := AnionGap.uncorrected sodium chloride bicarbonate
    let corrected := (input.getNum? "albumin").map (AnionGap.corrected gap)
    if mode = .anionGap then some (.exact gap)
    else if mode = .correctedAnionGap then corrected.map Measurement.exact
    else
      let gap := ((corrected.getD gap).roundToJsonNum 18).toFloat
      (deltaGapOrRatio (mode = .deltaRatio) gap bicarbonate.toFloat).map Measurement.approximate
  | .correctedCalcium =>
    let calcium ← readExact input "totalCalcium"
    let albumin ← readExact input "albumin"
    return .exact (albuminAdjustedCalcium calcium albumin)
  | .waterDeficit =>
    let adult ← input.getBool? "isAdult"
    let profile ← input.getStr? "totalBodyWater"
    let (_, fraction) ← waterProfiles.find? (·.1 == profile)
    let weight ← readNumber input "weightKg"
    let sodium ← readNumber input "sodium"
    let target ← readNumber input "targetSodium"
    (waterDeficit adult fraction weight sodium target).map Measurement.approximate
  | .fena | .feurea =>
    let creatinine ← readNumber input "serumCreatinine"
    let urineCreatinine ← readNumber input "urineCreatinine"
    let isSodium := mode = .fena
    let serum ← readNumber input (if isSodium then "sodium" else "serumUrea")
    let urine ← readNumber input (if isSodium then "urineSodium" else "urineUrea")
    if serum > 0 then some (.approximate (urine * creatinine * 100 / (serum * urineCreatinine))) else none
  | .dka | .hhs => none

private def addRecommendations (mode : Mode) (raw : Option JsonNum) (shown : Option JsonNum)
    (crisis : Option Crisis) (highGap : Bool) : Array String := Id.run do
  let mut recommendations := #[]
  if highGap then
    let label := if mode = .correctedAnionGap then "Ânion gap corrigido" else "Ânion gap"
    if let some shown := shown then
      recommendations := recommendations.push s!"{label} elevado: {FloatDecimal.formatInputNumber shown} mEq/L."
  if let some raw := raw then
    let raw := raw.toFloat
    if mode = .fena then
      recommendations := recommendations.push (
        if raw < 1 then
          "FENa < 1% mostra baixa excreção de sódio e pode apoiar componente hemodinâmico em LRA selecionada; não confirma etiologia."
        else if raw > 2 then
          "FENa > 2% pode apoiar lesão tubular em LRA selecionada, mas não confirma etiologia."
        else "FENa entre 1% e 2% é uma faixa intermediária e não classifica a etiologia da LRA.")
    if mode = .feurea then
      recommendations := recommendations.push (
        if raw < 35 then
          "FEUrea < 35% pode apoiar componente hemodinâmico em LRA selecionada, mas tem desempenho diagnóstico limitado."
        else "FEUrea ≥ 35% não exclui componente hemodinâmico nem confirma lesão intrínseca.")
  if let some crisis := crisis then
    if crisis.possibleMixedCrisis then
      recommendations := recommendations.push
        "Hiperglicemia hiperosmolar com cetose significativa. Avalie com urgência uma possível sobreposição de CAD e EHH."
    else recommendations := recommendations.push (match crisis.status with
      | .met =>
        if mode = .dka then
          "Critérios laboratoriais de CAD do consenso internacional de 2024 preenchidos; avaliação e tratamento urgentes são necessários."
        else "Critérios laboratoriais de EHH do consenso internacional de 2024 preenchidos; avalie estado mental, volemia e tratamento urgente."
      | .incomplete =>
        s!"Complete: {String.intercalate ", " (crisis.missing.map criterionLabel).toList}."
      | .notApplicable => "Esta via de crise hiperglicêmica se aplica apenas a adultos."
      | .notMet => "Os critérios laboratoriais deste instrumento não foram preenchidos; prossiga a avaliação clínica conforme o quadro.")
  else if shown.isNone then
    recommendations := recommendations.push (match mode with
      | .waterDeficit => "O cálculo exige adulto com hipernatremia (Na >145 mEq/L) e alvo de pelo menos 140 mEq/L, inferior ao sódio medido."
      | .deltaRatio | .deltaGap =>
        "Delta ratio e delta gap se aplicam a ânion gap elevado com bicarbonato abaixo de 24 mEq/L."
      | .feurea => "A ureia sérica deve ser maior que zero para calcular a fração excretada."
      | _ => "A correção do sódio se aplica a glicose acima de 100 mg/dL.")
  return recommendations

private def warningsFor (mode : Mode) : Array ClinicalWarning :=
  #[{ level := .caution
      message := "Use as unidades indicadas e interprete o resultado no contexto clínico e na tendência temporal." }] ++
  (match mode with
    | .fena | .feurea => #[
        { level := .info
          message := "FENa e FEUrea exigem amostras pareadas. Evidência contemporânea mostra utilidade limitada; FEUrea não é substituta superior à FENa mesmo com diuréticos, e ambas sofrem interferência de DRC, fluidos e doença crítica." }]
    | .katz | .hillier => #[
        { level := .info
          message := "Sódio corrigido é uma estimativa para hiperglicemia. A SBD indica fator 1,6 com glicose <400 mg/dL e 2,4 quando >400 mg/dL; os métodos são alternativas e não devem ser somados ou promediados." }]
    | .correctedCalcium => #[
        { level := .caution
          message := "Cálcio total corrigido por albumina pode ser impreciso, sobretudo em doença crítica, DRC e grandes alterações de pH ou proteínas; decisões clínicas importantes devem usar cálcio ionizado medido." }]
    | .waterDeficit => #[
        { level := .caution
          message := "Déficit de água livre é apenas uma estimativa inicial: não inclui perdas em curso. O alvo de 140 mEq/L estima o déficit total; um alvo maior estima apenas a parcela até esse valor." }]
    | .anionGap | .correctedAnionGap | .deltaRatio | .deltaGap => #[
        { level := .info
          message := "O limite de ânion gap >12 mEq/L pressupõe cálculo sem potássio e deve ser confrontado com o intervalo e o método do laboratório local." }]
    | .dka | .hhs => #[
        { level := .caution
          message := "Divergência de diretrizes: esta avaliação implementa, sem mistura, o consenso internacional de 2024. A SBD disponível em 2025 usa para CAD glicose >200 mg/dL e bicarbonato <15 mEq/L, e para EHH glicose >600 mg/dL, osmolalidade efetiva >320 mOsm/kg, pH >7,30 e bicarbonato >15 mmol/L. No Brasil, priorize a SBD e o protocolo local." }]
    | _ => #[])

def renderResult (mode : Mode) (raw shown : Option JsonNum) (crisis : Option Crisis) (highGap : Bool) :
    SimpleClinicalResult :=
  let modeTitle := mode.label
  let modeUnit := mode.unit
  let severeCrisis := crisis.any (fun assessment => assessment.status == .met || assessment.possibleMixedCrisis)
  let recommendations := addRecommendations mode raw shown crisis highGap
  let crisisLabel := (crisis.map fun assessment =>
    if assessment.possibleMixedCrisis then "Possível sobreposição de CAD e EHH" else assessment.status.label).getD
      "Não aplicável"
  let calculation := (shown.map fun number => Value.obj #[
    ("label", .str modeTitle), ("value", .num number), ("unit", .str modeUnit)]).getD .null
  let summary :=
    if let some number := shown then
      s!"{modeTitle}: {FloatDecimal.formatInputNumber number} {modeUnit}."
    else if crisis.isSome then s!"{modeTitle}: {crisisLabel.toLower}."
    else s!"{modeTitle}: não aplicável aos dados informados."
  { title := modeTitle
    value := (shown.map DisplayValue.num).getD (.str crisisLabel)
    unit := shown.map (fun _ => modeUnit)
    tone := if severeCrisis then .danger else if highGap then .warning
      else if crisis.any (·.status == .incomplete) then .neutral else .info
    extraFields := #[
      ("mode", .str mode.key), ("calculation", calculation),
      ("rawValue", (raw.map Value.num).getD .null),
      ("crisis", (crisis.map Crisis.toJson).getD .null)
    ]
    breakdown := crisis.map fun assessment => assessment.criteria.map fun (key, value) => {
      label := criterionLabel key
      value := .str (match value with
        | none => "Não informado" | some true => "Presente" | some false => "Ausente")
    }
    interpretation := {
      severity := if severeCrisis then .critical else if highGap then .moderate else .none
      summary
      recommendationLevel := if severeCrisis then .urgent
        else if crisis.any (·.status == .notApplicable) || (crisis.isNone && shown.isNone) then .notApplicable
        else if recommendations.isEmpty then .none else .consider
      recommendations :=
        if recommendations.isEmpty then #["Interpretar o resultado com o exame clínico e a tendência temporal."]
        else recommendations
      warnings := warningsFor mode ++ (if crisis.any (·.ketonesDiscordant) then #[
        { level := .caution
          message := "As cetonas no sangue e na urina estão em faixas discordantes. A avaliação usa o beta-hidroxibutirato sanguíneo." }
      ] else #[])
    } }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "effective_and_total_osmolality_contributions_on_exact_decimal_labs",
      "observed_alternatives_and_missing_crisis_criteria",
      "explicit_adult_scope_and_negative_criterion",
      "sodium_correction_requires_glucose_above_100",
      "delta_requires_gap_above_12_and_bicarbonate_below_24",
      "free_water_deficit_requires_adult_and_sodium_above_target"
    ]
    unverifiedScope := #[
      "Binary64 arithmetic, measured values and the external validity of reference ranges remain outside the formal proof. The engine refuses values that would make a numeric result or its rounding nonfinite.",
      "The cards use blood beta-hydroxybutyrate when available and urine ketones as an alternative. They flag discordant measurements and possible mixed DKA/HHS. Clinical assessment remains outside the formal proof.",
      "The laboratory estimates do not assess ongoing losses, ionized calcium, the cause of AKI or treatment indications."
    ] }

private def invalidInput : Value :=
  errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Preencha os campos deste cálculo com valores dentro dos limites aceitos."

def evaluateJson (input : Value) : Value :=
  let selected := input.getStr? "mode"
  match modes.find? (fun mode => some mode.key == selected) with
  | none => invalidInput
  | some mode =>
    if !mode.validates input then invalidInput
    else
      let measurement := calculateValue mode input
      let formatted := measurement.bind (·.toJsonPair mode.decimals)
      if measurement.isSome && formatted.isNone then
        errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
          "Os valores excedem a capacidade numérica deste cálculo. Confira as unidades."
      else
        let crisis := if mode = .dka then some (dkaAssessment input)
          else if mode = .hhs then some (hhsAssessment input) else none
        let highGap := match mode, measurement with
          | .anionGap, some (.exact gap) | .correctedAnionGap, some (.exact gap) => gap.gt (.ofNat 12)
          | _, _ => false
        okEnvelope calculatorId clinicalVersion verification
          (renderResult mode (formatted.map Prod.fst) (formatted.map Prod.snd) crisis highGap).toJson

private def nullable (schema : Value) : Value :=
  .obj #[("anyOf", .arr #[schema, Schema.primitive "null"])]

private def crisisSchema : Value :=
  Schema.object #[
    ("status", Schema.stringEnum (#[CrisisStatus.met, .notMet, .incomplete, .notApplicable].map CrisisStatus.key)),
    ("missing", Schema.array Schema.string),
    ("criteria", .obj #[("type", .str "object"), ("additionalProperties", nullable Schema.boolean)])
  ]

private def figge1998PublicSource : PublicDocSource :=
  { id := "figge1998"
    reference := .evidence "reference-3" (some "Figge J, Jabor A, Kazda A, Fencl V. Anion gap and hypoalbuminemia. Crit Care Med. 1998;26:1807–1810. DOI: 10.1097/00003246-199811000-00019.") none
    role := "definition"
    supports := #["method", "calculation", "limitations"]
    checkStatus := "abstract-checked"
    checkedOn := "2026-10-01"
    checkNote := "Resumo original confirma o ajuste de 2,5 por g/dL de déficit de albumina; texto integral não conferido." }

private def wrenn1990PublicSource : PublicDocSource :=
  { id := "wrenn1990"
    reference := .evidence "reference-4" (some "Wrenn K. The delta (delta) gap: an approach to mixed acid-base disorders. Ann Emerg Med. 1990;19:1310–1313. DOI: 10.1016/S0196-0644(05)82292-9.") none
    role := "definition"
    supports := #["method", "interpretation", "limitations"]
    checkStatus := "abstract-checked"
    checkedOn := "2026-10-01"
    checkNote := "Resumo original consultado; constantes de referência e a variante com albumina não foram integralmente confirmadas." }

private def tsapenko2013PublicSource : PublicDocSource :=
  { id := "tsapenko2013"
    reference := .evidence "delta" (some "Tsapenko MV. Modified Delta Gap Equation for Quick Evaluation of Mixed Metabolic Acid-Base Disorders. Oman Med J. 2013;28:73–74.") none
    role := "definition"
    supports := #["calculation", "method", "variant"]
    checkStatus := "relevant-content-checked"
    checkedOn := "2026-11-21"
    checkNote := "A página 73 apresenta o delta gap e a razão delta com referências de 12 para AG e 24 para bicarbonato." }

private def aacc2021PublicSource : PublicDocSource :=
  { id := "aacc2021"
    reference := .evidence "aacc" none none
    role := "definition"
    supports := #["calculation", "thresholds", "limitations"]
    checkStatus := "relevant-content-checked"
    checkedOn := "2026-11-21"
    checkNote := "A seção de índices bioquímicos urinários apresenta as equações de FENa e FEUr, os cortes de 1%, 2% e 35% e suas limitações na lesão renal aguda." }

private def consensus2024PublicSource : PublicDocSource :=
  { id := "consensus2024"
    reference := .publicContext "Umpierrez GE, et al. Hyperglycaemic crises in adults with diabetes: a consensus report. Diabetologia. 2024;67:1455–1479. DOI: 10.1007/s00125-024-06183-8." (some "https://link.springer.com/article/10.1007/s00125-024-06183-8")
    role := "definition"
    supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
    checkStatus := "relevant-content-checked"
    checkedOn := "2026-10-01"
    checkNote := "Texto e figura 2 conferidos; a consulta não constitui revisão clínica do aplicativo." }

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Katz MA. Hyperglycemia-induced hyponatremia. https://pubmed.ncbi.nlm.nih.gov/4763428/"
        url := "https://pubmed.ncbi.nlm.nih.gov/4763428/"
        version := "1973" },
      { id := "reference-2"
        citation := "Hillier TA, et al. Hyponatremia: evaluating the correction factor for hyperglycemia. https://pubmed.ncbi.nlm.nih.gov/10225241/"
        url := "https://pubmed.ncbi.nlm.nih.gov/10225241/"
        version := "Hillier et al., Am J Med. 1999;106(4):399–403" },
      { id := "reference-3"
        citation := "Figge J, et al. Anion gap and hypoalbuminemia. https://pubmed.ncbi.nlm.nih.gov/9824071/"
        url := "https://pubmed.ncbi.nlm.nih.gov/9824071/"
        version := "1998" },
      { id := "reference-4"
        citation := "Wrenn K. The delta (delta) gap. https://pubmed.ncbi.nlm.nih.gov/2240729/"
        url := "https://pubmed.ncbi.nlm.nih.gov/2240729/"
        version := "1990" },
      { id := "reference-5"
        citation := "Adrogué HJ, Madias NE. Hypernatremia. https://doi.org/10.1056/NEJM200005183422006"
        url := "https://doi.org/10.1056/NEJM200005183422006"
        version := "2000" },
      { id := "reference-6"
        citation := "Espinel CH. The FENa test. https://doi.org/10.1001/jama.1976.03270060029022"
        url := "https://doi.org/10.1001/jama.1976.03270060029022"
        version := "1976" },
      { id := "reference-7"
        citation := "Carvounis CP, et al. Significance of the fractional excretion of urea. https://doi.org/10.1046/j.1523-1755.2002.00683.x"
        url := "https://doi.org/10.1046/j.1523-1755.2002.00683.x"
        version := "2002" },
      { id := "reference-8"
        citation := "Umpierrez GE, et al. Hyperglycemic Crises in Adults With Diabetes, figure 2. https://doi.org/10.2337/dci24-0032"
        url := "https://doi.org/10.2337/dci24-0032"
        version := "2024" },
      { id := "reference-9"
        citation := "ADA. Standards of Care in Diabetes 2026, table 16.1. https://doi.org/10.2337/dc26-S016"
        url := "https://doi.org/10.2337/dc26-S016"
        version := "2026" },
      { id := "yun"
        citation := "Yun G, Baek SH, Kim S. Evaluation and management of hypernatremia in adults. Korean J Intern Med. 2023;38:290–302."
        url := "https://www.kjim.org/journal/view.php?doi=10.3904/kjim.2022.346"
        version := "2023" },
      { id := "delta"
        citation := "Tsapenko MV. Modified Delta Gap Equation for Quick Evaluation of Mixed Metabolic Acid-Base Disorders. Oman Med J. 2013;28:73–74. DOI: 10.5001/omj.2013.18."
        url := "https://www.omjournal.org/images/341_M_Deatials_Pdf_.pdf"
        version := "2013" },
      { id := "aacc"
        citation := "El-Khoury JM, et al. AACC Guidance Document on Laboratory Investigation of Acute Kidney Injury. J Appl Lab Med. 2021;6:1316–1337."
        url := "https://academic.oup.com/jalm/article/6/5/1316/6272705"
        version := "2021" },
      { id := "calcium-2025"
        citation := "Desgagnés N, et al. Use of Albumin-Adjusted Calcium Measurements in Clinical Practice. JAMA Netw Open. 2025;8:e2455251."
        url := "https://jamanetwork.com/journals/jamanetworkopen/fullarticle/2829419"
        version := "2025" },
      { id := "calcium-mg"
        citation := "Carroll B, et al. Pseudohypocalcemia in Cancer Patients. Clin Chem. 2017;63:1302–1304."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC8504653/"
        version := "2017" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "A alternativa de Hillier usa aumento médio de 2,4 mEq/L no sódio por 100 mg/dL de glicose acima de 100; o estudo descreve não linearidade sobretudo acima de 400 mg/dL."
        sources := #[{ sourceId := "reference-2", locator := "Resumo, Results e Conclusion" }]
        declarations := #["MedCalc.Calculators.AcidBaseElectrolytes.sodiumCorrection"]
        theorems := #["MedCalc.Calculators.AcidBaseElectrolytes.hillier_correction_value"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Resumo primário de Hillier 1999. Confere o fator médio de 2,4 e sua limitação; não confirma as demais fórmulas nem valida todos os níveis de hiperglicemia." },
      { id := "formula-2"
        kind := .formula
        statement := "O módulo separa correção de sódio, osmolaridade efetiva e total, ânion gap com albumina, delta gap/razão, déficit de água e excreções fracionadas; cada modo conserva seus dados e unidades."
        sources := #[{ sourceId := "yun", locator := "Equação 2, Katz; equação 5 e parágrafo seguinte, água corporal por sexo e idade" }, { sourceId := "reference-9", locator := "Tabela 16.1, linhas e nota de hiperosmolalidade efetiva e total" }, { sourceId := "reference-3", locator := "Resumo, equação de correção por albumina e fator por g/dL" }, { sourceId := "delta", locator := "p. 73, equações Delta Ratio e Delta Gap e definição de ΔAG e ΔHCO₃" }, { sourceId := "aacc", locator := "Role of Urinary Biochemical Indices, equações FENa e FEUr e limiares 1%, 2% e 35%" }, { sourceId := "reference-7", locator := "Resumo, Results, uso e limitações do corte de FEUrea <35%" }]
        declarations := #["MedCalc.Calculators.AcidBaseElectrolytes.sodiumCorrection", "MedCalc.Calculators.AcidBaseElectrolytes.effectiveOsmolality", "MedCalc.Calculators.AcidBaseElectrolytes.serumOsmolality", "MedCalc.AnionGap.uncorrected", "MedCalc.AnionGap.corrected", "MedCalc.Calculators.AcidBaseElectrolytes.deltaGapOrRatio", "MedCalc.Calculators.AcidBaseElectrolytes.waterDeficit", "MedCalc.Calculators.AcidBaseElectrolytes.renderResult"]
        theorems := #["MedCalc.Calculators.AcidBaseElectrolytes.osmolar_contributions", "MedCalc.Calculators.AcidBaseElectrolytes.sodium_correction_requires_hyperglycemia", "MedCalc.Calculators.AcidBaseElectrolytes.delta_requires_high_gap_and_low_bicarbonate", "MedCalc.Calculators.AcidBaseElectrolytes.water_deficit_requires_adult_and_sodium_above_target"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: As equações usam as unidades declaradas. A revisão de Yun reproduz Katz 1,6 e o déficit até sódio 140. A conversão de BUN para ureia em mmol/L usa BUN/2,8. O delta usa valores normais convencionais 12/24; albumina e alvo intermediário são escolhas explícitas do aplicativo. Os índices urinários têm desempenho diagnóstico limitado." },
      { id := "corrected-calcium"
        kind := .formula
        statement := "A variante simplificada usa cálcio total em mg/dL + 0,8 × (4 − albumina em g/dL)."
        sources := #[{ sourceId := "calcium-mg", locator := "Primeiro parágrafo, expressão em mg/dL e albumina em g/dL" }, { sourceId := "calcium-2025", locator := "Métodos, Correlation Between Total Calcium, Adjusted Calcium, and Ionized Calcium; resultados de concordância" }]
        declarations := #["MedCalc.Calculators.AcidBaseElectrolytes.albuminAdjustedCalcium"]
        theorems := #["MedCalc.Calculators.AcidBaseElectrolytes.calcium_adjustment_matches_albumin_deficit"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21. Carroll descreve o coeficiente convencional em mg/dL na hipoalbuminemia. Desgagnés compara a variante simplificada em unidades SI e encontra pior concordância com cálcio ionizado do que com o cálcio total medido. Não equivale à fórmula original de Payne nem mede cálcio ionizado." },
      { id := "partial-water-target"
        kind := .domain
        statement := "O modo exige hipernatremia em adulto e permite um alvo intermediário superior a 140, inferior ao sódio medido."
        sources := #[{ sourceId := "yun", locator := "Equação 5 e definição de hipernatremia em adultos" }]
        declarations := #["MedCalc.Calculators.AcidBaseElectrolytes.waterDeficit"]
        theorems := #["MedCalc.Calculators.AcidBaseElectrolytes.water_deficit_requires_adult_and_sodium_above_target"]
        support := .projectDecision
        notes := "A fonte estima o déficit total até 140. O usuário pode selecionar um objetivo intermediário para obter o volume teórico até esse valor." },
      { id := "domain-1"
        kind := .domain
        statement := "CAD e EHH exigem confirmação de adulto e critérios combinados; dado desconhecido não se transforma em critério negativo nem em diagnóstico confirmado."
        sources := #[{ sourceId := "reference-8", locator := "Figura 2, seções Diagnostic Criteria for DKA e Diagnostic Criteria for HHS" }, { sourceId := "reference-9", locator := "Tabela 16.1, linhas DKA e HHS, todos os componentes" }]
        declarations := #["MedCalc.Calculators.AcidBaseElectrolytes.orCriterion", "MedCalc.Calculators.AcidBaseElectrolytes.andCriterion", "MedCalc.Calculators.AcidBaseElectrolytes.assessCrisis", "MedCalc.Calculators.AcidBaseElectrolytes.dkaAssessment", "MedCalc.Calculators.AcidBaseElectrolytes.hhsAssessment"]
        theorems := #["MedCalc.Calculators.AcidBaseElectrolytes.observed_or_criterion", "MedCalc.Calculators.AcidBaseElectrolytes.observed_and_criterion", "MedCalc.Calculators.AcidBaseElectrolytes.adult_confirmation_is_required", "MedCalc.Calculators.AcidBaseElectrolytes.negative_required_criterion_excludes_crisis"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: A ADA 2026 fixa cetonúria ≥2+ na CAD versus <2+ no EHH. O EHH exige glicose ≥600, osmolalidade efetiva >300 ou total >320, ausência de cetose significativa e pH ≥7,3 com HCO₃ ≥15. A confirmação de adulto e o estado incompleto são guardas locais." },
      { id := "ketone-measurement"
        kind := .classification
        statement := "A avaliação usa beta-hidroxibutirato sanguíneo quando disponível, usa cetonúria como alternativa e sinaliza medidas discordantes e possível sobreposição de CAD e EHH."
        sources := #[{ sourceId := "reference-8", locator := "Figura 2, seção 3 sobre critérios diagnósticos e seção 4 sobre sobreposição de CAD e EHH" }]
        declarations := #["MedCalc.Calculators.AcidBaseElectrolytes.KetoneEvidence.significant", "MedCalc.Calculators.AcidBaseElectrolytes.dkaAssessment", "MedCalc.Calculators.AcidBaseElectrolytes.hhsAssessment", "MedCalc.Calculators.AcidBaseElectrolytes.renderResult"]
        theorems := #["MedCalc.Calculators.AcidBaseElectrolytes.quantitative_ketones_take_priority"]
        support := .projectDecision
        notes := "A escolha usa a preferência pela dosagem sanguínea descrita no consenso de 2024. O alerta de sobreposição indica que o caso precisa de avaliação clínica urgente." }
    ]
    publicDocs := #[
      { toolId := some "sodium-katz"
        claimIds := #["formula-2"]
        method := "Estimativa de sódio corrigido para a hiperglicemia pelo fator fixo de Katz, mantendo o sódio medido como entrada."
        population := "Apoio à avaliação de hiperglicemia. A origem teórica não equivale a validação individual nem pediátrica desta interface."
        variant := "Fator linear 1,6 fixo; para usar o fator 2,4 é necessário selecionar o instrumento Hillier, com identidade própria."
        calculation := "Na corrigido = Na medido + 1,6 × (glicemia − 100)/100. Glicemia em mg/dL; resultado em mEq/L, mostrado com uma casa decimal."
        thresholds := "Glicemia ≤100 mg/dL não produz valor corrigido. Não há escolha automática entre Katz e Hillier nem faixa terapêutica de sódio nesta ferramenta."
        interpretation := "O resultado é uma estimativa do efeito da hiperglicemia sobre o sódio; não é a natremia medida e não determina a solução ou velocidade de reposição."
        limitations := "Perdas urinárias e mudanças de água/solutos não são modeladas. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Glicemia", unit := "mg/dL" }
        ]
        sources := #[
          { id := "katz1973"
            reference := .evidence "reference-1" (some "Katz MA. Hyperglycemia-induced hyponatremia—calculation of expected serum sodium depression. N Engl J Med. 1973;289:843–844. DOI: 10.1056/NEJM197310182891607.") none
            role := "definition"
            supports := #["method", "variant"]
            checkStatus := "metadata-checked"
            checkedOn := "2026-10-01"
            checkNote := "Registro bibliográfico confirmado; texto original não acessível nesta consulta." },
          { id := "yun2023"
            reference := .evidence "yun" (some "Yun G, Baek SH, Kim S. Evaluation and management of hypernatremia in adults: clinical perspectives. Korean J Intern Med. 2023;38:290–302. DOI: 10.3904/kjim.2022.346.") none
            role := "context"
            supports := #["calculation", "inputs", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Revisão clínica; equações 1, 2 e 5 e discussão da água corporal conferidas. Não é estudo de derivação." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Equação da implementação confrontada à equação 2 de Yun; a conferência integral do original de Katz permanece pendente." }
        discrepancies := #[
          { claim := "Conferência direta do original de Katz."
            observed := "Fator 1,6 e bloqueio com glicemia ≤100 no código."
            sources := #["katz1973", "yun2023"]
            nature := "Original localizado, mas sem conteúdo integral acessível; fórmula secundariamente corroborada na revisão identificada."
            humanDecision := "Confirmar o escopo do método original e sua aplicabilidade clínica; não alterar o coeficiente por esta limitação de acesso." }
        ] },
      { toolId := some "sodium-hillier"
        claimIds := #["formula-1", "formula-2"]
        method := "Correção linear do sódio pela glicemia com o fator médio 2,4 descrito por Hillier."
        population := "Estimativa aplicada à hiperglicemia. O estudo original pequeno e experimental não valida todo paciente, grau de desidratação ou glicemia aceito pelo formulário."
        variant := "Versão linear de fator 2,4 constante, não todas as relações experimentais discutidas por Hillier."
        calculation := "Na corrigido = Na medido + 2,4 × (glicemia − 100)/100, com glicemia em mg/dL e resultado em mEq/L; exibição com uma casa decimal."
        thresholds := "O avaliador não corrige glicemia ≤100. Acima disso usa 2,4 em toda a faixa; não implementa regressão segmentada ou ajuste especial acima de 400 mg/dL."
        interpretation := "Estimativa alternativa ao fator de Katz; selecionar o método explicitamente e não confundir o resultado com sódio medido."
        limitations := "A resposta descrita no estudo não foi perfeitamente linear em hiperglicemia acentuada. O algoritmo não projeta a evolução durante tratamento. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Glicemia", unit := "mg/dL" }
        ]
        sources := #[
          { id := "hillier1999"
            reference := .evidence "reference-2" (some "Hillier TA, Abbott RD, Barrett EJ. Hyponatremia: evaluating the correction factor for hyperglycemia. Am J Med. 1999;106:399–403. DOI: 10.1016/S0002-9343(99)00055-8.") none
            role := "definition"
            supports := #["method", "population", "calculation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo experimental conferido; fator médio e não linearidade identificados." },
          { id := "yun2023"
            reference := .evidence "yun" (some "Yun G, Baek SH, Kim S. Evaluation and management of hypernatremia in adults: clinical perspectives. Korean J Intern Med. 2023;38:290–302. DOI: 10.3904/kjim.2022.346.") none
            role := "context"
            supports := #["calculation", "inputs"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Revisão clínica; equações 1, 2 e 5 e discussão da água corporal conferidas. Não é estudo de derivação." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Fator médio confere com o resumo e a equação 1 da revisão; extrapolação linear a toda faixa da UI não é validação de população." }
        discrepancies := #[
          { claim := "Aplicabilidade uniforme do fator 2,4 em todas as glicemias admitidas."
            observed := "O fator é constante para glicemia >100 mg/dL."
            sources := #["hillier1999"]
            nature := "Simplificação linear frente à não linearidade experimental relatada."
            humanDecision := "Definir o uso clínico apropriado dessa estimativa e de seus extremos, sem trocar silenciosamente a equação." }
        ] },
      { toolId := some "serum-osmolality"
        claimIds := #["formula-2"]
        method := "Osmolalidade sérica calculada com sódio, glicemia e nitrogênio ureico; não é a osmolalidade medida por osmometria."
        population := "Avaliação bioquímica com essas três dosagens, incluindo apoio à avaliação de crises hiperglicêmicas em adultos."
        variant := "Fórmula convencional com BUN/2,8 e sódio medido, sem potássio; unidades diferentes exigem conversão externa corretamente identificada."
        calculation := "Osmolalidade total estimada = 2 × Na + glicemia/18 + BUN/2,8. Resultado em mOsm/kg, arredondado para uma casa decimal."
        thresholds := "Sem diagnóstico por faixa neste modo. O limiar >320 do algoritmo EHH pertence a outro instrumento e depende de critérios adicionais."
        interpretation := "Estimativa de concentração osmótica total calculável; a parcela nitrogenada é incluída aqui, ao contrário da osmolalidade efetiva."
        limitations := "BUN em mg/dL não é ureia total. Não inclui álcoois ou osmóis não medidos e não calcula gap osmolar. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Glicemia", unit := "mg/dL" },
          { label := "Nitrogênio ureico sanguíneo (BUN)", unit := "mg/dL", notes := some "Não inserir ureia total em seu lugar" }
        ]
        sources := #[
          { id := "consensus2024"
            reference := .publicContext "Umpierrez GE, et al. Hyperglycaemic crises in adults with diabetes: a consensus report. Diabetologia. 2024;67:1455–1479. DOI: 10.1007/s00125-024-06183-8." (some "https://link.springer.com/article/10.1007/s00125-024-06183-8")
            role := "definition"
            supports := #["method", "inputs", "calculation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Texto e figura 2 conferidos; a consulta não constitui revisão clínica do aplicativo." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Estrutura da osmolalidade total da figura 2 conferida com a implementação em unidades convencionais; isso não avalia sua precisão individual nem certifica o aplicativo." } },
      { toolId := some "effective-osmolality"
        claimIds := #["formula-2"]
        method := "Estimativa de tonicidade baseada em sódio e glicemia, sem a parcela de ureia/BUN."
        population := "Apoio bioquímico à avaliação de hiperglicemia; contexto da fonte é o adulto com possível crise hiperglicêmica."
        variant := "Tonicidade calculada com sódio medido; BUN é deliberadamente excluído."
        calculation := "Osmolalidade efetiva = 2 × Na + glicemia/18. Sódio em mEq/L e glicemia em mg/dL; resultado em mOsm/kg com uma casa decimal."
        thresholds := "Este modo entrega o número, sem confirmar EHH. O instrumento EHH internacional usa >300, enquanto o capítulo brasileiro consultado usa outra definição."
        interpretation := "Estima a parcela osmótica efetiva e não deve ser intercambiada com a fórmula total que inclui BUN."
        limitations := "Não inclui osmolalidade medida, osmóis exógenos ou decisão terapêutica. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Glicemia", unit := "mg/dL" }
        ]
        sources := #[
          { id := "consensus2024"
            reference := .publicContext "Umpierrez GE, et al. Hyperglycaemic crises in adults with diabetes: a consensus report. Diabetologia. 2024;67:1455–1479. DOI: 10.1007/s00125-024-06183-8." (some "https://link.springer.com/article/10.1007/s00125-024-06183-8")
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Texto e figura 2 conferidos; a consulta não constitui revisão clínica do aplicativo." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Fórmula efetiva da figura 2 corresponde à expressão e às unidades implementadas; critérios de crise são tratados separadamente." } },
      { toolId := some "anion-gap"
        claimIds := #["formula-2"]
        method := "Diferença entre sódio e a soma de cloreto com bicarbonato, sem potássio."
        population := "Apoio à avaliação de distúrbios ácido-base; a fonte de contexto descreve adultos com crises hiperglicêmicas."
        variant := "AG sem potássio e sem correção de albumina; não confundir com as variantes corrigida/delta."
        calculation := "AG = Na − (Cl + HCO₃), todos em mEq/L. O resultado é arredondado para uma casa decimal."
        thresholds := "AG >12 mEq/L aciona um aviso de elevação; exatamente 12 não aciona esse aviso. Não confirma CAD nem classifica sua gravidade. Referência laboratorial e albumina devem ser consideradas separadamente."
        interpretation := "O AG ajuda a reconhecer ânions não medidos; isoladamente não confirma, exclui ou demonstra resolução de CAD."
        limitations := "Albumina, método do laboratório e distúrbios mistos afetam a leitura. A correção por albumina é outro instrumento. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Cloreto", unit := "mEq/L" },
          { label := "Bicarbonato", unit := "mEq/L" }
        ]
        sources := #[
          { id := "consensus2024"
            reference := .publicContext "Umpierrez GE, et al. Hyperglycaemic crises in adults with diabetes: a consensus report. Diabetologia. 2024;67:1455–1479. DOI: 10.1007/s00125-024-06183-8." (some "https://link.springer.com/article/10.1007/s00125-024-06183-8")
            role := "definition"
            supports := #["method", "calculation", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Texto e figura 2 conferidos; a consulta não constitui revisão clínica do aplicativo." }
        ]
        correspondence :=
          { status := "matched"
            summary := "A expressão sem potássio e o papel de apoio conferem com a fonte; não é avaliação clínica independente do código." } },
      { toolId := some "corrected-anion-gap"
        claimIds := #["formula-2"]
        method := "AG sem potássio com ajuste da contribuição da albumina em relação a 4 g/dL."
        population := "Avaliação ácido-base com albumina medida; não há seleção de população validada nem avaliação da causa da alteração no formulário."
        variant := "Fator 2,5 por g/dL com referência fixa de albumina 4; não usa uma referência individual configurável."
        calculation := "AG corrigido = [Na − (Cl + HCO₃)] + 2,5 × (4 − albumina em g/dL). Resultado em mEq/L, uma casa decimal."
        thresholds := "O aviso de elevação usa AG corrigido >12 mEq/L; exatamente 12 não aciona esse aviso. O ajuste é aplicado também se albumina >4, reduzindo o AG calculado."
        interpretation := "Mostra o efeito da albumina sobre a estimativa do AG; use junto ao valor não corrigido e à referência local."
        limitations := "Não mede ânions não identificados e não substitui pH, cetonas ou contexto clínico. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Cloreto", unit := "mEq/L" },
          { label := "Bicarbonato", unit := "mEq/L" },
          { label := "Albumina", unit := "g/dL" }
        ]
        sources := #[
          figge1998PublicSource,
          { id := "consensus2024"
            reference := .publicContext "Umpierrez GE, et al. Hyperglycaemic crises in adults with diabetes: a consensus report. Diabetologia. 2024;67:1455–1479. DOI: 10.1007/s00125-024-06183-8." (some "https://link.springer.com/article/10.1007/s00125-024-06183-8")
            role := "definition"
            supports := #["method", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Texto e figura 2 conferidos; a consulta não constitui revisão clínica do aplicativo." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Fator e unidades conferidos no resumo de Figge e no código; população completa e todas as condições da derivação exigem leitura integral e revisão humana." }
        discrepancies := #[
          { claim := "Validade em toda a faixa de albumina permitida."
            observed := "O schema aceita albumina 0–8 g/dL e o ajuste é linear."
            sources := #["figge1998"]
            nature := "Faixa técnica do formulário não foi confirmada como domínio de validação clínica do estudo."
            humanDecision := "Conferir população e limites de uso, especialmente valores extremos." }
        ] },
      { toolId := some "delta-ratio"
        claimIds := #["formula-2"]
        method := "Razão entre o aumento do AG selecionado e a redução do bicarbonato em relação às referências fixas do aplicativo."
        population := "Apoio à investigação de acidose metabólica com AG elevado; não é classificador autônomo de distúrbios mistos."
        variant := "Referências fixas de AG 12 e HCO₃ 24 mEq/L; correção opcional de albumina pelo fator 2,5. O valor normal individual/laboratorial não pode ser configurado."
        calculation := "Delta ratio = (AG selecionado − 12)/(24 − HCO₃). AG selecionado é Na−Cl−HCO₃, acrescido de 2,5×(4−albumina) quando essa dosagem existe. Resultado adimensional com duas casas."
        thresholds := "Só calcula se HCO₃ <24 mEq/L e o AG selecionado >12 mEq/L. Se houver albumina, usa o AG corrigido; sem ela, usa o AG não corrigido. Não há faixas diagnósticas automáticas para o delta nesta versão."
        interpretation := "O aplicativo informa a razão e alerta que o diagnóstico exige avaliação de distúrbios concomitantes, sem aplicar faixas universais de interpretação."
        limitations := "Resultados ficam sensíveis às referências adotadas e ao denominador perto de zero. Os bloqueios não provam ausência de doença. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Cloreto", unit := "mEq/L" },
          { label := "Bicarbonato", unit := "mEq/L" },
          { label := "Albumina", unit := "g/dL", notes := some "Opcional; quando informada, seleciona AG corrigido para a razão" }
        ]
        sources := #[
          wrenn1990PublicSource,
          tsapenko2013PublicSource,
          figge1998PublicSource,
          { id := "paulson1993"
            reference := .publicContext "Paulson WD, Gadallah MF. Diagnosis of mixed acid-base disorders in diabetic ketoacidosis. Am J Med Sci. 1993;306:295–300. DOI: 10.1097/00000441-199311000-00004." (some "https://pubmed.ncbi.nlm.nih.gov/8238083/")
            role := "limitation"
            supports := #["method", "interpretation", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo do estudo original: limitações de faixas rígidas para delta ratio; não acrescenta essas faixas ao aplicativo." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Conceito de razão e cautela interpretativa conferidos; a combinação de referências fixas, albumina opcional e gates é descrita como variante da implementação." }
        discrepancies := #[
          { claim := "Reprodução integral da publicação original com referências fixas e correção opcional de albumina."
            observed := "O código fixa 12/24, aceita albumina opcional e exige AG elevado e bicarbonato baixo."
            sources := #["wrenn1990", "figge1998"]
            nature := "O conceito e a correção separada estão documentados; a combinação e todas as constantes não foram confirmadas no texto integral da derivação."
            humanDecision := "Conferir as referências adotadas pelo serviço e a adequação da variante antes de usá-la para classificar distúrbios mistos." }
        ] },
      { toolId := some "delta-gap"
        claimIds := #["formula-2"]
        method := "Diferença entre a elevação do AG selecionado e a queda de bicarbonato em relação às referências do aplicativo."
        population := "Avaliação complementar da acidose metabólica com AG elevado, depois de obter os eletrólitos necessários."
        variant := "Referências fixas de AG 12 e HCO₃ 24 mEq/L; correção opcional de albumina pelo fator 2,5. O valor normal individual/laboratorial não pode ser configurado."
        calculation := "Delta gap = (AG selecionado − 12) − (24 − HCO₃). Usa AG sem potássio, corrigido por albumina quando disponível. Resultado em mEq/L com uma casa decimal."
        thresholds := "Só calcula se HCO₃ <24 mEq/L e o AG selecionado >12 mEq/L. Se houver albumina, usa o AG corrigido; sem ela, usa o AG não corrigido. Não há faixas diagnósticas automáticas para o delta nesta versão."
        interpretation := "Exibe uma diferença, não uma razão. Não aplica automaticamente os limites interpretativos discutidos na publicação original."
        limitations := "A referência basal do paciente e do laboratório pode diferir das constantes 12/24; não é diagnóstico ácido-base completo. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Cloreto", unit := "mEq/L" },
          { label := "Bicarbonato", unit := "mEq/L" },
          { label := "Albumina", unit := "g/dL", notes := some "Opcional; faz o cálculo usar AG corrigido" }
        ]
        sources := #[
          wrenn1990PublicSource,
          tsapenko2013PublicSource,
          figge1998PublicSource
        ]
        correspondence :=
          { status := "partial"
            summary := "Subtração das duas variações corresponde ao conceito original; a publicação de Tsapenko documenta as bases 12/24, e a albumina opcional é uma escolha desta implementação." }
        discrepancies := #[
          { claim := "Reprodução integral da publicação original com referências fixas e correção opcional de albumina."
            observed := "O código fixa 12/24, aceita albumina opcional e exige AG elevado e bicarbonato baixo."
            sources := #["wrenn1990", "figge1998"]
            nature := "O conceito e a correção separada estão documentados; a combinação e todas as constantes não foram confirmadas no texto integral da derivação."
            humanDecision := "Conferir as referências adotadas pelo serviço e a adequação da variante antes de usá-la para classificar distúrbios mistos." }
        ] },
      { toolId := some "corrected-calcium"
        claimIds := #["corrected-calcium"]
        method := "Estimativa de cálcio total ajustado à albumina pelo coeficiente convencional 0,8; não estima diretamente cálcio ionizado."
        population := "Dosagens de cálcio total e albumina nas unidades indicadas. A implementação não estabelece uma população em que o valor corrigido possa substituir a medida ionizada."
        variant := "Fórmula simplificada/modificada de Payne (coeficiente 0,8), distinta da expressão original de 1973 com coeficiente 1 nas mesmas unidades."
        calculation := "Cálcio ajustado = cálcio total + 0,8 × (4 − albumina em g/dL). Resultado em mg/dL arredondado para uma casa decimal."
        thresholds := "Não há diagnóstico por faixa ou recomendação de reposição neste modo. O ajuste linear também reduz o valor se albumina >4."
        interpretation := "Número estimado acompanhado de alerta de limitação; um resultado aparentemente normal não garante cálcio ionizado normal."
        limitations := "Desempenho depende do contexto e a concordância com cálcio ionizado pode ser inadequada, especialmente na hipoalbuminemia. Não substitui a dosagem ionizada. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Cálcio total", unit := "mg/dL" },
          { label := "Albumina", unit := "g/dL" }
        ]
        sources := #[
          { id := "payne1973"
            reference := .publicContext "Payne RB, Little AJ, Williams RB, Milner JR. Interpretation of serum calcium in patients with abnormal serum proteins. Br Med J. 1973;4:643–646. DOI: 10.1136/bmj.4.5893.643." (some "https://pubmed.ncbi.nlm.nih.gov/4758544/")
            role := "definition"
            supports := #["method", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original e sua equação conferidos; não é a mesma variante do código." },
          { id := "calcium2025"
            reference := .publicContext "Use of Albumin-Adjusted Calcium Measurements in Clinical Practice. JAMA Netw Open. 2025. DOI: 10.1001/jamanetworkopen.2024.55251." (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC11751745/")
            role := "limitation"
            supports := #["calculation", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Texto do estudo distingue fórmula original e simplificada e discute discordância com cálcio ionizado." }
        ]
        correspondence :=
          { status := "partial"
            summary := "O coeficiente 0,8 corresponde dimensionalmente à fórmula simplificada descrita no estudo de 2025, não ao original de Payne. Não há validação clínica desta interface." }
        discrepancies := #[
          { claim := "Atribuição como reprodução da fórmula original de Payne de 1973."
            observed := "Código usa 0,8; o resumo original usa 1 para o déficit de albumina em g/dL."
            sources := #["payne1973", "calcium2025"]
            nature := "Modificação identificada; não autoriza trocar o coeficiente nem concluir superioridade clínica."
            humanDecision := "Rever a indicação de manter a estimativa, a atribuição da variante e os cenários em que a medida ionizada é necessária." }
        ] },
      { toolId := some "free-water-deficit"
        claimIds := #["formula-2", "partial-water-target"]
        method := "Estimativa estática do déficit de água livre usando água corporal total presumida e um alvo de sódio escolhido pelo usuário."
        population := "Adultos com hipernatremia (Na >145 mEq/L). O alvo deve ser de pelo menos 140 mEq/L e inferior ao sódio medido."
        variant := "A estimativa original usa Na alvo de 140 e desconta cinco pontos percentuais da fração corporal conforme o sexo em pessoas idosas. O aplicativo também permite alvos parciais superiores a 140."
        calculation := "Déficit em L = peso × fator de água corporal × (Na medido/Na alvo − 1). Resultado mostrado com uma casa decimal."
        thresholds := "Aplicável em adultos com sódio >145 mEq/L. Para déficit total, o alvo é 140. Um alvo de 140–150, inferior ao sódio medido, permite estimar um déficit parcial."
        interpretation := "Estima um componente do déficit, sem definir quanto, como ou com que velocidade administrar líquidos."
        limitations := "Ignora perdas em curso, reposição já recebida, balanço de eletrólitos, água metabólica e mudanças clínicas. Peso e fração corporal são aproximações."
        inputs := #[
          { label := "Confirmação de população adulta", unit := "Sim/Não explícito", notes := some "Não é inferida de outros exames" },
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Peso", unit := "kg" },
          { label := "Perfil de água corporal", unit := "adulto masculino 0,60; adulto feminino 0,50; homem idoso 0,55; mulher idosa 0,45" },
          { label := "Sódio-alvo informado", unit := "mEq/L", notes := some "Não é escolhido ou recomendado pelo programa" }
        ]
        sources := #[
          { id := "yun2023"
            reference := .evidence "yun" (some "Yun G, Baek SH, Kim S. Evaluation and management of hypernatremia in adults: clinical perspectives. Korean J Intern Med. 2023;38:290–302. DOI: 10.3904/kjim.2022.346.") none
            role := "context"
            supports := #["method", "population", "calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Revisão clínica; equações 1, 2 e 5 e discussão da água corporal conferidas. Não é estudo de derivação." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Equação 5 e frações de água corporal conferidas. A seleção de alvo parcial superior a 140 é uma extensão do aplicativo." }
        discrepancies := #[
          { claim := "Correspondência de todos os perfis de água corporal, alvos e critérios de aplicabilidade à equação de referência."
            observed := "A equação publicada usa 140 mEq/L. O aplicativo também estima o volume até um alvo intermediário superior a 140, escolhido por quem o utiliza."
            sources := #["yun2023"]
            nature := "Extensão do alvo para cálculo de um déficit parcial."
            humanDecision := "Confirmar o alvo individual e as perdas em curso antes de usar a estimativa." }
        ] },
      { toolId := some "fena"
        claimIds := #["formula-2"]
        method := "Fração de excreção de sódio calculada pela razão de depurações de sódio e creatinina."
        population := "Amostras séricas e urinárias pareadas na avaliação de disfunção renal. A interpretação clássica foi estudada em populações selecionadas de lesão renal aguda, não em toda etiologia ou contexto."
        variant := "FENa convencional em porcentagem; não incorpora uso de diurético ou DRC como ajustes matemáticos."
        calculation := "FENa (%) = 100 × (Na urinário × creatinina sérica)/(Na sérico × creatinina urinária). Resultado com duas casas; rótulos usam o valor não arredondado."
        thresholds := "O texto do aplicativo distingue <1%, 1–2% e >2%; exatamente 1 e 2 permanecem intermediários. Essas faixas não encerram diagnóstico etiológico."
        interpretation := "O resultado é apresentado como apoio fisiológico, não como confirmação de pré-renal ou lesão tubular."
        limitations := "Diuréticos, doença renal crônica e outros contextos comprometem a especificidade. A amostra isolada não substitui avaliação de volume e evolução clínica. Os limites numéricos de entrada do schema são proteções da implementação, não intervalos laboratoriais normais nem comprovação de validação em toda essa faixa."
        inputs := #[
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Creatinina sérica", unit := "mg/dL" },
          { label := "Sódio urinário", unit := "mEq/L" },
          { label := "Creatinina urinária", unit := "mg/dL" }
        ]
        sources := #[
          aacc2021PublicSource,
          { id := "espinel1976"
            reference := .evidence "reference-6" (some "Espinel CH. The FENa test. Use in the differential diagnosis of acute renal failure. JAMA. 1976;236:579–581. DOI: 10.1001/jama.1976.03270060029022.") (some "https://pubmed.ncbi.nlm.nih.gov/947239/")
            role := "definition"
            supports := #["method", "population"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo do estudo em insuficiência renal aguda oligúrica conferido; texto integral não inspecionado." },
          { id := "fena2022"
            reference := .publicContext "Abdelhafez MO, et al. Diagnostic Performance of Fractional Excretion of Sodium for the Differential Diagnosis of Acute Kidney Injury: A Systematic Review and Meta-Analysis. Clin J Am Soc Nephrol. 2022. DOI: 10.2215/CJN.14561121." (some "https://pubmed.ncbi.nlm.nih.gov/35545442/")
            role := "limitation"
            supports := #["thresholds", "interpretation", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo da metanálise conferido, incluindo limiar 1% e limitações com DRC/diuréticos." }
        ]
        correspondence :=
          { status := "partial"
            summary := "A orientação da AACC apresenta a equação e os cortes de 1% e 2%. A utilidade para diferenciar etiologias depende da população." }
        discrepancies := #[
          { claim := "Validação da faixa >2% e da classificação intermediária para qualquer paciente."
            observed := "Há textos distintos para <1, 1–2 e >2 sem ajustes por diurético ou DRC."
            sources := #["espinel1976", "fena2022"]
            nature := "Os limiares são descritos pela AACC e têm limitações na população com DRC ou em uso de diuréticos."
            humanDecision := "Conferir a interpretação por população e as faixas usadas no serviço, preservando a natureza de apoio do resultado." }
        ] },
      { toolId := some "feurea"
        claimIds := #["formula-2"]
        method := "Fração de excreção de ureia por comparação com a depuração de creatinina em amostras pareadas."
        population := "Avaliação de lesão renal aguda com ureia sérica/urinária e creatinina sérica/urinária; o resultado não determina etiologia de forma isolada."
        variant := "Fração convencional por ureia; estudos também a denominam FEUN quando usam nitrogênio ureico. A razão cancela o fator apenas se ambas as dosagens seguirem a mesma convenção."
        calculation := "FEUrea (%) = 100 × (ureia urinária × creatinina sérica)/(ureia sérica × creatinina urinária). Ureia sérica precisa ser >0. Exibição com uma casa decimal; interpretação usa valor bruto."
        thresholds := "Código distingue apenas <35% de ≥35%. Exatamente 35 pertence ao segundo grupo. Não há limiar adicional em 50% nesta implementação."
        interpretation := "Valores baixos são descritos como compatíveis com maior reabsorção de ureia; valores altos não confirmam lesão tubular. Não é substituto garantidamente superior à FENa com diuréticos."
        limitations := "Ureia/BUN precisam manter a mesma base analítica entre plasma e urina. Sepse, diuréticos e outros fatores podem modificar o desempenho. O estudo de definição e a metanálise não validam universalmente o resultado."
        inputs := #[
          { label := "Ureia sérica", unit := "mg/dL", notes := some "Usar a mesma convenção analítica da dosagem urinária; não misturar ureia com BUN" },
          { label := "Creatinina sérica", unit := "mg/dL" },
          { label := "Ureia urinária", unit := "mg/dL" },
          { label := "Creatinina urinária", unit := "mg/dL" }
        ]
        sources := #[
          aacc2021PublicSource,
          { id := "carvounis2002"
            reference := .evidence "reference-7" (some "Carvounis CP, Nisar S, Guro-Razuman S. Significance of the fractional excretion of urea in the differential diagnosis of acute renal failure. Kidney Int. 2002;62:2223–2229. DOI: 10.1046/j.1523-1755.2002.00683.x.") (some "https://pubmed.ncbi.nlm.nih.gov/12427149/")
            role := "definition"
            supports := #["method", "population", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo consultado; usa <35 nos resultados e ≤35 na conclusão. O limite exato exige conferência integral." },
          { id := "feurea2024"
            reference := .publicContext "Abdelhafez MO, et al. Utility of fractional excretion of urea in acute kidney injury with comparison to fractional excretion of sodium: A systematic review and meta-analysis. Am J Med Sci. 2024;368:224–234. DOI: 10.1016/j.amjms.2024.04.021." (some "https://pubmed.ncbi.nlm.nih.gov/38768779/")
            role := "limitation"
            supports := #["interpretation", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo conferido; acurácia limitada e ausência de superioridade global frente à FENa." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Fórmula e semântica do código explicitadas; a classificação do valor exatamente 35 exige conferência integral do original, cujo resumo usa fronteiras diferentes entre resultados e conclusão." }
        discrepancies := #[
          { claim := "Equivalência da classificação do valor exatamente 35% à derivação."
            observed := "O código usa <35 e ≥35; o segundo texto não exclui componente hemodinâmico nem confirma lesão intrínseca."
            sources := #["carvounis2002", "feurea2024"]
            nature := "Ambiguidade do resumo original no limite 35, entre resultados e conclusão."
            humanDecision := "Ler a metodologia original e decidir a classificação desse limite antes de alterar qualquer threshold clínico." }
        ] },
      { toolId := some "dka-2024"
        claimIds := #["domain-1", "ketone-measurement"]
        method := "Avalia separadamente os três domínios do consenso internacional 2024 para CAD em adultos, preservando estados desconhecidos."
        population := "Adulto explicitamente confirmado. Não aplica critérios pediátricos, não gradua a gravidade e não prescreve tratamento."
        variant := "Consenso internacional 2024, sem importar automaticamente a regra brasileira ou misturar critérios de gravidade. A população adulta exige confirmação explícita; dados parciais usam lógica de três estados."
        calculation := "Domínio glicêmico: glicemia ≥200 OU diabetes prévio. Cetose: beta-hidroxibutirato ≥3 mmol/L, com cetonúria moderada/grande (≥2+) como alternativa se a medida sanguínea estiver ausente. Acidose: pH <7,3 OU bicarbonato <18. Os três domínios devem ser positivos; não há soma numérica de pontos."
        thresholds := "Estados: critérios preenchidos, não preenchidos, incompletos ou população não aplicável. Um domínio falso pode decidir não preenchimento mesmo com outros dados ausentes. Se a ausência ainda puder mudar o resultado, permanece incompleto; campos vazios não viram negativos."
        interpretation := "Compatibilidade com os critérios internacionais selecionados, não diagnóstico isolado nem autorização para descartar uma emergência. A página identifica expressamente o consenso usado."
        limitations := "Há divergência com o capítulo SBD consultado, que usa bicarbonato <15. O aplicativo sinaliza discordância entre sangue e urina e usa a medição sanguínea para o critério. Não inclui decisão de insulinoterapia, volume ou resolução."
        inputs := #[
          { label := "Confirmação de população adulta", unit := "Sim/Não explícito", notes := some "Não é inferida de outros exames" },
          { label := "Glicemia", unit := "mg/dL", notes := some "Pode ser substituída, para o domínio glicêmico, por diabetes prévio explicitamente confirmado" },
          { label := "Diabetes conhecido", unit := "Sim/Não explícito" },
          { label := "Beta-hidroxibutirato", unit := "mmol/L", notes := some "Ausência de valor não significa teste negativo" },
          { label := "Cetonúria", unit := "negativa, traços, pequena/1+, moderada/2+ ou grande/3+", notes := some "Resposta explícita; não é concentração sanguínea" },
          { label := "pH", unit := "sem unidade" },
          { label := "Bicarbonato", unit := "mEq/L" }
        ]
        sources := #[
          consensus2024PublicSource,
          { id := "sbdCad"
            reference := .publicContext "Sociedade Brasileira de Diabetes. Diagnóstico e tratamento da cetoacidose diabética. Capítulo revisto em 2023, consultado na edição online 2026. DOI: 10.29327/5238993.2023-6." (some "https://diretriz.diabetes.org.br/diagnostico-e-tratamento-da-cetoacidose-diabetica/")
            role := "context"
            supports := #["thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Quadro diagnóstico e R1/R4 conferidos; edição do site não é data de revisão do aplicativo." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Três domínios, valores e operadores internacionais conferidos visualmente na figura 2 do consenso e no avaliador Lean. A diferença em relação à SBD está discriminada; falta revisão clínica humana." }
        discrepancies := #[
          { claim := "Intercambialidade com os critérios do capítulo SBD."
            observed := "Usa bicarbonato <18 e glicemia ≥200 OU diabetes prévio; não troca para os critérios do capítulo brasileiro."
            sources := #["consensus2024", "sbdCad"]
            nature := "Diretrizes com definições não idênticas; o instrumento internacional é identificado, não universal."
            humanDecision := "Definir qual referência rege o uso institucional, sem mesclar limiares ou modificar código nesta etapa." }
        ] },
      { toolId := some "hhs-2024"
        claimIds := #["domain-1", "ketone-measurement"]
        method := "Verifica os quatro domínios do consenso internacional 2024 para EHH em adultos, sem somar um escore."
        population := "Somente adulto confirmado; resultados laboratoriais ausentes permanecem desconhecidos. Não é algoritmo pediátrico nem de escolha de tratamento."
        variant := "EHH do consenso internacional 2024, com duas vias de osmolalidade e regra explícita para dados parciais. A unidade nitrogenada é BUN em mg/dL."
        calculation := "Glicemia ≥600; osmolalidade efetiva 2×Na+glicemia/18 >300 OU total acrescida de BUN/2,8 >320; beta-hidroxibutirato <3 mmol/L ou, na ausência dessa medição, cetonúria abaixo de moderada. pH ≥7,3 e bicarbonato ≥15. Os quatro domínios precisam ser verdadeiros."
        thresholds := "Todos os domínios precisam ser verdadeiros. Um falso define critérios não preenchidos; dados ausentes que ainda possam mudar o resultado geram incompleto. População não adulta é não aplicável. Não há avaliação de resolução ou gravidade."
        interpretation := "O resultado sinaliza possível sobreposição com CAD quando hiperglicemia e hiperosmolalidade coexistem com cetose significativa."
        limitations := "O capítulo SBD consultado usa osmolalidade efetiva >320 e outros limites estritos; não é intercambiável com este algoritmo. O aplicativo sinaliza resultados discordantes de cetonas e usa a medição sanguínea para o critério. A avaliação da gravidade e da resolução exige contexto clínico."
        inputs := #[
          { label := "Confirmação de população adulta", unit := "Sim/Não explícito", notes := some "Não é inferida de outros exames" },
          { label := "Sódio medido", unit := "mEq/L" },
          { label := "Glicemia", unit := "mg/dL" },
          { label := "Nitrogênio ureico sanguíneo (BUN)", unit := "mg/dL", notes := some "Opcional para a via de osmolalidade total; não inserir ureia total" },
          { label := "Beta-hidroxibutirato", unit := "mmol/L", notes := some "Ausência de valor não significa teste negativo" },
          { label := "Cetonúria", unit := "negativa, traços, pequena/1+, moderada/2+ ou grande/3+", notes := some "Resposta explícita; não é concentração sanguínea" },
          { label := "pH", unit := "sem unidade" },
          { label := "Bicarbonato", unit := "mEq/L" }
        ]
        sources := #[
          consensus2024PublicSource,
          { id := "sbdHhs"
            reference := .publicContext "Sociedade Brasileira de Diabetes. Manejo da síndrome hiperglicêmica hiperosmolar não cetótica (SHHNC). Capítulo 2025, consultado na edição online 2026. DOI: 10.29327/5660187.2025-5." (some "https://diretriz.diabetes.org.br/manejo-da-sindrome-hiperglicemica-hiperosmolar-nao-cetotica-shhnc/")
            role := "context"
            supports := #["thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Quadro 1 conferido diretamente no capítulo oficial; não substitui o consenso escolhido no código." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os quatro domínios seguem a figura 2. A escolha da medida sanguínea quando disponível segue a seção de critérios diagnósticos. A diferença em relação ao capítulo SBD permanece explícita." }
        discrepancies := #[
          { claim := "Mesma definição do capítulo brasileiro de SHHNC."
            observed := "Osmolalidade efetiva >300 ou total >320, glicemia ≥600, pH ≥7,3 e bicarbonato ≥15."
            sources := #["consensus2024", "sbdHhs"]
            nature := "O capítulo SBD usa efetiva >320 e fronteiras estritas diferentes; fontes não intercambiáveis."
            humanDecision := "Escolher a referência institucional e revisar as discordâncias, preservando a identificação da versão." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Ácido-base e eletrólitos"
    category := "renal-electrolytes-acid-base"
    description := "Estimativas de sódio, osmolalidade, ânion gap, excreção fracionada e critérios de CAD/EHH"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Katz MA. Hyperglycemia-induced hyponatremia. https://pubmed.ncbi.nlm.nih.gov/4763428/",
      "Hillier TA, et al. Hyponatremia: evaluating the correction factor for hyperglycemia. https://pubmed.ncbi.nlm.nih.gov/10225241/",
      "Figge J, et al. Anion gap and hypoalbuminemia. https://pubmed.ncbi.nlm.nih.gov/9824071/",
      "Wrenn K. The delta (delta) gap. https://pubmed.ncbi.nlm.nih.gov/2240729/",
      "Adrogué HJ, Madias NE. Hypernatremia. https://doi.org/10.1056/NEJM200005183422006",
      "Espinel CH. The FENa test. https://doi.org/10.1001/jama.1976.03270060029022",
      "Carvounis CP, et al. Significance of the fractional excretion of urea. https://doi.org/10.1046/j.1523-1755.2002.00683.x",
      "Umpierrez GE, et al. Hyperglycemic Crises in Adults With Diabetes, figure 2. https://doi.org/10.2337/dci24-0032",
      "ADA. Standards of Care in Diabetes 2026, table 16.1. https://doi.org/10.2337/dc26-S016",
      "Yun G, Baek SH, Kim S. Evaluation and management of hypernatremia in adults. Korean J Intern Med. 2023;38:290–302.",
      "Tsapenko MV. Modified Delta Gap Equation for Quick Evaluation of Mixed Metabolic Acid-Base Disorders. Oman Med J. 2013;28:73–74. DOI: 10.5001/omj.2013.18.",
      "El-Khoury JM, et al. AACC Guidance Document on Laboratory Investigation of Acute Kidney Injury. J Appl Lab Med. 2021;6:1316–1337.",
      "Desgagnés N, et al. Use of Albumin-Adjusted Calcium Measurements in Clinical Practice. JAMA Netw Open. 2025;8:e2455251.",
      "Carroll B, et al. Pseudohypocalcemia in Cancer Patients. Clin Chem. 2017;63:1302–1304."
    ]
    inputSchemaJson := .obj #[("oneOf", .arr (modes.map Mode.inputSchema))]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("mode", Schema.stringEnum (modes.map Mode.key)),
      ("calculation", nullable (Schema.object #[("label", Schema.string), ("value", Schema.number), ("unit", Schema.string)])),
      ("rawValue", nullable Schema.number), ("crisis", nullable crisisSchema)
    ] (.obj #[("type", .arr #[.str "number", .str "string"])])
    evaluate := evaluateJson }

end MedCalc.Calculators.AcidBaseElectrolytes
