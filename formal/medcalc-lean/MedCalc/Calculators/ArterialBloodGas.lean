module

public import MedCalc.AnionGap
public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.ArterialBloodGas

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "interpretador-de-gasometria-arterial"
def clinicalVersion := "2.0.2"
def phRange : NumberRange := ⟨JsonNum.ofScaled 68 1, JsonNum.ofScaled 78 1⟩
def paco2Range : NumberRange := .fromNats 10 120
def bicarbonateRange : NumberRange := .fromNats 2 60
def sodiumRange : NumberRange := .fromNats 100 180
def chlorideRange : NumberRange := .fromNats 60 140
def albuminRange : NumberRange := .fromNats 1 6

structure Input where
  adult : Bool
  pregnant : Bool
  ph : JsonNum
  paco2 : JsonNum
  bicarbonate : JsonNum
  sodium : Option JsonNum
  chloride : Option JsonNum
  albumin : Option JsonNum

private def readFinite (value : Value) (key : String) : Option JsonNum :=
  (value.getNum? key).filter fun number => number.toFloat.isFinite

private def readOptional (value : Value) (key : String) : Option (Option JsonNum) :=
  if (value.getField? key).isNone then some none else (readFinite value key).map some

def parseInput (value : Value) : Option Input := do
  let adult ← value.getBool? "isAdult"
  let pregnant ← value.getBool? "isPregnant"
  let ph ← readFinite value "ph"
  let paco2 ← readFinite value "paco2MmHg"
  let bicarbonate ← readFinite value "bicarbonateMeqL"
  let sodium ← readOptional value "sodiumMeqL"
  let chloride ← readOptional value "chlorideMeqL"
  let albumin ← readOptional value "albuminGdl"
  pure { adult, pregnant, ph, paco2, bicarbonate, sodium, chloride, albumin }

private def labRanges : Array (String × NumberRange) := #[
  ("ph", phRange), ("paco2MmHg", paco2Range), ("bicarbonateMeqL", bicarbonateRange),
  ("sodiumMeqL", sodiumRange), ("chlorideMeqL", chlorideRange), ("albuminGdl", albuminRange)
]

inductive PhStatus where
  | acidemia | usual | alkalemia
  deriving DecidableEq

def PhStatus.code : PhStatus → String
  | .acidemia => "acidemia"
  | .usual => "normal"
  | .alkalemia => "alkalemia"

def PhStatus.label : PhStatus → String
  | .acidemia => "acidemia"
  | .usual => "pH na faixa usual"
  | .alkalemia => "alcalemia"

def classifyPh (ph : Float) : PhStatus :=
  if ph < 7.35 then .acidemia else if ph > 7.45 then .alkalemia else .usual

def markedDeviation (ph : Float) : Bool :=
  decide (ph ≤ 7.2 ∨ ph ≥ 7.55)

inductive Direction where
  | acidosis | alkalosis
  deriving DecidableEq

structure Interval where
  low : Float
  high : Float

def Interval.includes (range : Interval) (value : Float) : Bool :=
  decide (range.low ≤ value ∧ value ≤ range.high)

def Interval.display (range : Interval) (unit : String) : String :=
  s!"{(floatRoundedToJsonNum range.low 1).toString}-{(floatRoundedToJsonNum range.high 1).toString} {unit}"

structure CompensationRanges where
  acute : Interval
  chronic : Interval

def respiratoryRanges (direction : Direction) (paco2 : Float) : CompensationRanges :=
  match direction with
  | .acidosis =>
    let delta := (paco2 - 40) / 10
    ⟨⟨24 + delta, 24 + 2 * delta⟩, ⟨24 + 3 * delta, 24 + 4 * delta⟩⟩
  | .alkalosis =>
    let delta := (40 - paco2) / 10
    ⟨⟨24 - 2 * delta, 24 - delta⟩, ⟨24 - 5 * delta, 24 - 4 * delta⟩⟩

def metabolicRange (direction : Direction) (bicarbonate : Float) : Interval :=
  let center := match direction with
    | .acidosis => 1.5 * bicarbonate + 8
    | .alkalosis => 40 + 0.7 * (bicarbonate - 24)
  ⟨center - 2, center + 2⟩

theorem expected_metabolic_compensation (bicarbonate reading : Float) :
    ((metabolicRange .acidosis bicarbonate).includes reading = true ↔
      1.5 * bicarbonate + 8 - 2 ≤ reading ∧ reading ≤ 1.5 * bicarbonate + 8 + 2) ∧
    ((metabolicRange .alkalosis bicarbonate).includes reading = true ↔
      40 + 0.7 * (bicarbonate - 24) - 2 ≤ reading ∧ reading ≤ 40 + 0.7 * (bicarbonate - 24) + 2) := by
  exact ⟨decide_eq_true_iff, decide_eq_true_iff⟩

def associatedMetabolic (direction : Direction) (ranges : CompensationRanges)
    (bicarbonate : Float) : Option Direction :=
  match direction with
  | .acidosis =>
    if bicarbonate < ranges.acute.low then some .acidosis
    else if bicarbonate > ranges.chronic.high then some .alkalosis
    else none
  | .alkalosis =>
    if bicarbonate > ranges.acute.high then some .alkalosis
    else if bicarbonate < ranges.chronic.low then some .acidosis
    else none

def metabolicAcidosis (input : Input) : Bool := decide (input.bicarbonate.toFloat < 22)
def metabolicAlkalosis (input : Input) : Bool := decide (input.bicarbonate.toFloat > 26)
def respiratoryAcidosis (input : Input) : Bool := decide (input.paco2.toFloat > 45)
def respiratoryAlkalosis (input : Input) : Bool := decide (input.paco2.toFloat < 35)

structure Pattern where
  label : String
  respiratory : Option Direction := none
  usual : Bool := false

private def normalPhPattern (input : Input) : Pattern :=
  let bicarbonate := input.bicarbonate.toFloat
  let paco2 := input.paco2.toFloat
  let candidates : Array (Bool × Pattern) := #[
    (metabolicAcidosis input && (metabolicRange .acidosis bicarbonate).includes paco2,
      { label := "acidose metabólica compensada" }),
    (metabolicAlkalosis input && (metabolicRange .alkalosis bicarbonate).includes paco2,
      { label := "alcalose metabólica compensada" }),
    (respiratoryAcidosis input && (respiratoryRanges .acidosis paco2).chronic.includes bicarbonate,
      { label := "acidose respiratória crônica compensada", respiratory := some .acidosis }),
    (respiratoryAlkalosis input && (respiratoryRanges .alkalosis paco2).chronic.includes bicarbonate,
      { label := "alcalose respiratória crônica compensada", respiratory := some .alkalosis })
  ]
  match ((candidates.filter Prod.fst).map Prod.snd).toList with
  | [candidate] => candidate
  | [] =>
    if metabolicAcidosis input && respiratoryAlkalosis input then
      { label := "pH normal com HCO3 e PaCO2 baixos: compensação fora da faixa ou distúrbio misto" }
    else if metabolicAlkalosis input && respiratoryAcidosis input then
      { label := "pH normal com HCO3 e PaCO2 elevados: compensação fora da faixa ou distúrbio misto" }
    else if metabolicAcidosis input then { label := "acidose metabólica compensada ou mista" }
    else if metabolicAlkalosis input then { label := "alcalose metabólica compensada ou mista" }
    else if respiratoryAcidosis input then
      { label := "acidose respiratória compensada ou mista", respiratory := some .acidosis }
    else if respiratoryAlkalosis input then
      { label := "alcalose respiratória compensada ou mista", respiratory := some .alkalosis }
    else { label := "sem distúrbio ácido-base evidente", usual := true }
  | multiple =>
    { label := s!"pH normal com padrões compensatórios sobrepostos ({String.intercalate " ou " (multiple.map Pattern.label)})" }

def primaryPattern (input : Input) (status : PhStatus) : Pattern :=
  let bicarbonate := input.bicarbonate.toFloat
  let paco2 := input.paco2.toFloat
  match status with
  | .acidemia =>
    if metabolicAcidosis input && respiratoryAcidosis input then
      { label := "acidose metabólica + acidose respiratória" }
    else if respiratoryAcidosis input then
      let label := match associatedMetabolic .acidosis (respiratoryRanges .acidosis paco2) bicarbonate with
        | some .acidosis => "acidose respiratória + acidose metabólica"
        | some .alkalosis => "acidose respiratória + alcalose metabólica"
        | none => "acidose respiratória predominante"
      { label, respiratory := some .acidosis }
    else if metabolicAcidosis input then { label := "acidose metabólica predominante" }
    else { label := "acidemia sem padrão simples por PaCO2/HCO3" }
  | .alkalemia =>
    if metabolicAlkalosis input && respiratoryAlkalosis input then
      { label := "alcalose metabólica + alcalose respiratória" }
    else if respiratoryAlkalosis input then
      let label := match associatedMetabolic .alkalosis (respiratoryRanges .alkalosis paco2) bicarbonate with
        | some .alkalosis => "alcalose respiratória + alcalose metabólica"
        | some .acidosis => "alcalose respiratória + acidose metabólica"
        | none => "alcalose respiratória predominante"
      { label, respiratory := some .alkalosis }
    else if metabolicAlkalosis input then { label := "alcalose metabólica predominante" }
    else { label := "alcalemia sem padrão simples por PaCO2/HCO3" }
  | .usual => normalPhPattern input

def respiratoryCompensation (direction : Direction) (input : Input) : String :=
  let ranges := respiratoryRanges direction input.paco2.toFloat
  let bicarbonate := input.bicarbonate.toFloat
  let name := if direction = .acidosis then "acidose" else "alcalose"
  let acute := ranges.acute.display "mEq/L"
  let chronic := ranges.chronic.display "mEq/L"
  let measured := FloatDecimal.formatInputNumber input.bicarbonate
  let start := s!"HCO3 esperado na {name} respiratória: agudo {acute}; crônico {chronic}. HCO3 medido {measured} mEq/L "
  let note := match associatedMetabolic direction ranges bicarbonate with
    | some .acidosis =>
      let range := if direction = .acidosis then "aguda" else "crônica"
      s!"abaixo da faixa {range}: acidose metabólica associada."
    | some .alkalosis =>
      let range := if direction = .acidosis then "crônica" else "aguda"
      s!"acima da faixa {range}: alcalose metabólica associada."
    | none =>
      if ranges.acute.includes bicarbonate then "dentro da faixa aguda."
      else if ranges.chronic.includes bicarbonate then "dentro da faixa crônica."
      else "entre as faixas aguda e crônica; defina a cronologia clinicamente."
  start ++ note

def metabolicCompensation (direction : Direction) (input : Input) : String :=
  let expected := metabolicRange direction input.bicarbonate.toFloat
  let actual := input.paco2.toFloat
  let note :=
    if actual < expected.low then "alcalose respiratória associada."
    else if actual > expected.high then "acidose respiratória associada."
    else "dentro da resposta respiratória esperada."
  s!"PaCO2 esperado {expected.display "mmHg"}; medido {FloatDecimal.formatInputNumber input.paco2} mmHg, {note}"

def expectedCompensation (input : Input) (pattern : Pattern) : String :=
  match pattern.respiratory with
  | some direction => respiratoryCompensation direction input
  | none =>
    if metabolicAcidosis input then metabolicCompensation .acidosis input
    else if metabolicAlkalosis input then metabolicCompensation .alkalosis input
    else if respiratoryAcidosis input then respiratoryCompensation .acidosis input
    else if respiratoryAlkalosis input then respiratoryCompensation .alkalosis input
    else "PaCO2 e HCO3 dentro das faixas usuais; sem compensação esperada por regra simples."

def anionGap (input : Input) : Option ExactRat := do
  let sodium ← input.sodium
  let chloride ← input.chloride
  return AnionGap.uncorrected sodium chloride input.bicarbonate

def correctedAnionGap (input : Input) (gap : Option ExactRat) : Option ExactRat := do
  let gap ← gap
  let albumin ← input.albumin
  return AnionGap.corrected gap albumin

private def maybeField (name : String) (value : Option JsonNum) : Array (String × Value) :=
  (value.map fun v => #[(name, .num v)]).getD #[]

private def gapMetrics (label : String) (gap : Option JsonNum) : Array ResultMetric :=
  (gap.map fun value => #[{ label, value := .num value, unit := some "mEq/L" }]).getD #[]

private def gapBreakdown (label : String) (gap : Option JsonNum) : Array BreakdownItem :=
  (gap.map fun value => #[{ label, value := .num value, unit := some "mEq/L" }]).getD #[]

def calculate (input : Input) : SimpleClinicalResult :=
  let state := classifyPh input.ph.toFloat
  let pattern := primaryPattern input state
  let compensation := expectedCompensation input pattern
  let rawGap := anionGap input
  let gap := rawGap.map (·.roundToJsonNum 1)
  let correctedGap := (correctedAnionGap input rawGap).map (·.roundToJsonNum 1)
  let marked := markedDeviation input.ph.toFloat
  let summary := s!"{state.label}; {pattern.label}. {compensation}"
  let tone := if marked then Tone.danger else if state != .usual then .warning
    else if pattern.usual then .success else .info
  let severity := if marked then Severity.high else if state != .usual then .moderate
    else if pattern.usual then .none else .low
  let recommendations := #[
    "Integre com eletrólitos, lactato/cetonas quando indicados, oxigenação, história clínica e tendência temporal."
  ] ++ (if state = .usual && !pattern.usual then #[
    "Com pH na faixa usual e PaCO2/HCO3 anormais, use a cronologia clínica para distinguir compensação de distúrbio misto."
  ] else #[]) ++ (if marked then #[
    "pH ≤ 7,20 ou ≥ 7,55 representa desvio acentuado e requer avaliação clínica imediata da causa e da repercussão."
  ] else #[])
  let warnings : Array ClinicalWarning := #[
    { level := .caution
      message := "Aplicação de apoio para gasometria arterial de adultos não gestantes. Não use estas faixas como se fossem arteriais em amostra venosa, capilar, fetal/umbilical, pediátrica ou na gestação." },
    { level := .info
      message := "As regras de compensação variam nas bordas entre fontes. Esta versão usa intervalos do Merck para distúrbios respiratórios e 0,7 × (HCO3 - 24) + 40 ± 2 mmHg para alcalose metabólica; a ATS publica fatores pontuais diferentes." },
    { level := .caution
      message := "Este interpretador usa regras de compensação simples; não substitui nomogramas, Stewart/strong ion, co-oximetria ou avaliação de intoxicações quando relevantes." }
  ] ++ (if gap.isSome then #[
    { level := .info
      message := "O intervalo de referência do ânion gap depende do analisador e do laboratório; compare o valor calculado com a faixa local antes de classificá-lo." }
  ] else #[])
  { title := "Gasometria arterial"
    value := .str state.label
    tone
    interpretation := { severity, summary, recommendationLevel := .notApplicable, recommendations, warnings }
    metrics := some (#[
      { label := "pH", value := .num input.ph },
      { label := "PaCO2", value := .num input.paco2, unit := some "mmHg" },
      { label := "HCO3", value := .num input.bicarbonate, unit := some "mEq/L" }
    ] ++ gapMetrics "Ânion gap" gap ++ gapMetrics "AG corrigido" correctedGap)
    breakdown := some (#[
      { label := "Estado do pH", value := .str state.label },
      { label := "Padrão primário", value := .str pattern.label },
      { label := "Compensação", value := .str compensation }
    ] ++ gapBreakdown "Ânion gap" gap ++ gapBreakdown "AG corrigido por albumina" correctedGap)
    extraFields := #[
      ("phStatus", .str state.code), ("primaryPattern", .str pattern.label),
      ("expectedCompensation", .str compensation)
    ] ++ maybeField "anionGap" gap ++ maybeField "correctedAnionGap" correctedGap }

def inconsistentGas (input : Input) : Bool :=
  let expected := 0.03 * input.paco2.toFloat * Float.pow 10 (input.ph.toFloat - 6.1)
  decide ((input.bicarbonate.toFloat - expected).abs > 2 + 0.000000001)

def invalidFields (input : Input) : Array (String × String) := Id.run do
  let mut errors := #[]
  if inconsistentGas input then
    errors := errors.push ("bicarbonateMeqL",
      "pH, PaCO2 e HCO3 não são internamente consistentes. Confirme que os três valores vêm da mesma amostra arterial.")
  if input.sodium.isSome != input.chloride.isSome then
    let key := if input.sodium.isSome then "chlorideMeqL" else "sodiumMeqL"
    errors := errors.push (key, "Para calcular o ânion gap, informe sódio e cloro juntos.")
  if input.albumin.isSome && (input.sodium.isNone || input.chloride.isNone) then
    errors := errors.push ("albuminGdl", "A correção por albumina exige sódio e cloro para calcular primeiro o ânion gap.")
  return errors

theorem ph_classification (ph : Float) :
    (classifyPh ph = .acidemia ↔ ph < 7.35) ∧
    (classifyPh ph = .usual ↔ ¬ ph < 7.35 ∧ ¬ ph > 7.45) ∧
    (classifyPh ph = .alkalemia ↔ ¬ ph < 7.35 ∧ ph > 7.45) := by
  by_cases acid : ph < 7.35 <;> by_cases alkali : ph > 7.45 <;> simp [classifyPh, acid, alkali]

theorem marked_ph_alert (input : Input) (marked : input.ph.toFloat ≤ 7.2 ∨ input.ph.toFloat ≥ 7.55) :
    (calculate input).tone = .danger ∧ (calculate input).interpretation.severity = .high := by
  simp [calculate, markedDeviation, marked]

theorem complete_electrolytes_needed_for_anion_gap (input : Input) :
    (anionGap input).isSome = true ↔ input.sodium.isSome = true ∧ input.chloride.isSome = true := by
  cases sodium : input.sodium <;> cases chloride : input.chloride <;>
    simp [anionGap, sodium, chloride]

theorem complete_chemistry_needed_for_corrected_anion_gap (input : Input) :
    (correctedAnionGap input (anionGap input)).isSome = true ↔
      input.sodium.isSome = true ∧ input.chloride.isSome = true ∧ input.albumin.isSome = true := by
  cases sodium : input.sodium <;> cases chloride : input.chloride <;> cases albumin : input.albumin <;>
    simp [anionGap, correctedAnionGap, sodium, chloride, albumin]

theorem compensation_includes_both_edges (range : Interval) (reading : Float) :
    range.includes reading = true ↔ range.low ≤ reading ∧ reading ≤ range.high := by
  simp [Interval.includes]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "arterial_ph_category_boundaries",
      "marked_ph_alert_includes_both_cutoffs",
      "complete_electrolytes_required_for_anion_gap_and_albumin_correction",
      "compensation_intervals_include_both_edges"
    ]
    unverifiedScope := #[
      "The compensation and sample consistency checks use binary64 arithmetic without a formal error bound. Anion gap and albumin correction use exact arithmetic before display rounding.",
      "Compensation rules approximate simple disturbances. Chronology, sample quality, reference intervals and mixed disorders require clinical assessment. The result does not cover venous, pediatric or pregnancy reference physiology."
    ] }

private def invalidInput : Value :=
  errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Informe pH, PaCO2 e HCO3 arteriais plausíveis nas unidades exibidas."

def evaluateInput (value : Value) (input : Input) : Value :=
  if !labRanges.all (fun (key, range) =>
    (value.getField? key).isNone || (range.read value key).isSome) then
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Uma ou mais medidas estão fora das faixas aceitas da gasometria arterial."
  else
    let fields := invalidFields input
    if let some (_, reason) := fields[0]? then
      errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason fields
    else if !input.adult then
      errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE"
        "Este interpretador usa faixas e regras de compensação de adultos."
    else if input.pregnant then
      errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE"
        "A gestação altera os valores ácido-base esperados; este interpretador não implementa essa fisiologia."
    else okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evaluateJson (value : Value) : Value :=
  match parseInput value with
  | none => invalidInput
  | some input => evaluateInput value input

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Albert MS, Dell RB, Winters RW. Quantitative displacement of acid-base equilibrium in metabolic acidosis. https://pubmed.ncbi.nlm.nih.gov/6016545/"
        url := "https://pubmed.ncbi.nlm.nih.gov/6016545/"
        version := "1967" },
      { id := "reference-2"
        citation := "Merck Manual Professional. Primary Changes and Compensations in Simple Acid-Base Disorders. https://www.merckmanuals.com/professional/multimedia/table/primary-changes-and-compensations-in-simple-acid-base-disorders"
        url := "https://www.merckmanuals.com/professional/multimedia/table/primary-changes-and-compensations-in-simple-acid-base-disorders"
        version := "Merck Manual Professional, tabela consultada em 2026-11-21" },
      { id := "reference-3"
        citation := "American Thoracic Society. Interpretation of ABGs. https://site.thoracic.org/assemblies/cc/clinical-education/interpretation-of-abgs"
        url := "https://site.thoracic.org/assemblies/cc/clinical-education/interpretation-of-abgs"
        version := "Página ATS sem edição declarada; consultada em 2026-11-21" },
      { id := "reference-4"
        citation := "Seifter JL, Chang HY. Disorders of Acid-Base Balance: New Perspectives, Table 2. https://pmc.ncbi.nlm.nih.gov/articles/PMC5260542/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC5260542/"
        version := "2016" },
      { id := "reference-5"
        citation := "Figge J, et al. Anion gap and hypoalbuminemia. https://pubmed.ncbi.nlm.nih.gov/9824071/"
        url := "https://pubmed.ncbi.nlm.nih.gov/9824071/"
        version := "1998" },
      { id := "ucsf"
        citation := "UCSF Hospital Handbook. Algorithm for Acid-Base Disorders, expected compensation."
        url := "https://hospitalhandbook.ucsf.edu/content/01-algorithm-acid-base-disorders"
        version := "UCSF Hospital Handbook, consultado em 2026-11-21" }
    ]
    claims := #[
      { id := "classification-1"
        kind := .classification
        statement := "pH <7,35 indica acidemia e >7,45 alcalemia. Na acidose metabólica, a compensação de PaCO₂ usa 1,5 × HCO₃ + 8, intervalo ±2 mmHg."
        sources := #[{ sourceId := "reference-3", locator := "6-step approach, passos 2 e 4, linha Metabolic acidosis" }]
        declarations := #["MedCalc.Calculators.ArterialBloodGas.classifyPh", "MedCalc.Calculators.ArterialBloodGas.metabolicRange"]
        theorems := #["MedCalc.Calculators.ArterialBloodGas.ph_classification"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Página educacional da American Thoracic Society; conferidos apenas estes cortes e a compensação da acidose metabólica. Outras relações de compensação variam entre as fontes." },
      { id := "formula-1"
        kind := .formula
        statement := "Demais compensações respiratórias/metabólicas, ânion gap e sua correção por albumina conservam as relações específicas documentadas; intervalos incluem ambas as bordas."
        sources := #[{ sourceId := "reference-2", locator := "Tabela Primary Changes and Compensations in Simple Acid-Base Disorders, compensações respiratórias aguda e crônica, regra de Winter" }, { sourceId := "ucsf", locator := "Seção sobre compensação, subtítulos Metabolic acidosis e Metabolic alkalosis" }, { sourceId := "reference-5", locator := "Resumo, Results, correção do ânion gap por déficit de albumina" }]
        declarations := #["MedCalc.Calculators.ArterialBloodGas.respiratoryRanges", "MedCalc.Calculators.ArterialBloodGas.associatedMetabolic", "MedCalc.Calculators.ArterialBloodGas.expectedCompensation", "MedCalc.Calculators.ArterialBloodGas.anionGap", "MedCalc.Calculators.ArterialBloodGas.correctedAnionGap"]
        theorems := #["MedCalc.Calculators.ArterialBloodGas.expected_metabolic_compensation", "MedCalc.Calculators.ArterialBloodGas.compensation_includes_both_edges"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: O manual da UCSF fornece 40 + 0,7 × (HCO₃−24) ±2 na alcalose metabólica, enquanto o Merck usa faixa 0,6–0,75 por mEq/L e limite de PaCO₂ 55. As respostas respiratórias seguem as faixas do Merck. Os alertas de gravidade e a tolerância de coerência do aplicativo são locais." },
      { id := "domain-1"
        kind := .domain
        statement := "Validação exige amostra e campos coerentes; ânion gap só é exibido com eletrólitos completos e correção por albumina só com química completa."
        sources := #[]
        declarations := #["MedCalc.Calculators.ArterialBloodGas.evaluateInput", "MedCalc.Calculators.ArterialBloodGas.inconsistentGas", "MedCalc.Calculators.ArterialBloodGas.anionGap", "MedCalc.Calculators.ArterialBloodGas.correctedAnionGap"]
        theorems := #["MedCalc.Calculators.ArterialBloodGas.complete_electrolytes_needed_for_anion_gap", "MedCalc.Calculators.ArterialBloodGas.complete_chemistry_needed_for_corrected_anion_gap"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente. Faixas técnicas de entrada não são limites fisiológicos validados." }
    ]
    publicDocs := #[
      { toolId := some "interpretador-de-gasometria-arterial"
        method := "Interpretação algorítmica de gasometria arterial adulta pela relação entre pH, PaCO₂ e HCO₃⁻, com faixas esperadas de compensação e cálculo opcional do ânion gap; não é um analisador fisiológico completo."
        population := "Adulto explicitamente confirmado, não gestante, com pH, PaCO₂ e HCO₃⁻ da mesma gasometria arterial. O avaliador bloqueia pediatria e gestação em vez de extrapolar estas regras."
        variant := "As faixas de entrada são verificadas antes da consistência gasométrica. O cálculo opcional do ânion gap aplica a correção por albumina antes de arredondar para exibição."
        calculation := "Valida a coerência de pH/PaCO₂/HCO₃⁻ pela Henderson–Hasselbalch, aceitando diferença de até 2 mEq/L no HCO₃⁻ esperado. Para acidose metabólica usa Winter: PaCO₂ esperada = 1,5 × HCO₃ + 8 ±2. Para alcalose metabólica usa 40 + 0,7 × (HCO₃ − 24) ±2. Na acidose respiratória usa aumento esperado de HCO₃ de 1–2 mEq/L por +10 mmHg de PaCO₂ na fase aguda e 3–4 na crônica; na alcalose respiratória usa queda de 1–2 na aguda e 4–5 na crônica. Se Na/Cl forem informados, AG = Na − (Cl + HCO₃); com albumina, AG corrigido = AG + 2,5 × (4 − albumina)."
        thresholds := "Faixas usuais do código: pH <7,35 acidemia e >7,45 alcalemia; HCO₃ <22 ou >26 mEq/L; PaCO₂ <35 ou >45 mmHg. Desvio de pH ≤7,20 ou ≥7,55 aumenta a sinalização de gravidade da interface. Os limites técnicos de entrada são pH 6,8–7,8, PaCO₂ 10–120 e HCO₃ 2–60; não equivalem a faixas validadas de uso clínico."
        interpretation := "Produz um padrão ácido-base e sinaliza compensação fora do intervalo esperado como possível distúrbio misto. O ânion gap é auxiliar e depende da referência laboratorial; a correção por albumina é mostrada quando possível."
        limitations := "Regras de compensação são aproximações e variam entre referências. A tolerância local de 2 mEq/L para coerência do trio gasométrico e os pontos de pH 7,20/7,55 são proteções/apresentação da implementação, não limiares validados por todas as fontes. Não implementa Stewart, base excess, co-oximetria, oxigenação, lactato nem história temporal completa."
        inputs := #[
          { label := "Confirmação de população adulta", unit := "Sim/Não explícito", notes := some "Não é inferida de outros exames" },
          { label := "Gestação atual", unit := "Sim/Não explícito" },
          { label := "pH arterial", unit := "sem unidade" },
          { label := "PaCO₂", unit := "mmHg" },
          { label := "HCO₃⁻", unit := "mEq/L" },
          { label := "Sódio", unit := "mEq/L", notes := some "Opcional; se usado, exige cloreto para o ânion gap" },
          { label := "Cloreto", unit := "mEq/L", notes := some "Opcional; se usado, exige sódio para o ânion gap" },
          { label := "Albumina", unit := "g/dL", notes := some "Opcional; só é aceita quando sódio e cloreto também estão presentes" }
        ]
        sources := #[
          { id := "merckAcidBase2026"
            reference := .publicContext "Merck Manual Professional. Acid-Base Disorders: primary changes and expected compensations in simple acid-base disorders." (some "https://www.merckmanuals.com/professional/nephrology/acid-base-regulation-and-disorders/acid-base-disorders")
            role := "context"
            supports := #["method", "calculation", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Tabela de compensações conferida: fórmula de Winter, compensações respiratórias aguda/crônica e faixa de 0,6–0,75 mmHg por mEq/L na alcalose metabólica. É referência clínica, não derivação de todo o algoritmo." },
          { id := "ucsfAbg"
            reference := .evidence "ucsf" (some "UCSF Hospital Handbook. Algorithm for Acid-Base Disorders.") none
            role := "definition"
            supports := #["calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A subseção Metabolic alkalosis fornece PaCO₂ esperada = 40 + 0,7 × (HCO₃ − 24) ±2." },
          { id := "atsAbg"
            reference := .publicContext "American Thoracic Society. Interpretation of Arterial Blood Gases (ABGs)." (some "https://www.thoracic.org/professionals/clinical-resources/critical-care/clinical-education/abgs.php")
            role := "context"
            supports := #["method", "inputs", "calculation", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Fluxo de interpretação, Henderson-Hasselbalch, pH 7,35–7,45, fórmula de Winter e abordagem do ânion gap conferidos. As regras pontuais de compensação não são idênticas a todas as faixas adotadas pelo código." },
          { id := "statPearlsAbg2026"
            reference := .publicContext "Castro D, Zubair M. Arterial Blood Gas Analysis: Fundamentals, Interpretation, and Clinical Utility. StatPearls. Updated July 5, 2026." (some "https://www.ncbi.nlm.nih.gov/books/NBK536919/")
            role := "context"
            supports := #["population", "inputs", "thresholds", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Faixas usuais adultas pH 7,35–7,45, PaCO2 35–45 mmHg e HCO3 22–26 mEq/L e limitações de consistência entre bicarbonato calculado e medido conferidas." },
          { id := "figge1998"
            reference := .evidence "reference-5" (some "Figge J, Jabor A, Kazda A, Fencl V. Anion gap and hypoalbuminemia. Crit Care Med. 1998;26:1807–1810. DOI: 10.1097/00003246-199811000-00019.") none
            role := "definition"
            supports := #["method", "calculation", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original confirma o ajuste de 2,5 por g/dL de déficit de albumina; texto integral não conferido." }
        ]
        correspondence :=
          { status := "partial"
            summary := "As faixas adultas usuais, Winter, compensações respiratórias e correção do ânion gap foram tecnicamente confrontadas às fontes. A implementação combina regras de referências distintas e acrescenta tolerância/limiares de interface que não constituem uma única regra clínica derivada." }
        discrepancies := #[
          { claim := "O algoritmo reproduz integralmente uma única tabela de compensação publicada."
            observed := "O código combina a faixa adulta usual 35–45/22–26 com intervalos respiratórios e usa a equação da UCSF com 0,7 × ΔHCO₃ ±2 na alcalose metabólica. O Merck publica 0,6–0,75 por mEq/L e ressalva que são regras aproximadas."
            sources := #["merckAcidBase2026", "ucsfAbg", "statPearlsAbg2026"]
            nature := "Síntese local de regras clínicas aproximadas, não reprodução literal de uma única derivação."
            humanDecision := "Revisar se esta síntese é a variante clínica que o produto pretende adotar; não alterar coeficientes ou faixas apenas para uniformizar a documentação." },
          { claim := "A tolerância de 2 mEq/L da checagem Henderson–Hasselbalch e os alertas de pH 7,20/7,55 são validados como limites universais."
            observed := "Esses limites estão no código; as fontes conferidas sustentam checagem de consistência e gravidade contextual, mas não confirmam esses pontos como regra universal do instrumento."
            sources := #["atsAbg", "statPearlsAbg2026"]
            nature := "Guardrails locais ainda sem derivação clínica única confirmada."
            humanDecision := "Confirmar com revisão clínica humana se os guardrails e a linguagem de gravidade são apropriados para a versão publicada." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Interpretador de Gasometria Arterial"
    category := "renal-electrolytes-acid-base"
    description := "Padrão ácido-base, compensação e ânion gap na gasometria arterial de adultos não gestantes"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Albert MS, Dell RB, Winters RW. Quantitative displacement of acid-base equilibrium in metabolic acidosis. https://pubmed.ncbi.nlm.nih.gov/6016545/",
      "Merck Manual Professional. Primary Changes and Compensations in Simple Acid-Base Disorders. https://www.merckmanuals.com/professional/multimedia/table/primary-changes-and-compensations-in-simple-acid-base-disorders",
      "American Thoracic Society. Interpretation of ABGs. https://site.thoracic.org/assemblies/cc/clinical-education/interpretation-of-abgs",
      "Seifter JL, Chang HY. Disorders of Acid-Base Balance: New Perspectives, Table 2. https://pmc.ncbi.nlm.nih.gov/articles/PMC5260542/",
      "Figge J, et al. Anion gap and hypoalbuminemia. https://pubmed.ncbi.nlm.nih.gov/9824071/",
      "UCSF Hospital Handbook. Algorithm for Acid-Base Disorders, expected compensation."
    ]
    inputSchemaJson := Schema.object #[
      ("isAdult", Schema.boolean), ("isPregnant", Schema.boolean), ("ph", phRange.schema),
      ("paco2MmHg", paco2Range.schema), ("bicarbonateMeqL", bicarbonateRange.schema)
    ] #[("sodiumMeqL", sodiumRange.schema), ("chlorideMeqL", chlorideRange.schema), ("albuminGdl", albuminRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("phStatus", Schema.stringEnum (#[PhStatus.acidemia, .usual, .alkalemia].map PhStatus.code)),
      ("primaryPattern", Schema.string), ("expectedCompensation", Schema.string)
    ] Schema.string #[("anionGap", Schema.number), ("correctedAnionGap", Schema.number)]
    evaluate := evaluateJson }

end MedCalc.Calculators.ArterialBloodGas
