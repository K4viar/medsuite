module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.MalignantHyperthermia

open MedCalc.Json MedCalc.Types

def calculatorId := "hipertermia-maligna"
def clinicalVersion := "1.1.0"

structure Finding (maximum : Nat) where
  key : String
  label : String
  choiceLabel : String
  points : Nat
  bounded : points ≤ maximum
  positiveAtLeastThree : points = 0 ∨ 3 ≤ points

structure Process (maximum : Nat) where
  key : String
  label : String
  options : Array (Finding maximum)

def rigidity : Process 15 := ⟨"rigidity", "Rigidez muscular", #[
  ⟨"none", "ausente", "Ausente", 0, by decide, by decide⟩,
  ⟨"generalized-rigidity", "rigidez muscular generalizada sem calafrios por hipotermia, durante ou logo após anestesia inalatória", "Rigidez generalizada sem calafrios por hipotermia, durante/logo após anestesia inalatória", 15, by decide, by decide⟩,
  ⟨"masseter-spasm", "espasmo/rigidez grave do masseter logo após succinilcolina", "Espasmo/rigidez grave do masseter logo após succinilcolina", 15, by decide, by decide⟩]⟩

def muscleBreakdown : Process 15 := ⟨"muscleBreakdown", "Lesão muscular/rabdomiólise", #[
  ⟨"none", "ausente", "Ausente", 0, by decide, by decide⟩,
  ⟨"ck-with-succinylcholine", "CK >20.000 UI/L após anestesia com succinilcolina", "CK >20.000 UI/L após succinilcolina", 15, by decide, by decide⟩,
  ⟨"ck-without-succinylcholine", "CK >10.000 UI/L após anestesia sem succinilcolina", "CK >10.000 UI/L sem succinilcolina", 15, by decide, by decide⟩,
  ⟨"cola-urine", "urina cor de cola no perioperatório", "Urina cor de cola perioperatória", 10, by decide, by decide⟩,
  ⟨"urine-myoglobin", "mioglobina urinária >60 mcg/L", "Mioglobina urinária >60 mcg/L", 5, by decide, by decide⟩,
  ⟨"serum-myoglobin", "mioglobina sérica >170 mcg/L", "Mioglobina sérica >170 mcg/L", 5, by decide, by decide⟩,
  ⟨"hyperkalemia", "K+ >6 mEq/L sem insuficiência renal", "K+ >6 mEq/L sem insuficiência renal", 3, by decide, by decide⟩]⟩

def respiratoryAcidosis : Process 15 := ⟨"respiratoryAcidosis", "Acidose respiratória", #[
  ⟨"none", "ausente", "Ausente", 0, by decide, by decide⟩,
  ⟨"etco2-controlled", "PETCO2 >55 mmHg com ventilação controlada", "PETCO2 >55 mmHg com ventilação controlada", 15, by decide, by decide⟩,
  ⟨"paco2-controlled", "PaCO2 >60 mmHg com ventilação controlada", "PaCO2 >60 mmHg com ventilação controlada", 15, by decide, by decide⟩,
  ⟨"etco2-spontaneous", "PETCO2 >60 mmHg com ventilação espontânea", "PETCO2 >60 mmHg com ventilação espontânea", 15, by decide, by decide⟩,
  ⟨"paco2-spontaneous", "PaCO2 >65 mmHg com ventilação espontânea", "PaCO2 >65 mmHg com ventilação espontânea", 15, by decide, by decide⟩,
  ⟨"inappropriate-hypercarbia", "hipercarbia inapropriada a julgamento clínico", "Hipercarbia inapropriada", 15, by decide, by decide⟩,
  ⟨"inappropriate-tachypnea", "taquipneia inapropriada", "Taquipneia inapropriada", 10, by decide, by decide⟩]⟩

def temperatureIncrease : Process 15 := ⟨"temperatureIncrease", "Elevação de temperatura", #[
  ⟨"none", "ausente", "Ausente", 0, by decide, by decide⟩,
  ⟨"rapid-increase", "elevação rápida inapropriada", "Elevação rápida inapropriada", 15, by decide, by decide⟩,
  ⟨"temperature-over-388", "temperatura >38,8 °C no perioperatório", "Temperatura >38,8 °C no perioperatório", 10, by decide, by decide⟩]⟩

def cardiacInvolvement : Process 3 := ⟨"cardiacInvolvement", "Acometimento cardíaco", #[
  ⟨"none", "ausente", "Ausente", 0, by decide, by decide⟩,
  ⟨"sinus-tachycardia", "taquicardia sinusal inexplicada", "Taquicardia sinusal inexplicada", 3, by decide, by decide⟩,
  ⟨"ventricular-arrhythmia", "taquicardia ventricular ou fibrilação ventricular inexplicada", "Taquicardia ventricular ou fibrilação ventricular inexplicada", 3, by decide, by decide⟩]⟩

structure AdditionalIndicator where
  key : String
  label : String
  points : Nat

def baseDeficit : AdditionalIndicator := ⟨"hasBaseDeficitOver8", "déficit de base >8 mEq/L", 10⟩
def arterialPh : AdditionalIndicator := ⟨"hasArterialPhBelow725", "pH arterial <7,25", 10⟩
def dantroleneResponse : AdditionalIndicator :=
  ⟨"hasDantroleneResponse", "reversão rápida dos sinais de HM com dantroleno", 5⟩

def AdditionalIndicator.score (indicator : AdditionalIndicator) (present : Bool) : Nat :=
  if present then indicator.points else 0

inductive FamilyHistory where
  | none | firstDegree | otherRelative
  deriving DecidableEq

def FamilyHistory.key : FamilyHistory → String
  | .none => "none"
  | .firstDegree => "first-degree-relative"
  | .otherRelative => "other-relative"

private def FamilyHistory.points : FamilyHistory → Nat
  | .none => 0
  | .firstDegree => 15
  | .otherRelative => 5

private def FamilyHistory.label : FamilyHistory → String
  | .none => "nenhuma história familiar positiva informada"
  | .firstDegree => "parente de primeiro grau"
  | .otherRelative => "outro parente"

private def FamilyHistory.summary (history : FamilyHistory) : String :=
  if history = .none then history.label else s!"{history.label} ({history.points} pontos apenas para suscetibilidade)"

private def familyChoices : Array FamilyHistory := #[.none, .firstDegree, .otherRelative]
private def familyKey := "familyHistory"
private def personalKey := "hasPersonalAnestheticHistory"
private def restingCkKey := "hasElevatedRestingCk"
private def susceptibilityIndicatorPoints := 10

structure AcuteAssessment where
  rigidity : Finding 15
  muscleBreakdown : Finding 15
  respiratoryAcidosis : Finding 15
  temperatureIncrease : Finding 15
  cardiacInvolvement : Finding 3
  hasBaseDeficitOver8 : Bool
  hasArterialPhBelow725 : Bool
  hasDantroleneResponse : Bool

structure SusceptibilityContext where
  familyHistory : FamilyHistory
  personalAnestheticHistory : Bool
  elevatedRestingCk : Bool

structure Input where
  acute : AcuteAssessment
  susceptibility : SusceptibilityContext

def score (input : Input) : Nat :=
  let acute := input.acute
  acute.rigidity.points + acute.muscleBreakdown.points + acute.respiratoryAcidosis.points +
    acute.temperatureIncrease.points + acute.cardiacInvolvement.points +
    baseDeficit.score acute.hasBaseDeficitOver8 + arterialPh.score acute.hasArterialPhBelow725 +
    dantroleneResponse.score acute.hasDantroleneResponse

def maximumScore : Nat := 88

private def susceptibilitySummary (context : SusceptibilityContext) : String :=
  if context.familyHistory = .none then
    if context.personalAnestheticHistory || context.elevatedRestingCk then
      "história familiar positiva não informada; esses dados não recebem pontos de suscetibilidade na CGS"
    else "nenhum indicador de suscetibilidade informado"
  else
    String.intercalate "; " ([context.familyHistory.summary] ++
      (if context.personalAnestheticHistory then
        [s!"história anestésica pessoal compatível ({susceptibilityIndicatorPoints} pontos apenas para suscetibilidade)"] else []) ++
      (if context.elevatedRestingCk then
        [s!"CK sérica basal elevada ({susceptibilityIndicatorPoints} pontos apenas para suscetibilidade)"] else []))

inductive Probability where
  | almostNever | unlikely | lessThanLikely | greaterThanLikely | veryLikely | almostCertain
  deriving DecidableEq

def Probability.band : Probability → ScoreBand
  | .almostNever => {key := "almost-never", label := "quase nunca", min := 0, max := 0, tone := .success}
  | .unlikely => {key := "unlikely", label := "improvável", min := 3, max := 9, tone := .info}
  | .lessThanLikely => {key := "less-than-likely", label := "menos que provável", min := 10, max := 19, tone := .warning}
  | .greaterThanLikely => {key := "greater-than-likely", label := "mais que provável", min := 20, max := 34, tone := .danger}
  | .veryLikely => {key := "very-likely", label := "muito provável", min := 35, max := 49, tone := .danger}
  | .almostCertain =>
    {key := "almost-certain", label := "quase certa", min := 50, max := maximumScore, tone := .danger}

private def Probability.severity : Probability → Severity
  | .almostNever => .none
  | .unlikely => .low
  | .lessThanLikely => .moderate
  | .greaterThanLikely => .high
  | .veryLikely | .almostCertain => .critical

private def probabilities : Array Probability :=
  #[.almostNever, .unlikely, .lessThanLikely, .greaterThanLikely, .veryLikely, .almostCertain]

def classify (total : Nat) : Probability :=
  if total ≤ Probability.almostNever.band.max then .almostNever
  else if total ≤ Probability.unlikely.band.max then .unlikely
  else if total ≤ Probability.lessThanLikely.band.max then .lessThanLikely
  else if total ≤ Probability.greaterThanLikely.band.max then .greaterThanLikely
  else if total ≤ Probability.veryLikely.band.max then .veryLikely
  else .almostCertain

private def interpretation (total : Nat) (probability : Probability) : ClinicalInterpretation :=
  let urgent := total ≥ Probability.greaterThanLikely.band.min
  { severity := probability.severity
    summary :=
      s!"Escala clínica de Larach para a probabilidade de que um evento perioperatório tenha sido hipertermia maligna: {total} pontos, categoria {probability.band.label}. A escala não confirma nem exclui suscetibilidade genética."
    recommendationLevel := if urgent then .urgent else .consider
    recommendations := #[if urgent then
      "Se os achados forem atuais ou houver suspeita de crise, não aguarde a pontuação: interrompa os agentes-gatilho (anestésicos voláteis e succinilcolina), ventile com O₂ a 100%, acione ajuda, administre dantroleno IV e trate as complicações conforme protocolo de emergência local."
      else "Uma pontuação baixa não exclui hipertermia maligna. Use a escala apenas como apoio retrospectivo à revisão de um evento já avaliado e nunca para suspender tratamento de uma suspeita atual."]
    warnings := #[
      {level := .danger, message :=
        "Hipertermia maligna é emergência anestésica: a escala não deve atrasar dantroleno nem medidas de resgate, independentemente da pontuação."},
      {level := .caution, message :=
        "História familiar, história anestésica pessoal compatível e CK sérica basal são critérios de suscetibilidade da CGS e não aumentam a probabilidade calculada do evento. Encaminhe para unidade especializada (TCIV/IVCT ou genética, quando indicada); não trate esta tela como teste diagnóstico."},
      {level := .caution, message :=
        "Diferenciais incluem síndrome neuroléptica maligna, síndrome serotoninérgica, tireotoxicose, sepse/insolação, toxidromes e falhas de ventilação/equipamento; investigue em paralelo sem atrasar o tratamento se a suspeita de HM for alta."}] }

private def Process.breakdown (process : Process maximum) (finding : Finding maximum) : BreakdownItem :=
  {label := process.label, value := .str finding.label, points := some (JsonNum.ofNat finding.points)}

private def AdditionalIndicator.breakdown (indicator : AdditionalIndicator) (present : Bool) : BreakdownItem :=
  {label := indicator.label, value := .str (if present then "sim" else "não"),
    points := some (JsonNum.ofNat (indicator.score present))}

private def result (input : Input) : SimpleClinicalResult :=
  let total := score input
  let classification := classify total
  let acute := input.acute
  let susceptibility := input.susceptibility
  { title := "Hipertermia maligna"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := classification.band.tone
    metrics := some #[
      {label := "Categoria de probabilidade do evento", value := .str classification.band.label},
      {label := "História familiar (não pontuada no evento)", value := .str susceptibility.familyHistory.summary},
      {label := "Contexto de suscetibilidade", value := .str (susceptibilitySummary susceptibility)}]
    breakdown := some #[
      rigidity.breakdown acute.rigidity, muscleBreakdown.breakdown acute.muscleBreakdown,
      respiratoryAcidosis.breakdown acute.respiratoryAcidosis, temperatureIncrease.breakdown acute.temperatureIncrease,
      cardiacInvolvement.breakdown acute.cardiacInvolvement, baseDeficit.breakdown acute.hasBaseDeficitOver8,
      arterialPh.breakdown acute.hasArterialPhBelow725, dantroleneResponse.breakdown acute.hasDantroleneResponse]
    interpretation := interpretation total classification
    extraFields := #[("score", Value.ofNat total), ("probability", .str classification.band.key)] }

private def optionSchema (value : Value) (title : String) : Value :=
  .obj #[("const", value), ("title", .str title)]

private def Process.schema (process : Process maximum) : String × Value :=
  (process.key, .obj #[
    ("title", .str process.label),
    ("oneOf", .arr (process.options.map fun finding =>
      optionSchema (.str finding.key)
        (if finding.points = 0 then finding.choiceLabel else s!"{finding.choiceLabel} (+{finding.points})")))])

private def AdditionalIndicator.selectSchema (indicator : AdditionalIndicator) (formLabel : String) : String × Value :=
  (indicator.key, .obj #[
    ("title", .str formLabel),
    ("oneOf", .arr #[
      optionSchema (.bool true) s!"Presente (+{indicator.points})", optionSchema (.bool false) "Ausente (0)"])])

private def booleanWithTitle (title : String) : Value :=
  .obj #[("type", .str "boolean"), ("title", .str title)]

private def familyOptionSchema (history : FamilyHistory) : Value :=
  optionSchema (.str history.key) (match history with
    | .none => "Nenhuma história familiar positiva informada"
    | .firstDegree => s!"Parente de primeiro grau (+{history.points}, somente suscetibilidade)"
    | .otherRelative => s!"Outro parente (+{history.points}, somente suscetibilidade)")

private def inputFields : Array (String × Value) := #[
  rigidity.schema, muscleBreakdown.schema, respiratoryAcidosis.schema, temperatureIncrease.schema,
  cardiacInvolvement.schema,
  baseDeficit.selectSchema "Déficit de base >8 mEq/L (indicador adicional)",
  arterialPh.selectSchema "pH arterial <7,25 (indicador adicional)",
  (dantroleneResponse.key, booleanWithTitle s!"Reversão rápida dos sinais de HM com dantroleno (+{dantroleneResponse.points})"),
  (familyKey, .obj #[
    ("title", .str "História familiar de HM (somente suscetibilidade; não entra na probabilidade do evento)"),
    ("oneOf", .arr (familyChoices.map familyOptionSchema))]),
  (personalKey, booleanWithTitle s!"História anestésica pessoal compatível (com história familiar; +{susceptibilityIndicatorPoints} somente suscetibilidade)"),
  (restingCkKey, booleanWithTitle s!"CK sérica basal elevada (com história familiar; +{susceptibilityIndicatorPoints} somente suscetibilidade)")]

def inputSchema : Value :=
  .obj #[("type", .str "object"), ("properties", .obj inputFields),
    ("required", .arr (inputFields.map fun (key, _) => .str key)), ("additionalProperties", .bool false)]

private def Process.read (process : Process maximum) (input : Value) : Option (Finding maximum) := do
  let key ← input.getStr? process.key
  process.options.find? (fun option => option.key == key)

private def parseInput (input : Value) : Option Input := do
  let .obj fields := input | none
  guard (fields.all (fun (key, _) => inputFields.any (fun (known, _) => key == known)))
  let observedRigidity ← rigidity.read input
  let observedMuscleBreakdown ← muscleBreakdown.read input
  let observedRespiratoryAcidosis ← respiratoryAcidosis.read input
  let observedTemperatureIncrease ← temperatureIncrease.read input
  let observedCardiacInvolvement ← cardiacInvolvement.read input
  let hasBaseDeficitOver8 ← input.getBool? baseDeficit.key
  let hasArterialPhBelow725 ← input.getBool? arterialPh.key
  let hasDantroleneResponse ← input.getBool? dantroleneResponse.key
  let key ← input.getStr? familyKey
  let familyHistory ← familyChoices.find? (fun history => history.key == key)
  let personalAnestheticHistory ← input.getBool? personalKey
  let elevatedRestingCk ← input.getBool? restingCkKey
  return {
    acute := ⟨observedRigidity, observedMuscleBreakdown, observedRespiratoryAcidosis, observedTemperatureIncrease,
      observedCardiacInvolvement, hasBaseDeficitOver8, hasArterialPhBelow725, hasDantroleneResponse⟩
    susceptibility := ⟨familyHistory, personalAnestheticHistory, elevatedRestingCk⟩ }

private theorem additional_bound (indicator : AdditionalIndicator) (flag : Bool) :
    indicator.score flag ≤ indicator.points := by
  cases flag <;> simp [AdditionalIndicator.score]

theorem only_event_observations_count (input : Input) (otherContext : SusceptibilityContext) :
    score {input with susceptibility := otherContext} = score input := by
  cases input
  rfl

theorem acute_score_at_most_88 (input : Input) : score input ≤ 88 := by
  have rigidityBound := input.acute.rigidity.bounded
  have muscleBound := input.acute.muscleBreakdown.bounded
  have respiratoryBound := input.acute.respiratoryAcidosis.bounded
  have temperatureBound := input.acute.temperatureIncrease.bounded
  have cardiacBound := input.acute.cardiacInvolvement.bounded
  have baseBound := additional_bound baseDeficit input.acute.hasBaseDeficitOver8
  have phBound := additional_bound arterialPh input.acute.hasArterialPhBelow725
  have responseBound := additional_bound dantroleneResponse input.acute.hasDantroleneResponse
  simp only [baseDeficit, arterialPh, dantroleneResponse] at baseBound phBound responseBound
  simp only [score, baseDeficit, arterialPh, dantroleneResponse]
  omega

theorem no_acute_score_one_or_two (input : Input) : score input = 0 ∨ 3 ≤ score input := by
  have rigidityFloor := input.acute.rigidity.positiveAtLeastThree
  have muscleFloor := input.acute.muscleBreakdown.positiveAtLeastThree
  have respiratoryFloor := input.acute.respiratoryAcidosis.positiveAtLeastThree
  have temperatureFloor := input.acute.temperatureIncrease.positiveAtLeastThree
  have cardiacFloor := input.acute.cardiacInvolvement.positiveAtLeastThree
  cases hBase : input.acute.hasBaseDeficitOver8 <;> cases hPh : input.acute.hasArterialPhBelow725 <;>
    cases hDantrolene : input.acute.hasDantroleneResponse <;>
    simp only [score, hBase, hPh, hDantrolene, AdditionalIndicator.score] <;>
    simp [baseDeficit, arterialPh, dantroleneResponse] <;> omega

theorem independent_metabolic_indicators (input : Input) :
    score {input with acute := {input.acute with hasBaseDeficitOver8 := true, hasArterialPhBelow725 := true}} =
      score {input with acute := {input.acute with hasBaseDeficitOver8 := false, hasArterialPhBelow725 := false}} + 20 := by
  simp [score, baseDeficit, arterialPh, AdditionalIndicator.score]
  omega

theorem highest_probability_starts_at_50 (total : Nat) : classify total = .almostCertain ↔ 50 ≤ total := by
  by_cases zero : total = 0 <;> by_cases a : total ≤ 9 <;> by_cases b : total ≤ 19 <;>
    by_cases c : total ≤ 34 <;> by_cases d : total ≤ 49 <;>
    simp [classify, Probability.band, zero, a, b, c, d] <;> omega

def verification : VerificationReport := {
  status := .partiallyVerified
  provenProperties := #[
    "the_event_score_does_not_depend_on_family_or_susceptibility_context",
    "at_most_one_bounded_finding_per_process_and_event_score_at_most_88",
    "one_and_two_are_unreachable_event_scores",
    "base_deficit_and_arterial_ph_contribute_independently",
    "almost_certain_band_at_50_or_more"]
  unverifiedScope := #[
    "The clinician documents the highest applicable finding per process. The instrument does not infer findings from raw laboratories or unknown observations.",
    "Retrospective clinical likelihood differs from a confirmed diagnosis, genetic susceptibility, and present emergency management. The interpretation only provides general clinical reminders and does not calculate dantrolene dosing."
  ]}

def resultSchema : Value :=
  let scoreSchema := .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat maximumScore)]
  SimpleClinicalResult.schema #[
    ("score", scoreSchema),
    ("probability", Schema.stringEnum (probabilities.map fun p => p.band.key))] scoreSchema

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | some assessment => okEnvelope calculatorId clinicalVersion verification (result assessment).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe achados clínicos válidos para a escala de Larach."

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "https://pubmed.ncbi.nlm.nih.gov/8024130/"
      url := "https://pubmed.ncbi.nlm.nih.gov/8024130/"
      version := "Edição não explicitada na bibliografia preservada; confirmação pendente" },
    { id := "reference-2"
      citation := "https://www.ncbi.nlm.nih.gov/books/NBK1146/table/mhs.T.criteria_used_in_the_clinical_grad/"
      url := "https://www.ncbi.nlm.nih.gov/books/NBK1146/table/mhs.T.criteria_used_in_the_clinical_grad/"
      version := "Edição não explicitada na bibliografia preservada; confirmação pendente" },
    { id := "reference-3"
      citation := "https://doi.org/10.1186/s13023-015-0310-1"
      url := "https://doi.org/10.1186/s13023-015-0310-1"
      version := "Edição não explicitada na bibliografia preservada; confirmação pendente" },
    { id := "reference-4"
      citation := "https://samg.org.br/wp-content/uploads/2023/05/HM_diagnosticar_conduzir.pdf"
      url := "https://samg.org.br/wp-content/uploads/2023/05/HM_diagnosticar_conduzir.pdf"
      version := "Ano(s) explicitado(s) na referência: 2023" },
    { id := "reference-5"
      citation := "https://www.sbahq.org/hotline-hipertermia-maligna/"
      url := "https://www.sbahq.org/hotline-hipertermia-maligna/"
      version := "Edição não explicitada na bibliografia preservada; confirmação pendente" },
    { id := "reference-6"
      citation := "https://www.emhg.org/recommendations-1/2024/11/4/recognising-and-managing-a-malignant-hyperthermia-crisis-v2024"
      url := "https://www.emhg.org/recommendations-1/2024/11/4/recognising-and-managing-a-malignant-hyperthermia-crisis-v2024"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-7"
      citation := "https://www.mhaus.org/faqs/do-i-use-actual-weight-or-ideal-weight-to-calculate-dantrolene-dosing/"
      url := "https://www.mhaus.org/faqs/do-i-use-actual-weight-or-ideal-weight-to-calculate-dantrolene-dosing/"
      version := "Edição não explicitada na bibliografia preservada; confirmação pendente" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "A CGS de Larach soma o maior indicador de cada processo agrupado e, independentemente, déficit de base, pH e resposta ao dantroleno; o escore do evento vai até 88."
      sources := #[{ sourceId := "reference-1", locator := "Larach et al., Anesthesiology 1994, Tabela 1, indicadores e pontuações; seção Methods, máximo por processo e indicadores adicionais" }]
      declarations := #["MedCalc.Calculators.MalignantHyperthermia.rigidity", "MedCalc.Calculators.MalignantHyperthermia.muscleBreakdown", "MedCalc.Calculators.MalignantHyperthermia.respiratoryAcidosis", "MedCalc.Calculators.MalignantHyperthermia.temperatureIncrease", "MedCalc.Calculators.MalignantHyperthermia.cardiacInvolvement", "MedCalc.Calculators.MalignantHyperthermia.AdditionalIndicator.score", "MedCalc.Calculators.MalignantHyperthermia.score"]
      theorems := #["MedCalc.Calculators.MalignantHyperthermia.acute_score_at_most_88", "MedCalc.Calculators.MalignantHyperthermia.independent_metabolic_indicators"]
      support := .sourceVerified
      notes := "Conferidos cinco processos do evento e os três indicadores adicionais. A tabela dá 10 a excesso de base inferior a −8, 10 a pH arterial <7,25 e 5 à reversão rápida com dantroleno. Há uma observação de contagem independente desses indicadores. O máximo aritmético do evento é 88." },
    { id := "classification-2"
      kind := .classification
      statement := "As categorias qualitativas usam 0, 3–9, 10–19, 20–34, 35–49 e ≥50; história familiar fica separada e não aumenta a probabilidade pontuada do evento agudo."
      sources := #[{ sourceId := "reference-1", locator := "Larach et al., 1994, Tabela de raw score, rank e likelihood; Methods, categorias distintas de evento e suscetibilidade" }]
      declarations := #["MedCalc.Calculators.MalignantHyperthermia.classify", "MedCalc.Calculators.MalignantHyperthermia.FamilyHistory.key", "MedCalc.Calculators.MalignantHyperthermia.score"]
      theorems := #["MedCalc.Calculators.MalignantHyperthermia.only_event_observations_count", "MedCalc.Calculators.MalignantHyperthermia.no_acute_score_one_or_two", "MedCalc.Calculators.MalignantHyperthermia.highest_probability_starts_at_50"]
      support := .sourceVerified
      notes := "Conferidos os seis estratos de 0 a ≥50 e a separação entre evento anestésico e suscetibilidade. Antecedentes familiares são exclusivos da avaliação de suscetibilidade." },
    { id := "recommendation-3"
      kind := .recommendation
      statement := "O escore é retrospectivo e não deve atrasar tratamento de suspeita de crise atual; não calcula dose ou esquema de dantroleno."
      sources := #[{ sourceId := "reference-6", locator := "EMHG, Recognising and managing a malignant hyperthermia crisis, 2024, emergência com tratamento imediato à suspeita" }, { sourceId := "reference-4", locator := "SAMG/Association of Anaesthetists, Tratamento de emergência na hipertermia maligna, p. 1" }]
      declarations := #["MedCalc.Calculators.MalignantHyperthermia.evaluateJson"]
      theorems := #[]
      support := .sourceVerified
      notes := "As orientações de emergência exigem ação diante da suspeita clínica; esperar o escore ou todos os sinais atrasa a assistência. O cálculo aqui descreve o evento retrospectivamente." }
  ]
  publicDocs := #[
    { method := "Clinical Grading Scale de Larach para estimar retrospectivamente a probabilidade qualitativa de que um evento anestésico represente hipertermia maligna."
      population := "Evento durante/logo após anestesia geral; não é triagem de assintomáticos nem substitui teste de suscetibilidade."
      variant := "CGS Larach 1994 com processos agrupados e indicadores de suscetibilidade separados do evento."
      calculation := "Soma somente o maior indicador de cada processo agrupado, mais os indicadores independentes (déficit de base, pH e resposta a dantroleno). História familiar/pessoal/CK basal é exibida separadamente e não entra no score do evento. Máximo do evento implementado: 88."
      thresholds := "0 quase nunca; 3–9 improvável; 10–19 menos que provável; 20–34 mais que provável; 35–49 muito provável; ≥50 quase certa."
      interpretation := "É classificação qualitativa retrospectiva. Suspeita de crise atual é emergência: tratar imediatamente e não aguardar score."
      limitations := "Sensibilidade cai com dados ausentes ou tratamento precoce. Não diagnostica suscetibilidade genética nem fornece porcentagem. EMHG 2024 orienta dantroleno e suporte fora do escore."
      inputs := #[
        { label := "Rigidez", unit := "categoria, máximo 15" },
        { label := "Lesão muscular", unit := "categoria, máximo 15" },
        { label := "Acidose respiratória", unit := "categoria, máximo 15" },
        { label := "Elevação de temperatura", unit := "categoria, máximo 15" },
        { label := "Acometimento cardíaco", unit := "categoria, máximo 3" },
        { label := "Outros indicadores", unit := "déficit de base, pH, resposta ao dantroleno" },
        { label := "História de suscetibilidade", unit := "contexto separado" }
      ]
      sources := #[
        { id := "larach1994"
          reference := .evidence "reference-1" (some "Larach MG, et al. A clinical grading scale to predict malignant hyperthermia susceptibility. Anesthesiology. 1994;80:771–779.") none
          role := "definition"
          supports := #["method", "population", "interpretation", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-01"
          checkNote := "Publicação original conferida: escala qualitativa retrospectiva de evento e suscetibilidade, dependente do contexto anestésico e disponibilidade de dados." },
        { id := "larachTable2025"
          reference := .evidence "reference-2" (some "GeneReviews. Criteria Used in the Clinical Grading Scale for Malignant Hyperthermia. Updated 2025.") none
          role := "definition"
          supports := #["inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Tabela atual conferida para acidoses, rigidez, lesão muscular, temperatura, acometimento cardíaco, resposta a dantroleno e história familiar." },
        { id := "emhg2024"
          reference := .evidence "reference-6" (some "European Malignant Hyperthermia Group. Recognising and managing a malignant hyperthermia crisis v2024.") none
          role := "context"
          supports := #["interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Diretriz atual confere que tratamento deve começar na suspeita sem aguardar score; dantroleno 2–2,5 mg/kg IV em peso real, repetido conforme resposta." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Estrutura, pesos e bandas correspondem à CGS; a separação de suscetibilidade evita somar contexto familiar ao evento." } }
  ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "Hipertermia Maligna"
  category := "perioperative-anesthesia"
  description := "Aplica a escala clínica de Larach como apoio retrospectivo à probabilidade de uma crise perioperatória de hipertermia maligna"
  clinicalVersion, verification
  references := #[
    "https://pubmed.ncbi.nlm.nih.gov/8024130/",
    "https://www.ncbi.nlm.nih.gov/books/NBK1146/table/mhs.T.criteria_used_in_the_clinical_grad/",
    "https://doi.org/10.1186/s13023-015-0310-1",
    "https://samg.org.br/wp-content/uploads/2023/05/HM_diagnosticar_conduzir.pdf",
    "https://www.sbahq.org/hotline-hipertermia-maligna/",
    "https://www.emhg.org/recommendations-1/2024/11/4/recognising-and-managing-a-malignant-hyperthermia-crisis-v2024",
    "https://www.mhaus.org/faqs/do-i-use-actual-weight-or-ideal-weight-to-calculate-dantrolene-dosing/"
  ]
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  scoreBands := probabilities.map Probability.band
  evaluate := evaluateJson
}

end MedCalc.Calculators.MalignantHyperthermia
