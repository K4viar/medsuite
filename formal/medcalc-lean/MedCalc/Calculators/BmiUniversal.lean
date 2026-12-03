module

public import MedCalc.Types
public import MedCalc.Math
public import MedCalc.Calculators.BmiUniversalData
import MedCalc.FloatDecimal
import MedCalc.NormalDistribution
import Std.Time.Date.PlainDate

public section

namespace MedCalc.Calculators.BmiUniversal

open MedCalc.Json MedCalc.Types MedCalc.Math MedCalc.FloatDecimal MedCalc.NormalDistribution
open MedCalc.Calculators.BmiUniversalData

def calculatorId := "bmi-universal"
def clinicalVersion := "2.4.0"

inductive Sex where
  | male | female
  deriving DecidableEq

def Sex.key : Sex → String
  | .male => "M"
  | .female => "F"

inductive Population where
  | standard | down | turner | achondroplasia | preterm | williamsBeuren
  deriving DecidableEq

def Population.key : Population → String
  | .standard => "standard"
  | .down => "down-syndrome"
  | .turner => "turner-syndrome"
  | .achondroplasia => "achondroplasia"
  | .preterm => "preterm"
  | .williamsBeuren => "williams-beuren"

def Population.sourcePending : Population → Option String
  | .standard | .down => none
  | .turner => some "Curvas para síndrome de Turner aguardam reconciliação com tabelas primárias antes de liberar percentil ou classificação."
  | .achondroplasia => some "Curvas para acondroplasia aguardam reconciliação com tabelas primárias antes de liberar percentil ou classificação."
  | .preterm => some "As curvas de prematuridade aguardam reconciliação dos dados de Fenton 2013 autorizados para distribuição. Para peso, comprimento e perímetro cefálico, consulte a ferramenta oficial INTERGROWTH-21st com a idade pós-menstrual em semanas e dias."
  | .williamsBeuren => some "Curvas para síndrome de Williams-Beuren aguardam reconciliação com tabelas primárias antes de liberar percentil ou classificação."

inductive Measure where
  | bmi | height | weight | head | length
  deriving DecidableEq

def Measure.key : Measure → String
  | .bmi => "bmi"
  | .height => "height"
  | .weight => "weight"
  | .head => "headCircumference"
  | .length => "length"

inductive Reference where
  | who | cdc | zemel
  deriving DecidableEq

def Reference.label : Reference → String
  | .who => "WHO"
  | .cdc => "CDC"
  | .zemel => "Down Syndrome Growth Charts (Zemel 2015)"

def cdcStartMonths : Nat := 24
def adultStartMonths : Nat := 240
def maxStandardHeadMonths : Nat := 60
def maxDownMonths : Nat := 240
def maxEvaluationAgeMonths : Nat := 1560

def isPediatric (population : Population) (ageMonths : Nat) : Bool :=
  if population = .standard then ageMonths < adultStartMonths else ageMonths ≤ maxDownMonths

def hasHeadReference (population : Population) (ageMonths : Nat) : Bool :=
  match population with
  | .standard => ageMonths ≤ maxStandardHeadMonths
  | .down => 1 ≤ ageMonths && ageMonths ≤ maxDownMonths
  | _ => false

def downBeyondRange :=
  "A curva CDC/Zemel para síndrome de Down termina em 240 meses; não foi aplicada classificação adulta padrão."

def lengthOutsideReference :=
  "Comprimento deitado: a curva WHO nesta calculadora é disponibilizada para a população padrão de 0–23 meses. A partir de 24 meses, use altura em pé quando aplicável."

def clinicalReference (population : Population) (measure : Measure) (age : Nat) :
    Except String (Option Reference) :=
  match population.sourcePending with
  | some reason => .error reason
  | none =>
    if population = .down ∧ age > maxDownMonths then .error downBeyondRange
    else if measure = .length then
      if population = .standard ∧ age < cdcStartMonths then .ok (some .who)
      else .error lengthOutsideReference
    else if !isPediatric population age then .ok none
    else if measure = .head ∧ !hasHeadReference population age then
      .error (if population = .standard then "Perímetro cefálico: idade máxima de 60 meses"
        else "Perímetro cefálico (Down): idade deve estar entre 1-240 meses")
    else if population = .down then
      if measure = .bmi ∧ age < cdcStartMonths then .error "Down Syndrome BMI: idade deve estar entre 24-240 meses"
      else if measure = .height ∧ age = 0 then .error "Down Syndrome height: idade deve estar entre 1-240 meses"
      else .ok (some .zemel)
    else if measure = .head ∨ age < cdcStartMonths then .ok (some .who)
    else .ok (some .cdc)

structure LmsTable where
  rows : Array LmsRow
  digits : Nat

def referenceTable (reference : Reference) (measure : Measure) (sex : Sex) : Option LmsTable :=
  let choose (male female : Array LmsRow) := if sex = .male then male else female
  match reference, measure with
  | .who, .bmi => some ⟨choose whoBoysBMIForAge whoGirlsBMIForAge, whoDigits⟩
  | .who, .height | .who, .length =>
    some ⟨choose whoBoysHeightForAge0to60 whoGirlsHeightForAge0to60, whoDigits⟩
  | .who, .weight => some ⟨choose whoBoysWeightForAge0to60 whoGirlsWeightForAge0to60, whoDigits⟩
  | .who, .head => some ⟨choose whoBoysHeadCircumferenceForAge whoGirlsHeadCircumferenceForAge, whoDigits⟩
  | .cdc, .bmi => some ⟨choose cdcBoysBMIForAge cdcGirlsBMIForAge, cdcDigits⟩
  | .cdc, .height => some ⟨choose cdcBoysStatureForAge cdcGirlsStatureForAge, cdcDigits⟩
  | .cdc, .weight => some ⟨choose cdcBoysWeightForAge cdcGirlsWeightForAge, cdcDigits⟩
  | .zemel, .bmi => some ⟨choose downSyndromeBoysBMIForAgeCDC downSyndromeGirlsBMIForAgeCDC, downSyndromeDigits⟩
  | .zemel, .height =>
    some ⟨choose downSyndromeBoysHeightForAgeCDC downSyndromeGirlsHeightForAgeCDC, downSyndromeDigits⟩
  | .zemel, .weight =>
    some ⟨choose downSyndromeBoysWeightForAgeCDC downSyndromeGirlsWeightForAgeCDC, downSyndromeDigits⟩
  | .zemel, .head =>
    some ⟨choose downSyndromeBoysHeadCircumferenceCDC downSyndromeGirlsHeadCircumferenceCDC, downSyndromeDigits⟩
  | _, _ => none

private def lowerBound (rows : Array LmsRow) (ageTwice : Nat) (lo hi : Nat) : Nat → Nat
  | 0 => lo
  | fuel + 1 =>
    if lo < hi then
      let mid := (lo + hi) / 2
      match rows[mid]? with
      | some row =>
        if row.ageTwice < ageTwice then lowerBound rows ageTwice (mid + 1) hi fuel
        else lowerBound rows ageTwice lo mid fuel
      | none => lo
    else lo

def bracket (rows : Array LmsRow) (ageTwice : Nat) : Option (LmsRow × LmsRow) := do
  let index := lowerBound rows ageTwice 0 rows.size rows.size
  let hi ← rows[index]?
  if hi.ageTwice = ageTwice then return (hi, hi)
  if index = 0 then none else
    return (← rows[index - 1]?, hi)

structure Lms where
  l : Float
  m : Float
  s : Float

private def interpolate (table : LmsTable) (ageMonths : Nat) : Option Lms := do
  let age := ageMonths * 2
  let (lo, hi) ← bracket table.rows age
  let fraction := if hi.ageTwice = lo.ageTwice then 0 else
    (age - lo.ageTwice).toFloat / (hi.ageTwice - lo.ageTwice).toFloat
  let blend (a b : Int) :=
    let lower := (JsonNum.ofScaled a table.digits).toFloat
    let upper := (JsonNum.ofScaled b table.digits).toFloat
    lower + fraction * (upper - lower)
  return ⟨blend lo.l hi.l, blend lo.m hi.m, blend lo.s hi.s⟩

def Lms.zScore (parameters : Lms) (value : Float) : Float :=
  let ratio := value / parameters.m
  if parameters.l == 0 then ratio.log / parameters.s
  else (ratio.pow parameters.l - 1) / (parameters.l * parameters.s)

def Lms.valueAt (parameters : Lms) (z : Float) : Float :=
  if parameters.l == 0 then parameters.m * (parameters.s * z).exp
  else parameters.m * (1 + parameters.l * parameters.s * z).pow (1 / parameters.l)

def growthZScore (lms : Lms) (reference : Reference) (measure : Measure) (value : Float) : Float :=
  let z := lms.zScore value
  if reference = .who && (measure = .bmi || measure = .weight) then
    if z > 3 then
      let third := lms.valueAt 3
      3 + (value - third) / (third - lms.valueAt 2)
    else if z < -3 then
      let third := lms.valueAt (-3)
      (-3 : Float) + (value - third) / (lms.valueAt (-2) - third)
    else z
  else z

inductive Status where
  | severeUnderweight | underweight | normal | overweight | obese | unknown
  deriving DecidableEq

def Status.key : Status → String
  | .severeUnderweight => "severe_underweight"
  | .underweight => "underweight"
  | .normal => "normal"
  | .overweight => "overweight"
  | .obese => "obese"
  | .unknown => "unknown"

def Status.severity : Status → Severity
  | .normal => .low
  | .underweight | .overweight => .moderate
  | .severeUnderweight | .obese => .high
  | .unknown => .none

structure Classification where
  status : Status
  label : String

def Classification.toJson (classification : Classification) : Value :=
  .obj #[("status", .str classification.status.key), ("label", .str classification.label)]

def bmiClassification : Status → Classification
  | .underweight => ⟨.underweight, "Abaixo do peso"⟩
  | .normal => ⟨.normal, "Peso normal"⟩
  | .overweight => ⟨.overweight, "Sobrepeso"⟩
  | .obese => ⟨.obese, "Obesidade"⟩
  | _ => ⟨.unknown, "Não classificável"⟩

inductive AdultReference where
  | cdc | sisvanOlder | prepregnancy
  deriving DecidableEq

def AdultReference.source : AdultReference → String
  | .cdc => "CDC, IMC adulto"
  | .sisvanOlder => "Ministério da Saúde/SISVAN, pessoas de 60 anos ou mais"
  | .prepregnancy => "Ministério da Saúde/SISVAN, IMC pré-gestacional"

def classifyAdultBmi (bmi : ExactRat) (reference : AdultReference := .cdc) : Classification :=
  if reference = .sisvanOlder then
    if bmi.le (.ofNat 22) then ⟨.underweight, "Baixo peso"⟩
    else if bmi.lt (.ofNat 27) then ⟨.normal, "Eutrofia"⟩ else ⟨.overweight, "Sobrepeso"⟩
  else bmiClassification (if bmi.lt ((ExactRat.ofNat 37).divPosNat 2 (by decide)) then .underweight
    else if bmi.lt (.ofNat 25) then .normal else if bmi.lt (.ofNat 30) then .overweight else .obese)

def classifyCdcBmi (percentile : Float) : Classification :=
  bmiClassification (if percentile < 5 then .underweight
    else if percentile < 85 then .normal else if percentile < 95 then .overweight else .obese)

def classifyGrowth (population : Population) (measure : Measure) (age : Nat) (p : Float) : Classification :=
  if population ≠ .standard then ⟨.unknown, "Percentil em curva específica"⟩ else
  match measure with
  | .bmi => if age < cdcStartMonths then ⟨.unknown, "Percentil de IMC sem categoria CDC"⟩ else classifyCdcBmi p
  | .height | .length | .weight | .head => ⟨.unknown, "Percentil da medida para idade e sexo"⟩

structure EvaluationInput where
  sex : Sex
  population : Population
  ageMonths : Nat
  measurement : Measure
  weightKg : Option Float
  heightCm : Option Float
  headCircumferenceCm : Option Float
  adultReference : AdultReference
  ageKnown : Bool
  exactBmi : Option ExactRat

private def EvaluationInput.bmi (input : EvaluationInput) : Option Float := do
  let weight ← input.weightKg
  let height ← input.heightCm
  let meters := height / 100
  return weight / (meters * meters)

private def EvaluationInput.measurementValue (input : EvaluationInput) (bmi : Option Float) : Option Float :=
  match input.measurement with
  | .bmi => bmi
  | .height | .length => input.heightCm
  | .weight => input.weightKg
  | .head => input.headCircumferenceCm

structure EstimatedGrowth where
  zScore : Float
  percentile : Float
  reference : Reference

private def floatJson (value : Float) : Value := .num (toJsonNum value)
private def optionalFloatJson (value : Option Float) : Value := (value.map floatJson).getD .null

private def growthJson (input : EvaluationInput) (value : Float) (growth : Except String EstimatedGrowth) : Value :=
  let base := #[
    ("value", floatJson value), ("measurementType", .str input.measurement.key),
    ("population", .str input.population.key)]
  match growth with
  | .ok estimate => .obj (base ++ #[
      ("isValid", .bool true), ("zScore", floatJson estimate.zScore), ("percentile", floatJson estimate.percentile),
      ("dataSource", .str estimate.reference.label)])
  | .error reason => .obj (base ++ #[
      ("isValid", .bool false), ("zScore", .null), ("percentile", .null), ("errorMessage", .str reason)])

private def interpretation (input : EvaluationInput) (classification : Option Classification)
    (growth : Option (Except String EstimatedGrowth)) : ClinicalInterpretation := Id.run do
  if let some (.error reason) := growth then
    return {
      severity := .moderate
      summary := reason
      recommendationLevel := .consider
      recommendations := #["Revise idade, sexo biológico, população de referência e tipo de medida."]
      warnings := #[{level := .caution, message := "Curvas pediátricas devem ser interpretadas no contexto clínico completo."}] }
  let some label := classification | return {
    severity := .none
    summary := "Dados insuficientes para classificar crescimento ou IMC."
    recommendationLevel := .consider
    recommendations := #["Informe as medidas antropométricas necessárias para o gráfico escolhido."]
    warnings := #[] }
  let pediatric := isPediatric input.population input.ageMonths
  let (source, percentileText) := match growth with
    | some (.ok estimate) => (estimate.reference.label, s!" Percentil estimado: P{formatFixedValue estimate.percentile 0}.")
    | _ => (if pediatric then "Curva pediátrica selecionada" else input.adultReference.source, "")
  let recommendations := if pediatric then
    #[s!"Interpretar o resultado com a referência {source}."] ++
      (if input.measurement = .bmi then #["Correlacionar o percentil de IMC com evolução clínica e alimentar."] else #[]) ++
      (if input.population ≠ .standard then #["Confirmar se a população especial selecionada corresponde ao paciente."] else #[])
    else if input.adultReference = .prepregnancy then
      #["Acompanhe o ganho de peso pela idade gestacional e pela curva correspondente ao IMC antes da gestação."]
    else #["Associar a classificação do IMC a comorbidades e contexto metabólico."]
  let warnings : Array ClinicalWarning := if input.population ≠ .standard then
    #[{level := .info, message := "Curvas de população especial não devem ser comparadas diretamente com referências padrão WHO/CDC."}]
    else if pediatric && input.measurement = .bmi && input.ageMonths < cdcStartMonths then
      #[{level := .caution, message := "Antes dos 2 anos, o CDC recomenda peso para comprimento deitado na avaliação nutricional. A curva OMS de IMC disponível aqui é descritiva."}]
    else if pediatric && input.ageMonths ≥ cdcStartMonths then
      #[{level := .caution, message :=
        "Esta rota usa CDC 2000 dos 2 aos 19 anos. Para vigilância nutricional no Brasil, o SISVAN/Ministério da Saúde adota OMS 2006 até 5 anos e OMS 2007 dos 5 aos 19 anos; percentis e categorias não são intercambiáveis."}]
    else #[]
  return {
    severity := label.status.severity
    summary := s!"{label.label}.{percentileText} Fonte: {source}."
    recommendationLevel := if label.status = .normal then .none else .consider
    recommendations
    warnings }

private def estimateGrowth (input : EvaluationInput) (reference : Reference) (value : Float) :
    Except String EstimatedGrowth := do
  let some lms := (referenceTable reference input.measurement input.sex).bind
    (fun table => interpolate table input.ageMonths) | throw "Não foi possível calcular"
  let zScore := growthZScore lms reference input.measurement value
  return {zScore, percentile := normalCdfPercent zScore, reference}

private def invalidResult := "As medidas informadas geraram um resultado inválido. Revise os valores."

def evaluateGrowth (input : EvaluationInput) : Except String Value := do
  let bmi := input.bmi
  if let some value := bmi then
    if !value.isFinite || value ≤ 0 then throw invalidResult
  let measurementValue := input.measurementValue bmi
  let reference := clinicalReference input.population input.measurement input.ageMonths
  let (growth, classification) ← match reference, measurementValue with
    | .ok none, _ => pure (none, input.exactBmi.map (fun value => classifyAdultBmi value input.adultReference))
    | _, none => pure (none, none)
    | .error reason, some _ => pure (some (.error reason), none)
    | .ok (some reference), some value =>
      match estimateGrowth input reference value with
      | .error reason => pure (some (.error reason), none)
      | .ok estimate =>
        if !estimate.zScore.isFinite || !estimate.percentile.isFinite then throw invalidResult
        pure (some (.ok estimate),
          some (classifyGrowth input.population input.measurement input.ageMonths estimate.percentile))
  let growthValue := (do
    let value ← measurementValue
    let computed ← growth
    return growthJson input value computed : Option Value).getD .null
  return .obj #[
    ("ageMonths", if input.ageKnown then Value.ofNat input.ageMonths else .null), ("isPediatric", .bool (isPediatric input.population input.ageMonths)),
    ("bmi", optionalFloatJson bmi), ("measurementValue", optionalFloatJson measurementValue),
    ("chartType", .str input.measurement.key), ("population", .str input.population.key),
    ("growth", growthValue), ("classification", (classification.map Classification.toJson).getD .null),
    ("interpretation", (interpretation input classification growth).toJson)]

private def sexes : Array Sex := #[.male, .female]
private def populations : Array Population := #[.standard, .down, .turner, .achondroplasia, .preterm, .williamsBeuren]
private def measures : Array Measure := #[.bmi, .height, .weight, .head, .length]

private def readEnum? (input : Value) (name : String) (choices : Array α) (key : α → String)
    (fallback : Option α := none) : Option α :=
  match input.getField? name with
  | none => fallback
  | some (.str text) => choices.find? (fun choice => key choice == text)
  | _ => none

private def readAge (input : Value) : Option Nat := do
  let value ← input.getInt? "ageMonths"
  guard (value ≥ 0)
  return value.toNat

private def readPositive (input : Value) (name : String) : Option (Option Float) :=
  match input.getField? name with
  | none => some none
  | some (.num number) =>
    let value := number.toFloat
    if value.isFinite && value > 0 then some (some value) else none
  | _ => none

private def parseGrowthInput (input : Value) : Option EvaluationInput := do
  let sex ← readEnum? input "sex" sexes Sex.key
  let population ← readEnum? input "population" populations Population.key (some .standard)
  let measurement ← readEnum? input "chartType" measures Measure.key (some .bmi)
  let op := input.getStr? "operation"
  let ref := if op == some "olderAdult" then AdultReference.sisvanOlder
    else if op == some "prepregnancy" then .prepregnancy else .cdc
  let ageMonths ← if op.isSome then do
      guard (population = .standard ∧ measurement = .bmi ∧ (input.getField? "ageMonths").isNone)
      pure adultStartMonths
    else readAge input
  guard (ageMonths ≤ maxEvaluationAgeMonths)
  if (input.getField? "gestationalAgeWeeks").isSome then
    let weeks ← input.getInt? "gestationalAgeWeeks"
    guard (20 ≤ weeks ∧ weeks ≤ 36)
  let weightField := if ref = .prepregnancy then "prepregnancyWeightKg" else "weightKg"
  if ref = .prepregnancy then guard ((input.getField? "weightKg").isNone)
  else guard ((input.getField? "prepregnancyWeightKg").isNone)
  let weightKg ← readPositive input weightField
  let heightCm ← readPositive input "heightCm"
  let headCircumferenceCm ← readPositive input "headCircumferenceCm"
  if ref ≠ .cdc then guard (weightKg.isSome ∧ heightCm.isSome)
  let exactBmi := do
    let weight := ExactRat.ofJsonNum (← input.getNum? weightField)
    let height := ExactRat.ofJsonNum (← input.getNum? "heightCm")
    (weight.mul (.ofNat 10000)).div? (height.mul height)
  return {
    sex, population, ageMonths, measurement, weightKg, heightCm, headCircumferenceCm
    adultReference := ref
    ageKnown := op.isNone
    exactBmi }

structure ChartInput where
  sex : Sex
  population : Population
  ageMonths : Nat
  measurement : Measure
  showZScore : Bool

structure ChartRange where
  min : Nat
  max : Nat
  label : String

private def ChartRange.toJson (range : ChartRange) : Value :=
  .obj #[("min", Value.ofNat range.min), ("max", Value.ofNat range.max),
    ("label", .str range.label), ("corrected", .bool false)]

private def chartRange (input : ChartInput) (reference : Reference) : ChartRange :=
  match reference with
  | .who =>
    if input.measurement = .head then ⟨0, maxStandardHeadMonths, "0-5 anos (WHO)"⟩
    else ⟨0, cdcStartMonths - 1, "0-23 meses (WHO)"⟩
  | .cdc =>
    if input.ageMonths ≤ 120 then ⟨cdcStartMonths, 144, "2-12 anos (CDC)"⟩
    else ⟨120, adultStartMonths, "10-20 anos (CDC)"⟩
  | .zemel =>
    match input.measurement with
    | .bmi => ⟨cdcStartMonths, maxDownMonths, "Síndrome de Down - IMC 2-20 anos"⟩
    | .head => ⟨1, maxDownMonths, "Síndrome de Down - 1 mês-20 anos"⟩
    | _ => ⟨0, maxDownMonths, "Síndrome de Down - 0-20 anos"⟩

private def percentileToZ (percentile : Float) : Float :=
  let p := percentile / 100
  if p < 0.02425 || p > 0.97575 then
    let q := (-2 * (if p < 0.02425 then p else 1 - p).log).sqrt
    let numerator :=
      (((((-0.007784894002430293 * q - 0.3223964580411365) * q - 2.400758277161838) * q -
        2.549732539343734) * q + 4.374664141464968) * q + 2.938163982698783)
    let denominator :=
      ((((0.007784695709041462 * q + 0.3224671290700398) * q + 2.445134137142996) * q +
        3.754408661907416) * q + 1)
    if p < 0.02425 then numerator / denominator else -numerator / denominator
  else
    let q := p - 0.5
    let r := q * q
    let numerator :=
      (((((-39.69683028665376 * r + 220.9460984245205) * r - 275.9285104469687) * r +
        138.3577518672690) * r - 30.66479806614716) * r + 2.506628277459239) * q
    let denominator :=
      (((((-54.47609879822406 * r + 161.5858368580409) * r - 155.6989798598866) * r +
        66.80131188771972) * r - 13.28068155288572) * r + 1)
    numerator / denominator

structure ChartCurve where
  percentile : Float
  key : String
  label : String
  styleKey : Int
  zScore : Float

private def ChartCurve.toJson (curve : ChartCurve) : Value :=
  .obj #[("percentile", floatJson curve.percentile), ("dataKey", .str curve.key),
    ("styleKey", Value.ofInt curve.styleKey), ("label", .str curve.label)]

private def chartCurves (input : ChartInput) (reference : Reference) : Array ChartCurve :=
  let cdcBmi := reference == .cdc && input.measurement == .bmi
  let percentiles : Array Float :=
    if cdcBmi then #[3, 5, 10, 50, 85, 95, 97] else #[0.13, 2.28, 15.87, 50, 84.13, 97.72, 99.87]
  percentiles.mapIdx fun index percentile =>
    let styleKey := Int.ofNat index - 3
    let zScore := percentileToZ percentile
    let key := "P" ++ formatInputNumber (toJsonNum percentile)
    let label := if !input.showZScore then key else if cdcBmi then
      "Z" ++ (if zScore ≥ 0 then "+" else "") ++ formatFixedValue zScore 2
      else "Z" ++ (if styleKey ≥ 0 then "+" else "") ++ toString styleKey
    {percentile, key, label, styleKey, zScore}

private def chartSample (table : LmsTable) (curves : Array ChartCurve) (age : Nat) : Value := Id.run do
  let mut fields := #[("age", Value.ofNat age)]
  if let some lms := interpolate table age then
    for curve in curves do
      let value := lms.valueAt curve.zScore
      if value.isFinite then fields := fields.push (curve.key, floatJson value)
  return .obj fields

def evaluateChart (input : ChartInput) : Except String Value := do
  let some reference ← clinicalReference input.population input.measurement input.ageMonths
    | throw "Curvas de crescimento só são disponibilizadas para idades e referências pediátricas compatíveis."
  let some table := referenceTable reference input.measurement input.sex | throw "Curva indisponível."
  let range := chartRange input reference
  let curves := chartCurves input reference
  let agesOnGrid := (List.range ((range.max - range.min) / 6 + 1)).map (fun n => range.min + n * 6)
  let ages := ((input.ageMonths :: range.max :: agesOnGrid).mergeSort).eraseDups
  return .obj #[("ageRange", range.toJson), ("curves", .arr (curves.map ChartCurve.toJson)),
    ("chartData", .arr (ages.toArray.map (chartSample table curves)))]

private def parseChartInput (input : Value) : Option ChartInput := do
  let sex ← readEnum? input "sex" sexes Sex.key
  let population ← readEnum? input "population" populations Population.key
  let measurement ← readEnum? input "chartType" measures Measure.key
  let displayMode ← input.getStr? "displayMode"
  guard (displayMode == "percentile" || displayMode == "zscore")
  let ageMonths ← readAge input
  guard (ageMonths ≤ maxEvaluationAgeMonths)
  return {sex, population, ageMonths, measurement, showZScore := displayMode == "zscore"}

private def parseCivilDate (text : String) : Option Std.Time.PlainDate := do
  let [yearText, monthText, dayText] := text.splitOn "-" | none
  guard (yearText.length == 4 && monthText.length == 2 && dayText.length == 2)
  let year ← yearText.toNat?
  let month ← monthText.toNat?
  let day ← dayText.toNat?
  guard (year ≥ 100)
  if validMonth : 1 ≤ month ∧ month ≤ 12 then
    if validDay : 1 ≤ day ∧ day ≤ 31 then
      Std.Time.PlainDate.ofYearMonthDay? (.ofNat year) (.ofNat month validMonth) (.ofNat day validDay)
    else none
  else none

def completedMonthCount (yearDifference monthDifference referenceDay birthDay : Int) : Nat :=
  let partialMonth := if referenceDay < birthDay then 1 else 0
  (yearDifference * 12 + monthDifference - partialMonth).toNat

private def completedMonths (birth reference : Std.Time.PlainDate) : Option Nat := do
  guard (birth.toEpochDay.val ≤ reference.toEpochDay.val)
  return completedMonthCount (reference.year.toInt - birth.year.toInt)
    (reference.month.toInt - birth.month.toInt) reference.day.toInt birth.day.toInt

private def parseApplicabilityInput (input : Value) : Option (Population × Nat) := do
  let population ← readEnum? input "population" populations Population.key
  let age ← if (input.getField? "ageMonths").isSome then
      if (input.getField? "birthDate").isNone && (input.getField? "referenceDate").isNone then readAge input else none
    else do
      let birth ← (input.getStr? "birthDate").bind parseCivilDate
      let reference ← (input.getStr? "referenceDate").bind parseCivilDate
      completedMonths birth reference
  return (population, age)

private def applicability (population : Population) (age : Nat) : Value :=
  .obj #[("ageMonths", Value.ofNat age), ("isPediatric", .bool (isPediatric population age)),
    ("headCircumferenceAvailable", .bool (hasHeadReference population age))]

theorem partial_civil_month_excluded (years months referenceDay birthDay : Int)
    (beforeAnniversary : referenceDay < birthDay) (pastBirthMonth : 0 < years * 12 + months) :
    completedMonthCount years months referenceDay birthDay + 1 = (years * 12 + months).toNat := by
  simp [completedMonthCount, beforeAnniversary]
  omega

theorem pending_reference_blocks_every_age_and_measurement (p : Population) (m : Measure)
    (age : Nat) (reason : String) (pending : p.sourcePending = some reason) :
    clinicalReference p m age = .error reason := by simp [clinicalReference, pending]

theorem preterm_always_requires_external_reference (age : Nat) (m : Measure) :
    ∃ reason, clinicalReference .preterm m age = .error reason := ⟨_, rfl⟩

theorem zero_lambda_uses_logarithm (parameters : Lms) (value : Float)
    (zero : (parameters.l == 0) = true) :
    parameters.zScore value = (value / parameters.m).log / parameters.s := by simp [Lms.zScore, zero]

theorem who_weight_based_upper_tail (parameters : Lms) (value : Float) (m : Measure)
    (weightBased : m = .weight ∨ m = .bmi) (above : parameters.zScore value > 3) :
    growthZScore parameters .who m value =
      3 + (value - parameters.valueAt 3) / (parameters.valueAt 3 - parameters.valueAt 2) := by
  rcases weightBased with rfl | rfl <;> simp [growthZScore, above]

theorem who_weight_based_lower_tail (parameters : Lms) (value : Float) (m : Measure)
    (weightBased : m = .weight ∨ m = .bmi) (notAbove : ¬parameters.zScore value > 3)
    (below : parameters.zScore value < -3) :
    growthZScore parameters .who m value =
      (-3 : Float) + (value - parameters.valueAt (-3)) / (parameters.valueAt (-2) - parameters.valueAt (-3)) := by
  rcases weightBased with rfl | rfl <;> simp [growthZScore, notAbove, below]

theorem adult_standard_age_iff (age : Nat) :
    isPediatric .standard age = false ↔ 240 ≤ age := by
  by_cases child : age < 240 <;> simp [isPediatric, adultStartMonths, child] <;> omega

theorem down_never_enters_adult_reference (age : Nat) (measurement : Measure) :
    clinicalReference .down measurement age ≠ .ok none := by
  by_cases beyond : age > maxDownMonths
  · simp [clinicalReference, Population.sourcePending, beyond]
  · have valid : age ≤ maxDownMonths := by omega
    cases measurement <;> simp [clinicalReference, Population.sourcePending, beyond, isPediatric, valid] <;>
      (try split) <;> simp_all

theorem length_uses_who_recumbent_standard_only (age : Nat) :
    clinicalReference .standard .length age = .ok (some .who) ↔ age < 24 := by
  by_cases infant : age < 24 <;> simp [clinicalReference, Population.sourcePending, cdcStartMonths, infant]

theorem standard_bmi_reference_transition :
    clinicalReference .standard .bmi 23 = .ok (some .who) ∧
    clinicalReference .standard .bmi 24 = .ok (some .cdc) ∧
    clinicalReference .standard .bmi 239 = .ok (some .cdc) ∧
    clinicalReference .standard .bmi 240 = .ok none := by
  simp [clinicalReference, Population.sourcePending, isPediatric, cdcStartMonths, adultStartMonths]

theorem head_circumference_reference_limits :
    hasHeadReference .standard 60 = true ∧ hasHeadReference .standard 61 = false ∧
    hasHeadReference .down 0 = false ∧ hasHeadReference .down 1 = true ∧
    hasHeadReference .down 240 = true ∧ hasHeadReference .down 241 = false := by decide

theorem no_cdc_bmi_category_before_two_years (age : Nat) (percentile : Float) (infant : age < 24) :
    (classifyGrowth .standard .bmi age percentile).status = .unknown := by
  simp [classifyGrowth, cdcStartMonths, infant]

theorem no_automatic_down_syndrome_category (measurement : Measure) (age : Nat) (percentile : Float) :
    (classifyGrowth .down measurement age percentile).status = .unknown := by simp [classifyGrowth]

theorem cdc_bmi_obesity_criterion (p : Float) :
    (classifyCdcBmi p).status = .obese ↔ ¬ p < 5 ∧ ¬ p < 85 ∧ ¬ p < 95 := by
  by_cases a : p < 5 <;> by_cases b : p < 85 <;> by_cases c : p < 95 <;>
    simp [classifyCdcBmi, bmiClassification, a, b, c]

theorem adult_bmi_obesity_criterion (bmi : ExactRat) :
    (classifyAdultBmi bmi).status = .obese ↔ 30 * (bmi.den : Int) ≤ bmi.num := by
  have hp := bmi.denPos
  by_cases a : bmi.num * 2 < 37 * (bmi.den : Int) <;>
    by_cases b : bmi.num < 25 * (bmi.den : Int) <;>
    by_cases c : bmi.num < 30 * (bmi.den : Int) <;>
    simp [classifyAdultBmi, ExactRat.lt, ExactRat.ofNat, ExactRat.divPosNat, a, b, c, bmiClassification] <;> omega

theorem older_adult_thresholds (bmi : ExactRat) :
    ((classifyAdultBmi bmi .sisvanOlder).status = .underweight ↔ bmi.num ≤ 22 * (bmi.den : Int)) ∧
    ((classifyAdultBmi bmi .sisvanOlder).status = .overweight ↔ 27 * (bmi.den : Int) ≤ bmi.num) := by
  have hp := bmi.denPos
  by_cases a : bmi.num ≤ 22 * (bmi.den : Int) <;>
    by_cases b : bmi.num < 27 * (bmi.den : Int) <;>
    simp [classifyAdultBmi, ExactRat.lt, ExactRat.le, ExactRat.ofNat, a, b] <;> omega

theorem prepregnancy_uses_preconception_categories (bmi : ExactRat) :
    classifyAdultBmi bmi .prepregnancy = classifyAdultBmi bmi .cdc := by simp [classifyAdultBmi]

theorem single_measurement_does_not_assign_nutritional_status
    (m : Measure) (age : Nat) (p : Float) (notBmi : m ≠ .bmi) :
    (classifyGrowth .standard m age p).status = .unknown := by cases m <;> simp_all [classifyGrowth]

private def validKnotsFrom (previous : Nat) : List LmsRow → Bool
  | [] => true
  | row :: rest => row.m > 0 && row.s > 0 && previous < row.ageTwice && validKnotsFrom row.ageTwice rest

def LmsTable.wellFormed (table : LmsTable) : Bool :=
  match table.rows.toList with
  | [] => false
  | first :: rest => first.m > 0 && first.s > 0 && validKnotsFrom first.ageTwice rest

set_option maxRecDepth 32768 in
set_option maxHeartbeats 8000000 in
theorem published_lms_knots_are_ordered_and_positive (r : Reference) (m : Measure) (sex : Sex) :
    ((referenceTable r m sex).all LmsTable.wellFormed) = true := by
  cases r <;> cases m <;> cases sex <;> decide +kernel

set_option maxRecDepth 32768 in
set_option maxHeartbeats 4000000 in
theorem who_recumbent_length_birth_lms_by_sex :
    (bracket whoBoysHeightForAge0to60 0).map Prod.fst = some ⟨0, 100000, 4988420, 3795⟩ ∧
    (bracket whoGirlsHeightForAge0to60 0).map Prod.fst = some ⟨0, 100000, 4914770, 3790⟩ := by
  constructor <;> decide +kernel

set_option maxRecDepth 32768 in
set_option maxHeartbeats 4000000 in
theorem cdc_first_completed_month_brackets_half_month_rows :
    (bracket cdcBoysBMIForAge 50).map (fun (lo, hi) => (lo.ageTwice, hi.ageTwice)) = some (49, 51) := by decide +kernel

def verification : VerificationReport := {
  status := .partiallyVerified
  provenProperties := #[
    "partial_civil_month_excluded_before_day_of_birth",
    "standard_pediatric_age_ends_at_240_months",
    "down_syndrome_does_not_fall_through_to_adult_bmi",
    "recumbent_length_uses_who_only_for_standard_age_under_24_months",
    "standard_bmi_reference_transition_at_23_24_239_240_months",
    "head_circumference_reference_boundary_ages",
    "no_automatic_bmi_category_for_infants_or_down_syndrome_references",
    "adult_and_cdc_bmi_obesity_comparison_branches",
    "who_recumbent_length_birth_reference_lms_by_sex", "exact_adult_and_older_adult_cutoffs",
    "zero_lambda_logarithm_and_who_weight_derived_tail_equations", "pending_population_blocks_reference_selection",
    "no_nutritional_category_from_non_bmi_measurements",
    "cdc_boys_bmi_at_25_months_brackets_adjacent_half_month_rows"
  ]
  unverifiedScope := #[
    "WHO 2006 and CDC 2000 are the implemented standard pediatric pathway. The Brazilian SISVAN WHO 2006/2007 pathway and CDC 2022 extended BMI categories are outside scope.",
    "Zemel infant head-circumference rows are used through 35 completed months. The second fitted cohort starts at 36 months, and that change can introduce a discontinuity.",
    "LMS interpolation, power/log/exp, normal CDF and chart inverse normal quantiles use binary64. The approximations, published data transcription, clinical accuracy and rounding of display text are outside the proofs.",
    "Unreconciled special populations return a source-pending reason. No percentile, corrected-age or treatment decision is fabricated."
  ]
}

private def boundedInteger (lo hi : Nat) : Value :=
  .obj #[("type", .str "integer"), ("minimum", Value.ofNat lo), ("maximum", Value.ofNat hi)]

private def operation (key : String) : String × Value :=
  ("operation", .obj #[("const", .str key)])

private def nullable (schema : Value) : Value :=
  .obj #[("anyOf", .arr #[schema, Schema.primitive "null"])]

private def positive : Value :=
  .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]

private def sexSchema := Schema.stringEnum (sexes.map Sex.key)
private def populationSchema := Schema.stringEnum (populations.map Population.key)
private def measureSchema := Schema.stringEnum (measures.map Measure.key)
private def ageSchema := boundedInteger 0 maxEvaluationAgeMonths
private def displaySchema := Schema.stringEnum #["percentile", "zscore"]

def inputSchema : Value :=
  .obj #[("type", .str "object"), ("oneOf", .arr #[
    Schema.object #[("sex", sexSchema), ("ageMonths", ageSchema)] #[
      ("operation", .bool false), ("population", populationSchema), ("chartType", measureSchema), ("weightKg", positive),
      ("heightCm", positive), ("headCircumferenceCm", positive), ("gestationalAgeWeeks", boundedInteger 20 36)],
    Schema.object #[operation "adult", ("sex", sexSchema)] #[
      ("ageMonths", .bool false),
      ("population", .obj #[("const", .str "standard")]), ("chartType", .obj #[("const", .str "bmi")]),
      ("weightKg", positive), ("heightCm", positive)],
    Schema.object #[operation "olderAdult", ("sex", sexSchema), ("weightKg", positive), ("heightCm", positive)]
      #[("ageMonths", .bool false), ("prepregnancyWeightKg", .bool false)],
    Schema.object #[operation "prepregnancy", ("sex", sexSchema), ("prepregnancyWeightKg", positive), ("heightCm", positive)]
      #[("ageMonths", .bool false), ("weightKg", .bool false)],
    Schema.object #[operation "chart", ("sex", sexSchema), ("population", populationSchema),
      ("ageMonths", ageSchema), ("chartType", measureSchema), ("displayMode", displaySchema)],
    Schema.object #[operation "applicability", ("population", populationSchema),
      ("ageMonths", .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0)])]
      #[("birthDate", .bool false), ("referenceDate", .bool false)],
    Schema.object #[operation "applicability", ("population", populationSchema),
      ("birthDate", .obj #[("type", .str "string"), ("format", .str "date")]),
      ("referenceDate", .obj #[("type", .str "string"), ("format", .str "date")])]
      #[("ageMonths", .bool false)]
  ])]

private def growthSchema : Value :=
  Schema.object #[("value", Schema.number), ("zScore", nullable Schema.number), ("percentile", nullable Schema.number),
    ("measurementType", measureSchema), ("population", populationSchema), ("isValid", Schema.boolean)]
    #[("errorMessage", Schema.string), ("dataSource", Schema.string)]

private def statusSchema := Schema.stringEnum
  (#[Status.severeUnderweight, .underweight, .normal, .overweight, .obese, .unknown].map Status.key)

private def chartPointSchema : Value :=
  .obj #[("type", .str "object"), ("properties", .obj #[("age", Schema.number)]),
    ("required", .arr #[.str "age"]), ("additionalProperties", Schema.number)]

def resultSchema : Value :=
  .obj #[("oneOf", .arr #[
    Schema.object #[("ageMonths", nullable ageSchema), ("isPediatric", Schema.boolean),
      ("bmi", nullable positive), ("measurementValue", nullable positive), ("chartType", measureSchema),
      ("population", populationSchema), ("growth", nullable growthSchema),
      ("classification", nullable (Schema.object #[("status", statusSchema), ("label", Schema.string)])),
      ("interpretation", ClinicalInterpretation.schema)],
    Schema.object #[
      ("ageRange", Schema.object #[("min", Schema.integer), ("max", Schema.integer),
        ("label", Schema.string), ("corrected", Schema.boolean)]),
      ("curves", Schema.array (Schema.object #[("dataKey", Schema.string), ("percentile", Schema.number),
        ("label", Schema.string), ("styleKey", .obj #[("type", .str "integer"), ("minimum", Value.ofInt (-3)), ("maximum", Value.ofNat 3)])])),
      ("chartData", Schema.array chartPointSchema)],
    Schema.object #[("ageMonths", Schema.integer), ("isPediatric", Schema.boolean), ("headCircumferenceAvailable", Schema.boolean)]
  ])]

def evaluateJson (input : Value) : Value :=
  let error := "Entrada inválida para IMC ou curva de crescimento."
  let result : Except String Value := match input.getField? "operation" with
    | some (.str "chart") => (parseChartInput input).elim (.error error) evaluateChart
    | some (.str "applicability") => (parseApplicabilityInput input).elim (.error error)
      (fun (population, age) => .ok (applicability population age))
    | none | some (.str "adult") | some (.str "olderAdult") | some (.str "prepregnancy") => (parseGrowthInput input).elim (.error error) evaluateGrowth
    | _ => .error "Operação inválida para IMC. Use adult, olderAdult, prepregnancy, chart ou applicability, ou omita operation para avaliar o crescimento."
  match result with
  | .ok value => okEnvelope calculatorId clinicalVersion verification value
  | .error reason => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason

def evidence : ScientificEvidence := {
  sources := #[
    { id := "who"
      citation := "https://www.who.int/toolkits/child-growth-standards"
      url := "https://www.who.int/toolkits/child-growth-standards"
      version := "OMS, Child Growth Standards, 2006 (2007 para perímetro cefálico)."
      artifact := none },
    { id := "who-length"
      citation := "https://www.who.int/toolkits/child-growth-standards/standards/length-height-for-age"
      url := "https://www.who.int/toolkits/child-growth-standards/standards/length-height-for-age"
      version := "OMS 2006, tabelas mensais de comprimento e estatura, por sexo." },
    { id := "cdc"
      citation := "https://www.cdc.gov/growthcharts/cdc-data-files.htm"
      url := "https://www.cdc.gov/growthcharts/cdc-data-files.htm"
      version := "CDC Growth Charts, edição 2000. Arquivos bmiagerev.csv, statage.csv e wtage.csv."
      artifact := none },
    { id := "cdc-child"
      citation := "https://www.cdc.gov/bmi/child-teen-calculator/bmi-categories.html"
      url := "https://www.cdc.gov/bmi/child-teen-calculator/bmi-categories.html"
      version := "CDC, Child and Teen BMI Categories, 28 de junho de 2024." },
    { id := "cdc-adult"
      citation := "https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html"
      url := "https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html"
      version := "CDC, Adult BMI Categories, 19 de março de 2024." },
    { id := "zemel"
      citation := "https://stacks.cdc.gov/view/cdc/45951/cdc_45951_DS2.pdf"
      url := "https://stacks.cdc.gov/view/cdc/45951/cdc_45951_DS2.pdf"
      version := "Zemel et al., Pediatrics 136 (2015), suplemento, tabelas 4–6, 8–10 e 12–19." },
    { id := "sisvan"
      citation := "https://www.gov.br/saude/pt-br/composicao/saps/vigilancia-alimentar-e-nutricional/arquivos/orientacoes-para-a-coleta-e-analise-de-dados-antropometricos-em-servicos-de-saude"
      url := "https://www.gov.br/saude/pt-br/composicao/saps/vigilancia-alimentar-e-nutricional/arquivos/orientacoes-para-a-coleta-e-analise-de-dados-antropometricos-em-servicos-de-saude"
      version := "Ministério da Saúde, Orientações para a coleta e análise de dados antropométricos em serviços de saúde, 2011." },
    { id := "cdc-who"
      citation := "https://www.cdc.gov/growth-chart-training/hcp/using-growth-charts/who-using.html"
      url := "https://www.cdc.gov/growth-chart-training/hcp/using-growth-charts/who-using.html"
      version := "CDC, Using WHO Growth Standard Charts, 2024." },
    { id := "cdc-lms"
      citation := "https://www.cdc.gov/growth-chart-training/hcp/computer-programs/sas.html"
      url := "https://www.cdc.gov/growth-chart-training/hcp/computer-programs/sas.html"
      version := "CDC, SAS Program for CDC Growth Charts, seção sobre cálculo e limitação de BMIz." },
    { id := "elder"
      citation := "https://linhasdecuidado.saude.gov.br/portal/obesidade-no-adulto/unidade-de-atencao-primaria/rastreamento-diagnostico/"
      url := "https://linhasdecuidado.saude.gov.br/portal/obesidade-no-adulto/unidade-de-atencao-primaria/rastreamento-diagnostico/"
      version := "Ministério da Saúde, Linha de Cuidado da Obesidade no Adulto, classificação do IMC no idoso." },
    { id := "gest"
      citation := "https://bvsms.saude.gov.br/bvs/publicacoes/guia_organizacao_vigilancia_alimentar_nutricional.pdf"
      url := "https://bvsms.saude.gov.br/bvs/publicacoes/guia_organizacao_vigilancia_alimentar_nutricional.pdf"
      version := "Ministério da Saúde, Guia para a Organização da Vigilância Alimentar e Nutricional, 2022, quadro 7." },
    { id := "fenton"
      citation := "https://doi.org/10.1186/1471-2431-13-59"
      url := "https://doi.org/10.1186/1471-2431-13-59"
      version := "Fenton e Kim, BMC Pediatrics 13:59, 2013." },
    { id := "fenton-data"
      citation := "https://pmc.ncbi.nlm.nih.gov/articles/PMC10509139/"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC10509139/"
      version := "Chou et al., Nature Communications, 2023, Data availability." },
    { id := "sbp-graficos"
      citation := "Sociedade Brasileira de Pediatria, Departamento Científico de Endocrinologia. Gráficos de Crescimento para populações específicas."
      url := "https://www.sbp.com.br/departamentos/endocrinologia/graficos-de-crescimento/"
      version := "Coletânea da SBP. Identificados os gráficos brasileiros de Turner e Williams-Beuren e os gráficos europeus para acondroplasia." },
    { id := "ig21"
      citation := "https://intergrowth21.ndog.ox.ac.uk/preterm/en/ManualEntry"
      url := "https://intergrowth21.ndog.ox.ac.uk/preterm/en/ManualEntry"
      version := "Consórcio INTERGROWTH-21st, Postnatal growth standards for preterm infants, ferramenta dos autores vinculada ao estudo de 2015." }
  ]
  claims := #[
    { id := "formula-lms"
      kind := .formula
      statement := "O IMC é peso em kg dividido pela altura em metros ao quadrado. Para as tabelas LMS, z = [(X/M)^L − 1]/(L·S), ou ln(X/M)/S se L = 0. Na OMS, peso e IMC além de ±3 DP usam a distância entre as curvas de 2 e 3 DP do mesmo lado."
      sources := #[{ sourceId := "who", locator := "Child Growth Standards 2006, Computation of centiles and z-scores, subseção de indicadores baseados em peso e fórmulas para z ajustado" }, { sourceId := "cdc-lms", locator := "Calculating BMIZ and percentiles, equação 1 e observação sobre percentis extremos" }, { sourceId := "gest", locator := "Como pesar e medir e quadro 7, IMC antes da gestação" }]
      declarations := #["MedCalc.Calculators.BmiUniversal.evaluateGrowth", "MedCalc.Calculators.BmiUniversal.growthZScore", "MedCalc.Calculators.BmiUniversal.referenceTable"]
      theorems := #["MedCalc.Calculators.BmiUniversal.zero_lambda_uses_logarithm", "MedCalc.Calculators.BmiUniversal.who_weight_based_upper_tail", "MedCalc.Calculators.BmiUniversal.who_weight_based_lower_tail", "MedCalc.Calculators.BmiUniversal.published_lms_knots_are_ordered_and_positive"]
      support := .sourceVerified
      notes := "A avaliação WHO segue a regra de caudas da publicação de 2006. CDC e Zemel usam a transformação LMS de suas próprias curvas. Percentis calculados em ponto flutuante são estimativas, especialmente nos extremos." },
    { id := "tabelas"
      kind := .formula
      statement := "O padrão usa OMS antes de 24 meses e CDC a partir de 24 meses para IMC, estatura e peso. O perímetro cefálico padrão usa OMS até 60 meses. Down utiliza o suplemento de Zemel."
      sources := #[{ sourceId := "who", locator := "Tabelas XLSX mensais por sexo dos indicadores BMI-for-age, length/height-for-age, weight-for-age e head-circumference-for-age" }, { sourceId := "cdc", locator := "CDC Growth Charts Data Files, linhas Agemos 24 a 240 de bmiagerev, statage e wtage" }, { sourceId := "zemel", locator := "Suplemento: tabelas 4–6 e 8–10 em meses, tabelas 12–19 em anos" }, { sourceId := "cdc-who", locator := "Using WHO Growth Standard Charts, When to use the WHO growth charts" }]
      declarations := #["MedCalc.Calculators.BmiUniversal.clinicalReference", "MedCalc.Calculators.BmiUniversal.referenceTable", "MedCalc.Calculators.BmiUniversal.bracket"]
      theorems := #["MedCalc.Calculators.BmiUniversal.standard_bmi_reference_transition", "MedCalc.Calculators.BmiUniversal.who_recumbent_length_birth_lms_by_sex", "MedCalc.Calculators.BmiUniversal.head_circumference_reference_limits", "MedCalc.Calculators.BmiUniversal.published_lms_knots_are_ordered_and_positive"]
      support := .sourceVerified
      notes := "Conferidos os 6.876 coeficientes L, M, S das 2.292 linhas efetivamente armazenadas: 488 linhas OMS, 1.308 CDC e 496 Zemel. Os arquivos OMS/CDC também coincidiram com os 15 hashes do repositório. Os valores numéricos foram comparados fora da prova formal de ordenação." },
    { id := "classificacao"
      kind := .classification
      statement := "Adultos CDC: excesso a partir de 25 e obesidade a partir de 30. Crianças de 2 a 19 anos: <P5, P5–<P85, P85–<P95 e ≥P95. A categoria adulta inferior a 18,5 indica baixo peso."
      sources := #[{ sourceId := "cdc-child", locator := "Child and Teen BMI Categories, tabela de percentis para idades de 2 a 19" }, { sourceId := "cdc-adult", locator := "Adult BMI Categories, tabela para adultos a partir de 20 anos" }, { sourceId := "cdc-who", locator := "WHO Growth Charts for Birth to 2 Years, Weight-for-length e ressalva sobre BMI-for-age" }]
      declarations := #["MedCalc.Calculators.BmiUniversal.classifyAdultBmi", "MedCalc.Calculators.BmiUniversal.classifyCdcBmi", "MedCalc.Calculators.BmiUniversal.classifyGrowth"]
      theorems := #["MedCalc.Calculators.BmiUniversal.cdc_bmi_obesity_criterion", "MedCalc.Calculators.BmiUniversal.adult_bmi_obesity_criterion", "MedCalc.Calculators.BmiUniversal.no_cdc_bmi_category_before_two_years"]
      support := .sourceVerified
      notes := "Confrontados os limites de IMC e dos percentis. A saída não implementa a estratificação estendida de obesidade grave por porcentagem do P95. Antes dos 2 anos, o CDC recomenda peso por comprimento." },
    { id := "idosos-gestantes"
      kind := .classification
      statement := "No modo SISVAN ≥60 anos, IMC ≤22 corresponde a baixo peso, >22 e <27 a eutrofia e ≥27 a sobrepeso. No modo pré-gestacional adulto, IMC usa exclusivamente o peso anterior à gestação e as faixas <18,5, 18,5–<25, 25–<30 e ≥30."
      sources := #[{ sourceId := "elder", locator := "Diagnóstico nutricional, tabela Classificação do IMC no idoso, linhas ≤22, >22/<27 e ≥27" }, { sourceId := "gest", locator := "Realizando o diagnóstico nutricional de gestantes, quadro 7 e orientações sobre peso anterior à gestação" }]
      declarations := #["MedCalc.Calculators.BmiUniversal.classifyAdultBmi", "MedCalc.Calculators.BmiUniversal.evaluateJson"]
      theorems := #["MedCalc.Calculators.BmiUniversal.older_adult_thresholds", "MedCalc.Calculators.BmiUniversal.prepregnancy_uses_preconception_categories", "MedCalc.Calculators.BmiUniversal.adult_bmi_obesity_criterion"]
      support := .sourceVerified
      notes := "Medidas decimais são comparadas por aritmética racional antes da exibição. A escolha do modo identifica a população. A via pré-gestacional descreve a situação basal e remete o seguimento à curva de ganho na gestação." },
    { id := "coortes"
      kind := .domain
      statement := "Na sobreposição do estudo de Down, peso, comprimento/estatura e perímetro cefálico usam a tabela lactente até 35 meses completos e a tabela de crianças maiores de 36 a 240 meses. IMC usa somente a tabela de 2–20 anos. O aplicativo apresenta os percentis das medidas sem atribuir diagnóstico nutricional a partir de um indicador isolado de peso, estatura ou perímetro cefálico."
      sources := #[{ sourceId := "zemel", locator := "Tabelas 4–6 e 8–10: nascimento a 36 meses; tabelas 12–19: 2–20 anos" }, { sourceId := "cdc-who", locator := "WHO Growth Charts for Birth to 2 Years: peso e comprimento, indicadores e trajetória" }]
      declarations := #["MedCalc.Calculators.BmiUniversal.classifyGrowth", "MedCalc.Calculators.BmiUniversal.clinicalReference", "MedCalc.Calculators.BmiUniversal.completedMonthCount"]
      theorems := #["MedCalc.Calculators.BmiUniversal.no_automatic_down_syndrome_category", "MedCalc.Calculators.BmiUniversal.down_never_enters_adult_reference", "MedCalc.Calculators.BmiUniversal.partial_civil_month_excluded", "MedCalc.Calculators.BmiUniversal.single_measurement_does_not_assign_nutritional_status"]
      support := .projectDecision
      notes := "A seleção de uma única coorte em cada faixa etária evita alternar modelos nos meses 24 e 30. A fonte publica curvas com sobreposição sem impor esta transição. A interpolação linear entre nós e a idade em meses completos são convenções operacionais." },
    { id := "prematuro"
      kind := .domain
      statement := "A curva Fenton 2013 representa peso, comprimento e perímetro cefálico por sexo. A operação local de prematuridade suspende os percentis; o recurso INTERGROWTH usa a idade pós-menstrual em semanas e dias."
      sources := #[{ sourceId := "fenton", locator := "Métodos e figs. 3–4, crescimento por idade gestacional corrigida" }, { sourceId := "fenton-data", locator := "Data availability: acesso à tabela LMS de Fenton e condição de redistribuição" }, { sourceId := "ig21", locator := "Compare your preterm biometry, campos de sexo, idade pós-menstrual, comprimento, peso e perímetro cefálico" }, { sourceId := "sbp-graficos", locator := "Gráficos de Crescimento, entradas para síndrome de Turner, acondroplasia e síndrome de Williams-Beuren" }]
      declarations := #["MedCalc.Calculators.BmiUniversal.Population.sourcePending", "MedCalc.Calculators.BmiUniversal.clinicalReference"]
      theorems := #["MedCalc.Calculators.BmiUniversal.pending_reference_blocks_every_age_and_measurement", "MedCalc.Calculators.BmiUniversal.preterm_always_requires_external_reference"]
      support := .projectDecision
      notes := "Os coeficientes de Fenton para redistribuição não foram recuperados de fonte autorizada. O aplicativo encaminha ao cálculo INTERGROWTH dos autores. A SBP oferece gráficos externos para Turner, acondroplasia e Williams-Beuren. O cálculo local dessas três populações aguarda tabelas numéricas reconciliadas para cada indicador." }
  ]
  publicDocs := #[
    { method := "IMC por peso/altura e percentis antropométricos a partir de tabelas LMS locais por medida, idade e sexo."
      population := "Curvas pediátricas padrão até 239 meses e IMC adulto CDC a partir de 240. O modo SISVAN para idosos exige idade ≥60 anos e o modo pré-gestacional adulto usa o peso anterior à gestação. Down: limites próprios por medida até 240 meses. Turner, acondroplasia, prematuros e Williams-Beuren permanecem bloqueados."
      variant := "WHO/CDC padrão, CDC/Zemel Down, IMC adulto CDC, SISVAN para idosos e IMC pré-gestacional; sem curvas especiais pendentes ou extrapolação de Down >240 meses."
      calculation := "IMC = peso/(altura/100)². LMS fornece z e percentil, com interpolação dos parâmetros entre idades. Na OMS, os z de peso e IMC além de ±3 DP usam a distância entre a curva de 2 e 3 DP do mesmo lado. WHO para IMC/comprimento/peso <24 meses, CDC de 24–239. A avaliação de comprimento recumbente da população padrão usa a tabela WHO de comprimento entre 0 e 23 meses. Perímetro cefálico padrão WHO até 60 meses. Não implementa CDC 2022 extended BMI."
      thresholds := "IMC adulto: <18,5; 18,5–<25; 25–<30; ≥30. IMC 24–239 meses: <P5, P5–<P85, P85–<P95, ≥P95; <24 meses sem categoria CDC. Para idosos (SISVAN), ≤22 é baixo peso, >22 e <27 é eutrofia e ≥27 é sobrepeso. No modo pré-gestacional, 18,5, 25 e 30 dividem as quatro categorias. Peso, estatura e perímetro cefálico isolados, além das curvas Down, recebem percentil descritivo."
      interpretation := "Acompanhar trajetória e qualidade das medidas. Para menores de 2 anos, o CDC recomenda peso para comprimento deitado ao avaliar o estado nutricional. O percentil OMS de IMC é descritivo. A transição de referência pode mudar o percentil sem mudança biológica."
      limitations := "O percentil de IMC infantil é exibido, embora CDC não recomende IMC/idade antes de 2 anos. Comprimento e estatura exigem técnica adequada. A via internacional WHO/CDC não representa a via pediátrica brasileira WHO 2006/2007. No perímetro cefálico Down, os pontos das duas tabelas Zemel se sobrepõem. A curva lactente é usada até 35 meses e a curva da coorte maior a partir de 36 meses."
      inputs := #[
        { label := "Idade", unit := "meses completos" },
        { label := "Sexo da curva", unit := "M/F" },
        { label := "Peso", unit := "kg" },
        { label := "Estatura/comprimento e perímetro cefálico", unit := "cm" },
        { label := "Medida e população", unit := "seleção explícita" }
      ]
      sources := #[
        { id := "cdc-who"
          reference := .evidence "cdc-who" (some "CDC. Using WHO Growth Standard Charts. 2024.") none
          role := "definition"
          supports := #["method", "population", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidos transição WHO/CDC aos 24 meses, ausência de recomendação de IMC antes dos 2 anos e limites de rastreamento WHO de ±2 desvios-padrão; o método e os limites foram conferidos juntamente com as planilhas normativas." },
        { id := "cdc-child-bmi"
          reference := .evidence "cdc-child" (some "CDC. Child and Teen BMI Categories.") none
          role := "definition"
          supports := #["thresholds", "interpretation"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidas categorias de IMC por percentil em 2–19 anos." },
        { id := "cdc-adult-bmi"
          reference := .evidence "cdc-adult" (some "CDC. Adult BMI Categories.") none
          role := "definition"
          supports := #["thresholds", "interpretation"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidos limites adultos 18,5; 25; 30 kg/m²." },
        { id := "cdc-down"
          reference := .publicContext "CDC. Growth Charts for Children with Down Syndrome; Zemel BS et al. Pediatrics. 2015;136:e1204–e1211." (some "https://www.cdc.gov/birth-defects/hcp/down-syndrome-growth-charts/index.html")
          role := "definition"
          supports := #["method", "population", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidos indicadores, sexos, idades e limitação de representatividade da coorte; todos os parâmetros das tabelas suplementares ativas foram comparados ao original." },
        { id := "zemel-supp"
          reference := .evidence "zemel" (some "Zemel et al. Pediatrics 2015, suplemento, tabelas 4–6, 8–10 e 12–19.") none
          role := "definition"
          supports := #["calculation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "496 linhas de Down conferidas diretamente, com seleção única de coorte por idade." },
        { id := "cdc-files"
          reference := .evidence "cdc" (some "CDC Growth Charts 2000, dados LMS por sexo.") none
          role := "definition"
          supports := #["calculation", "population"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "1.308 linhas de BMI, estatura e peso por sexo conferidas com os CSV originais." },
        { id := "who-files"
          reference := .evidence "who" (some "WHO Child Growth Standards, tabelas normativas por sexo.") none
          role := "definition"
          supports := #["calculation", "population"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "488 linhas das tabelas mensais de IMC, comprimento/estatura, peso e perímetro cefálico conferidas." },
        { id := "brazil-elder"
          reference := .evidence "elder" (some "Ministério da Saúde, Linha de Cuidado da Obesidade, IMC no idoso.") none
          role := "definition"
          supports := #["thresholds", "population"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Confirmadas as três faixas com os extremos 22 e 27 incluídos em baixo peso e sobrepeso." },
        { id := "sbp-curvas-especificas"
          reference := .evidence "sbp-graficos" (some "Sociedade Brasileira de Pediatria. Departamento Científico de Endocrinologia. Gráficos de Crescimento.") none
          role := "context"
          supports := #["population", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "A coletânea oferece as curvas brasileiras de Turner (2–20 anos) e Williams-Beuren (2–18 anos) e gráficos europeus para acondroplasia. O cálculo local dessas populações depende de tabelas numéricas verificadas para cada medida e idade." },
        { id := "brazil-preg"
          reference := .evidence "gest" (some "Ministério da Saúde, Guia para a Organização da Vigilância Alimentar e Nutricional (2022).") none
          role := "definition"
          supports := #["thresholds", "inputs", "population"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Quadro 7 e texto adjacente: IMC com peso anterior à gestação e categorias pré-gestacionais." }
      ]
      correspondence :=
        { status := "partial"
          summary := "Todos os 6.876 coeficientes das 2.292 linhas ativas foram comparados à OMS, CDC ou Zemel. Os modos para adultos têm referência própria. O IMC infantil é descritivo, e as populações sem tabelas reconciliadas mantêm indicação de indisponibilidade." } }
  ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "IMC e crescimento WHO/CDC"
  category := "neonatal-pediatrics"
  description := "Calculadora de IMC e crescimento com curvas padrão WHO/CDC, classificação adulta de IMC e curvas CDC/Zemel para síndrome de Down"
  clinicalVersion, verification
  references := #[
    "https://www.who.int/toolkits/child-growth-standards",
    "https://www.who.int/toolkits/child-growth-standards/standards/length-height-for-age",
    "https://www.cdc.gov/growthcharts/cdc-data-files.htm",
    "https://www.cdc.gov/bmi/child-teen-calculator/bmi-categories.html",
    "https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html",
    "https://stacks.cdc.gov/view/cdc/45951/cdc_45951_DS2.pdf",
    "https://www.gov.br/saude/pt-br/composicao/saps/vigilancia-alimentar-e-nutricional/arquivos/orientacoes-para-a-coleta-e-analise-de-dados-antropometricos-em-servicos-de-saude",
    "https://www.cdc.gov/growth-chart-training/hcp/using-growth-charts/who-using.html",
    "https://www.cdc.gov/growth-chart-training/hcp/computer-programs/sas.html",
    "https://linhasdecuidado.saude.gov.br/portal/obesidade-no-adulto/unidade-de-atencao-primaria/rastreamento-diagnostico/",
    "https://bvsms.saude.gov.br/bvs/publicacoes/guia_organizacao_vigilancia_alimentar_nutricional.pdf",
    "https://doi.org/10.1186/1471-2431-13-59",
    "https://pmc.ncbi.nlm.nih.gov/articles/PMC10509139/",
    "Sociedade Brasileira de Pediatria, Departamento Científico de Endocrinologia. Gráficos de Crescimento para populações específicas.",
    "https://intergrowth21.ndog.ox.ac.uk/preterm/en/ManualEntry"
  ]
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  evaluate := evaluateJson
}

end MedCalc.Calculators.BmiUniversal
