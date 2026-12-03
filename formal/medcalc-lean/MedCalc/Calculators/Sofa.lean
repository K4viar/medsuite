module

public import MedCalc.ArdsOxygenation
public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Sofa

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "sofa"
def clinicalVersion : String := "1.3.1"

abbrev Score := Fin 5

structure RespiratoryInput where
  pao2 : Option JsonNum
  fio2Fraction : Option JsonNum
  support : Option Bool

structure Agent where
  inUse : Bool
  dose : Option JsonNum

inductive VasoactiveStatus where
  | noneInUse | present
  deriving DecidableEq

def VasoactiveStatus.code : VasoactiveStatus → String
  | .noneInUse => "none"
  | .present => "present"

def vasoactiveStatuses : Array VasoactiveStatus := #[.noneInUse, .present]

structure CardiovascularInput where
  map : Option JsonNum
  vasoactiveStatus : Option VasoactiveStatus
  dopamine : Agent
  dobutamine : Bool
  epinephrine : Agent
  norepinephrine : Agent

structure ClassicInput where
  respiratory : RespiratoryInput
  platelets : Option JsonNum
  bilirubin : Option JsonNum
  cardiovascular : CardiovascularInput
  glasgow : Option Nat
  creatinine : Option JsonNum
  urineOutput : Option JsonNum

structure QuickInput where
  alteredMentalStatus : Bool
  respiratoryRateGte22 : Bool
  systolicBloodPressureLte100 : Bool

def pao2Range : NumberRange := NumberRange.fromNats 20 700
def plateletRange : NumberRange := NumberRange.fromNats 0 1000
def bilirubinRange : NumberRange := NumberRange.fromNats 0 80
def mapRange : NumberRange := NumberRange.fromNats 20 250
def dopamineRange : NumberRange := NumberRange.fromNats 0 200
def catecholamineRange : NumberRange := NumberRange.fromNats 0 5
def glasgowRange : NumberRange := NumberRange.fromNats 3 15
def creatinineRange : NumberRange := NumberRange.fromNats 0 20
def urineOutputRange : NumberRange := NumberRange.fromNats 0 10000
def respiratoryRateRange : NumberRange := NumberRange.fromNats 4 80
def systolicBloodPressureRange : NumberRange := NumberRange.fromNats 30 300

def readObject (json : Value) (field : String) : Option Value :=
  match json.getField? field with
  | some (.obj fields) => some (.obj fields)
  | _ => none

def readOptional (json : Value) (field : String) (read : Value → String → Option α) : Option (Option α) :=
  if (json.getField? field).isNone then some none else (read json field).map some

def readIntInRange (range : NumberRange) (json : Value) (field : String) : Option Nat := do
  let num ← range.read json field
  return Int.toNat (← num.toInt?)

def readPositive (range : NumberRange) (json : Value) (field : String) : Option JsonNum := do
  let num ← range.read json field
  if num.mantissa > 0 then some num else none

def parseAgent (range : NumberRange) (json : Value) (field : String) : Option Agent := do
  let agent ← readObject json field
  return {
    inUse := ← agent.getBool? "inUse"
    dose := ← readOptional agent "dose" (readPositive range) }

def parseClassic (json : Value) : Option ClassicInput := do
  let respiratory ← readObject json "respiratory"
  let coagulation ← readObject json "coagulation"
  let hepatic ← readObject json "hepatic"
  let cardiovascular ← readObject json "cardiovascular"
  let neurologic ← readObject json "neurologic"
  let renal ← readObject json "renal"
  let dobutamine ← readObject cardiovascular "dobutamine"
  let readVasoactive candidate field := do
    let code ← Value.getStr? candidate field
    vasoactiveStatuses.find? (fun status => status.code == code)
  return {
    respiratory :=
      { pao2 := ← readOptional respiratory "pao2" pao2Range.read
        fio2Fraction := ← readOptional respiratory "fio2" ArdsOxygenation.readFio2Fraction
        support := ← readOptional respiratory "respiratorySupport" Value.getBool? }
    platelets := ← readOptional coagulation "platelets" plateletRange.read
    bilirubin := ← readOptional hepatic "bilirubin" bilirubinRange.read
    cardiovascular :=
      { map := ← readOptional cardiovascular "map" mapRange.read
        vasoactiveStatus := ← readOptional cardiovascular "vasoactiveStatus" readVasoactive
        dopamine := ← parseAgent dopamineRange cardiovascular "dopamine"
        dobutamine := ← dobutamine.getBool? "inUse"
        epinephrine := ← parseAgent catecholamineRange cardiovascular "epinephrine"
        norepinephrine := ← parseAgent catecholamineRange cardiovascular "norepinephrine" }
    glasgow := ← readOptional neurologic "glasgow" (readIntInRange glasgowRange)
    creatinine := ← readOptional renal "creatinine" creatinineRange.read
    urineOutput := ← readOptional renal "urineOutput" urineOutputRange.read }

def parseQuick (json : Value) : Option QuickInput := do
  let _ ← readOptional json "glasgow" (readIntInRange glasgowRange)
  let respiratoryRate ← readOptional json "respiratoryRate" respiratoryRateRange.read
  let systolicBloodPressure ← readOptional json "systolicBloodPressure" systolicBloodPressureRange.read
  let respiratoryRateGte22 ← json.getBool? "respiratoryRateGte22"
  let systolicBloodPressureLte100 ← json.getBool? "systolicBloodPressureLte100"
  if let some rate := respiratoryRate then
    if (ExactRat.ofJsonNum rate).ge (.ofNat 22) != respiratoryRateGte22 then failure
  if let some pressure := systolicBloodPressure then
    if (ExactRat.ofJsonNum pressure).le (.ofNat 100) != systolicBloodPressureLte100 then failure
  return {
    alteredMentalStatus := ← json.getBool? "alteredMentalStatus"
    respiratoryRateGte22, systolicBloodPressureLte100 }

def respiratoryPoints (ratio : ExactRat) (support : Option Bool) : Option Score :=
  if ratio.lt (.ofNat 200) then
    match support with
    | none => none
    | some true => some (if ratio.lt (.ofNat 100) then 4 else 3)
    | some false => some 2
  else if ratio.lt (.ofNat 300) then some 2
  else if ratio.lt (.ofNat 400) then some 1
  else some 0

structure RespiratoryResult where
  score : Option Score
  fio2Fraction : Option JsonNum
  ratio : Option JsonNum
  supportConsidered : Option Bool

def scoreRespiratory (input : RespiratoryInput) : RespiratoryResult :=
  let ratio := do
    let pao2 ← input.pao2
    let fraction ← input.fio2Fraction
    (ExactRat.ofJsonNum pao2).div? (.ofJsonNum fraction)
  let score := ratio.bind (respiratoryPoints · input.support)
  { score
    fio2Fraction := input.fio2Fraction
    ratio := ratio.map (·.roundToJsonNum 18)
    supportConsidered := input.support }

def plateletsPoints (value : JsonNum) : Score :=
  let platelets := ExactRat.ofJsonNum value
  if platelets.lt (ExactRat.ofNat 20) then 4
  else if platelets.lt (ExactRat.ofNat 50) then 3
  else if platelets.lt (ExactRat.ofNat 100) then 2
  else if platelets.lt (ExactRat.ofNat 150) then 1
  else 0

def bilirubinPoints (value : JsonNum) : Score :=
  let bilirubin := ExactRat.ofJsonNum value
  if bilirubin.gt (ExactRat.ofNat 12) then 4
  else if bilirubin.ge (ExactRat.ofNat 6) then 3
  else if bilirubin.ge (ExactRat.ofNat 2) then 2
  else if bilirubin.ge (ExactRat.ofJsonNum (JsonNum.ofScaled 12 1)) then 1
  else 0

def glasgowPoints (value : Nat) : Score :=
  if value < 6 then 4
  else if value ≤ 9 then 3
  else if value ≤ 12 then 2
  else if value ≤ 14 then 1
  else 0

def creatininePoints (value : JsonNum) : Score :=
  let creatinine := ExactRat.ofJsonNum value
  if creatinine.gt (ExactRat.ofNat 5) then 4
  else if creatinine.ge (ExactRat.ofJsonNum (JsonNum.ofScaled 35 1)) then 3
  else if creatinine.ge (ExactRat.ofNat 2) then 2
  else if creatinine.ge (ExactRat.ofJsonNum (JsonNum.ofScaled 12 1)) then 1
  else 0

def urineOutputPoints (value : JsonNum) : Score :=
  let urine := ExactRat.ofJsonNum value
  if urine.lt (ExactRat.ofNat 200) then 4
  else if urine.lt (ExactRat.ofNat 500) then 3
  else 0

structure ScoredRule where
  score : Score
  label : String

structure CardiovascularResult where
  rule : Option ScoredRule := none
  matchedCriteria : Array String := #[]

def CardiovascularInput.isConfirmed (input : CardiovascularInput) : Bool :=
  let active := input.dopamine.inUse || input.dobutamine || input.epinephrine.inUse || input.norepinephrine.inUse
  match input.vasoactiveStatus with
  | some .present => active
  | some .noneInUse => !active
  | none => false

def mapRule (value : JsonNum) : ScoredRule :=
  if (ExactRat.ofJsonNum value).lt (ExactRat.ofNat 70) then ⟨1, "PAM < 70 mmHg"⟩ else ⟨0, "PAM ≥ 70 mmHg"⟩

def dopamineRule (value : JsonNum) : ScoredRule :=
  let dose := ExactRat.ofJsonNum value
  if dose.gt (ExactRat.ofNat 15) then ⟨4, "Dopamina > 15 µg/kg/min"⟩
  else if dose.gt (ExactRat.ofNat 5) then ⟨3, "Dopamina > 5 e ≤ 15 µg/kg/min"⟩
  else ⟨2, "Dopamina ≤ 5 µg/kg/min"⟩

def catecholamineRule (name : String) (value : JsonNum) : ScoredRule :=
  let dose := ExactRat.ofJsonNum value
  if dose.gt (ExactRat.ofJsonNum (JsonNum.ofScaled 1 1))
  then ⟨4, s!"{name} > 0,1 µg/kg/min"⟩
  else ⟨3, s!"{name} ≤ 0,1 µg/kg/min"⟩

def CardiovascularResult.add (current : CardiovascularResult) (rule : ScoredRule) (criterion : String) :
    CardiovascularResult :=
  let winner := match current.rule with
    | none => rule
    | some existing => if existing.score < rule.score then rule else existing
  { rule := some winner, matchedCriteria := current.matchedCriteria.push criterion }

structure DosedRule where
  agent : Agent
  name : String
  rule : JsonNum → ScoredRule

def scoreAgents (current : CardiovascularResult) : List DosedRule → CardiovascularResult
  | [] => current
  | entry :: rest =>
    if entry.agent.inUse then
      match entry.agent.dose with
      | none => { matchedCriteria := current.matchedCriteria }
      | some dose =>
        let criterion := s!"{entry.name} {FloatDecimal.formatInputNumber dose} µg/kg/min"
        scoreAgents (current.add (entry.rule dose) criterion) rest
    else scoreAgents current rest

def CardiovascularInput.dosedRules (input : CardiovascularInput) : List DosedRule :=
  [⟨input.dopamine, "Dopamina", dopamineRule⟩,
   ⟨input.epinephrine, "Adrenalina", catecholamineRule "Adrenalina"⟩,
   ⟨input.norepinephrine, "Noradrenalina", catecholamineRule "Noradrenalina"⟩]

def scoreCardiovascular (input : CardiovascularInput) : CardiovascularResult :=
  if !input.isConfirmed then {}
  else
    let byPressure : CardiovascularResult := match input.map with
      | none => {}
      | some number =>
        let rule := mapRule number
        { rule := some rule, matchedCriteria := #[rule.label] }
    let byDobutamine := if input.dobutamine then
      byPressure.add ⟨2, "Dobutamina em qualquer dose"⟩ "Dobutamina em uso" else byPressure
    scoreAgents byDobutamine input.dosedRules

def creatinineRule (score : Score) : ScoredRule :=
  let label := match score.val with
    | 4 => "Creatinina > 5,0 mg/dL"
    | 3 => "Creatinina 3,5–5,0 mg/dL"
    | 2 => "Creatinina 2,0–3,4 mg/dL"
    | 1 => "Creatinina 1,2–1,9 mg/dL"
    | _ => "Creatinina < 1,2 mg/dL"
  ⟨score, label⟩

def urineRule (score : Score) : ScoredRule :=
  let label := match score.val with
    | 4 => "Diurese < 200 mL/dia"
    | 3 => "Diurese < 500 mL/dia"
    | _ => "Diurese ≥ 500 mL/dia"
  ⟨score, label⟩

def selectRenalRule (creatinine urine : Option Score) : Option ScoredRule :=
  match creatinine, urine with
  | some byCreatinine, some byUrine =>
      if byUrine ≥ byCreatinine then some (urineRule byUrine) else some (creatinineRule byCreatinine)
  | some byCreatinine, none => some (creatinineRule byCreatinine)
  | none, some byUrine => some (urineRule byUrine)
  | none, none => none

def completeTotal : List (Option Score) → Option Nat
  | [] => some 0
  | some score :: rest => (completeTotal rest).map (score.val + ·)
  | none :: _ => none

def quickScore (input : QuickInput) : Nat :=
  input.alteredMentalStatus.toNat + input.respiratoryRateGte22.toNat + input.systolicBloodPressureLte100.toNat

def quickHighRisk (input : QuickInput) : Bool := 2 ≤ quickScore input

def interpretClassic (total : Nat) : ClinicalInterpretation :=
  { severity := .none
    summary := s!"SOFA-1 total {total}/24 com os seis sistemas avaliados."
    recommendationLevel := .none
    recommendations := #[
      "O SOFA clássico (SOFA-1) quantifica a carga de disfunção orgânica e deve ser interpretado no contexto clínico global, sem substituir avaliação médica."
    ]
    warnings := #[
      { level := .info
        message := "Não imputar dados ausentes como normais; sistemas incompletos permanecem como não avaliados." },
      { level := .info
        message := "O escore não fornece recomendações terapêuticas automáticas e não deve ser usado isoladamente para decisões de conduta." },
      { level := .info
        message := "Na componente cardiovascular, os limiares de dose devem refletir uso por infusão vasoativa contínua por pelo menos 1 hora." },
      { level := .info
        message := "Este app não aplica ajuste automático para terapia renal substitutiva; quando houver TRS, use estratégia institucional explícita para o componente renal." },
      { level := .info
        message := "Este modo implementa o SOFA clássico (SOFA-1). O SOFA-2 foi publicado em 2025, altera os seis domínios e não é calculado por este módulo; as duas versões não devem ser misturadas." }
    ] }

def interpretQuick (score : Nat) (high : Bool) : ClinicalInterpretation :=
  { severity := if high then .high else .none
    summary := if high then s!"qSOFA positivo ({score}/3). Risco elevado e necessidade de interpretação clínica contextual."
      else s!"qSOFA {score}/3, abaixo do ponto de corte de 2. Isso não exclui sepse nem evolução desfavorável."
    recommendationLevel := .none
    recommendations := #[
      "Use o qSOFA apenas como estratificação complementar de risco; ele não deve ser a ferramenta única preferencial para rastrear sepse."
    ]
    warnings := #[
      { level := .info
        message := "O qSOFA não confirma sepse nem define tratamento por si só." },
      { level := .info
        message := "A interpretação deve considerar contexto clínico, tendência evolutiva e reavaliações seriadas quando indicadas." },
      { level := .info
        message := "Um resultado qSOFA >= 2 sugere maior risco, mas não confirma sepse e não substitui a avaliação formal de disfunção orgânica pelo SOFA-1 completo quando aplicável." },
      { level := .info
        message := "A Surviving Sepsis Campaign 2026 recomenda NEWS/NEWS2, MEWS ou SIRS em vez de qSOFA quando uma única ferramenta hospitalar de rastreio é usada." },
      { level := .info
        message := "No Brasil, o protocolo oficial do ILAS também orienta não usar qSOFA para triagem de suspeita de sepse por sua baixa sensibilidade; seu papel é complementar a estratificação de risco após uma triagem mais sensível." }
    ] }

def nullableValue (encode : α → Value) (result : Option α) : Value :=
  (result.map encode).getD .null

def encodeScore (score : Score) : Value := Value.ofNat score.val

def systemFields (score : Option Score) : Array (String × Value) :=
  #[("status", .str (if score.isSome then "scored" else "not-evaluated")), ("score", nullableValue encodeScore score)]

def calculateClassic (input : ClassicInput) : Value :=
  let respiratory := scoreRespiratory input.respiratory
  let coagulation := input.platelets.map plateletsPoints
  let hepatic := input.bilirubin.map bilirubinPoints
  let cardiovascular := scoreCardiovascular input.cardiovascular
  let cardiovascularScore := cardiovascular.rule.map ScoredRule.score
  let neurologic := input.glasgow.map glasgowPoints
  let byCreatinine := input.creatinine.map creatininePoints
  let byUrineOutput := input.urineOutput.map urineOutputPoints
  let renal := selectRenalRule byCreatinine byUrineOutput
  let renalScore := renal.map ScoredRule.score
  let scores := [respiratory.score, coagulation, hepatic, cardiovascularScore, neurologic, renalScore]
  let total := completeTotal scores
  .obj #[
    ("mode", .str "sofa"),
    ("totalScore", nullableValue Value.ofNat total),
    ("evaluatedSystems", Value.ofNat (scores.countP Option.isSome)),
    ("isComplete", .bool total.isSome),
    ("systems", .obj #[
      ("respiratory", .obj (systemFields respiratory.score ++ #[
        ("fio2Fraction", nullableValue Value.num respiratory.fio2Fraction),
        ("pao2Fio2Ratio", nullableValue Value.num respiratory.ratio),
        ("supportConsidered", nullableValue Value.bool respiratory.supportConsidered)
      ])),
      ("coagulation", .obj (systemFields coagulation)),
      ("hepatic", .obj (systemFields hepatic)),
      ("cardiovascular", .obj (systemFields cardiovascularScore ++ #[
        ("appliedRule", nullableValue Value.str (cardiovascular.rule.map ScoredRule.label)),
        ("matchedCriteria", .arr (cardiovascular.matchedCriteria.map Value.str))
      ])),
      ("neurologic", .obj (systemFields neurologic)),
      ("renal", .obj (systemFields renalScore ++ #[
        ("creatinineScore", nullableValue encodeScore byCreatinine),
        ("urineOutputScore", nullableValue encodeScore byUrineOutput),
        ("appliedRule", nullableValue Value.str (renal.map ScoredRule.label))
      ]))
    ]),
    ("interpretation", nullableValue (ClinicalInterpretation.toJson ∘ interpretClassic) total)
  ]

def calculateQuick (input : QuickInput) : Value :=
  let score := quickScore input
  let high := quickHighRisk input
  .obj #[
    ("mode", .str "qsofa"),
    ("score", Value.ofNat score),
    ("highRisk", .bool high),
    ("positiveCriteria", Value.ofNat score),
    ("criteria", .obj #[
      ("alteredMentalStatus", .bool input.alteredMentalStatus),
      ("respiratoryRateGte22", .bool input.respiratoryRateGte22),
      ("systolicBloodPressureLte100", .bool input.systolicBloodPressureLte100)
    ]),
    ("interpretation", (interpretQuick score high).toJson)
  ]

theorem missing_support_prevents_respiration_score_iff_below_200 (ratio : ExactRat) :
    respiratoryPoints ratio none = none ↔ ratio.lt (.ofNat 200) = true := by
  unfold respiratoryPoints
  split <;> simp_all
  split
  · simp
  · split <;> simp

theorem resp_highest_points_require_support (ratio : ExactRat) (support : Option Bool) (score : Score)
    (scored : respiratoryPoints ratio support = some score) (high : 3 ≤ score.val) :
    support = some true ∧ ratio.lt (.ofNat 200) = true := by
  unfold respiratoryPoints at scored
  split at scored
  · rename_i low
    cases support with
    | none => simp at scored
    | some assisted =>
      cases assisted
      · simp at scored
        subst score
        simp at high
      · exact ⟨rfl, low⟩
  · split at scored
    · simp at scored
      subst score
      simp at high
    · split at scored
      · simp at scored
        subst score
        simp at high
      · simp at scored
        subst score
        simp at high

theorem cardiovascular_unconfirmed_is_unscored (input : CardiovascularInput)
    (unconfirmed : input.isConfirmed = false) : (scoreCardiovascular input).rule = none := by
  simp [scoreCardiovascular, unconfirmed]

private theorem scoreAgents_missing (current : CardiovascularResult) (agents : List DosedRule)
    (missing : agents.any (fun entry => entry.agent.inUse && entry.agent.dose.isNone) = true) :
    (scoreAgents current agents).rule = none := by
  induction agents generalizing current with
  | nil => simp at missing
  | cons entry rest ih =>
    cases active : entry.agent.inUse
    · simp [scoreAgents, active]
      apply ih
      simpa [active] using missing
    · cases dose : entry.agent.dose with
      | none => simp [scoreAgents, active, dose]
      | some number =>
        simp [scoreAgents, active, dose]
        apply ih
        simpa [active, dose] using missing

theorem cardiovascular_dose_gates (input : CardiovascularInput)
    (missing : input.dosedRules.any (fun entry => entry.agent.inUse && entry.agent.dose.isNone) = true) :
    (scoreCardiovascular input).rule = none := by
  unfold scoreCardiovascular
  split
  · rfl
  · exact scoreAgents_missing _ _ missing

theorem higher_cardiovascular_rule_wins (current : ScoredRule) (next : ScoredRule) (previous : Array String)
    (criterion : String) :
    (({ rule := some current, matchedCriteria := previous : CardiovascularResult }.add next criterion).rule.map
      (fun r => r.score.val)) = some (max current.score.val next.score.val) := by
  by_cases higher : current.score < next.score
  · simp [CardiovascularResult.add, higher, Nat.max_eq_right (Nat.le_of_lt higher)]
  · simp [CardiovascularResult.add, higher, Nat.max_eq_left (Fin.not_lt.mp higher)]

theorem renal_worst_score_wins (creatinine urine : Score) :
    (selectRenalRule (some creatinine) (some urine)).map (fun r => r.score.val) =
      some (max creatinine.val urine.val) := by
  by_cases higher : creatinine ≤ urine
  · rw [selectRenalRule, ite_eq_left higher]
    exact congrArg some (Nat.max_eq_right higher).symm
  · rw [selectRenalRule, ite_eq_right higher]
    exact congrArg some (Nat.max_eq_left (Nat.le_of_lt (Fin.not_le.mp higher))).symm

theorem complete_total_iff_all_scored (scores : List (Option Score)) :
    (completeTotal scores).isSome = true ↔ ∀ score ∈ scores, score.isSome = true := by
  induction scores with
  | nil => simp [completeTotal]
  | cons score rest ih =>
    cases score <;> simp [completeTotal, ih]

theorem complete_total_bound (scores : List (Option Score)) (total : Nat)
    (valid : completeTotal scores = some total) : total ≤ 4 * scores.length := by
  induction scores generalizing total with
  | nil => simp [completeTotal] at valid; simp [← valid]
  | cons score rest ih =>
    cases score with
    | none => simp [completeTotal] at valid
    | some score =>
      cases h : completeTotal rest with
      | none => simp [completeTotal, h] at valid
      | some subtotal =>
        have restBound := ih subtotal h
        have scoreBound := score.isLt
        simp [completeTotal, h] at valid
        simp only [List.length_cons]
        omega

theorem classic_reported_total_at_most_twenty_four (input : ClassicInput) (total : Nat)
    (reported : (calculateClassic input).getField? "totalScore" = some (Value.ofNat total)) :
    total ≤ 24 := by
  have bounded (respiratory coagulation hepatic cardiovascular neurologic renal : Option Score)
      (displayed : some (nullableValue Value.ofNat
        (completeTotal [respiratory, coagulation, hepatic, cardiovascular, neurologic, renal])) =
          some (Value.ofNat total)) : total ≤ 24 := by
    cases h : completeTotal [respiratory, coagulation, hepatic, cardiovascular, neurologic, renal] with
    | none => simp [h, nullableValue, Value.ofNat] at displayed
    | some n =>
      have same : n = total := by simpa [h, nullableValue, Value.ofNat, JsonNum.ofNat] using displayed
      simpa [same] using complete_total_bound _ n h
  exact bounded _ _ _ _ _ _ reported

theorem qsofa_positive_iff_two_criteria (input : QuickInput) :
    quickHighRisk input = true ↔
      (input.alteredMentalStatus = true ∧ input.respiratoryRateGte22 = true) ∨
      (input.alteredMentalStatus = true ∧ input.systolicBloodPressureLte100 = true) ∨
      (input.respiratoryRateGte22 = true ∧ input.systolicBloodPressureLte100 = true) := by
  rcases input with ⟨mental, respiratory, pressure⟩
  cases mental <;> cases respiratory <;> cases pressure <;> decide

theorem classic_strict_respiratory_edges :
    respiratoryPoints (.ofNat 400) none = some 0 ∧
    respiratoryPoints (.ofNat 300) none = some 1 ∧
    respiratoryPoints (.ofNat 200) none = some 2 ∧
    respiratoryPoints (.ofNat 100) (some true) = some 3 := by decide

theorem qsofa_score_at_most_three (input : QuickInput) : quickScore input ≤ 3 := by
  rcases input with ⟨mental, respiratory, pressure⟩
  cases mental <;> cases respiratory <;> cases pressure <;> decide

theorem fio2_parses_fraction_or_divides_percent_by_100 (json : Value) (key : String) (fraction : JsonNum) :
    ArdsOxygenation.readFio2Fraction json key = some fraction ↔
      ArdsOxygenation.fractionRange.read json key = some fraction ∨
        ArdsOxygenation.fractionRange.read json key = none ∧
        ∃ percent, ArdsOxygenation.percentRange.read json key = some percent ∧
          fraction = { percent with exp := percent.exp - 2 } := by
  cases h : ArdsOxygenation.fractionRange.read json key <;>
    cases p : ArdsOxygenation.percentRange.read json key <;>
    simp [ArdsOxygenation.readFio2Fraction, h, p, eq_comm]

theorem respiratory_score_uses_exact_quotient (measurement fraction : JsonNum) (support : Option Bool)
    (ratio : ExactRat) (division : (ExactRat.ofJsonNum measurement).div? (.ofJsonNum fraction) = some ratio) :
    let result := scoreRespiratory ⟨some measurement, some fraction, support⟩
    result.ratio = some (ratio.roundToJsonNum 18) ∧ result.score = respiratoryPoints ratio support := by
  simp [scoreRespiratory, division]

theorem respiratory_partition (ratio : ExactRat) (support : Option Bool) :
    (respiratoryPoints ratio support = some 4 ↔ ratio.ltProp (.ofNat 100) ∧ support = some true) ∧
    (respiratoryPoints ratio support = some 3 ↔
      (ExactRat.ofNat 100).leProp ratio ∧ ratio.ltProp (.ofNat 200) ∧ support = some true) ∧
    (respiratoryPoints ratio support = some 2 ↔
      ratio.ltProp (.ofNat 300) ∧ ((ExactRat.ofNat 200).leProp ratio ∨ support = some false)) ∧
    (respiratoryPoints ratio support = some 1 ↔
      (ExactRat.ofNat 300).leProp ratio ∧ ratio.ltProp (.ofNat 400)) ∧
    (respiratoryPoints ratio support = some 0 ↔ (ExactRat.ofNat 400).leProp ratio) := by
  have positive := ratio.denPos
  by_cases h100 : ratio.lt (.ofNat 100) = true <;> by_cases h200 : ratio.lt (.ofNat 200) = true <;>
    by_cases h300 : ratio.lt (.ofNat 300) = true <;> by_cases h400 : ratio.lt (.ofNat 400) = true <;>
    cases support with
    | none =>
      simp [respiratoryPoints, h200, h300, h400] <;>
        simp [ExactRat.lt, ExactRat.ltProp, ExactRat.leProp, ExactRat.ofNat] at * <;> omega
    | some support =>
      cases support <;> simp [respiratoryPoints, h100, h200, h300, h400] <;>
        simp [ExactRat.lt, ExactRat.ltProp, ExactRat.leProp, ExactRat.ofNat] at * <;> omega

theorem platelet_and_urine_partitions (value : JsonNum) :
    let r := ExactRat.ofJsonNum value
    (plateletsPoints value).val =
      (if r.num < 20 * r.den then 4 else if r.num < 50 * r.den then 3
       else if r.num < 100 * r.den then 2 else if r.num < 150 * r.den then 1 else 0) ∧
    (urineOutputPoints value).val =
      (if r.num < 200 * r.den then 4 else if r.num < 500 * r.den then 3 else 0) := by
  simp only [plateletsPoints, urineOutputPoints, ExactRat.lt, ExactRat.ofNat]
  simp
  have four : (4 : Score).val = 4 := rfl
  have three : (3 : Score).val = 3 := rfl
  simp [apply_ite (fun score : Score => score.val), four, three]

theorem bilirubin_and_creatinine_partitions (value : JsonNum) :
    let r := ExactRat.ofJsonNum value
    (bilirubinPoints value).val =
      (if 12 * r.den < r.num then 4 else if 6 * r.den ≤ r.num then 3
       else if 2 * r.den ≤ r.num then 2 else if 12 * r.den ≤ 10 * r.num then 1 else 0) ∧
    (creatininePoints value).val =
      (if 5 * r.den < r.num then 4 else if 35 * r.den ≤ 10 * r.num then 3
       else if 2 * r.den ≤ r.num then 2 else if 12 * r.den ≤ 10 * r.num then 1 else 0) := by
  have decimal12 : ExactRat.ofJsonNum (JsonNum.ofScaled 12 1) = ⟨12, 10, by decide⟩ := rfl
  have decimal35 : ExactRat.ofJsonNum (JsonNum.ofScaled 35 1) = ⟨35, 10, by decide⟩ := rfl
  simp [bilirubinPoints, creatininePoints, ExactRat.lt, ExactRat.gt, ExactRat.le, ExactRat.ge,
    ExactRat.ofNat, decimal12, decimal35, Int.mul_comm]
  have four : (4 : Score).val = 4 := rfl
  have three : (3 : Score).val = 3 := rfl
  simp [apply_ite (fun score : Score => score.val), four, three]

theorem glasgow_partition (score : Nat) :
    (glasgowPoints score = 4 ↔ score < 6) ∧
    (glasgowPoints score = 3 ↔ 6 ≤ score ∧ score < 10) ∧
    (glasgowPoints score = 2 ↔ 10 ≤ score ∧ score < 13) ∧
    (glasgowPoints score = 1 ↔ 13 ≤ score ∧ score < 15) ∧
    (glasgowPoints score = 0 ↔ 15 ≤ score) := by
  by_cases a : score < 6 <;> by_cases b : score ≤ 9 <;> by_cases c : score ≤ 12 <;> by_cases d : score ≤ 14 <;>
    simp [glasgowPoints, a, b, c, d] <;> omega

theorem cardiovascular_rule_boundaries (value : JsonNum) (name : String) :
    let dose := ExactRat.ofJsonNum value
    (mapRule value).score.val = (if dose.num < 70 * dose.den then 1 else 0) ∧
    (dopamineRule value).score.val =
      (if 15 * dose.den < dose.num then 4 else if 5 * dose.den < dose.num then 3 else 2) ∧
    (catecholamineRule name value).score.val = (if dose.den < 10 * dose.num then 4 else 3) := by
  have decimal : ExactRat.ofJsonNum (JsonNum.ofScaled 1 1) = ⟨1, 10, by decide⟩ := rfl
  simp [mapRule, dopamineRule, catecholamineRule, ExactRat.lt, ExactRat.gt, ExactRat.ofNat, decimal, Int.mul_comm]
  have four : (4 : Score).val = 4 := rfl
  have three : (3 : Score).val = 3 := rfl
  simp [apply_ite (fun rule : ScoredRule => rule.score.val), four, three]

private theorem add_rule_score_is_max (current : CardiovascularResult) (rule : ScoredRule) (label : String) :
    ((current.add rule label).rule.map fun r => r.score.val).getD 0 =
      max ((current.rule.map fun r => r.score.val).getD 0) rule.score.val := by
  cases h : current.rule with
  | none => simp [CardiovascularResult.add, h]
  | some existing =>
    by_cases higher : existing.score.val < rule.score.val
    · simpa [CardiovascularResult.add, h, Fin.lt_def, higher] using (Nat.max_eq_right (Nat.le_of_lt higher)).symm
    · simpa [CardiovascularResult.add, h, Fin.lt_def, higher] using (Nat.max_eq_left (Nat.le_of_not_gt higher)).symm

def activeDosedScores (entries : List DosedRule) : List Nat :=
  entries.filterMap fun entry =>
    if entry.agent.inUse then entry.agent.dose.map (fun dose => (entry.rule dose).score.val) else none

theorem scored_agents_use_maximum (current : CardiovascularResult) (entries : List DosedRule)
    (doses : ∀ entry ∈ entries, entry.agent.inUse = true → entry.agent.dose.isSome = true) :
    ((scoreAgents current entries).rule.map fun r => r.score.val).getD 0 =
      (activeDosedScores entries).foldl max ((current.rule.map fun r => r.score.val).getD 0) := by
  induction entries generalizing current with
  | nil => rfl
  | cons entry rest ih =>
    have later : ∀ item ∈ rest, item.agent.inUse = true → item.agent.dose.isSome = true :=
      fun item mem => doses item (List.mem_cons_of_mem _ mem)
    cases active : entry.agent.inUse
    · simpa [scoreAgents, activeDosedScores, active] using ih current later
    · obtain ⟨dose, value⟩ := Option.isSome_iff_exists.mp (doses entry (by simp) active)
      simp [scoreAgents, activeDosedScores, active, value, ih _ later, add_rule_score_is_max]

theorem confirmed_cardiovascular_uses_worst_rule (input : CardiovascularInput)
    (confirmed : input.isConfirmed = true)
    (doses : ∀ entry ∈ input.dosedRules, entry.agent.inUse = true → entry.agent.dose.isSome = true) :
    (((scoreCardiovascular input).rule.map fun r => r.score.val).getD 0) =
      (activeDosedScores input.dosedRules).foldl max
        (max ((input.map.map fun value => (mapRule value).score.val).getD 0)
          (if input.dobutamine then 2 else 0)) := by
  simp only [scoreCardiovascular, confirmed, Bool.not_true, Bool.false_eq_true, ite_false]
  rw [scored_agents_use_maximum _ _ doses]
  cases input.map <;> cases input.dobutamine <;> simp [add_rule_score_is_max]

theorem complete_total_agrees_with_sum (scores : List (Option Score)) (total : Nat) :
    completeTotal scores = some total ↔
      (∀ score ∈ scores, score.isSome = true) ∧
        total = (scores.filterMap fun score => score.map Fin.val).sum := by
  induction scores generalizing total with
  | nil =>
    simp [completeTotal]
    exact eq_comm
  | cons score rest ih =>
    cases score with
    | none => simp [completeTotal]
    | some score =>
      cases h : completeTotal rest with
      | none =>
        have absent : ¬∀ item ∈ rest, item.isSome = true := by
          intro all
          have present := (complete_total_iff_all_scored rest).mpr all
          simp [h] at present
        simp [completeTotal, h, absent]
      | some subtotal =>
        have ⟨all, sum⟩ := (ih subtotal).mp h
        have both : ∀ item ∈ some score :: rest, item.isSome = true := by
          intro item mem
          rcases List.mem_cons.mp mem with rfl | mem
          · rfl
          · exact all item mem
        simp only [completeTotal, h, Option.map_some, Option.some.injEq,
          List.filterMap_cons, List.sum_cons, ← sum]
        exact ⟨fun identical => ⟨both, identical.symm⟩, fun result => result.2.symm⟩

set_option maxHeartbeats 650000 in
theorem classic_public_result_matches_components (input : ClassicInput) :
    let components := [
      ("respiratory", (scoreRespiratory input.respiratory).score),
      ("coagulation", input.platelets.map plateletsPoints),
      ("hepatic", input.bilirubin.map bilirubinPoints),
      ("cardiovascular", (scoreCardiovascular input.cardiovascular).rule.map ScoredRule.score),
      ("neurologic", input.glasgow.map glasgowPoints),
      ("renal", (selectRenalRule (input.creatinine.map creatininePoints)
        (input.urineOutput.map urineOutputPoints)).map ScoredRule.score)]
    let scores := components.map Prod.snd
    let result := calculateClassic input
    (∀ pair ∈ components,
      (result.getField? "systems" >>= (·.getField? pair.1) >>= (·.getField? "score")) =
        some (nullableValue encodeScore pair.2)) ∧
    result.getField? "evaluatedSystems" = some (Value.ofNat (scores.countP Option.isSome)) ∧
    result.getField? "totalScore" = some (nullableValue Value.ofNat (completeTotal scores)) ∧
    result.getField? "interpretation" =
      some (nullableValue (ClinicalInterpretation.toJson ∘ interpretClassic) (completeTotal scores)) := by
  refine ⟨?_, rfl, rfl, rfl⟩
  intro pair membership
  simp only [List.mem_cons, List.not_mem_nil, or_false] at membership
  rcases membership with h | h | h | h | h | h <;> subst pair <;> rfl

theorem parse_quick_iff_threshold_agreement (json : Value) (input : QuickInput) :
    parseQuick json = some input ↔
      (readOptional json "glasgow" (readIntInRange glasgowRange)).isSome = true ∧
      json.getBool? "alteredMentalStatus" = some input.alteredMentalStatus ∧
      json.getBool? "respiratoryRateGte22" = some input.respiratoryRateGte22 ∧
      json.getBool? "systolicBloodPressureLte100" = some input.systolicBloodPressureLte100 ∧
      (∃ rate, readOptional json "respiratoryRate" respiratoryRateRange.read = some rate ∧
        ∀ r ∈ rate, input.respiratoryRateGte22 = true ↔ (ExactRat.ofNat 22).leProp (.ofJsonNum r)) ∧
      (∃ pressure, readOptional json "systolicBloodPressure" systolicBloodPressureRange.read = some pressure ∧
        ∀ p ∈ pressure, input.systolicBloodPressureLte100 = true ↔ (ExactRat.ofJsonNum p).leProp (.ofNat 100)) := by
  cases gcs : readOptional json "glasgow" (readIntInRange glasgowRange) <;>
    cases rr : readOptional json "respiratoryRate" respiratoryRateRange.read <;>
    cases bp : readOptional json "systolicBloodPressure" systolicBloodPressureRange.read <;>
    simp [parseQuick, gcs, rr, bp]
  rename_i gx rate pressure
  rcases input with ⟨mental, rateFlag, pressureFlag⟩
  cases rate with
  | none =>
    cases pressure with
    | none => simp [Option.bind_eq_some_iff, and_assoc, and_left_comm, and_comm]
    | some p =>
      cases h : (ExactRat.ofJsonNum p).le (.ofNat 100) <;> cases pressureFlag <;>
        simp [Option.bind_eq_some_iff, h, ← ExactRat.le_iff_leProp, and_assoc, and_left_comm, and_comm]
  | some r =>
    cases pressure with
    | none =>
      cases h : (ExactRat.ofNat 22).le (.ofJsonNum r) <;> cases rateFlag <;> cases pressureFlag <;>
        simp [Option.bind_eq_some_iff, ExactRat.ge, h, ← ExactRat.le_iff_leProp, and_left_comm, and_comm]
    | some p =>
      cases hr : (ExactRat.ofNat 22).le (.ofJsonNum r) <;>
        cases hp : (ExactRat.ofJsonNum p).le (.ofNat 100) <;>
        cases rateFlag <;> cases pressureFlag <;>
        simp [Option.bind_eq_some_iff, ExactRat.ge, hr, hp, ← ExactRat.le_iff_leProp, and_left_comm, and_comm]

theorem quick_public_score_and_high_risk_match_criteria (input : QuickInput) :
    let count := input.alteredMentalStatus.toNat + input.respiratoryRateGte22.toNat + input.systolicBloodPressureLte100.toNat
    let result := calculateQuick input
    result.getField? "score" = some (Value.ofNat count) ∧
    result.getField? "positiveCriteria" = some (Value.ofNat count) ∧
    (result.getBool? "highRisk" = some true ↔ 2 ≤ count) := by
  refine ⟨rfl, rfl, ?_⟩
  change some (quickHighRisk input) = some true ↔ 2 ≤ quickScore input
  simp [quickHighRisk]

def verification : VerificationReport :=
  { status := .domainVerified
    provenProperties := #["unanswered_support_prevents_score_below_pf_200", "respiratory_3_or_4_requires_support",
      "cardiovascular_status_and_active_doses_required", "worse_cardiovascular_and_renal_scores_selected",
      "total_requires_all_six_scored_domains_and_at_most_24", "classic_strict_respiratory_edges",
      "qsofa_positive_iff_at_least_two_confirmed_criteria", "qsofa_score_at_most_three",
      "exact_classic_component_partitions_and_public_aggregate", "qsofa_measurement_agreement_and_public_score"]
    unverifiedScope := #[
      "Implements classic SOFA-1 and the complementary Sepsis-3 qSOFA screen. The 2025 SOFA-2 criteria, sepsis diagnosis and treatment decisions are outside scope.",
      "The classic respiratory score uses an exact quotient after FiO2 conversion. The clinician confirms the type of respiratory support.",
      "Bilirubin 12.0 mg/dL and creatinine 5.0 mg/dL score three under the app's contiguous bands, preserving the strict greater-than cutoffs for four points in the original table.",
      "The clinician verifies relevant infusions for at least one hour, confounding sedation and interpretation during renal replacement. Clinical eligibility, source transcription, cohort calibration, trends and individual outcomes are outside scope.",
      "Optional measured respiratory rate and systolic pressure must agree with the corresponding qSOFA assessments. Altered mentation remains a clinical assessment."
    ] }

def evaluateJson (json : Value) : Value :=
  let result :=
    match json.getField? "mode" with
    | none | some (.str "sofa") => (parseClassic json).map calculateClassic
    | some (.str "qsofa") => (parseQuick json).map calculateQuick
    | _ => none
  match result with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Entrada inválida para SOFA/qSOFA."
  | some value => okEnvelope calculatorId clinicalVersion verification value

def nullableSchema (schema : Value) : Value :=
  .obj #[("anyOf", .arr #[schema, Schema.primitive "null"])]

def unionSchema (left right : Value) : Value := .obj #[("oneOf", .arr #[left, right])]

def positiveRangeSchema (range : NumberRange) : Value :=
  .obj #[("type", .str "number"), ("exclusiveMinimum", .num range.minimum), ("maximum", .num range.maximum)]

def agentSchema (range : NumberRange) : Value :=
  Schema.object #[("inUse", Schema.boolean)] #[("dose", positiveRangeSchema range)]

def quickCriteriaSchemaFields : Array (String × Value) :=
  #[("alteredMentalStatus", Schema.boolean), ("respiratoryRateGte22", Schema.boolean),
    ("systolicBloodPressureLte100", Schema.boolean)]

def classicInputSchema : Value :=
  Schema.object #[
    ("respiratory", Schema.object #[] #[
      ("pao2", pao2Range.schema), ("fio2", unionSchema ArdsOxygenation.fractionRange.schema ArdsOxygenation.percentRange.schema),
      ("respiratorySupport", Schema.boolean)]),
    ("coagulation", Schema.object #[] #[("platelets", plateletRange.schema)]),
    ("hepatic", Schema.object #[] #[("bilirubin", bilirubinRange.schema)]),
    ("cardiovascular", Schema.object #[
      ("dopamine", agentSchema dopamineRange),
      ("dobutamine", Schema.object #[("inUse", Schema.boolean)]),
      ("epinephrine", agentSchema catecholamineRange),
      ("norepinephrine", agentSchema catecholamineRange)
    ] #[("map", mapRange.schema), ("vasoactiveStatus", Schema.stringEnum (vasoactiveStatuses.map VasoactiveStatus.code))]),
    ("neurologic", Schema.object #[] #[("glasgow", glasgowRange.schema true)]),
    ("renal", Schema.object #[] #[("creatinine", creatinineRange.schema), ("urineOutput", urineOutputRange.schema)])
  ] #[("mode", Schema.stringEnum #["sofa"])]

def quickInputSchema : Value :=
  Schema.object (#[( "mode", Schema.stringEnum #["qsofa"])] ++ quickCriteriaSchemaFields)
    #[("glasgow", glasgowRange.schema true), ("respiratoryRate", respiratoryRateRange.schema),
      ("systolicBloodPressure", systolicBloodPressureRange.schema)]

def classicResultSchema : Value :=
  let score := nullableSchema ((NumberRange.fromNats 0 4).schema true)
  let fields := #[("status", Schema.stringEnum #["not-evaluated", "scored"]), ("score", score)]
  let withFields := fun extra => Schema.object (fields ++ extra)
  Schema.object #[
    ("mode", Schema.stringEnum #["sofa"]),
    ("totalScore", nullableSchema ((NumberRange.fromNats 0 24).schema true)),
    ("evaluatedSystems", (NumberRange.fromNats 0 6).schema true),
    ("isComplete", Schema.boolean),
    ("systems", Schema.object #[
      ("respiratory", withFields #[
        ("fio2Fraction", nullableSchema ArdsOxygenation.fractionRange.schema),
        ("pao2Fio2Ratio", nullableSchema Schema.number),
        ("supportConsidered", nullableSchema Schema.boolean)]),
      ("coagulation", withFields #[]),
      ("hepatic", withFields #[]),
      ("cardiovascular", withFields #[("appliedRule", nullableSchema Schema.string),
        ("matchedCriteria", Schema.array Schema.string)]),
      ("neurologic", withFields #[]),
      ("renal", withFields #[("creatinineScore", score), ("urineOutputScore", score),
        ("appliedRule", nullableSchema Schema.string)])
    ]),
    ("interpretation", nullableSchema ClinicalInterpretation.schema)
  ]

def quickResultSchema : Value :=
  let score := (NumberRange.fromNats 0 3).schema true
  Schema.object #[
    ("mode", Schema.stringEnum #["qsofa"]), ("score", score), ("positiveCriteria", score),
    ("highRisk", Schema.boolean), ("criteria", Schema.object quickCriteriaSchemaFields),
    ("interpretation", ClinicalInterpretation.schema)
  ]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Vincent JL, et al. Intensive Care Med. 1996;22:707-710. DOI: 10.1007/BF01709751. Tabela 3, p. 708."
        url := "https://www.esicm.org/wp-content/uploads/2018/03/esicmworking5-2.pdf"
        version := "1996" },
      { id := "ref-2"
        citation := "Singer M, et al. JAMA. 2016;315(8):801-810. DOI: 10.1001/jama.2016.0287. Tabela 1 e Quadro 4."
        url := "https://doi.org/10.1001/jama.2016.0287"
        version := "2016" },
      { id := "ref-3"
        citation := "Lambden S, et al. Crit Care. 2019;23:374. DOI: 10.1186/s13054-019-2663-7."
        url := "https://doi.org/10.1186/s13054-019-2663-7"
        version := "2019; Crit Care 23:374"
        artifact := none },
      { id := "ref-4"
        citation := "Ranzani OT, et al. JAMA. 2025;334(23):2090-2103. DOI: 10.1001/jama.2025.20516 (SOFA-2)."
        url := "https://doi.org/10.1001/jama.2025.20516"
        version := "2025" },
      { id := "ref-5"
        citation := "Surviving Sepsis Campaign. Intensive Care Med. 2026. DOI: 10.1007/s00134-026-08361-1."
        url := "https://doi.org/10.1007/s00134-026-08361-1"
        version := "2026" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: SOFA clássico (SOFA-1) / qSOFA. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/sofa.md", sha256 := "4badb4556783fb84febe5f4288b61db57a9756d88e6a9a234f3108f787dfe98f" } }
    ]
    claims := #[
      { id := "variant"
        kind := .domain
        statement := "SOFA-2 conserva seis domínios e total de 0–24, com novos limiares e critérios de suporte de órgãos."
        sources := #[{ sourceId := "ref-4", locator := "Tabela 2 e Discussion, comparação SOFA-1/SOFA-2" }]
        declarations := #["MedCalc.Calculators.Sofa.calculateClassic"]
        support := .sourceVerified
        notes := "Conferida a Tabela 2 de 2025. P/F de 350 vale 0 no SOFA-2 e 1 no SOFA-1. O SOFA-2 também define usos de S/F, ECMO, doses combinadas de catecolaminas e critérios de terapia renal substitutiva." },
      { id := "classic-table"
        kind := .formula
        statement := "SOFA clássico atribui 0–4 a seis sistemas; suporte respiratório condiciona escores respiratórios 3–4 e o domínio renal escolhe o pior entre creatinina e diurese."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 3, p. 708, seis sistemas e nota de infusão ≥1 h" }, { sourceId := "ref-3", locator := "Tabela 1 e Calculation of the SOFA score standard approach, página 2/9" }]
        declarations := #["MedCalc.Calculators.Sofa.scoreRespiratory", "MedCalc.Calculators.Sofa.plateletsPoints", "MedCalc.Calculators.Sofa.bilirubinPoints", "MedCalc.Calculators.Sofa.glasgowPoints", "MedCalc.Calculators.Sofa.scoreCardiovascular", "MedCalc.Calculators.Sofa.selectRenalRule"]
        theorems := #[
          "MedCalc.Calculators.Sofa.resp_highest_points_require_support",
          "MedCalc.Calculators.Sofa.classic_strict_respiratory_edges",
          "MedCalc.Calculators.Sofa.higher_cardiovascular_rule_wins",
          "MedCalc.Calculators.Sofa.renal_worst_score_wins",
          "MedCalc.Calculators.Sofa.fio2_parses_fraction_or_divides_percent_by_100",
          "MedCalc.Calculators.Sofa.respiratory_score_uses_exact_quotient",
          "MedCalc.Calculators.Sofa.respiratory_partition",
          "MedCalc.Calculators.Sofa.platelet_and_urine_partitions",
          "MedCalc.Calculators.Sofa.bilirubin_and_creatinine_partitions",
          "MedCalc.Calculators.Sofa.glasgow_partition",
          "MedCalc.Calculators.Sofa.cardiovascular_rule_boundaries",
          "MedCalc.Calculators.Sofa.scored_agents_use_maximum",
          "MedCalc.Calculators.Sofa.add_rule_score_is_max",
          "MedCalc.Calculators.Sofa.confirmed_cardiovascular_uses_worst_rule"
        ]
        support := .sourceVerified
        notes := "Comparados os seis domínios com a Tabela 3 original. As faixas contínuas sem arredondamento, incluindo 12,0 mg/dL de bilirrubina e 5,0 mg/dL de creatinina no nível 3, são convenções do aplicativo para as lacunas da tabela." },
      { id := "six-domain-structure"
        kind := .domain
        statement := "A avaliação SOFA clássica usa seis sistemas pontuados de 0 a 4, com os piores valores da janela de avaliação de 24 horas."
        sources := #[{ sourceId := "ref-1", locator := "p. 708, critérios de seleção dos seis sistemas antes da Tabela 3" }]
        declarations := #["MedCalc.Calculators.Sofa.calculateClassic", "MedCalc.Calculators.Sofa.completeTotal"]
        theorems := #[
          "MedCalc.Calculators.Sofa.classic_reported_total_at_most_twenty_four",
          "MedCalc.Calculators.Sofa.complete_total_agrees_with_sum",
          "MedCalc.Calculators.Sofa.classic_public_result_matches_components"
        ]
        support := .sourceVerified
        notes := "O total numérico retornado pelos seis domínios clássicos é um natural entre 0 e 24. O artigo original especifica os piores valores de cada dia. A seleção das observações da janela de 24 horas cabe ao usuário." },
      { id := "qsofa"
        kind := .classification
        statement := "qSOFA soma alteração mental, frequência respiratória ≥22/min e PAS ≤100 mmHg; ≥2 é marcador de maior risco, não confirmação ou exclusão de sepse."
        sources := #[{ sourceId := "ref-2", locator := "Quadro 4, qSOFA" }]
        declarations := #["MedCalc.Calculators.Sofa.quickScore", "MedCalc.Calculators.Sofa.quickHighRisk", "MedCalc.Calculators.Sofa.calculateQuick"]
        theorems := #[
          "MedCalc.Calculators.Sofa.qsofa_positive_iff_two_criteria",
          "MedCalc.Calculators.Sofa.qsofa_score_at_most_three",
          "MedCalc.Calculators.Sofa.parse_quick_iff_threshold_agreement",
          "MedCalc.Calculators.Sofa.quick_public_score_and_high_risk_match_criteria"
        ]
        support := .sourceVerified
        notes := "Conferido no trecho clínico indicado em 2026-11-21." },
      { id := "complete-only"
        kind := .implementation
        statement := "Não há total SOFA quando falta qualquer domínio ou confirmação do suporte; não há imputação de dado ausente como normal nem faixas locais de mortalidade."
        sources := #[{ sourceId := "documentation-1", locator := "Current Code-Backed SOFA-1 Domains" }]
        declarations := #["MedCalc.Calculators.Sofa.completeTotal", "MedCalc.Calculators.Sofa.scoreCardiovascular", "MedCalc.Calculators.Sofa.calculateClassic"]
        theorems := #[
          "MedCalc.Calculators.Sofa.complete_total_iff_all_scored",
          "MedCalc.Calculators.Sofa.complete_total_bound",
          "MedCalc.Calculators.Sofa.cardiovascular_unconfirmed_is_unscored"
        ]
        support := .projectDecision
        notes := "SOFA-2 permanece uma versão distinta; o produto conserva explicitamente SOFA clássico." },
      { id := "screening-limits"
        kind := .recommendation
        statement := "O qSOFA é apresentado como estratificação complementar e não como ferramenta única preferida de triagem da sepse."
        sources := #[{ sourceId := "ref-5", locator := "Screening for sepsis, recomendações de ferramentas de triagem" }]
        declarations := #["MedCalc.Calculators.Sofa.interpretQuick", "MedCalc.Calculators.Sofa.interpretClassic"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido no trecho clínico indicado em 2026-11-21." }
    ]
    publicDocs := #[
      { toolId := some "sofa"
        claimIds := #["variant", "classic-table", "six-domain-structure", "complete-only"]
        method := "Pontuação de disfunção de seis sistemas pelo SOFA clássico, com piores valores da janela de 24 h."
        population := "Adultos em avaliação de disfunção orgânica; não é adaptação pediátrica ou obstétrica."
        variant := "SOFA-1 de Vincent (1996), Tabela 3. O SOFA-2 de Ranzani (2025), Tabela 2, atualiza limiares e critérios de suporte."
        calculation := "Soma de seis componentes 0–4, total 0–24 somente quando todos avaliados. Usa o maior componente renal por creatinina ou diurese. Com dados incompletos mostra apenas domínios, sem imputar normalidade."
        thresholds := "P/F <400/300/200/100; últimos dois exigem suporte. Plaquetas <150/100/50/20. Bilirrubina ≥1,2/2/6/>12. Creatinina ≥1,2/2/3,5/>5; diurese <500/<200. Cardiovascular aplica PAM e maior faixa dos vasoativos; neurológico usa GCS."
        interpretation := "Quantifica disfunção; não gera diagnóstico de sepse, probabilidade individual de morte ou tratamento. Não calcula delta-SOFA/basal."
        limitations := "Sedação interfere no GCS; informar pré-sedação/estimativa clínica documentada. Vasoativo refere-se a ≥1 h; diálise não tem campo próprio. Exatamente 12 mg/dL de bilirrubina e 5 de creatinina ficam no nível 3."
        inputs := #[
          { label := "PaO₂/PAM", unit := "mmHg" },
          { label := "FiO₂", unit := "fração 0,21–1 ou % 21–100" },
          { label := "Plaquetas", unit := "10³/µL" },
          { label := "Bilirrubina/creatinina", unit := "mg/dL" },
          { label := "Glasgow", unit := "3–15" },
          { label := "Diurese", unit := "mL/24 h" },
          { label := "Vasoativos", unit := "µg/kg/min e presença confirmada" },
          { label := "Suporte respiratório", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "vincent1996"
            reference := .evidence "ref-1" (some "Vincent JL, et al. Intensive Care Med. 1996;22:707–710. Tabela 3, p. 708.") none
            role := "definition"
            supports := #["method", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Comparados os seis domínios e a nota sobre duração da infusão na Tabela 3 original." },
          { id := "sepsis3"
            reference := .evidence "ref-2" (some "Singer M, et al. The Third International Consensus Definitions for Sepsis and Septic Shock. JAMA. 2016;315:801–810. DOI: 10.1001/jama.2016.0287.") (some "https://jamanetwork.com/journals/jama/fullarticle/2492881")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Texto primário conferido para qSOFA, distinção de disfunção/diagnóstico e tabela SOFA clássico." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Domínios e método conferidos; situações especiais de sedação, diálise e versões futuras exigem decisão clínica explícita." } },
      { toolId := some "qsofa"
        claimIds := #["qsofa", "screening-limits"]
        method := "Soma de três sinais de maior risco no adulto com suspeita de infecção."
        population := "Adultos, especialmente fora da UTI; não é teste confirmatório de sepse."
        variant := "qSOFA Sepsis-3 2016; sem lactato e sem adaptação pediátrica."
        calculation := "Um ponto por critério presente, total 0–3. Exige as três respostas. Se FR e PAS medidas forem enviadas à API, devem corresponder às respostas."
        thresholds := "≥2 é o ponto de corte de maior risco. 0–1 não exclui sepse."
        interpretation := "Avaliação complementar que pode motivar investigação e monitorização; nunca é o único filtro para atendimento."
        limitations := "Sensibilidade insuficiente para rastreio isolado. SSC 2026 prefere NEWS/NEWS2, MEWS ou SIRS quando se adota um único instrumento hospitalar."
        inputs := #[
          { label := "FR ≥22/min", unit := "Sim/Não" },
          { label := "PAS ≤100 mmHg", unit := "Sim/Não" },
          { label := "Alteração mental", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "sepsis3"
            reference := .evidence "ref-2" (some "Singer M, et al. The Third International Consensus Definitions for Sepsis and Septic Shock. JAMA. 2016;315:801–810. DOI: 10.1001/jama.2016.0287.") (some "https://jamanetwork.com/journals/jama/fullarticle/2492881")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Texto primário conferido para qSOFA, distinção de disfunção/diagnóstico e tabela SOFA clássico." },
          { id := "ssc2026"
            reference := .publicContext "SCCM/ESICM. Surviving Sepsis Campaign: international guidelines for sepsis and septic shock. 2026." (some "https://sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-campaign-international-guidelines-for-management-of-sepsis-and-septic-shock-2026")
            role := "definition"
            supports := #["interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Recomendação oficial conferida: preferir NEWS/NEWS2, MEWS ou SIRS ao qSOFA como ferramenta isolada de rastreio." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Critérios e papel complementar concordam com as fontes primárias citadas." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore SOFA clássico (SOFA-1)"
    category := "critical-care-sepsis"
    description := "SOFA clássico/SOFA-1 e qSOFA complementar em adultos para quantificar disfunção orgânica e risco"
    clinicalVersion := clinicalVersion
    references := #[
      "Vincent JL, et al. Intensive Care Med. 1996;22:707-710. DOI: 10.1007/BF01709751. Tabela 3, p. 708.",
      "Singer M, et al. JAMA. 2016;315(8):801-810. DOI: 10.1001/jama.2016.0287. Tabela 1 e Quadro 4.",
      "Lambden S, et al. Crit Care. 2019;23:374. DOI: 10.1186/s13054-019-2663-7.",
      "Ranzani OT, et al. JAMA. 2025;334(23):2090-2103. DOI: 10.1001/jama.2025.20516 (SOFA-2).",
      "Surviving Sepsis Campaign. Intensive Care Med. 2026. DOI: 10.1007/s00134-026-08361-1."
    ]
    verification := verification
    inputSchemaJson := unionSchema classicInputSchema quickInputSchema
    resultSchemaJson := unionSchema classicResultSchema quickResultSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Sofa
