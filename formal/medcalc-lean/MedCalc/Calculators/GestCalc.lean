module

public import MedCalc.Types
import Std.Time.Date.PlainDate

public section

namespace MedCalc.Calculators.GestCalc

open MedCalc.Json MedCalc.Types
open Std.Time

private def durationDays : Nat := 280
private def maximumWeeks : Nat := 45
private def maximumDays : Nat := maximumWeeks * 7 + 6

inductive Mode where
  | dum
  | usg
  | manual
  deriving DecidableEq

def Mode.toString : Mode → String
  | .dum => "DUM"
  | .usg => "USG"
  | .manual => "IG_MANUAL"

def Mode.basis : Mode → String
  | .dum => "dum"
  | .usg => "usg"
  | .manual => "manual"

private def parseIsoDate (text : String) : Option PlainDate := do
  let [yearText, monthText, dayText] := text.splitOn "-" | none
  guard (yearText.length == 4 && monthText.length == 2 && dayText.length == 2)
  let year ← yearText.toNat?
  let month ← monthText.toNat?
  let day ← dayText.toNat?
  if hMonth : 1 ≤ month ∧ month ≤ 12 then
    if hDay : 1 ≤ day ∧ day ≤ 31 then
      if 100 ≤ year then
        PlainDate.ofYearMonthDay? (Year.Offset.ofNat year)
          (Month.Ordinal.ofNat month hMonth) (Day.Ordinal.ofNat day hDay)
      else none
    else none
  else none

private def pad (width : Nat) (value : Nat) : String :=
  let raw := toString value
  String.ofList (List.replicate (width - raw.length) '0' ++ raw.toList)

private def formatIsoDate (epochDay : Int) : String :=
  let date := PlainDate.ofEpochDay (.ofInt epochDay)
  s!"{pad 4 date.year.toInt.toNat}-{pad 2 date.month.toInt.toNat}-{pad 2 date.day.toInt.toNat}"

structure GestationalAge where
  weeks : Nat
  days : Nat
  deriving DecidableEq

def GestationalAge.totalDays (age : GestationalAge) : Nat := age.weeks * 7 + age.days

def GestationalAge.ofDays (age : Nat) : GestationalAge := ⟨age / 7, age % 7⟩

def GestationalAge.toJson (age : GestationalAge) : Value :=
  .obj #[("weeks", Value.ofNat age.weeks), ("days", Value.ofNat age.days)]

def ageAt (baseAge : Nat) (baseDate referenceDate : Int) : Int :=
  baseAge + (referenceDate - baseDate)

def dueDate (baseAge : Nat) (baseDate : Int) : Int :=
  baseDate + durationDays - baseAge

def trimester (age : Nat) : String :=
  if age < 14 * 7 then "1º Trimestre"
  else if age < 28 * 7 then "2º Trimestre"
  else "3º Trimestre"

def isPostTerm (age : Nat) : Bool := age >= 42 * 7

theorem age_at_date_matches_acog_definition (age : Nat) (baseDate referenceDate : Int) :
    ageAt age baseDate referenceDate = 280 - (dueDate age baseDate - referenceDate) := by
  unfold ageAt dueDate durationDays
  omega

theorem dum_due_date_is_280_days_after_first_day (dumDate : Int) :
    dueDate 0 dumDate = dumDate + 280 := by
  simp [dueDate, durationDays]

theorem advancing_reference_date_preserves_due_date (age : Nat) (baseDate referenceDate : Int)
    (notBefore : baseDate ≤ referenceDate) :
    dueDate (ageAt age baseDate referenceDate).toNat referenceDate = dueDate age baseDate := by
  unfold dueDate ageAt durationDays
  omega

theorem weeks_and_days_reconstruct_age (age : Nat) :
    (GestationalAge.ofDays age).totalDays = age ∧ (GestationalAge.ofDays age).days < 7 := by
  have division := Nat.mod_add_div age 7
  have remainder := Nat.mod_lt age (by decide : 0 < 7)
  simp only [GestationalAge.ofDays, GestationalAge.totalDays]
  omega

theorem post_term_begins_at_42_completed_weeks (age : Nat) :
    isPostTerm age = true ↔ 294 ≤ age := by
  simp [isPostTerm]

def datingThreshold (ageAtScan : Nat) : Nat :=
  if ageAtScan < 9 * 7 then 5
  else if ageAtScan < 16 * 7 then 7
  else if ageAtScan < 22 * 7 then 10
  else if ageAtScan < 28 * 7 then 14
  else 21

-- ACOG Table 1 uses the age by LMP on the examination date. Two adjacent rows share a seven-day limit.
theorem dating_threshold_numbers_match_acog_table (scanAge : Nat) :
    (scanAge ≤ 62 → datingThreshold scanAge = 5) ∧
    (63 ≤ scanAge → scanAge ≤ 97 → datingThreshold scanAge = 7) ∧
    (98 ≤ scanAge → scanAge ≤ 111 → datingThreshold scanAge = 7) ∧
    (112 ≤ scanAge → scanAge ≤ 153 → datingThreshold scanAge = 10) ∧
    (154 ≤ scanAge → scanAge ≤ 195 → datingThreshold scanAge = 14) ∧
    (196 ≤ scanAge → datingThreshold scanAge = 21) := by
  unfold datingThreshold
  repeat' constructor
  all_goals intro
  all_goals try intro
  all_goals (repeat' split) <;> omega

structure Discrepancy where
  diffDays : Nat
  threshold : Nat

def Discrepancy.hasDiscrepancy (d : Discrepancy) : Bool := d.diffDays > d.threshold

def Discrepancy.toJson (d : Discrepancy) : Value :=
  let message := if d.hasDiscrepancy then
    s!"Erro de Datação: Diferença de {d.diffDays} dias excede o limite de {d.threshold} dias para esta IG (ACOG CO 700)."
  else
    s!"Datas concordantes (Diferença de {d.diffDays} dias dentro do limite de {d.threshold} dias)."
  .obj #[
    ("hasDiscrepancy", .bool d.hasDiscrepancy), ("diffDays", Value.ofNat d.diffDays),
    ("threshold", Value.ofNat d.threshold), ("message", .str message)
  ]

inductive Comparison where
  | concordant
  | subsequent
  | redate
  | lateRedate
  deriving DecidableEq

def compareDating (first : Option Bool) (ageAtScan : Nat) (discrepancy : Discrepancy) : Comparison :=
  if !discrepancy.hasDiscrepancy then .concordant
  else if first != some true then .subsequent
  else if ageAtScan < 28 * 7 then .redate
  else .lateRedate

theorem at_threshold_does_not_redate (first : Option Bool) (scanAge threshold : Nat) :
    compareDating first scanAge ⟨threshold, threshold⟩ = .concordant := by
  simp [compareDating, Discrepancy.hasDiscrepancy]

theorem later_or_unconfirmed_scan_does_not_redate (first : Option Bool) (scanAge : Nat)
    (discrepancy : Discrepancy) (notFirst : first ≠ some true) (outside : discrepancy.hasDiscrepancy = true) :
    compareDating first scanAge discrepancy = .subsequent := by
  simp [compareDating, outside, notFirst]

theorem late_first_scan_redates_only_beyond_21_days (scanAge difference : Nat) (late : 196 ≤ scanAge) :
    compareDating (some true) scanAge ⟨difference, datingThreshold scanAge⟩ = .lateRedate ↔ 21 < difference := by
  have threshold := (dating_threshold_numbers_match_acog_table scanAge).2.2.2.2.2 late
  simp [compareDating, Discrepancy.hasDiscrepancy, threshold, show ¬ scanAge < 28 * 7 by omega]

def assessDatedScan (first : Option Bool) (lmpDate scanDate : Int) (ultrasoundAge : Nat) :
    Discrepancy × Comparison :=
  let ageByLmp := (scanDate - lmpDate).toNat
  let discrepancy : Discrepancy :=
    ⟨((scanDate - lmpDate) - ultrasoundAge).natAbs, datingThreshold ageByLmp⟩
  (discrepancy, compareDating first ageByLmp discrepancy)

theorem discrepancy_equals_distance_between_due_dates (first : Option Bool)
    (lmpDate scanDate : Int) (ultrasoundAge : Nat) :
    (assessDatedScan first lmpDate scanDate ultrasoundAge).1.diffDays =
      (dueDate ultrasoundAge scanDate - dueDate 0 lmpDate).natAbs := by
  change ((scanDate - lmpDate) - ultrasoundAge).natAbs =
    (scanDate + 280 - ultrasoundAge - (lmpDate + 280 - 0)).natAbs
  congr 1
  omega

theorem first_scan_supports_redating_iff_above_lmp_limit (lmpDate scanDate : Int)
    (ultrasoundAge : Nat) :
    let assessment := assessDatedScan (some true) lmpDate scanDate ultrasoundAge
    (assessment.2 = .redate ∨ assessment.2 = .lateRedate) ↔
      datingThreshold (scanDate - lmpDate).toNat < ((scanDate - lmpDate) - ultrasoundAge).natAbs := by
  by_cases outside : datingThreshold (scanDate - lmpDate).toNat < ((scanDate - lmpDate) - ultrasoundAge).natAbs <;>
    by_cases early : (scanDate - lmpDate).toNat < 28 * 7 <;>
    simp [assessDatedScan, compareDating, Discrepancy.hasDiscrepancy, outside, early]

private structure FieldError where
  reason : String
  field : Option String := none

private def dateField (input : Value) (name : String) : Except FieldError (Option Int) := do
  match input.getField? name with
  | none | some .null => return none
  | some (.str text) =>
    let trimmed := text.trimAscii.toString
    if trimmed.isEmpty then return none
    if let some date := parseIsoDate trimmed then return some date.toEpochDay.toInt
    throw ⟨"Data inválida.", some name⟩
  | _ => throw ⟨"Data inválida.", some name⟩

private def ageField (input : Value) (name : String) (maximum : Nat) : Except FieldError Nat := do
  if let some value := input.getInt? name then
    if 0 ≤ value && value ≤ (Int.ofNat maximum) then return value.toNat
  throw ⟨s!"Informe um número inteiro de 0 a {maximum}.", some name⟩

private structure Input where
  mode : Mode
  dumDate : Option Int
  usgDate : Option Int
  usgAge : GestationalAge
  manualAge : GestationalAge
  firstUltrasound : Option Bool
  referenceDate : Int

private def parseInput (input : Value) : Except FieldError Input := do
  let mode ← match input.getStr? "mode" with
    | some "DUM" => pure Mode.dum
    | some "USG" => pure Mode.usg
    | some "IG_MANUAL" => pure Mode.manual
    | _ => throw ⟨"Selecione DUM, USG ou IG manual.", some "mode"⟩
  let dumDate ← dateField input "dumDate"
  let usgDate ← dateField input "usgDate"
  let usgWeeks ← ageField input "usgWeeks" maximumWeeks
  let usgDays ← ageField input "usgDays" 6
  let manualWeeks ← ageField input "manualWeeks" maximumWeeks
  let manualDays ← ageField input "manualDays" 6
  let firstUltrasound ← match input.getField? "isFirstUltrasound" with
    | some (.bool first) => pure (some first)
    | some .null => pure none
    | _ => throw ⟨"Informe se é o primeiro USG ou deixe a resposta como desconhecida.", some "isFirstUltrasound"⟩
  let some referenceDate ← dateField input "referenceDate"
    | throw ⟨"Data inválida.", some "referenceDate"⟩

  if mode == .dum && dumDate.isNone then
    throw ⟨"Informe a DUM para calcular por DUM.", some "dumDate"⟩
  if mode == .usg && usgDate.isNone then
    throw ⟨"Informe a data do USG para calcular por USG.", some "usgDate"⟩
  let usgAge : GestationalAge := ⟨usgWeeks, usgDays⟩
  if usgDate.isSome && usgAge.totalDays == 0 then
    throw ⟨"USG informado não pode ter idade gestacional 0 semanas e 0 dias.", some "usgWeeks"⟩
  let manualAge : GestationalAge := ⟨manualWeeks, manualDays⟩
  if mode == .manual && manualAge.totalDays == 0 then
    throw ⟨"Idade gestacional manual não pode ser 0 semanas e 0 dias.", some "manualWeeks"⟩
  if dumDate.any (· > referenceDate) then
    throw ⟨"A DUM não pode ser posterior à data de referência.", some "dumDate"⟩
  if usgDate.any (· > referenceDate) then
    throw ⟨"A data do USG não pode ser posterior à data de referência.", some "usgDate"⟩
  if mode == .usg then
    if let some lmp := dumDate then
      if usgDate.any (· < lmp) then
        throw ⟨"A DUM usada para comparação não pode ser posterior ao ultrassom.", some "dumDate"⟩
  return {mode, dumDate, usgDate, usgAge, manualAge, firstUltrasound, referenceDate}

private structure Candidate where
  mode : Mode
  ageDays : Nat
  edd : Int
  baseDate : Int
  baseAge : Option GestationalAge := none

private def makeCandidate (mode : Mode) (baseDate referenceDate : Int)
    (baseAge : Option GestationalAge) : Option Candidate := do
  guard (baseDate ≤ referenceDate)
  let startingAge := (baseAge.map GestationalAge.totalDays).getD 0
  let age := (ageAt startingAge baseDate referenceDate).toNat
  guard (age ≤ maximumDays)
  return {mode, ageDays := age, edd := dueDate startingAge baseDate, baseDate, baseAge}

private def Candidate.toJson (candidate : Candidate) : Value :=
  let age := GestationalAge.ofDays candidate.ageDays
  .obj (#[
    ("gestationalAgeWeeks", Value.ofNat age.weeks), ("gestationalAgeDays", Value.ofNat age.days),
    ("edd", .str (formatIsoDate candidate.edd)), ("method", .str candidate.mode.toString),
    ("referenceDate", .str (formatIsoDate candidate.baseDate)), ("trimester", .str (trimester candidate.ageDays))
  ] ++ (candidate.baseAge.map fun age => #[("referenceGa", age.toJson)]).getD #[])

private structure Decision where
  selected : Candidate
  reason : String
  message : String
  requiresClinicalReview : Bool := false
  discrepancy : Option Discrepancy := none

private def Decision.toJson (decision : Decision) : Value := .obj #[
  ("reason", .str decision.reason), ("message", .str decision.message),
  ("requiresClinicalReview", .bool decision.requiresClinicalReview)
]

private def chooseUltrasound (usg : Candidate) (dum : Option Candidate) (scanAge : Nat)
    (first : Option Bool) : Decision :=
  match dum with
  | none =>
    if first != some true then
      ⟨usg, "usg-only-unconfirmed",
        "O USG é a única estimativa disponível, mas não foi confirmado como o primeiro exame da gestação. Não use este resultado para substituir uma DPP previamente estabelecida; recupere o exame mais precoce ou o registro obstétrico.",
        true, none⟩
    else if scanAge >= 28 * 7 then
      ⟨usg, "usg-only-third-trimester",
        "USG é a única base disponível, mas datação iniciada no 3º trimestre é menos confiável e requer revisão do quadro clínico e do crescimento fetal.",
        true, none⟩
    else
      ⟨usg, "usg-only", "USG adotado como única base de datação disponível.", false, none⟩
  | some dum =>
    let (discrepancy, comparison) := assessDatedScan first dum.baseDate usg.baseDate scanAge
    match comparison with
    | .concordant =>
      ⟨dum, "dum-usg-concordant",
        s!"DUM e USG concordam dentro do limite de {discrepancy.threshold} dias; DUM mantida.",
        false, some discrepancy⟩
    | .subsequent =>
      ⟨dum, "subsequent-ultrasound-review",
        "DUM mantida nesta comparação: um USG subsequente ou de ordem desconhecida não deve redefinir automaticamente uma DPP já estabelecida. Revise o exame mais precoce e a DPP documentada.",
        true, some discrepancy⟩
    | .redate =>
      ⟨usg, "usg-redating",
        s!"USG adotado: diferença de {discrepancy.diffDays} dias excede o limite de {discrepancy.threshold} dias para esta janela (ACOG CO 700).",
        false, some discrepancy⟩
    | .lateRedate =>
      ⟨usg, "third-trimester-usg-redating",
        "Primeiro USG realizado no 3º trimestre com diferença superior a 21 dias: o USG foi adotado, mas a decisão exige avaliação do quadro clínico completo e vigilância do crescimento fetal.",
        true, some discrepancy⟩

private def interpret (decision : Decision) : ClinicalInterpretation := Id.run do
  let selected := decision.selected
  let age := GestationalAge.ofDays selected.ageDays
  let basis := match selected.mode with
    | .dum => "DUM"
    | .usg => "USG"
    | .manual => "idade gestacional informada"
  let caution := decision.requiresClinicalReview || decision.discrepancy.any Discrepancy.hasDiscrepancy
  let postTerm := isPostTerm selected.ageDays
  let mut warnings := #[]
  if caution then
    warnings := warnings.push ⟨.caution, decision.message⟩
  if selected.mode == .manual then
    warnings := warnings.push ⟨.info,
      "A datação está baseada em idade gestacional manual. Sempre que possível, correlacione com DUM e USG."⟩
  if postTerm then
    warnings := warnings.push ⟨.danger,
      "A idade calculada é de 42 semanas ou mais. Confirme imediatamente a datação obstétrica documentada e a avaliação assistencial atual."⟩
  return {
    severity := if postTerm then .high else if caution then .moderate else .low
    summary := s!"IG atual: {age.weeks} semanas e {age.days} dias. Datação clínica baseada em {basis}."
    recommendationLevel := if postTerm then .urgent else if caution then .recommend else .consider
    recommendations := #[s!"DPP estimada em {formatIsoDate selected.edd}.",
      if postTerm then "Revisar a datação e a conduta obstétrica sem postergar a avaliação assistencial."
      else if caution then "Revisar e documentar a base de datação obstétrica à luz da decisão clínica indicada."
      else "Manter a referência obstétrica atual e seguir o cronograma pré-natal conforme a idade gestacional calculada."]
    warnings
  }

def projectAge (ageDays : Nat) (referenceDate targetDate : Int) : Option GestationalAge :=
  let projected := (ageAt ageDays referenceDate targetDate).toNat
  if referenceDate ≤ targetDate ∧ projected ≤ maximumDays then
    some (GestationalAge.ofDays projected)
  else none

theorem projection_keeps_due_date (ageDays : Nat) (referenceDate targetDate : Int)
    (result : GestationalAge) (projected : projectAge ageDays referenceDate targetDate = some result) :
    dueDate result.totalDays targetDate = dueDate ageDays referenceDate := by
  simp only [projectAge] at projected
  split at projected
  · rename_i valid
    injection projected with equality
    rw [← equality, (weeks_and_days_reconstruct_age _).1]
    exact advancing_reference_date_preserves_due_date _ _ _ valid.1
  · contradiction

theorem projection_before_reference_is_rejected (ageDays : Nat) (referenceDate targetDate : Int)
    (earlier : targetDate < referenceDate) : projectAge ageDays referenceDate targetDate = none := by
  simp [projectAge, show ¬ referenceDate ≤ targetDate by omega]

private def projectionJson (input : Value) (referenceDate : Int) (selected : Candidate) : Option Value :=
  match input.getField? "projectionDate" with
  | none | some .null => none
  | some _ =>
    let failure := fun reason => Value.obj #[("ok", .bool false), ("reason", .str reason)]
    match dateField input "projectionDate" with
    | .ok (some target) =>
      if let some age := projectAge selected.ageDays referenceDate target then
        some (.obj #[("ok", .bool true), ("weeks", Value.ofNat age.weeks), ("days", Value.ofNat age.days)])
      else if target < referenceDate then
        some (failure "Escolha hoje ou uma data futura.")
      else
        some (failure "A projeção excede o limite operacional de 45 semanas e 6 dias.")
    | _ => some (failure "Data futura: informe uma data válida.")

private def calculate (input : Input) (rawInput : Value) : Option Value := do
  let dum := if input.mode != .manual then
    input.dumDate.bind fun date => makeCandidate .dum date input.referenceDate none
    else none
  let usg := if input.mode == .usg then
    input.usgDate.bind fun date => makeCandidate .usg date input.referenceDate (some input.usgAge)
    else none
  let manual := if input.mode == .manual then
    makeCandidate .manual input.referenceDate input.referenceDate (some input.manualAge)
    else none
  let decision : Decision ← match input.mode with
    | .dum => dum.map fun candidate => ⟨candidate, "mode-dum", "DUM mantida como base porque o modo DUM foi selecionado.", false, none⟩
    | .usg => usg.map fun candidate => chooseUltrasound candidate dum input.usgAge.totalDays input.firstUltrasound
    | .manual => manual.map fun candidate =>
      ⟨candidate, "mode-manual", "Idade gestacional manual adotada porque o modo IG manual foi selecionado.", false, none⟩
  let selected := decision.selected
  let age := GestationalAge.ofDays selected.ageDays
  let candidates := .obj #[
    ("dum", (dum.map Candidate.toJson).getD .null),
    ("usg", (usg.map Candidate.toJson).getD .null),
    ("manual", (manual.map Candidate.toJson).getD .null)
  ]
  let projection := projectionJson rawInput input.referenceDate selected
  return .obj (#[
    ("selectedMethod", .str selected.mode.toString),
    ("gestationalAgeWeeks", Value.ofNat age.weeks),
    ("gestationalAgeDays", Value.ofNat age.days),
    ("edd", .str (formatIsoDate selected.edd)), ("trimester", .str (trimester selected.ageDays)),
    ("datingBasis", .str selected.mode.basis),
    ("discrepancy", (decision.discrepancy.map Discrepancy.toJson).getD .null),
    ("decision", decision.toJson), ("candidates", candidates),
    ("interpretation", (interpret decision).toJson)
  ] ++ (projection.map fun value => #[("projection", value)]).getD #[])

def calculatorId : String := "gest-calc"
def clinicalVersion : String := "2.10.0"

def verification : VerificationReport := {
  status := .partiallyVerified
  provenProperties := #[
    "A DPP pela DUM está 280 dias após o primeiro dia da última menstruação.",
    "A IG segue a fórmula do ACOG baseada na DPP. Alterar a data de referência ou projetar uma IG válida preserva essa DPP. Datas de projeção anteriores à referência são rejeitadas.",
    "As semanas e dias recompõem a idade original com resto menor que sete.",
    "A comparação usa a idade pela DUM na data do USG para escolher a faixa da tabela 1 da ACOG. No primeiro exame, a diferença absoluta entre as DPPs deve superar o limite dessa faixa.",
    "Redatações pelo primeiro USG tardio exigem discrepância acima de 21 dias. A idade pós-termo começa em 42 semanas completas."
  ]
  unverifiedScope := #[
    "A conversão gregoriana usa o calendário civil da biblioteca padrão do Lean. As provas não avaliam confiabilidade da DUM, validade do USG ou adequação da decisão para a gestante.",
    "O escopo não inclui reprodução assistida, ajustes por ciclo menstrual ou datação subótima conforme ACOG."
  ]
}

private def modeSchema : Value := Schema.stringEnum #["DUM", "USG", "IG_MANUAL"]
private def dateSchema : Value := .obj #[
  ("type", .str "string"), ("format", .str "date"),
  ("description", .str "Data civil gregoriana AAAA-MM-DD com ano de 0100 a 9999. Não contém horário nem fuso.")
]

private def boundedInteger (limit : Nat) : Value := .obj #[
  ("type", .str "integer"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat limit)
]

private def nullable (schema : Value) : Value := .obj #[("anyOf", .arr #[schema, Schema.primitive "null"])]

def inputSchema : Value :=
  let common := #[
    ("usgWeeks", boundedInteger maximumWeeks), ("usgDays", boundedInteger 6),
    ("manualWeeks", boundedInteger maximumWeeks), ("manualDays", boundedInteger 6),
    ("isFirstUltrasound", nullable Schema.boolean), ("referenceDate", dateSchema)
  ]
  let dum := ("dumDate", nullable dateSchema)
  let usg := ("usgDate", nullable dateSchema)
  let projection := ("projectionDate", nullable dateSchema)
  let mode := fun key => ("mode", Schema.stringEnum #[key])
  .obj #[("type", .str "object"), ("oneOf", .arr #[
    Schema.object (common ++ #[mode "DUM", ("dumDate", dateSchema)]) #[usg, projection],
    Schema.object (common ++ #[mode "USG", ("usgDate", dateSchema)]) #[dum, projection],
    Schema.object (common.push (mode "IG_MANUAL")) #[dum, usg, projection]
  ])]

private def ageFields : Array (String × Value) :=
  #[("gestationalAgeWeeks", boundedInteger maximumWeeks), ("gestationalAgeDays", boundedInteger 6)]

private def candidateSchema : Value := Schema.object (ageFields ++ #[
  ("edd", Schema.string), ("method", modeSchema), ("referenceDate", dateSchema), ("trimester", Schema.string)
]) #[("referenceGa", Schema.object #[("weeks", boundedInteger maximumWeeks), ("days", boundedInteger 6)])]

def resultSchema : Value := Schema.object (ageFields ++ #[
  ("selectedMethod", modeSchema), ("edd", Schema.string), ("trimester", Schema.string),
  ("datingBasis", Schema.stringEnum #["dum", "usg", "manual"]),
  ("discrepancy", nullable (Schema.object #[
    ("hasDiscrepancy", Schema.boolean), ("diffDays", Schema.integer), ("threshold", Schema.integer),
    ("message", Schema.string)
  ])),
  ("decision", Schema.object #[
    ("reason", Schema.stringEnum #["mode-dum", "mode-manual", "usg-only", "usg-only-third-trimester",
      "usg-only-unconfirmed", "dum-usg-concordant", "usg-redating", "third-trimester-usg-redating",
      "subsequent-ultrasound-review"]),
    ("message", Schema.string), ("requiresClinicalReview", Schema.boolean)
  ]),
  ("candidates", Schema.object #[
    ("dum", nullable candidateSchema), ("usg", nullable candidateSchema), ("manual", nullable candidateSchema)
  ]),
  ("interpretation", ClinicalInterpretation.schema)
]) #[("projection", .obj #[("oneOf", .arr #[
  Schema.object #[("ok", .obj #[("const", .bool true)]), ("weeks", boundedInteger maximumWeeks), ("days", boundedInteger 6)],
  Schema.object #[("ok", .obj #[("const", .bool false)]), ("reason", Schema.string)]
])])]

private def invalid (error : FieldError) : Value :=
  let fields := (error.field.map fun name => #[(name, error.reason)]).getD #[]
  errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" error.reason fields

def evaluate (raw : Value) : Value :=
  match parseInput raw with
  | .error error => invalid error
  | .ok input =>
    match calculate input raw with
    | some result => okEnvelope calculatorId clinicalVersion verification result
    | none => invalid ⟨"Insira DUM, USG ou idade gestacional manual plausível para a data de referência.", none⟩

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "ACOG Committee Opinion No. 700. Methods for Estimating the Due Date. https://doi.org/10.1097/AOG.0000000000002046"
      url := "https://doi.org/10.1097/AOG.0000000000002046"
      version := "ACOG Committee Opinion 700, maio de 2017"
      artifact := none },
    { id := "reference-2"
      citation := "ACOG reVITALize: Obstetrics Data Definitions. https://www.acog.org/practice-management/health-it-and-clinical-informatics/revitalize-obstetrics-data-definitions"
      url := "https://www.acog.org/practice-management/health-it-and-clinical-informatics/revitalize-obstetrics-data-definitions"
      version := "ACOG reVITALize, definições de obstetrícia, iniciativa de 2014" },
    { id := "reference-3"
      citation := "ACOG Committee Opinion No. 579. Definition of term pregnancy. https://pubmed.ncbi.nlm.nih.gov/24150030/"
      url := "https://pubmed.ncbi.nlm.nih.gov/24150030/"
      version := "ACOG e SMFM, Committee Opinion 579, novembro de 2013" },
    { id := "reference-4"
      citation := "Ministério da Saúde. Atenção ao pré-natal de baixo risco. Caderno de Atenção Básica n. 32. https://bvsms.saude.gov.br/bvs/publicacoes/cadernos_atencao_basica_32_prenatal.pdf"
      url := "https://bvsms.saude.gov.br/bvs/publicacoes/cadernos_atencao_basica_32_prenatal.pdf"
      version := "Ministério da Saúde, Caderno de Atenção Básica 32, 1ª edição, 2012" },
    { id := "reference-5"
      citation := "FEBRASGO. Ultrassonografia obstétrica do terceiro trimestre da gestação. Femina. 2025;53(6):831–835."
      url := "https://docs.bvsalud.org/biblioref/2025/09/1619912/femina-2025-536-831-835.pdf"
      version := "Protocolo de Obstetrícia nº 43, 2025" },
    { id := "reference-6"
      citation := "Ministério da Saúde. Nota metodológica C3: cuidado na gestação e puerpério. 2025."
      url := "https://www.gov.br/saude/pt-br/composicao/saps/publicacoes/fichas-tecnicas/equipe-de-atencao-primaria-e-saude-da-familia/nota-metodologica-c3-cuidado-na-gestacao-e-puerperio"
      version := "Indicador C3, 2025" },
    { id := "documentation-1"
      citation := "Registro interno MedCalc: MedCalc Gestacional. Não equivale a conferência independente das fontes citadas."
      url := ""
      version := "Nota interna do repositório (integridade conferida por SHA-256)"
      artifact := some { path := "docs/clinical-references/medcalc/references/gest-calc.md", sha256 := "bb4b54e2a032eebbc6c27c82299b8896fce94fa289b3f08105583c317971c5be" } }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Datação por DUM usa 280 dias para a data provável do parto; idade gestacional é expressa em semanas completas e dias e a projeção preserva a mesma DPP."
      sources := #[{ sourceId := "reference-1", locator := "Background, p. e150: primeiro dia da última menstruação e duração de 280 dias" }, { sourceId := "reference-2", locator := "Gestational Age, definição e fórmula pela DPP" }, { sourceId := "reference-4", locator := "§§ 5.5–5.6, pp. 71–72, diferença entre datas e duração média" }]
      declarations := #["MedCalc.Calculators.GestCalc.ageAt", "MedCalc.Calculators.GestCalc.dueDate", "MedCalc.Calculators.GestCalc.GestationalAge.totalDays", "MedCalc.Calculators.GestCalc.GestationalAge.ofDays", "MedCalc.Calculators.GestCalc.projectAge"]
      theorems := #["MedCalc.Calculators.GestCalc.age_at_date_matches_acog_definition", "MedCalc.Calculators.GestCalc.dum_due_date_is_280_days_after_first_day", "MedCalc.Calculators.GestCalc.weeks_and_days_reconstruct_age", "MedCalc.Calculators.GestCalc.projection_keeps_due_date"]
      support := .sourceVerified
      notes := "A ACOG e o Ministério da Saúde descrevem a DPP e o cálculo em semanas. A identidade da projeção resulta da mesma DPP em ambas as datas." },
    { id := "classification-2"
      kind := .classification
      statement := "Para DUM confiável, a faixa da Tabela 1 é determinada pela IG segundo a DUM na data do exame. A discrepância precisa exceder 5, 7, 10, 14 ou 21 dias para sustentar a troca da DPP pelo primeiro USG."
      sources := #[{ sourceId := "reference-1", locator := "Tabela 1, p. e151, rodapés * e † e seções do primeiro ao terceiro trimestre" }, { sourceId := "reference-2", locator := "Estimated Due Date: preservar melhor estimativa já estabelecida" }, { sourceId := "reference-5", locator := "p. 832, Idade gestacional: preferência pelo exame precoce e uso dos exames seguintes para crescimento" }]
      declarations := #["MedCalc.Calculators.GestCalc.assessDatedScan", "MedCalc.Calculators.GestCalc.datingThreshold", "MedCalc.Calculators.GestCalc.compareDating"]
      theorems := #["MedCalc.Calculators.GestCalc.dating_threshold_numbers_match_acog_table", "MedCalc.Calculators.GestCalc.discrepancy_equals_distance_between_due_dates", "MedCalc.Calculators.GestCalc.first_scan_supports_redating_iff_above_lmp_limit", "MedCalc.Calculators.GestCalc.late_first_scan_redates_only_beyond_21_days", "MedCalc.Calculators.GestCalc.at_threshold_does_not_redate", "MedCalc.Calculators.GestCalc.later_or_unconfirmed_scan_does_not_redate"]
      support := .sourceVerified
      notes := "Conferidas as seis faixas, os cinco valores, o operador estrito e o rodapé que define a idade pela DUM. A ACOG admite julgamento individual e recomenda cautela na datação tardia. A FEBRASGO sustenta a preferência pelo primeiro exame. Os cortes numéricos são os da ACOG." },
    { id := "classification-3"
      kind := .classification
      statement := "A gestação é pós-termo a partir de 42 semanas completas."
      sources := #[{ sourceId := "reference-3", locator := "Resumo, definição de postterm em 42 0/7 semanas ou mais" }]
      declarations := #["MedCalc.Calculators.GestCalc.isPostTerm"]
      theorems := #["MedCalc.Calculators.GestCalc.post_term_begins_at_42_completed_weeks"]
      support := .sourceVerified
      notes := "A definição conjunta da ACOG e SMFM começa em 42 semanas e zero dias." },
    { id := "domain-1"
      kind := .domain
      statement := "A interface projeta datas a partir da referência e até 45 semanas e 6 dias."
      sources := #[{ sourceId := "documentation-1", locator := "Runtime contract, simulator" }, { sourceId := "reference-6", locator := "Ficha C3, definição de monitoramento, pp. 2 e 5" }]
      declarations := #["MedCalc.Calculators.GestCalc.projectAge"]
      theorems := #["MedCalc.Calculators.GestCalc.projection_before_reference_is_rejected"]
      support := .projectDecision
      notes := "O teto de 45 semanas e 6 dias pertence ao aplicativo. O C3 adota 294 dias para monitoramento administrativo na ausência do registro de desfecho." }
  ]
  publicDocs := #[
    { toolId := some "gest-calc"
      method := "Calculadora de idade gestacional/DPP por três bases explícitas: DUM, idade gestacional informada por ultrassom em uma data conhecida ou idade gestacional manual na data de referência."
      population := "Gestação em que existe uma base de datação conhecida. A ferramenta não implementa datação por reprodução assistida, não calcula IG de primeiro trimestre a partir de CRL bruto e não substitui uma DPP obstétrica previamente documentada."
      variant := "ACOG CO 700 para redating DUM/primeiro USG, com política local explícita de modo selecionado, proteção contra USG subsequente e suporte adicional a IG manual."
      calculation := "DUM: IG = dias civis entre DUM e data de referência; DPP = DUM + 280 dias. USG: soma a IG relatada no exame aos dias civis transcorridos e calcula a data em que alcança 280 dias. Manual: usa a IG informada na data de referência. A aritmética usa datas civis, não milissegundos."
      thresholds := "Na comparação DUM–primeiro USG, a faixa é definida pela idade gestacional pela DUM no dia do exame. A diferença deve exceder o limite para redatar: <9s0d >5 dias; 9s0d–13s6d >7; 14s0d–15s6d >7; 16s0d–21s6d >10; 22s0d–27s6d >14; ≥28s0d >21. Exames subsequentes/ordem desconhecida não redefinem automaticamente. O schema aceita até 45s6d como teto operacional; ≥42s0d gera alerta urgente local."
      interpretation := "Prioriza a base selecionada e, no modo USG com DUM disponível, aplica os limiares ACOG ao primeiro exame. Um primeiro USG no terceiro trimestre que exceda 21 dias pode ser adotado com aviso de baixa acurácia e revisão clínica; exames posteriores devem remeter à DPP já estabelecida/ao exame mais precoce."
      limitations := "O modo DUM é um cálculo isolado quando escolhido e não tenta reconstruir automaticamente a “melhor DPP obstétrica” de todos os dados históricos. O modo manual é uma conveniência local. A ferramenta não recebe separadamente uma DPP previamente estabelecida nem dados de reprodução assistida, e o teto 45s6d/alerta ≥42s são guardrails de produto, não validação do método em extremos."
      inputs := #[
        { label := "Modo de datação", unit := "DUM, USG ou IG manual" },
        { label := "DUM", unit := "data civil ISO", notes := some "Obrigatória no modo DUM; opcional para reconciliação no modo USG" },
        { label := "Data do USG", unit := "data civil ISO" },
        { label := "IG informada no USG", unit := "semanas inteiras + dias 0–6" },
        { label := "Confirmação de primeiro USG", unit := "Sim/Não/Não confirmado" },
        { label := "IG manual", unit := "semanas inteiras + dias 0–6" },
        { label := "Data de referência", unit := "data civil ISO" }
      ]
      sources := #[
        { id := "acogDating700"
          reference := .publicContext "ACOG Committee Opinion No. 700. Methods for Estimating the Due Date. 2017; reaffirmed 2025." (some "https://www.acog.org/clinical/clinical-guidance/committee-opinion/articles/2017/05/methods-for-estimating-the-due-date")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Documento oficial conferido: DPP por DUM = 280 dias; primeiro trimestre é o mais acurado; alterações posteriores da DPP devem ser raras; redatar quando a discrepância excede >5, >7, >7, >10, >14 e >21 dias nas janelas publicadas." },
        { id := "febrasgoDating2025"
          reference := .publicContext "FEBRASGO. Protocolo de Obstetrícia nº 43: Ultrassonografia obstétrica do terceiro trimestre. Femina. 2025." (some "https://www.febrasgo.org.br/media/k2/attachments/FeminaZ06Z2025.pdf")
          role := "context"
          supports := #["population", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Protocolo conferido para hierarquia de datação: DUM até haver referência ultrassonográfica adequada; datação ideal por CRL precoce/primeiro exame; exames posteriores servem a crescimento e não devem redatar repetidamente uma DPP já estabelecida." },
        { id := "isuogBiometry2019"
          reference := .publicContext "ISUOG Practice Guidelines: ultrasound assessment of fetal biometry and growth. Ultrasound Obstet Gynecol. 2019;53:715–723." (some "https://www.isuog.org/static/d0d105b5-65b1-47f1-b4aa8b5e99afa1a6/ISUOG-Practice-Guidelines-ultrasound-fetal-biometry-growth.pdf")
          role := "context"
          supports := #["population", "inputs", "thresholds", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Diretriz conferida: datação precoce por CRL é preferível; uma DPP estabelecida por exame acurado não deve ser recalculada por biometria posterior; DBP/CC/CA/CF e PFE entre P10–P90 são referências usuais de tamanho, com crescimento avaliado longitudinalmente." }
      ]
      correspondence :=
        { status := "partial"
          summary := "DUM +280 dias, limiares ACOG e cautela contra redatar por exame posterior conferem com as fontes. Modos isolados/manual, teto 45s6d e alerta ≥42s são decisões de interface/segurança e não compõem um instrumento de datação validado como conjunto." }
      discrepancies := #[
        { claim := "A ferramenta sempre representa automaticamente a melhor DPP obstétrica já estabelecida na gestação."
          observed := "O modo selecionado é autoritativo; a interface não tem campo separado para DPP previamente documentada e o modo DUM pode ser usado como cálculo isolado."
          sources := #["acogDating700", "febrasgoDating2025"]
          nature := "Limitação de modelo de dados frente à recomendação de preservar/documentar uma única melhor DPP obstétrica."
          humanDecision := "Definir se uma futura versão deve aceitar e preservar explicitamente a DPP obstétrica estabelecida; não inferi-la de dados ausentes nesta etapa." }
      ] }
  ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "MedCalc Gestacional"
  category := "obstetrics-fetal"
  description := "Idade gestacional e DPP por DUM, ultrassom ou IG manual, com comparação e projeção em datas civis."
  clinicalVersion
  verification
  references := #[
    "ACOG Committee Opinion No. 700. Methods for Estimating the Due Date. https://doi.org/10.1097/AOG.0000000000002046",
    "ACOG reVITALize: Obstetrics Data Definitions. https://www.acog.org/practice-management/health-it-and-clinical-informatics/revitalize-obstetrics-data-definitions",
    "ACOG Committee Opinion No. 579. Definition of term pregnancy. https://pubmed.ncbi.nlm.nih.gov/24150030/",
    "Ministério da Saúde. Atenção ao pré-natal de baixo risco. Caderno de Atenção Básica n. 32. https://bvsms.saude.gov.br/bvs/publicacoes/cadernos_atencao_basica_32_prenatal.pdf",
    "FEBRASGO. Ultrassonografia obstétrica do terceiro trimestre da gestação. Femina. 2025;53(6):831–835.",
    "Ministério da Saúde. Nota metodológica C3: cuidado na gestação e puerpério. 2025."
  ]
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  evaluate
}

end MedCalc.Calculators.GestCalc
