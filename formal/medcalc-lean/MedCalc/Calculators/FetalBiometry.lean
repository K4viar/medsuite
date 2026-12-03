module

import MedCalc.NormalDistribution
public import MedCalc.Types
public import MedCalc.Math
public import MedCalc.FloatDecimal

public section

namespace MedCalc.Calculators.FetalBiometry

open MedCalc.Json MedCalc.Types MedCalc.Math

inductive Measurement where
  | biparietal
  | head
  | abdominal
  | femur
  | weight
  deriving DecidableEq

private def measurements : Array Measurement := #[.biparietal, .head, .abdominal, .femur, .weight]

structure Reference where
  id : String
  name : String
  label : String
  category : String
  minWeek : Nat
  maxWeek : Nat
  unit : String
  plausibilityMin : Float
  plausibilityMax : Float
  sd : Float
  isLogScale : Bool := false

def Measurement.reference : Measurement → Reference
  | .biparietal => ⟨"bpd", "BPD", "Diâmetro Biparietal", "cabeca", 12, 40, "mm", 10, 120, 3, false⟩
  | .head => ⟨"hc_hadlock", "HC Hadlock", "Circunferência Cefálica (Hadlock)", "cabeca", 12, 40, "mm", 50, 400, 10, false⟩
  | .abdominal => ⟨"ac_hadlock", "AC Hadlock", "Circunferência Abdominal (Hadlock)", "abdomen", 12, 40, "mm", 30, 400, 13.4, false⟩
  | .femur => ⟨"femur_hadlock", "Femur Hadlock", "Fêmur (Hadlock)", "extremidades", 12, 40, "mm", 5, 90, 3, false⟩
  | .weight => ⟨"efw_hadlock", "EFW by GA (Hadlock 1991)", "PFE informado — curva por IG", "doppler", 10, 40, "g", 10, 5000, 0.12, true⟩

def Measurement.isExtrapolated (measurement : Measurement) (gestationalDays : Nat) : Bool :=
  decide (gestationalDays < 7 * measurement.reference.minWeek ∨
    7 * measurement.reference.maxWeek < gestationalDays)

theorem measurement_scale_references_are_unflagged_exactly_from_12_through_40_weeks
    (measurement : Measurement) (ageDays : Nat) (notWeight : measurement ≠ .weight) :
    measurement.isExtrapolated ageDays = false ↔ 84 ≤ ageDays ∧ ageDays ≤ 280 := by
  cases measurement
  case weight => exact False.elim (notWeight rfl)
  all_goals
    rw [Measurement.isExtrapolated, decide_eq_false_iff_not]
    simp only [Measurement.reference]
    omega

theorem weight_reference_is_unflagged_exactly_from_10_through_40_weeks (ageDays : Nat) :
    Measurement.weight.isExtrapolated ageDays = false ↔ 70 ≤ ageDays ∧ ageDays ≤ 280 := by
  rw [Measurement.isExtrapolated, decide_eq_false_iff_not]
  simp only [Measurement.reference]
  omega

private def minWeeks : Nat := 10
private def maxWeeks : Nat := 42
private def maxDays : Nat := 6

structure Age where
  weeks : Nat
  days : Nat

def Age.toDays (age : Age) : Nat := 7 * age.weeks + age.days

def Age.fractionalWeeks (age : Age) : ExactRat := ⟨age.toDays, 7, by decide⟩

private def parseAge (input : Value) : Option Age := do
  let weeks ← input.getInt? "gaWeeks"
  let days ← input.getInt? "gaDays"
  guard (Int.ofNat minWeeks ≤ weeks && weeks ≤ Int.ofNat maxWeeks && 0 ≤ days && days ≤ Int.ofNat maxDays)
  return ⟨weeks.toNat, days.toNat⟩

private def round (value factor : Float) : Float :=
  let scaled := value * factor
  let whole := scaled.floor
  let rounded := if scaled - whole < 0.5 then whole else whole + 1
  rounded / factor

def polynomial (w : ExactRat) (c₀ c₁ c₂ c₃ : Int) (scale : Nat)
    (h : 0 < scale := by decide) : ExactRat :=
  let n := w.num
  let d : Int := w.den
  ⟨((c₃ * n + c₂ * d) * n + c₁ * d^2) * n + c₀ * d^3,
   scale * w.den^3, Nat.mul_pos h (Nat.pow_pos w.denPos)⟩

def Measurement.referenceMean (measurement : Measurement) (weeks : ExactRat) : ExactRat :=
  match measurement with
  | .biparietal => polynomial weeks (-3080000) 410000 0 (-61) 100000
  | .head => polynomial weeks (-114800000) 15600000 0 (-2548) 1000000
  | .abdominal => polynomial weeks (-1330000) 161000 (-998) 0 10000
  | .femur => polynomial weeks (-39100) 4270 (-34) 0 1000
  | .weight => polynomial weeks 57800 33200 (-354) 0 100000

theorem polynomial_in_published_form (w : ExactRat) (a b c e : Int) (scale : Nat)
    (h : 0 < scale) :
    (polynomial w a b c e scale h).num =
      a * (w.den : Int)^3 + b * w.num * (w.den : Int)^2 +
      c * w.num^2 * (w.den : Int) + e * w.num^3 := by
  simp only [polynomial]
  grind

theorem hadlock_table_iii_length_equations (w : ExactRat) :
    Measurement.biparietal.referenceMean w = polynomial w (-3080000) 410000 0 (-61) (1000000/10) ∧
    Measurement.head.referenceMean w = polynomial w (-114800000) 15600000 0 (-2548) (10000000/10) ∧
    Measurement.abdominal.referenceMean w = polynomial w (-1330000) 161000 (-998) 0 (100000/10) ∧
    Measurement.femur.referenceMean w = polynomial w (-39100) 4270 (-34) 0 (10000/10) := by
  exact ⟨rfl, rfl, rfl, rfl⟩

theorem hadlock_weight_log_equation (w : ExactRat) :
    Measurement.weight.referenceMean w = polynomial w 57800 33200 (-354) 0 100000 := by
  rfl

inductive ZBand where
  | within
  | outside
  | extreme
  deriving DecidableEq

private def ZBand.toString : ZBand → String
  | .within => "within"
  | .outside => "outside"
  | .extreme => "extreme"

def zBand (zScore : Float) : ZBand :=
  if zScore.abs >= 3 then .extreme else if zScore.abs > 2 then .outside else .within

inductive GrowthBand where
  | none
  | verySmall
  | small
  | large
  deriving DecidableEq

private def GrowthBand.toString : GrowthBand → String
  | .none => "none"
  | .verySmall => "very-small"
  | .small => "small"
  | .large => "large"

def Measurement.growthBand (measurement : Measurement) (percentile : Float) : GrowthBand :=
  if measurement == .abdominal || measurement == .weight then
    if percentile < 3 then .verySmall
    else if percentile < 10 then .small
    else if percentile > 90 then .large
    else .none
  else .none

theorem growth_flags_are_exclusive_to_ac_and_supplied_weight
    (measurement : Measurement) (percentile : Float)
    (notAc : measurement ≠ .abdominal) (notWeight : measurement ≠ .weight) :
    measurement.growthBand percentile = .none := by
  cases measurement <;> simp [Measurement.growthBand] at *

theorem ac_and_pfe_below_third_percentile_get_very_small_flag
    (percentile : Float) (below : percentile < 3) :
    Measurement.abdominal.growthBand percentile = .verySmall ∧
      Measurement.weight.growthBand percentile = .verySmall := by
  simp [Measurement.growthBand, below]

theorem z_band_extreme_has_priority (z : Float) (threshold : z.abs >= 3) : zBand z = .extreme := by
  simp [zBand, threshold]

def status (outOfRange extrapolated : Bool) (z : ZBand) (growth : GrowthBand) : String :=
  if outOfRange then "out-of-range"
  else if z == .extreme then "extreme-z"
  else if z == .outside then "abnormal-z"
  else if growth == .verySmall || growth == .small then "small-growth"
  else if growth == .large then "large-growth"
  else if extrapolated then "extrapolated"
  else "within"

theorem technical_outlier_has_status_priority (extrapolated : Bool) (z : ZBand) (growth : GrowthBand) :
    status true extrapolated z growth = "out-of-range" := by
  simp [status]

private structure Result where
  measurement : Measurement
  value : Float
  mean : Float
  zScore : Float
  percentile : Float
  isExtrapolated : Bool
  isOutOfRange : Bool
  zBand : ZBand
  growthBand : GrowthBand

private def evaluateMeasurement (measurement : Measurement) (age : Age) (value : Float) : Option Result := do
  let reference := measurement.reference
  let exactMean := measurement.referenceMean age.fractionalWeeks
  let meanReference := Float.ofInt exactMean.num / Float.ofNat exactMean.den
  let comparable := if reference.isLogScale then value.log else value
  let rawZ := (comparable - meanReference) / reference.sd
  let zScore := round rawZ 100
  let percentile := MedCalc.NormalDistribution.normalCdfPercent rawZ
  let mean := match measurement with
    | .weight => round meanReference.exp 1
    | .biparietal => round meanReference 100
    | _ => round meanReference 10
  guard (zScore.isFinite && percentile.isFinite && mean.isFinite)
  return {
    measurement, value, mean, zScore, percentile
    isExtrapolated := measurement.isExtrapolated age.toDays
    isOutOfRange := value < reference.plausibilityMin || value > reference.plausibilityMax
    zBand := zBand rawZ
    growthBand := measurement.growthBand percentile
  }

private def Result.toJson (result : Result) : Value :=
  let reference := result.measurement.reference
  let number := fun value => Value.num (MedCalc.FloatDecimal.toJsonNum value)
  .obj #[
    ("id", .str reference.id), ("label", .str reference.label), ("unit", .str reference.unit),
    ("value", number result.value), ("mean", number result.mean), ("sd", number reference.sd),
    ("sdScale", .str (if reference.isLogScale then "natural-log" else "measurement")),
    ("zScore", number result.zScore), ("percentile", number result.percentile),
    ("isExtrapolated", .bool result.isExtrapolated), ("isOutOfRange", .bool result.isOutOfRange),
    ("assessment", .obj #[
      ("zBand", .str result.zBand.toString), ("growthBand", .str result.growthBand.toString),
      ("status", .str (status result.isOutOfRange result.isExtrapolated result.zBand result.growthBand))
    ])
  ]

private def interpret (age : Age) (results : Array Result) : ClinicalInterpretation := Id.run do
  let extrapolated := (results.filter (·.isExtrapolated)).size
  let outOfRange := (results.filter (·.isOutOfRange)).size
  let abnormalZ := (results.filter (·.zBand != .within)).size
  let extremeZ := (results.filter (·.zBand == .extreme)).size
  let verySmall := results.any (·.growthBand == .verySmall)
  let small := verySmall || results.any (·.growthBand == .small)
  let large := results.any (·.growthBand == .large)
  let mut warnings := #[]
  if extrapolated > 0 then
    warnings := warnings.push ⟨.caution,
      s!"{extrapolated} medida(s) foram extrapoladas fora da faixa gestacional de referência."⟩
  if outOfRange > 0 then
    warnings := warnings.push ⟨.caution,
      s!"{outOfRange} medida(s) ficaram fora do limite técnico de plausibilidade aceito pelo módulo. Confirme unidade e digitação."⟩
  if abnormalZ > 0 then
    let extreme := if extremeZ > 0 then s!"; {extremeZ} com |z| ≥3" else ""
    warnings := warnings.push ⟨if extremeZ > 0 then .danger else .caution,
      s!"{abnormalZ} medida(s) apresentaram |z| >2{extreme}. Confirme medida, idade gestacional e referência antes de interpretar."⟩
  if verySmall then
    warnings := warnings.push ⟨.caution,
      "Com IG confiável e medidas dentro da faixa de referência, CA ou PFE abaixo de P3 pode preencher o critério biométrico isolado para restrição do crescimento fetal na ausência de anomalias congênitas. Confirme datação e medida, e avalie o exame completo e o Doppler."⟩
  else if small then
    warnings := warnings.push ⟨.caution,
      "CA e/ou PFE abaixo do percentil 10 exigem avaliação do exame completo, Doppler e evolução seriada quando indicados; um ponto isolado não diagnostica restrição de crescimento fetal."⟩
  if large then
    warnings := warnings.push ⟨.caution,
      "CA e/ou PFE acima do percentil 90 exigem correlação com o exame completo e o contexto materno; um ponto isolado não diagnostica macrossomia."⟩
  return {
    severity := if outOfRange > 0 || extremeZ > 0 || verySmall then .moderate
      else if extrapolated > 0 || abnormalZ > 0 || small || large then .low else .none
    summary := s!"{results.size} medida(s) avaliadas em {age.weeks} semanas e {age.days} dias."
    recommendationLevel := if small || large || abnormalZ > 0 then .recommend else .consider
    recommendations := #[
      "Interpretar percentis e escores Z no contexto do exame ultrassonográfico completo.",
      "Não usar biometria tardia para redatar uma gestação cuja DPP já foi estabelecida; crescimento exige comparação longitudinal entre exames."
    ]
    warnings
  }

private def isWhitespace (c : Char) : Bool :=
  let n := c.toNat
  (9 ≤ n && n ≤ 13) || n == 32 || n == 160 || n == 5760 ||
    (8192 ≤ n && n ≤ 8202) || n == 8232 || n == 8233 || n == 8239 ||
    n == 8287 || n == 12288 || n == 65279

private def trim (value : String) : List Char :=
  value.toList.dropWhile isWhitespace |>.reverse.dropWhile isWhitespace |>.reverse

private def parseMeasurement (measurement : Measurement) (chars : List Char) : Option Float := do
  let (integer, suffix) := chars.span Char.isDigit
  guard (!integer.isEmpty && (integer.length == 1 || integer.head? != some '0'))
  let (fraction, suffix) ← match suffix with
    | '.' :: rest | ',' :: rest =>
      let (digits, suffix) := rest.span Char.isDigit
      if digits.isEmpty then none else some (digits, suffix)
    | _ => some ([], suffix)
  let unit := String.ofList (suffix.dropWhile isWhitespace) |>.toLower
  let baseUnit := measurement.reference.unit
  let multiplier : Float ← if unit.isEmpty || unit == baseUnit then
      if baseUnit == "g" && fraction.length == 3 && integer != ['0'] then none else some 1
    else if baseUnit == "mm" && unit == "cm" then some 10
    else if baseUnit == "g" && unit == "kg" then some 1000
    else none
  let mantissa ← (String.ofList (integer ++ fraction)).toNat?
  let quantity : JsonNum := {mantissa, exp := -(Int.ofNat fraction.length)}
  let value := quantity.toFloat * multiplier
  guard (value > 0 && value.isFinite)
  return value

private def measurementError (reference : Reference) : String :=
  if reference.unit == "g" then
    s!"Valor inválido para {reference.label}. Use gramas sem separador de milhar (ex.: 1000) ou kg explícitos (ex.: 1,0 kg)."
  else s!"Valor inválido para {reference.label}."

private structure Measurements where
  valid : Array (Measurement × Float) := #[]
  errors : Array (String × String) := #[]

private def readMeasurements (entries : Array (String × Value)) : Measurements := Id.run do
  let mut result : Measurements := {}
  for (key, value) in entries do
    let .str text := value | continue
    let chars := trim text
    if chars.isEmpty then continue
    if let some measurement := measurements.find? (fun measure => measure.reference.id == key) then
      if let some parsed := parseMeasurement measurement chars then
        result := {result with valid := result.valid.push (measurement, parsed)}
      else
        result := {result with errors := result.errors.push (key, measurementError measurement.reference)}
    else
      result := {result with errors := result.errors.push (key, s!"Medida não suportada: {key}.")}
  return result

def calculatorId : String := "fetal-biometry"
def clinicalVersion : String := "1.3.0"

def verification : VerificationReport := {
  status := .partiallyVerified
  provenProperties := #[
    "Os quatro polinômios da Tabela III e a regressão logarítmica de 1991 usam coeficientes racionais exatos para qualquer idade. As janelas foram demonstradas em dias completos.",
    "Apenas CA e PFE recebem classificação de crescimento. P abaixo de 3 marca tamanho muito pequeno nesses dois parâmetros.",
    "O escore Z extremo tem precedência sobre as demais bandas Z e o limite técnico tem precedência no status exibido."
  ]
  unverifiedScope := #[
    "Equações e normalização clínica conferidas com as fontes. Aritmética IEEE 754 binary64, logaritmo, exponencial e a aproximação da normal não foram formalmente provados. Valores muito próximos a limites podem refletir arredondamento ou diferenças de biblioteca numérica.",
    "A aproximação 7.1.26 de Abramowitz–Stegun tem erro publicado de até 0,0000075 ponto percentual na CDF em aritmética real. Esse limite não inclui arredondamento do cálculo em binary64.",
    "As regressões e a IG em semanas são racionais exatas. A transformação em binary64 precede o logaritmo, o percentil e a exibição. A média e o escore Z são arredondados apenas para apresentação.",
    "O PFE já informado é comparado com a regressão logarítmica de Hadlock 1991, com DP 0,12. Os percentis da tabela impressa divergem dos da equação, em particular próximo ao P10. O módulo não estima o PFE.",
    "A Tabela III de 1984 tabula medidas por idade de 12 a 40 semanas. O intervalo de 12 a 42 semanas na Tabela I pertence à estimativa inversa de idade por medida.",
    "O intervalo de PFE do aplicativo segue a tabela publicada de 10 a 40 semanas. As curvas descrevem as coortes históricas dos estudos. A validade clínica em populações contemporâneas não foi demonstrada."
  ]
}

private def invalid (reason : String) (errors : Array (String × String) := #[]) : Value :=
  errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason errors

private def ageError : String :=
  "Idade gestacional inválida. Informe de 10 semanas e 0 dias a 42 semanas e 6 dias."

def evaluate (input : Value) : Value := Id.run do
  let some (.obj entries) := input.getField? "measurements" | return invalid ageError
  let read := readMeasurements entries
  let some age := parseAge input | return invalid ageError read.errors
  if entries.any (fun (_, value) => match value with | .str _ => false | _ => true) then
    return invalid ageError read.errors
  if let some (_, reason) := read.errors[0]? then return invalid reason read.errors
  if read.valid.isEmpty then return invalid "Informe ao menos uma medida biométrica."
  let mut results := #[]
  let mut errors := #[]
  for (measurement, value) in read.valid do
    if let some result := evaluateMeasurement measurement age value then
      results := results.push result
    else
      let reference := measurement.reference
      errors := errors.push (reference.id, s!"Valor inválido para {reference.label}. O cálculo excede a faixa numérica.")
  if let some (_, reason) := errors[0]? then return invalid reason errors
  return okEnvelope calculatorId clinicalVersion verification (.obj #[
    ("gaWeeks", Value.ofNat age.weeks), ("gaDays", Value.ofNat age.days),
    ("totalMeasurements", Value.ofNat results.size), ("results", .arr (results.map Result.toJson)),
    ("interpretation", (interpret age results).toJson)
  ])

private def integer (lower upper : Nat) : Value := .obj #[
  ("type", .str "integer"), ("minimum", Value.ofNat lower), ("maximum", Value.ofNat upper)
]

private def ageSchemas : Array (String × Value) := #[
  ("gaWeeks", integer minWeeks maxWeeks), ("gaDays", integer 0 maxDays)
]

private def measurementSchema (measurement : Measurement) : String × Value :=
  let reference := measurement.reference
  (reference.id, .obj #[
    ("type", .str "string"), ("title", .str reference.label),
    ("description", .str (if reference.unit == "mm" then
      "Medida positiva em mm, com unidade opcional mm ou cm."
      else "PFE já estimado em g, com unidade opcional g ou kg. Sem separador de milhar.")),
    ("x-medcalc-display", .obj #[
      ("name", .str reference.name), ("category", .str reference.category), ("unit", .str reference.unit),
      ("minGa", Value.ofNat reference.minWeek), ("maxGa", Value.ofNat reference.maxWeek)
    ])
  ])

def inputSchema : Value :=
  Schema.object (ageSchemas.push ("measurements", Schema.object #[] (measurements.map measurementSchema)))

def resultSchema : Value :=
  let assessment := Schema.object #[
    ("zBand", Schema.stringEnum #["within", "outside", "extreme"]),
    ("growthBand", Schema.stringEnum #["none", "very-small", "small", "large"]),
    ("status", Schema.stringEnum #["out-of-range", "extreme-z", "abnormal-z", "small-growth", "large-growth", "extrapolated", "within"])
  ]
  let row := Schema.object #[
    ("id", Schema.stringEnum (measurements.map (·.reference.id))), ("label", Schema.string),
    ("unit", Schema.stringEnum #["mm", "g"]), ("value", Schema.number), ("mean", Schema.number),
    ("sd", Schema.number), ("sdScale", Schema.stringEnum #["measurement", "natural-log"]),
    ("zScore", Schema.number), ("percentile", Schema.number), ("isExtrapolated", Schema.boolean),
    ("isOutOfRange", Schema.boolean), ("assessment", assessment)
  ]
  Schema.object (ageSchemas ++ #[
    ("totalMeasurements", Schema.integer), ("results", Schema.array row),
    ("interpretation", ClinicalInterpretation.schema)
  ])

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Hadlock et al. Radiology 1984;152:497–501. Tabela III. https://doi.org/10.1148/radiology.152.2.6739822"
        url := "https://obgyn.utoronto.ca/sites/default/files/Hadlock%20Radiology%201984.pdf"
        version := "Hadlock et al. Radiology. 1984;152:497–501"
        artifact := none },
      { id := "reference-2"
        citation := "Hadlock et al. Radiology 1991;181:129–133. https://pubmed.ncbi.nlm.nih.gov/1887021/"
        url := "https://obgyn.utoronto.ca/sites/default/files/Hadlock%20Growth%20Chart-Radiology-1991.pdf"
        version := "1991" },
      { id := "reference-3"
        citation := "Roberts et al. AJOG 2025. https://doi.org/10.1016/j.ajog.2025.03.032"
        url := "https://doi.org/10.1016/j.ajog.2025.03.032"
        version := "2025" },
      { id := "reference-4"
        citation := "ISUOG 2019. https://doi.org/10.1002/uog.20272"
        url := "https://doi.org/10.1002/uog.20272"
        version := "2019" },
      { id := "reference-5"
        citation := "Abramowitz e Stegun. Handbook of Mathematical Functions, §7.1.26. https://digital.library.unt.edu/ark:/67531/metadc40302/m1/315/"
        url := "https://personal.math.ubc.ca/~cbm/aands/page_299.htm"
        version := "National Bureau of Standards, Applied Mathematics Series 55, p. 299, §7.1.26" },
      { id := "reference-6"
        citation := "FEBRASGO. Ultrassonografia obstétrica do terceiro trimestre da gestação. Femina. 2025;53(6):831–835."
        url := "https://docs.bvsalud.org/biblioref/2025/09/1619912/femina-2025-536-831-835.pdf"
        version := "Protocolo de Obstetrícia nº 43, 2025" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: docs/clinical-references/medcalc/references/fetal-biometry.md. Interpretação documentada; não é a publicação científica original."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/fetal-biometry.md", sha256 := "c1a5d983125c24909345ec32f0fe5c8b5db12c60d86d8b0d269b92a82366ca08" } }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Hadlock 1984 fornece regressões por idade gestacional para DBP, CC, CA e fêmur; SDs de 3, 10, 13,4 e 3 mm, respectivamente. O app converte cm para mm."
        sources := #[{ sourceId := "reference-1", locator := "Tabela III, p. 500: notas com quatro regressões e desvios-padrão" }]
        declarations := #["MedCalc.Calculators.FetalBiometry.Measurement.reference", "MedCalc.Calculators.FetalBiometry.Measurement.referenceMean", "MedCalc.Calculators.FetalBiometry.evaluate"]
        theorems := #["MedCalc.Calculators.FetalBiometry.hadlock_table_iii_length_equations", "MedCalc.Calculators.FetalBiometry.polynomial_in_published_form"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferidas regressões e SDs no artigo primário em PDF. A tabela imprime os resultados em centímetros e explicita o DP de cada medida no rodapé." },
      { id := "formula-2"
        kind := .formula
        statement := "PFE já estimado é comparado à curva ln(PFE)=0,578+0,332×IG−0,00354×IG² com SD 0,12; z-score e percentil seguem regressão, sem interpolar a tabela de percentis impressa."
        sources := #[{ sourceId := "reference-2", locator := "Resultados, p. 131, equação do peso em gramas e DP. Tabela 1, p. 130, semanas 10–40" }, { sourceId := "reference-3", locator := "Resumo, Results e Conclusion, comparação das classificações do P10 pela equação e pela tabela" }, { sourceId := "reference-5", locator := "p. 299, § 7.1.26, aproximação de erf com cinco coeficientes e erro absoluto inferior a 1,5×10⁻⁷" }]
        declarations := #["MedCalc.Calculators.FetalBiometry.Measurement.reference", "MedCalc.Calculators.FetalBiometry.Measurement.referenceMean", "MedCalc.NormalDistribution.normalCdfPercent"]
        theorems := #["MedCalc.Calculators.FetalBiometry.hadlock_weight_log_equation", "MedCalc.Calculators.FetalBiometry.polynomial_in_published_form"]
        support := .sourceVerified
        notes := "Comparados os três coeficientes e o DP em log natural com os resultados de Hadlock. Roberts relata discrepância clínica perto do P10. Conferidos os coeficientes e o limite de erro da aproximação de erf no manual matemático." },
      { id := "domain-1"
        kind := .domain
        statement := "O app sinaliza extrapolação fora de 12–40 semanas para medidas lineares e 10–40 para peso; dados em dias não eliminam a incerteza do modelo."
        sources := #[{ sourceId := "reference-1", locator := "p. 500, Tabela III, primeira e última linhas" }, { sourceId := "reference-2", locator := "p. 130, Tabela 1, primeira e última semanas" }]
        declarations := #["MedCalc.Calculators.FetalBiometry.Measurement.isExtrapolated", "MedCalc.Calculators.FetalBiometry.Age.toDays", "MedCalc.Calculators.FetalBiometry.Age.fractionalWeeks"]
        theorems := #["MedCalc.Calculators.FetalBiometry.measurement_scale_references_are_unflagged_exactly_from_12_through_40_weeks", "MedCalc.Calculators.FetalBiometry.weight_reference_is_unflagged_exactly_from_10_through_40_weeks"]
        support := .sourceVerified
        notes := "Ambos os intervalos correspondem às idades tabuladas para esta direção das regressões. Os limites de entrada do aplicativo também permitem extrapolação sinalizada." },
      { id := "classification-1"
        kind := .classification
        statement := "CA ou PFE abaixo de P10 ou acima de P90 sinalizam tamanho pequeno ou grande para a idade gestacional. Abaixo de P3, a medida pode preencher o critério isolado para restrição de crescimento na ausência de anomalias congênitas."
        sources := #[{ sourceId := "reference-4", locator := "ISUOG 2019, pp. 715–716 e 718–719, definições de SGA/LGA e Tabela 2, consenso sobre FGR" }, { sourceId := "reference-6", locator := "p. 833, Biometria fetal: necessidade de datação prévia para avaliar crescimento" }]
        declarations := #["MedCalc.Calculators.FetalBiometry.Measurement.growthBand"]
        theorems := #["MedCalc.Calculators.FetalBiometry.growth_flags_are_exclusive_to_ac_and_supplied_weight", "MedCalc.Calculators.FetalBiometry.ac_and_pfe_below_third_percentile_get_very_small_flag"]
        support := .sourceVerified
        notes := "Conferidos os critérios de tamanho e as condições da Tabela 2. O aplicativo sinaliza achados sem confirmar datação, anomalias ou Doppler." },
      { id := "technical-flags"
        kind := .classification
        statement := "Os limites técnicos de plausibilidade e os alertas de |z| acima de 2 ou a partir de 3 orientam a conferência da medida, unidade e datação."
        sources := #[{ sourceId := "documentation-1", locator := "Runtime rules" }]
        declarations := #["MedCalc.Calculators.FetalBiometry.zBand", "MedCalc.Calculators.FetalBiometry.status"]
        theorems := #["MedCalc.Calculators.FetalBiometry.z_band_extreme_has_priority", "MedCalc.Calculators.FetalBiometry.technical_outlier_has_status_priority"]
        support := .projectDecision
        notes := "Estes alertas de entrada e apresentação são limites operacionais do aplicativo." }
    ]
    publicDocs := #[
      { toolId := some "fetal-biometry"
        method := "Comparação de biometria fetal já medida com curvas Hadlock por idade gestacional conhecida: DBP, CC, CA e fêmur pelo conjunto Hadlock 1984 e PFE já estimado pela curva de peso Hadlock 1991."
        population := "Gestação com idade gestacional previamente estabelecida. O runtime aceita IG 10s0d–42s6d; as fórmulas têm domínios próprios e valores fora deles podem continuar calculáveis somente com a sinalização de extrapolação configurada."
        variant := "Conjunto deliberadamente estreito: somente DBP/CC/CA/fêmur Hadlock 1984 e comparação de PFE Hadlock 1991. O PFE é entrada pronta, não fórmula de peso a partir da biometria. A variante de percentil usa regressão/log-SD, não interpolação da tabela impressa."
        calculation := "IG contínua = semanas + dias/7. Médias: DBP = (−3,08 + 0,41×IG − 0,000061×IG³)×10 mm, SD 3 mm; CC = (−11,48 + 1,56×IG − 0,0002548×IG³)×10 mm, SD 10 mm; CA = (−13,3 + 1,61×IG − 0,00998×IG²)×10 mm, SD 13,4 mm; fêmur = (−3,91 + 0,427×IG − 0,0034×IG²)×10 mm, SD 3 mm. PFE: ln(peso[g]) = 0,578 + 0,332×IG − 0,00354×IG², SD logarítmico 0,12. Percentil vem da CDF normal do z bruto; não é truncado em P1/P99."
        thresholds := "O z bruto define |z|>2 e |z|≥3. O tamanho fetal usa CA/PFE <P10 ou >P90. CA/PFE <P3 pode constituir critério isolado de restrição de crescimento na gestação corretamente datada, sem malformação. Domínio das medidas de 12s0d a 40s0d e do peso de 10s0d a 40s0d."
        interpretation := "Percentis e z-scores são auxiliares de um exame ultrassonográfico completo. CA/PFE fora de P10–P90 exigem correlação com anatomia, Doppler quando indicado, contexto materno e trajetória. Biometria tardia não deve redatar uma DPP já estabelecida."
        limitations := "As curvas Hadlock derivam de populações históricas e não são padrão universal para toda população. Erro de medida e de PFE é clinicamente relevante. O runtime usa a equação impressa de Hadlock 1991 para percentis; a própria publicação contém valores tabulares que não coincidem exatamente com essa equação. Os limites técnicos de plausibilidade da interface não são limites clínicos."
        inputs := #[
          { label := "Idade gestacional", unit := "semanas inteiras + dias 0–6" },
          { label := "DBP", unit := "mm ou cm explícitos" },
          { label := "CC Hadlock", unit := "mm ou cm explícitos" },
          { label := "CA Hadlock", unit := "mm ou cm explícitos" },
          { label := "Comprimento do fêmur Hadlock", unit := "mm ou cm explícitos" },
          { label := "PFE já calculado", unit := "g ou kg explícitos", notes := some "A ferramenta não estima PFE a partir dos quatro componentes" }
        ]
        sources := #[
          { id := "hadlock1984"
            reference := .evidence "reference-1" (some "Hadlock FP, Deter RL, Harrist RB, Park SK. Estimating fetal age: computer-assisted analysis of multiple fetal growth parameters. Radiology. 1984;152:497–501. DOI: 10.1148/radiology.152.2.6739822.") none
            role := "definition"
            supports := #["method", "population", "inputs", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela III, equações diretas de medidas por idade gestacional: quatro regressões, desvios-padrão e domínio de 12–40 semanas. A Tabela I estima idade a partir das medidas." },
          { id := "loincBpd33198"
            reference := .publicContext "LOINC 33198-3. Fetal biparietal diameter estimated from gestational age by Hadlock 1984." (some "https://loinc.org/33198-3")
            role := "context"
            supports := #["calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Equação conferida: DBP = −3,08 + 0,41×IG − 0,000061×IG³, SD 0,3 cm; registro publica entrada 12–40 semanas." },
          { id := "loincHc33173"
            reference := .publicContext "LOINC 33173-6. Fetal head circumference estimated from gestational age by Hadlock 1984." (some "https://loinc.org/33173-6")
            role := "context"
            supports := #["calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Equação conferida: CC = −11,48 + 1,56×IG − 0,0002548×IG³, SD 1 cm; registro publica entrada 12–40 semanas." },
          { id := "loincAc33146"
            reference := .publicContext "LOINC 33146-2. Fetal abdominal circumference estimated from gestational age by Hadlock 1984." (some "https://loinc.org/33146-2")
            role := "context"
            supports := #["calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Equação conferida: CA = −13,3 + 1,61×IG − 0,00998×IG², SD 1,34 cm; registro publica entrada 12–40 semanas." },
          { id := "loincFl33166"
            reference := .publicContext "LOINC 33166-0. Fetal femur diaphysis length estimated from gestational age by Hadlock 1984." (some "https://loinc.org/33166-0")
            role := "context"
            supports := #["calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Equação conferida: CF = −3,91 + 0,427×IG − 0,0034×IG², SD 0,3 cm." },
          { id := "hadlock1991"
            reference := .evidence "reference-2" (some "Hadlock FP, Harrist RB, Martinez-Poyer J. In utero analysis of fetal growth: a sonographic weight standard. Radiology. 1991;181:129–133. DOI: 10.1148/radiology.181.1.1887021.") none
            role := "definition"
            supports := #["method", "population", "thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resultados e equação de ln(peso): coeficientes, desvio-padrão logarítmico de 0,12 e domínio de 10 a 40 semanas." },
          { id := "loincEfw33162"
            reference := .publicContext "LOINC 33162-9. Fetal body weight estimated from gestational age by Hadlock 1991." (some "https://loinc.org/33162-9")
            role := "context"
            supports := #["calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Equação conferida: ln(PFE[g]) = 0,578 + 0,332×IG − 0,00354×IG², faixa 10–40 semanas; registro resume SD como 12,7%." },
          { id := "roberts2025"
            reference := .publicContext "Roberts AW, et al. Revisiting the Hadlock 1991 population reference for estimated fetal weight. Am J Obstet Gynecol. 2025. PMID: 40157521." (some "https://pubmed.ncbi.nlm.nih.gov/40157521/")
            role := "limitation"
            supports := #["calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Reanálise conferida: a equação impressa e os valores críticos da tabela de Hadlock 1991 não produzem percentis idênticos, com impacto possível na classificação próxima aos limites." },
          { id := "isuogBiometry2019"
            reference := .publicContext "ISUOG Practice Guidelines: ultrasound assessment of fetal biometry and growth. Ultrasound Obstet Gynecol. 2019;53:715–723." (some "https://www.isuog.org/static/d0d105b5-65b1-47f1-b4aa8b5e99afa1a6/ISUOG-Practice-Guidelines-ultrasound-fetal-biometry-growth.pdf")
            role := "context"
            supports := #["population", "inputs", "thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Diretriz conferida: datação precoce por CRL é preferível; uma DPP estabelecida por exame acurado não deve ser recalculada por biometria posterior; DBP/CC/CA/CF e PFE entre P10–P90 são referências usuais de tamanho, com crescimento avaliado longitudinalmente." },
          { id := "febrasgoBiometry2025"
            reference := .publicContext "FEBRASGO. Protocolo de Obstetrícia nº 43: Ultrassonografia obstétrica do terceiro trimestre. Femina. 2025." (some "https://www.febrasgo.org.br/media/k2/attachments/FeminaZ06Z2025.pdf")
            role := "context"
            supports := #["population", "inputs", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Trecho de biometria fetal conferido: parâmetros usuais no terceiro trimestre incluem DBP, CC, CA e CF; quando IG já foi definida, biometria serve para estimativa de peso e avaliação de crescimento, não para redatar rotineiramente." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "As medidas usam as equações e os limites da Tabela III de 1984. Para o peso, a equação impressa de 1991 produz diferenças em relação à tabela de percentis do mesmo artigo." }
        discrepancies := #[
          { claim := "A equação e a tabela de percentis Hadlock 1991 são numericamente equivalentes."
            observed := "A implementação usa z = [ln(PFE) − média log]/0,12; Roberts 2025 demonstrou discrepâncias entre a equação impressa e valores críticos da tabela original."
            sources := #["hadlock1991", "loincEfw33162", "roberts2025"]
            nature := "Divergência interna da fonte histórica com impacto próximo a percentis críticos."
            humanDecision := "Escolher conscientemente equação versus tabela/chart institucional; não alternar o padrão silenciosamente em torno de P10/P90." }
        ] }
    ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "Biometria Fetal"
  category := "obstetrics-fetal"
  description := "Percentis e escores Z de DBP, CC, CA, fêmur e PFE já estimado nas curvas de Hadlock."
  clinicalVersion
  verification
  references := #[
    "Hadlock et al. Radiology 1984;152:497–501. Tabela III. https://doi.org/10.1148/radiology.152.2.6739822",
    "Hadlock et al. Radiology 1991;181:129–133. https://pubmed.ncbi.nlm.nih.gov/1887021/",
    "Roberts et al. AJOG 2025. https://doi.org/10.1016/j.ajog.2025.03.032",
    "ISUOG 2019. https://doi.org/10.1002/uog.20272",
    "Abramowitz e Stegun. Handbook of Mathematical Functions, §7.1.26. https://digital.library.unt.edu/ark:/67531/metadc40302/m1/315/",
    "FEBRASGO. Ultrassonografia obstétrica do terceiro trimestre da gestação. Femina. 2025;53(6):831–835."
  ]
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  evaluate
}

end MedCalc.Calculators.FetalBiometry
