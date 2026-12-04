module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Parkland

open MedCalc.Json MedCalc.Math MedCalc.Types

attribute [local simp] okEnvelope_getBool_ok errorEnvelope_getBool_ok

def calculatorId := "parkland-queimadura"
def clinicalVersion := "1.2.1"

inductive Protocol where
  | brazil | aba
  deriving DecidableEq

def Protocol.code : Protocol → String
  | .brazil => "brazil-ms-4"
  | .aba => "aba-2024-2"

def Protocol.shortLabel : Protocol → String
  | .brazil => "MS 4 mL"
  | .aba => "ABA 2024 2 mL"

def Protocol.coefficient : Protocol → Nat
  | .brazil => 4
  | .aba => 2

def Protocol.optionLabel (protocol : Protocol) : String :=
  let source := if protocol = .brazil then "Brasil — Ministério da Saúde" else "American Burn Association 2024"
  s!"{source} ({protocol.coefficient} mL/kg/%SCQ)"

def Protocol.parse (code : String) : Option Protocol :=
  if code = Protocol.brazil.code then some .brazil
  else if code = Protocol.aba.code then some .aba
  else none

def ageRange := NumberRange.fromNats 18 120
def weightRange := NumberRange.fromNats 0 500
def tbsaRange := NumberRange.fromNats 0 100
def hoursRange := NumberRange.fromNats 0 24
def infusedRange := NumberRange.fromNats 0 500000

structure Input where
  protocol : Protocol
  ageYears : Nat
  hasRenalOrHeartFailure : Bool
  weight : JsonNum
  tbsa : JsonNum
  hours : JsonNum
  infused : JsonNum

def parseInput (input : Value) : Option Input := do
  let protocol ← Protocol.parse (← input.getStr? "protocol")
  let age ← (← ageRange.read input "ageYears").toInt?
  let hasRenalOrHeartFailure ← input.getBool? "hasRenalOrHeartFailure"
  let weight ← weightRange.read input "weightKg"
  let tbsa ← tbsaRange.read input "tbsaPercent"
  let hours ← hoursRange.read input "hoursSinceBurn"
  let infused ← infusedRange.read input "fluidAlreadyGivenMl"
  if (ExactRat.ofJsonNum weight).gt (.ofNat 0) && (ExactRat.ofJsonNum tbsa).gt (.ofNat 0) then
    pure {protocol, ageYears := age.toNat, hasRenalOrHeartFailure, weight, tbsa, hours, infused}
  else none

def scopeError (input : Input) : Option String :=
  match input.protocol with
  | .aba =>
    if (ExactRat.ofJsonNum input.tbsa).lt (.ofNat 20) then
      some "A recomendação ABA 2024 de 2 mL/kg/%SCQ aplica-se a adultos com queimadura >=20% SCQ."
    else none
  | .brazil =>
    if (ExactRat.ofJsonNum input.tbsa).le (.ofNat 20) then
      some "O fluxo brasileiro de 4 mL/kg/%SCQ foi limitado a grandes queimaduras com mais de 20% SCQ."
    else if input.ageYears ≥ 60 || input.hasRenalOrHeartFailure then
      some "Para idosos, insuficiência renal ou ICC, o Ministério da Saúde orienta iniciar em 2–3 mL/kg/%SCQ; não aplique automaticamente o fluxo fixo de 4 mL."
    else none

inductive Phase where
  | first | next | ended
  deriving DecidableEq

def phaseAt (hours : ExactRat) : Phase :=
  if hours.ge (.ofNat 24) then .ended else if hours.lt (.ofNat 8) then .first else .next

def Phase.label : Phase → String
  | .first => "fase das primeiras 8 horas"
  | .next => "fase das 16 horas seguintes"
  | .ended => "janela inicial de 24 horas concluída"

def roundedTotal (input : Input) : Int :=
  (((ExactRat.ofNat input.protocol.coefficient).mul
    (.ofJsonNum input.weight)).mul (.ofJsonNum input.tbsa)).roundScaled 0

def phaseRemainder (target endHour hours infused : ExactRat) : ExactRat :=
  if infused.lt target then
    ((target.sub infused).div? (endHour.sub hours)).getD (.ofNat 0)
  else .ofNat 0

def remainingRate (total hours infused : ExactRat) : ExactRat :=
  match phaseAt hours with
  | .ended => .ofNat 0
  | .first => phaseRemainder (total.divPosNat 2 (by decide)) (.ofNat 8) hours infused
  | .next => phaseRemainder total (.ofNat 24) hours infused

private def roundedRate (input : Input) : JsonNum :=
  let total := ExactRat.ofInt (roundedTotal input)
  (remainingRate total (.ofJsonNum input.hours) (.ofJsonNum input.infused)).roundToJsonNum 1

def rateEncodable (input : Input) : Bool :=
  let maxFinite := ExactRat.ofNat ((2 ^ 53 - 1) * 2 ^ 971)
  (ExactRat.ofJsonNum (roundedRate input)).le maxFinite

def calculate (input : Input) : SimpleClinicalResult :=
  let total := ExactRat.ofInt (roundedTotal input)
  let shown := total.roundToJsonNum 0
  let half := (total.divPosNat 2 (by decide)).roundToJsonNum 0
  let hours := ExactRat.ofJsonNum input.hours
  let rate := roundedRate input
  { title := s!"Reposição inicial — {input.protocol.shortLabel}"
    value := .num shown
    unit := some "mL"
    tone := .warning
    metrics := some #[
      { label := "Protocolo selecionado", value := .str input.protocol.shortLabel },
      { label := "Coeficiente inicial", value := .num (JsonNum.ofNat input.protocol.coefficient), unit := some "mL/kg/%SCQ" },
      { label := "Primeiras 8 h desde a queimadura", value := .num half, unit := some "mL" },
      { label := "16 h seguintes", value := .num half, unit := some "mL" },
      { label := "Cristaloide já administrado", value := .num input.infused, unit := some "mL" },
      { label := "Taxa estimada agora", value := .num rate, unit := some "mL/h" }]
    interpretation :=
      { severity := .low
        summary := s!"{input.protocol.shortLabel}: volume inicial estimado de {shown.toString} mL em 24 h; paciente na {(phaseAt hours).label}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Titule reposição por diurese, perfusão, lactato/base deficit e protocolo de queimados; a fórmula só estima o início."]
        warnings := #[
          { level := .caution
            message := if input.protocol = .aba then
              "A ABA 2024 recomenda iniciar com 2 mL/kg/%SCQ apenas em adultos com queimaduras >=20% SCQ; essa escolha não é a fórmula clássica de Parkland de 4 mL."
            else "Neste fluxo brasileiro foi selecionado 4 mL/kg/%SCQ. A cartilha do Ministério da Saúde admite 2–4 mL/kg/%SCQ e orienta início em 2–3 mL para idosos, insuficiência renal ou ICC." },
          { level := .caution
            message := "Tempo deve ser contado desde a queimadura, não desde a chegada. Atrasos mudam a taxa horária necessária." },
          { level := .danger
            message := "A taxa exibida é apenas o restante aritmético da fase após descontar o volume informado; não faça reposição acelerada automática sem reavaliar perfusão e protocolo de queimados." }] }
    extraFields := #[
      ("protocol", .str input.protocol.code), ("coefficientMlKgPercent", Value.ofNat input.protocol.coefficient),
      ("totalFirst24hMl", .num shown), ("first8hMl", .num half), ("next16hMl", .num half),
      ("suggestedCurrentRateMlH", .num rate)] }

theorem protocols_use_published_coefficients :
    Protocol.brazil.coefficient = 4 ∧ Protocol.aba.coefficient = 2 := by decide

theorem aba_scope_requires_at_least_20 (input : Input) (protocol : input.protocol = .aba) :
    scopeError input = none ↔ ¬ (ExactRat.ofJsonNum input.tbsa).lt (.ofNat 20) = true := by
  by_cases low : (ExactRat.ofJsonNum input.tbsa).lt (.ofNat 20) = true <;> simp [scopeError, protocol, low]

theorem brazil_scope_excludes_high_risk (input : Input) (protocol : input.protocol = .brazil)
    (highRisk : input.ageYears ≥ 60 ∨ input.hasRenalOrHeartFailure = true) :
    scopeError input ≠ none := by
  by_cases low : (ExactRat.ofJsonNum input.tbsa).le (.ofNat 20) = true
  · simp [scopeError, protocol, low]
  · rcases highRisk with age | comorbidity
    · simp [scopeError, protocol, low, age]
    · simp [scopeError, protocol, low, comorbidity]

theorem brazil_scope_requires_above_20 (input : Input) (protocol : input.protocol = .brazil)
    (low : (ExactRat.ofJsonNum input.tbsa).le (.ofNat 20) = true) : scopeError input ≠ none := by
  simp [scopeError, protocol, low]

theorem no_remainder_after_24_hours (total hours infused : ExactRat)
    (ended : (ExactRat.ofNat 24).leProp hours) :
    remainingRate total hours infused = .ofNat 0 := by
  have atEnd : hours.ge (.ofNat 24) = true := (ExactRat.le_iff_leProp _ _).mpr ended
  simp [remainingRate, phaseAt, atEnd]

theorem parse_input_matches_numeric_domain (json : Value) (input : Input) :
    parseInput json = some input ↔
      (json.getStr? "protocol").bind Protocol.parse = some input.protocol ∧
      (∃ age, (ageRange.read json "ageYears").bind JsonNum.toInt? = some age ∧
        age.toNat = input.ageYears) ∧
      json.getBool? "hasRenalOrHeartFailure" = some input.hasRenalOrHeartFailure ∧
      weightRange.read json "weightKg" = some input.weight ∧
      (ExactRat.ofNat 0).ltProp (.ofJsonNum input.weight) ∧
      tbsaRange.read json "tbsaPercent" = some input.tbsa ∧
      (ExactRat.ofNat 0).ltProp (.ofJsonNum input.tbsa) ∧
      hoursRange.read json "hoursSinceBurn" = some input.hours ∧
      infusedRange.read json "fluidAlreadyGivenMl" = some input.infused := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff, ExactRat.gt_iff_ltProp, and_assoc, and_left_comm, and_comm]
  grind

theorem scope_matches_protocol (input : Input) :
    scopeError input = none ↔
      match input.protocol with
      | .aba => (ExactRat.ofNat 20).leProp (.ofJsonNum input.tbsa)
      | .brazil => (ExactRat.ofNat 20).ltProp (.ofJsonNum input.tbsa) ∧
          input.ageYears < 60 ∧ input.hasRenalOrHeartFailure = false := by
  cases protocol : input.protocol with
  | aba =>
    rw [aba_scope_requires_at_least_20 input protocol, ExactRat.lt_iff_ltProp]
    simp [ExactRat.ltProp, ExactRat.leProp, Int.not_lt]
  | brazil =>
    by_cases low : (ExactRat.ofJsonNum input.tbsa).le (.ofNat 20) = true <;>
      by_cases age : 60 ≤ input.ageYears <;> cases failure : input.hasRenalOrHeartFailure <;>
      simp [scopeError, protocol, low, age, failure, ← ExactRat.gt_iff_ltProp, ExactRat.gt] <;>
      simp [ExactRat.le, ExactRat.lt] at low ⊢ <;> omega

theorem phase_partition (hours : ExactRat) :
    (phaseAt hours = .first ↔ hours.ltProp (.ofNat 8)) ∧
    (phaseAt hours = .next ↔ (ExactRat.ofNat 8).leProp hours ∧ hours.ltProp (.ofNat 24)) ∧
    (phaseAt hours = .ended ↔ (ExactRat.ofNat 24).leProp hours) := by
  have positive := hours.denPos
  by_cases ended : (ExactRat.ofNat 24).le hours = true <;>
    by_cases first : hours.lt (.ofNat 8) = true <;>
    simp only [phaseAt, ExactRat.ge, ended, first, ite_true, ite_false, reduceCtorEq, false_iff, true_iff] <;>
    simp [ExactRat.le, ExactRat.lt, ExactRat.ltProp, ExactRat.leProp, ExactRat.ofNat] at ended first ⊢ <;>
    omega

theorem active_phase_rate_equation (target hours infused : ExactRat) (endHour : Nat)
    (before : hours.ltProp (.ofNat endHour)) :
    let duration := (ExactRat.ofNat endHour).sub hours
    let rate := phaseRemainder target (.ofNat endHour) hours infused
    0 < duration.num ∧ 0 ≤ rate.num ∧
      (rate.mul duration).eqVal (if infused.lt target then target.sub infused else .ofNat 0) ∧
      (¬infused.ltProp target → rate = .ofNat 0) := by
  have positive : 0 < ((ExactRat.ofNat endHour).sub hours).num := by
    simp [ExactRat.ltProp, ExactRat.ofNat] at before
    simp [ExactRat.sub, ExactRat.ofNat]
    omega
  have magnitude := Int.natAbs_pos.mpr (Int.ne_of_gt positive)
  by_cases under : infused.lt target = true
  · have need := (ExactRat.lt_iff_ltProp ..).mp under
    have nonnegative : 0 ≤ (target.sub infused).num := by
      simp [ExactRat.ltProp] at need
      simp [ExactRat.sub]
      omega
    let duration := (ExactRat.ofNat endHour).sub hours
    let quotient : ExactRat := ⟨(target.sub infused).num * (duration.den : Int),
      (target.sub infused).den * duration.num.natAbs, Nat.mul_pos (target.sub infused).denPos magnitude⟩
    have division : (target.sub infused).div? duration = some quotient := by
      simp [ExactRat.div?, duration, quotient, magnitude, Int.not_lt.mpr (Int.le_of_lt positive)]
    have rate : phaseRemainder target (.ofNat endHour) hours infused = quotient := by
      simp only [phaseRemainder, under, ite_true]
      change ((target.sub infused).div? duration).getD (.ofNat 0) = quotient
      rw [division]
      rfl
    rw [rate]
    simp only [need, under, ite_true, not_true_eq_false, false_implies, and_true]
    exact ⟨positive, Int.mul_nonneg nonnegative (Int.natCast_nonneg _),
      ExactRat.div?_mul_of_pos _ _ _ positive division⟩
  · have enough : ¬infused.ltProp target := by simpa only [← ExactRat.lt_iff_ltProp] using under
    simp [phaseRemainder, under, ExactRat.mul, ExactRat.eqVal, ExactRat.ofNat]
    exact positive

theorem remaining_rate_reaches_phase_targets (total hours infused : ExactRat) :
    let rate := remainingRate total hours infused
    let half := total.divPosNat 2 (by decide)
    (hours.ltProp (.ofNat 8) →
      (rate.mul ((ExactRat.ofNat 8).sub hours)).eqVal
        (if infused.lt half then half.sub infused else .ofNat 0)) ∧
    ((ExactRat.ofNat 8).leProp hours → hours.ltProp (.ofNat 24) →
      (rate.mul ((ExactRat.ofNat 24).sub hours)).eqVal
        (if infused.lt total then total.sub infused else .ofNat 0)) := by
  constructor
  · intro before
    rw [remainingRate, (phase_partition hours).1.mpr before]
    exact (active_phase_rate_equation _ hours infused 8 before).2.2.1
  · intro firstDone before
    rw [remainingRate, (phase_partition hours).2.1.mpr ⟨firstDone, before⟩]
    exact (active_phase_rate_equation total hours infused 24 before).2.2.1

theorem halves_sum_and_display_rounding (total : Int) :
    let half := (ExactRat.ofInt total).divPosNat 2 (by decide)
    (half.add half).eqVal (.ofInt total) ∧
      2 * half.roundScaled 0 = total + total % 2 := by
  constructor
  · simp [ExactRat.eqVal, ExactRat.ofInt, ExactRat.add, ExactRat.divPosNat]
    omega
  · simp [ExactRat.roundScaled, ExactRat.ofInt, ExactRat.divPosNat]
    change 2 * ((2 * total + 2) / 4) = total + total % 2
    have numerator : 2 * total + 2 = 2 * (total + 1) := by omega
    rw [numerator, show (4 : Int) = 2 * 2 by decide, Int.mul_ediv_mul_of_pos _ _ (by decide : 0 < (2 : Int))]
    omega

set_option maxHeartbeats 1000000 in
theorem published_volumes_match_exact_calculation (input : Input) :
    let raw := ((ExactRat.ofNat input.protocol.coefficient).mul
      (.ofJsonNum input.weight)).mul (.ofJsonNum input.tbsa)
    let total := ExactRat.ofInt (raw.roundScaled 0)
    let half := (total.divPosNat 2 (by decide)).roundToJsonNum 0
    let rate := (remainingRate total (.ofJsonNum input.hours) (.ofJsonNum input.infused)).roundToJsonNum 1
    let result := (calculate input).toJson
    result.getStr? "protocol" = some input.protocol.code ∧
    result.getField? "coefficientMlKgPercent" = some (Value.ofNat input.protocol.coefficient) ∧
    result.getNum? "totalFirst24hMl" = some (total.roundToJsonNum 0) ∧
    result.getNum? "first8hMl" = some half ∧ result.getNum? "next16hMl" = some half ∧
    result.getNum? "suggestedCurrentRateMlH" = some rate :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩

def verification : VerificationReport :=
  { status := .domainVerified
    provenProperties := #["source_protocol_coefficients", "aba_tbsa_gate", "fixed_brazil_flow_exclusions", "brazil_tbsa_above_20_gate", "no_rate_after_24_hours",
      "exact_input_domain_rounding_phase_partitions_and_rate_encoding"]
    unverifiedScope := #[
      "Both displayed halves are rounded independently and can sum to one mL more than an odd displayed total. The remaining phase rate uses the half before rounding.",
      "The formulas estimate initial resuscitation. The Brazilian leaflet permits other coefficients. Clinical titration, patient applicability, source transcription, and external validation of the initial estimate remain outside the proofs."] }

def protocolSchema : Value :=
  Value.obj #[("type", .str "string"), ("oneOf", .arr (#[Protocol.brazil, .aba].map fun protocol =>
    Value.obj #[("const", .str protocol.code), ("title", .str protocol.optionLabel)]))]

private def positiveSchema (upper : Nat) : Value :=
  Value.obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0), ("maximum", Value.ofNat upper)]

def evaluate (input : Value) : Value :=
  let invalid := errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
  match parseInput input with
  | none => invalid "Selecione o protocolo e informe idade adulta, comorbidades, peso, %SCQ, tempo e volume administrado."
  | some parsed =>
    match scopeError parsed with
    | some reason => invalid reason
    | none =>
      if rateEncodable parsed then okEnvelope calculatorId clinicalVersion verification (calculate parsed).toJson
      else invalid "A taxa calculada excede o limite numérico. Revise o tempo desde a queimadura e o volume administrado."

theorem evaluate_success_iff_parkland_domain (json : Value) :
    (evaluate json).getBool? "ok" = some true ↔
      ∃ input : Input, parseInput json = some input ∧ rateEncodable input = true ∧
        match input.protocol with
        | .aba => (ExactRat.ofNat 20).leProp (.ofJsonNum input.tbsa)
        | .brazil => (ExactRat.ofNat 20).ltProp (.ofJsonNum input.tbsa) ∧
            input.ageYears < 60 ∧ input.hasRenalOrHeartFailure = false := by
  simp only [← scope_matches_protocol]
  cases parsed : parseInput json with
  | none => simp [evaluate, parsed, Value.getBool?, Value.getField?, errorEnvelope]
  | some input =>
    cases scope : scopeError input <;> cases finite : rateEncodable input <;>
      simp [evaluate, parsed, scope, finite, Value.getBool?, Value.getField?, okEnvelope, errorEnvelope]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Cartotto R, et al. American Burn Association Clinical Practice Guidelines on Burn Shock Resuscitation. J Burn Care Res. 2024;45(3):565-589. DOI: 10.1093/jbcr/irad125"
      url := "https://pubmed.ncbi.nlm.nih.gov/38051821/"
      version := "2024; PMID 38051821" },
    { id := "reference-2"
      citation := "Brasil. Ministério da Saúde. Cartilha para tratamento de emergência das queimaduras. Brasília, 2012. https://bvsms.saude.gov.br/bvs/publicacoes/cartilha_tratamento_emergencia_queimaduras.pdf"
      url := "https://bvsms.saude.gov.br/bvs/publicacoes/cartilha_tratamento_emergencia_queimaduras.pdf"
      version := "2012; pp. 7, 10–11" },
    { id := "reference-3"
      citation := "Brasil. Ministério da Saúde. Protocolos de Intervenção para o SAMU 192 — Suporte Avançado de Vida, Protocolo AT25 (Queimadura térmica). https://bvsms.saude.gov.br/bvs/publicacoes/protocolo_suporte_avancado_vida.pdf"
      url := "https://bvsms.saude.gov.br/bvs/publicacoes/protocolo_suporte_avancado_vida.pdf"
      version := "Revisão abril/2015; AT25 pp. 1–2" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "O usuário seleciona explicitamente a estratégia de 4 mL/kg/%SCQ brasileira ou 2 mL/kg/%SCQ ABA 2024; a estimativa de 24 horas é dividida em 50% nas primeiras 8 horas desde a queimadura e 50% nas 16 horas seguintes."
      sources := #[
        { sourceId := "reference-1", locator := "Resumo PubMed (PMID 38051821): recomendação de iniciar reposição em 2 mL/kg/%SCQ em adultos com ≥20% SCQ" },
        { sourceId := "reference-2", locator := "Item 5, Cálculo da hidratação, p. 10: Parkland 2–4 mL/kg/%SCQ, 50% nas primeiras 8 h desde a queimadura e 50% nas 16 h seguintes" },
        { sourceId := "reference-3", locator := "Protocolo AT25, p. 2/2: 4 mL de RL × peso (kg) × %SCQ de 2º e 3º grau, metade nas primeiras 8 h desde a queimadura e metade nas 16 h seguintes" }
      ]
      declarations := #["MedCalc.Calculators.Parkland.Protocol.coefficient", "MedCalc.Calculators.Parkland.phaseAt", "MedCalc.Calculators.Parkland.calculate"]
      theorems := #[
        "MedCalc.Calculators.Parkland.protocols_use_published_coefficients",
        "MedCalc.Calculators.Parkland.halves_sum_and_display_rounding",
        "MedCalc.Calculators.Parkland.published_volumes_match_exact_calculation"
      ]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21 nos PDFs oficiais do Ministério da Saúde (Cartilha 2012, p. 10; SAMU SAV AT25, rev. abr/2015, p. 2/2) e no resumo PubMed da ABA 2024 (PMID 38051821). O texto integral da ABA 2024 retornou HTTP 403; a partição 8 h / 16 h na via ABA acompanha o esquema padrão de Parkland/MS e não foi conferida no texto integral da diretriz ABA." },
    { id := "domain-2"
      kind := .domain
      statement := "O app restringe a adultos (≥18 anos); a via ABA exige SCQ ≥20% e a via fixa brasileira de 4 mL exige SCQ >20% e bloqueia idosos (≥60 anos), insuficiência renal ou ICC."
      sources := #[
        { sourceId := "reference-1", locator := "Resumo PubMed (PMID 38051821): escopo em adultos com queimaduras ≥20% SCQ" },
        { sourceId := "reference-2", locator := "Item 5 (p. 10) e Item 7 (p. 11): idosos, IR e ICC devem iniciar com 2–3 mL/kg/%SCQ; queimadura grave definida como >20% SCQ em adultos" },
        { sourceId := "reference-3", locator := "Protocolo AT25, item 7 (p. 1/2) e Observações (p. 2/2): reposição volêmica em queimaduras com mais de 20% de SCQ" }
      ]
      declarations := #["MedCalc.Calculators.Parkland.scopeError", "MedCalc.Calculators.Parkland.parseInput"]
      theorems := #[
        "MedCalc.Calculators.Parkland.aba_scope_requires_at_least_20",
        "MedCalc.Calculators.Parkland.brazil_scope_excludes_high_risk",
        "MedCalc.Calculators.Parkland.brazil_scope_requires_above_20",
        "MedCalc.Calculators.Parkland.parse_input_matches_numeric_domain",
        "MedCalc.Calculators.Parkland.scope_matches_protocol",
        "MedCalc.Calculators.Parkland.evaluate_success_iff_parkland_domain"
      ]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21 no resumo da ABA 2024 e nos PDFs do Ministério da Saúde. A Cartilha 2012 (p. 10) menciona 'idosos' sem fixar corte etário (enquanto p. 11 cita >65 anos como critério de gravidade); o bloqueio em ≥60 anos segue a definição legal brasileira de pessoa idosa como proteção conservadora do fluxo fixo de 4 mL." },
    { id := "implementation-3"
      kind := .implementation
      statement := "O volume já recebido é subtraído do alvo da fase; após 24 horas não há vazão de compensação. A taxa aritmética não ordena bolus ou recuperação acelerada. A resposta exige taxa arredondada dentro do intervalo finito do formato numérico."
      sources := #[]
      declarations := #["MedCalc.Calculators.Parkland.remainingRate", "MedCalc.Calculators.Parkland.phaseAt", "MedCalc.Calculators.Parkland.calculate"]
      theorems := #[
        "MedCalc.Calculators.Parkland.no_remainder_after_24_hours",
        "MedCalc.Calculators.Parkland.phase_partition",
        "MedCalc.Calculators.Parkland.active_phase_rate_equation",
        "MedCalc.Calculators.Parkland.remaining_rate_reaches_phase_targets"
      ]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. Os limites de SCQ e de fase usam decimais exatos. O volume total e a taxa são arredondados apenas nos pontos declarados. A avaliação clínica e a titulação por resposta (diurese e perfusão) permanecem necessárias, especialmente em apresentação tardia." }
  ]
  publicDocs := #[
    { method := "Estimativa inicial de cristaloide com protocolo e coeficiente escolhidos explicitamente."
      population := "Adultos≥18; ABA exigeSCQ≥20%; fluxo MS 4 exigeSCQ>20 e bloqueia≥60 anos/IR/ICC."
      variant := "Dois caminhos separados; MS admite intervalo 2–4 na Cartilha 2012 e especifica 4 mL no SAMU SAV AT25, com bloqueios locais para idosos/IR/ICC."
      calculation := "Volume 24 h=coeficiente(4 ou 2)×peso×SCQ. Metade até 8 h do evento e metade nas 16 seguintes. Taxa atual=restante não negativo da fase/horas restantes; após 24 h retorna 0."
      thresholds := "Coeficiente 4 no ramo MS  e 2 noABA. Os gates etários/SCQ restringem a implementação e não são a totalidade dos protocolos."
      interpretation := "Titulação por perfusão/diurese; não fazer compensação rápida automática de atraso."
      limitations := "Tempo começa na queimadura, não na chegada. Não cobre manutenção pediátrica, todo choque ou ajuste individual por perdas/edema; número é estimativa inicial. Uma taxa arredondada acima do intervalo numérico finito gera erro e exige revisar tempo e volume."
      inputs := #[
        { label := "Protocolo, idade, IR/ICC", unit := "seleção/anos/confirmação" },
        { label := "Peso", unit := "kg" },
        { label := "SCQ parcial/profunda", unit := "%" },
        { label := "Tempo desde queimadura", unit := "h" },
        { label := "Cristaloide já administrado", unit := "mL" }
      ]
      sources := #[
        { id := "burn-ms"
          reference := .evidence "reference-2" (some "Brasil. Ministério da Saúde. Cartilha para tratamento de emergência das queimaduras. 2012, pp. 7, 10–11.") none
          role := "definition"
          supports := #["method", "population", "calculation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Páginas 7, 10 e 11 conferidas: Parkland 2–4 mL/kg/%SCQ, 50% nas 8 h iniciais desde a queimadura e 50% nas 16 h seguintes, início 2–3 mL em idosos/IR/ICC e queimadura grave >20% SCQ em adultos. O bloqueio em ≥60 anos adota o critério legal brasileiro de pessoa idosa." },
        { id := "burn-ms-sav"
          reference := .evidence "reference-3" (some "Brasil. Ministério da Saúde. Protocolos de Intervenção para o SAMU 192 — Suporte Avançado de Vida, Protocolo AT25 (Queimadura térmica), revisão abril/2015, pp. 1–2.") none
          role := "definition"
          supports := #["population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Protocolo AT25 (pp. 1–2) conferido: em queimaduras com mais de 20% de SCQ, especifica 4 mL de RL × peso (kg) × %SCQ de 2º e 3º grau, metade nas primeiras 8 h desde o momento da queimadura e metade nas 16 h restantes." },
        { id := "aba2024"
          reference := .evidence "reference-1" (some "Cartotto R, et al. American Burn Association Clinical Practice Guidelines on Burn Shock Resuscitation. J Burn Care Res. 2024;45(3):565–589. DOI: 10.1093/jbcr/irad125. PMID: 38051821.") none
          role := "definition"
          supports := #["method", "population", "calculation", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "Resumo PubMed (PMID 38051821) conferido: adultos com ≥20% SCQ e recomendação de iniciar em 2 mL/kg/%SCQ para reduzir volumes. O texto integral da Oxford Academic retornou HTTP 403; a divisão 8 h/16 h e a taxa aritmética restante não são validadas pelo resumo." }
      ]
      correspondence :=
        { status := "partial"
          summary := "Coeficientes (4 mL no AT25/MS; 2 mL no resumo ABA 2024) e populações rastreados; texto integral ABA 2024 inacessível (403) e taxa aritmética restante não é prescrição validada." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Reposição Volêmica em Queimaduras (MS/Parkland e ABA)"
    category := "emergency-trauma"
    description := "Volume inicial e estimativa da taxa restante em adultos, por protocolo selecionado."
    clinicalVersion
    verification
    references := #[
      "Cartotto R, et al. American Burn Association Clinical Practice Guidelines on Burn Shock Resuscitation. J Burn Care Res. 2024;45(3):565-589. DOI: 10.1093/jbcr/irad125",
      "Brasil. Ministério da Saúde. Cartilha para tratamento de emergência das queimaduras. Brasília, 2012. https://bvsms.saude.gov.br/bvs/publicacoes/cartilha_tratamento_emergencia_queimaduras.pdf",
      "Brasil. Ministério da Saúde. Protocolos de Intervenção para o SAMU 192 — Suporte Avançado de Vida, Protocolo AT25 (Queimadura térmica). https://bvsms.saude.gov.br/bvs/publicacoes/protocolo_suporte_avancado_vida.pdf"
    ]
    inputSchemaJson := Schema.object #[
      ("protocol", protocolSchema), ("ageYears", ageRange.schema true), ("hasRenalOrHeartFailure", Schema.boolean),
      ("weightKg", positiveSchema 500), ("tbsaPercent", positiveSchema 100), ("hoursSinceBurn", hoursRange.schema),
      ("fluidAlreadyGivenMl", infusedRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("protocol", protocolSchema), ("coefficientMlKgPercent", Schema.integer),
      ("totalFirst24hMl", (NumberRange.fromNats 0 200000).schema),
      ("first8hMl", (NumberRange.fromNats 0 100000).schema), ("next16hMl", (NumberRange.fromNats 0 100000).schema),
      ("suggestedCurrentRateMlH", Value.obj #[("type", .str "number"), ("minimum", Value.ofNat 0)])]
    evaluate }

end MedCalc.Calculators.Parkland
