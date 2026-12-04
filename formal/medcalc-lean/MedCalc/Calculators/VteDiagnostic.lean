module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.VteDiagnostic

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "vte-diagnostic"
def clinicalVersion : String := "1.2.0"

def ageRange := NumberRange.fromNats 18 130
def dimerRange := NumberRange.fromNats 0 100000

def wellsPeWeights : List (String × Nat) :=
  [ ("clinicalSignsDvt", 6), ("peMostLikelyDiagnosis", 6), ("heartRateGt100", 3)
  , ("immobilizationOrSurgery", 3), ("previousDvtOrPe", 3), ("hemoptysis", 2), ("activeCancer", 2) ]

def wellsDvtWeights : List (String × Nat) :=
  [ ("activeCancer", 1), ("paralysisParesisOrCast", 1), ("bedriddenOrMajorSurgery", 1)
  , ("localizedTenderness", 1), ("entireLegSwollen", 1), ("calfSwellingGte3cm", 1), ("pittingEdema", 1)
  , ("collateralSuperficialVeins", 1), ("previousDvt", 1) ]

def percCriteria : List (String × String) :=
  [ ("heartRateLt100", "FC < 100 bpm")
  , ("oxygenSaturationGte95", "SpO2 ≥ 95% em ar ambiente")
  , ("noHemoptysis", "Sem hemoptise")
  , ("noEstrogenUse", "Sem uso de estrogênio")
  , ("noPriorDvtOrPe", "Sem TVP/TEP prévio")
  , ("noUnilateralLegSwelling", "Sem edema unilateral de perna")
  , ("noRecentSurgeryOrTrauma", "Sem cirurgia/trauma com hospitalização nas últimas 4 semanas") ]

def yearsCriteria : List (String × String) :=
  [ ("clinicalSignsDvt", "Sinais clínicos de TVP"), ("hemoptysis", "Hemoptise")
  , ("peMostLikelyDiagnosis", "TEP é o diagnóstico mais provável") ]

def weightedScore (json : Value) : List (String × Nat) → Option Nat
  | [] => some 0
  | (key, weight) :: rest => do
    let present ← json.getBool? key
    let subtotal ← weightedScore json rest
    return present.toNat * weight + subtotal

def matchingLabels (json : Value) (target : Bool) (criteria : List (String × String)) : Option (List String) := do
  let matched ← criteria.mapM fun (key, label) => do
    let answer ← json.getBool? key
    return if answer == target then some label else none
  return matched.filterMap id

inductive DimerUnit where
  | feu | ddu
  deriving DecidableEq

def DimerUnit.code : DimerUnit → String
  | .feu => "feu-ng-ml"
  | .ddu => "ddu-ng-ml"

def DimerUnit.label : DimerUnit → String
  | .feu => "ng/mL FEU"
  | .ddu => "ng/mL DDU"

def DimerUnit.threshold (unit : DimerUnit) (feu : Nat) : Nat :=
  match unit with
  | .feu => feu
  | .ddu => feu / 2

structure Dimer where
  value : JsonNum
  unit : DimerUnit

def readDimer (json : Value) : Option Dimer := do
  let value ← dimerRange.read json "dDimer"
  let unit ← match ← json.getStr? "dDimerUnit" with
    | "feu-ng-ml" => some DimerUnit.feu
    | "ddu-ng-ml" => some DimerUnit.ddu
    | _ => none
  return { value, unit }

inductive Pretest where
  | low | intermediate | high
  deriving DecidableEq

def Pretest.code : Pretest → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def readPretest (json : Value) : Option Pretest := do
  match ← json.getStr? "pretestProbability" with
  | "low" => some .low
  | "intermediate" => some .intermediate
  | "high" => some .high
  | _ => none

inductive Input where
  | wellsPe (halfPoints : Nat)
  | perc (applicable : Bool) (failed : List String)
  | ageAdjusted (age : Nat) (pretest : Pretest) (dimer : Dimer)
  | years (triggered : List String) (pretest : Pretest) (dimer : Dimer)
  | wellsDvt (points : Int)

def parseInput (json : Value) : Option Input := do
  let ageDecimal ← ageRange.read json "ageYears"
  let age ← ageDecimal.toInt?
  match ← json.getStr? "mode" with
  | "wells-pe" => return .wellsPe (← weightedScore json wellsPeWeights)
  | "perc" =>
    let applicable ← json.getBool? "lowClinicalProbability"
    let failed ← matchingLabels json false percCriteria
    return .perc applicable (if age < 50 then failed else "Idade < 50 anos" :: failed)
  | "age-adjusted-d-dimer" => return .ageAdjusted age.toNat (← readPretest json) (← readDimer json)
  | "years" => return .years (← matchingLabels json true yearsCriteria) (← readPretest json) (← readDimer json)
  | "wells-dvt" =>
    let subtotal ← weightedScore json wellsDvtWeights
    let alternative ← json.getBool? "alternativeDiagnosisAtLeastAsLikely"
    return .wellsDvt (Int.ofNat subtotal - 2 * Int.ofNat alternative.toNat)
  | _ => none

def peLikely (halfPoints : Nat) : Bool := decide (8 < halfPoints)
def dvtLikely (points : Int) : Bool := decide (2 ≤ points)

def peThreeTier (halfPoints : Nat) : String :=
  if halfPoints < 4 then "low" else if halfPoints ≤ 12 then "moderate" else "high"

def dvtThreeTier (points : Int) : String :=
  if points ≤ 0 then "low" else if points ≤ 2 then "moderate" else "high"

def percNegative (applicable : Bool) (failed : List String) : Bool :=
  applicable && failed.isEmpty

def ageAdjustedFeu (age : Nat) : Nat := if age > 50 then age * 10 else 500
def yearsFeu (criteriaCount : Nat) : Nat := if criteriaCount = 0 then 1000 else 500

def belowThreshold (value : JsonNum) (threshold : Nat) : Bool :=
  (ExactRat.ofJsonNum value).lt (.ofNat threshold)

def ageAdjustedBelow (pretest : Pretest) (value : JsonNum) (threshold : Nat) : Option Bool :=
  if pretest = .high then none else some (belowThreshold value threshold)

def result (mode : String) (fields : Array (String × Value)) (interpretation : ClinicalInterpretation) : Value :=
  .obj (#[("mode", .str mode)] ++ fields ++ #[("interpretation", interpretation.toJson)])

def calculateWellsPe (halfPoints : Nat) : Value :=
  let score := JsonNum.ofScaled (Int.ofNat (halfPoints * 5)) 1
  let likely := peLikely halfPoints
  let tier := peThreeTier halfPoints
  let probability := if likely then "pe-likely" else "pe-unlikely"
  let label := if likely then "TEP provável" else "TEP improvável"
  result "wells-pe" #[("score", .num score), ("simplifiedProbability", .str probability),
    ("threeTierProbability", .str tier)]
    { severity := if likely then .high else if tier = "low" then .low else .moderate
      summary := s!"Wells PE {score.toString}: {label}."
      recommendationLevel := if likely then .consider else .none
      recommendations := #[s!"Modelo em três níveis: {tier}."]
      warnings := #[
        { level := .info, message := "A regra não substitui julgamento clínico nem a estratégia diagnóstica institucional." }] }

def calculatePerc (applicable : Bool) (failed : List String) : Value :=
  let negative := percNegative applicable failed
  result "perc" #[("criteriaNegativeCount", Value.ofNat (8 - failed.length)), ("isApplicable", .bool applicable),
    ("isPercNegative", .bool negative), ("failedCriteria", .arr (failed.map Value.str).toArray)]
    { severity := if negative then .low else .moderate
      summary := if !applicable then "PERC não aplicável fora de baixa probabilidade pré-teste."
        else if negative then "PERC negativo." else "PERC positivo."
      recommendationLevel := if !applicable then .notApplicable else if negative then .none else .consider
      recommendations := #[if negative then
        "Oito critérios negativos em paciente de baixa probabilidade sustentam não prosseguir D-dímero/imagem."
        else "Critério positivo ou aplicabilidade ausente exige estratégia diagnóstica convencional."]
      warnings := #[
        { level := .caution
          message := "PERC só se aplica quando a probabilidade pré-teste é <15% por julgamento clínico (por exemplo, Wells <2)." },
        { level := .info
          message := "O aplicativo segue a AHA/ACC 2026 e considera cirurgia ou trauma com hospitalização nas últimas quatro semanas. O questionário de Kline de 2008 também incluía intubação endotraqueal sem internação. A derivação de 2004 usou anestesia geral. A Diretriz Brasileira de Dor Torácica 2025 informa o prazo de quatro semanas." } ] }

def dimerWarnings : Array ClinicalWarning := #[
  { level := .caution
    message := "Use D-dímero apenas em contexto de probabilidade pré-teste apropriada; anticoagulação, gestação, câncer, internação e pós-operatório podem alterar desempenho." },
  { level := .info
    message := "FEU costuma ser aproximadamente 2 vezes DDU; confirme a unidade do laboratório antes de aplicar cortes." } ]

def dimerFields (dimer : Dimer) (threshold : Nat) : Array (String × Value) :=
  #[("threshold", Value.ofNat threshold), ("dDimer", .num dimer.value), ("dDimerUnit", .str dimer.unit.code)]

def calculateAgeAdjusted (age : Nat) (pretest : Pretest) (dimer : Dimer) : Value :=
  let threshold := dimer.unit.threshold (ageAdjustedFeu age)
  let below := ageAdjustedBelow pretest dimer.value threshold
  let common := dimerFields dimer threshold ++ #[("pretestProbability", .str pretest.code)]
  let unit := dimer.unit.label
  match below with
  | none =>
    result "age-adjusted-d-dimer" (common ++ #[("isApplicable", .bool false), ("isBelowThreshold", .null)])
      { severity := .high
        summary := "D-dímero ajustado por idade não aplicável a probabilidade pré-teste alta."
        recommendationLevel := .notApplicable
        recommendations := #["Não use D-dímero para excluir TEP neste contexto; prossiga conforme a estratégia de alto risco."]
        warnings := dimerWarnings }
  | some negative =>
    let text := FloatDecimal.formatInputNumber dimer.value
    result "age-adjusted-d-dimer" (common ++ #[("isApplicable", .bool true), ("isBelowThreshold", .bool negative)])
      { severity := if negative then .low else .moderate
        summary := s!"D-dímero {text} {unit}; corte {threshold} {unit}."
        recommendationLevel := if negative then .none else .consider
        recommendations := #[if negative then
          "Resultado abaixo do corte ajustado por idade dentro de uma estratégia de probabilidade baixa/intermediária."
          else "Resultado igual ou superior ao corte não diagnostica VTE; define necessidade de continuidade diagnóstica conforme probabilidade pré-teste."]
        warnings := dimerWarnings }

def yearsThreshold (pretest : Pretest) (unit : DimerUnit) (count : Nat) : Option Nat :=
  if pretest = .high || unit = .ddu then none else some (yearsFeu count)

def calculateYears (triggered : List String) (pretest : Pretest) (dimer : Dimer) : Value :=
  let count := triggered.length
  let common := #[("yearsCriteriaCount", Value.ofNat count), ("pretestProbability", .str pretest.code),
    ("triggeredCriteria", .arr (triggered.map Value.str).toArray),
    ("dDimer", .num dimer.value), ("dDimerUnit", .str dimer.unit.code)]
  match yearsThreshold pretest dimer.unit count with
  | none =>
    let reason := if pretest = .high then
      "Probabilidade pré-teste alta. Siga o fluxo de investigação de alta probabilidade."
      else "O laudo está em DDU. Os cortes YEARS aqui documentados são em FEU. Use o protocolo validado pelo laboratório."
    result "years" (common ++ #[("threshold", .null), ("isApplicable", .bool false), ("isBelowThreshold", .null)])
      { severity := if pretest = .high then .high else .none
        summary := reason
        recommendationLevel := .notApplicable
        recommendations := #["Este resultado não permite excluir TEP pelo algoritmo YEARS."]
        warnings := dimerWarnings }
  | some threshold =>
    let negative := belowThreshold dimer.value threshold
    result "years" (common ++ #[("threshold", Value.ofNat threshold), ("isApplicable", .bool true),
      ("isBelowThreshold", .bool negative)])
      { severity := if negative then .low else .moderate
        summary := s!"{count} critério(s) YEARS; corte {threshold} {dimer.unit.label}."
        recommendationLevel := if negative then .none else .consider
        recommendations := #[if negative then
          "No algoritmo YEARS, este D-dímero fica abaixo do corte correspondente aos critérios selecionados."
          else "D-dímero igual ou superior ao corte YEARS. Prossiga com a investigação."]
        warnings := dimerWarnings }

def calculateWellsDvt (score : Int) : Value :=
  let likely := dvtLikely score
  let tier := dvtThreeTier score
  let probability := if likely then "dvt-likely" else "dvt-unlikely"
  let label := if likely then "TVP provável" else "TVP improvável"
  result "wells-dvt" #[("score", Value.ofInt score), ("probability", .str probability),
    ("threeTierProbability", .str tier)]
    { severity := if likely then .high else .moderate
      summary := s!"Wells DVT {score}: {label}."
      recommendationLevel := if likely then .consider else .none
      recommendations := #[s!"Modelo em três níveis: {tier}."]
      warnings := #[
        { level := .info
          message := "Esta implementação segue a versão moderna do Wells DVT: cirurgia maior com anestesia geral/regional nas últimas 12 semanas. A Diretriz Conjunta Brasileira de TEV 2022 resume cirurgia maior nas últimas 4 semanas; use a versão validada pelo protocolo institucional." } ] }

def calculate : Input → Value
  | .wellsPe points => calculateWellsPe points
  | .perc applicable failed => calculatePerc applicable failed
  | .ageAdjusted age pretest dimer => calculateAgeAdjusted age pretest dimer
  | .years triggered pretest dimer => calculateYears triggered pretest dimer
  | .wellsDvt points => calculateWellsDvt points

theorem weighted_score_bound (json : Value) (weights : List (String × Nat)) (score : Nat)
    (parsed : weightedScore json weights = some score) : score ≤ (weights.map Prod.snd).sum := by
  induction weights generalizing score with
  | nil =>
    simpa [weightedScore] using parsed.symm
  | cons row rest ih =>
    rcases row with ⟨key, weight⟩
    cases confirmed : json.getBool? key with
    | none => simp [weightedScore, confirmed] at parsed
    | some present =>
      cases subtotal : weightedScore json rest with
      | none => simp [weightedScore, confirmed, subtotal] at parsed
      | some points =>
        have bounded := ih points subtotal
        cases present <;> simp [weightedScore, confirmed, subtotal] at parsed <;>
          simp [parsed.symm] <;> omega

theorem wells_pe_bands (score : Nat) :
    (peLikely score = true ↔ 9 ≤ score) ∧
    (peThreeTier score = "low" ↔ score ≤ 3) ∧
    (peThreeTier score = "moderate" ↔ 4 ≤ score ∧ score ≤ 12) ∧
    (peThreeTier score = "high" ↔ 13 ≤ score) := by
  by_cases low : score < 4 <;> by_cases middle : score ≤ 12 <;>
    simp [peLikely, peThreeTier, low, middle] <;> omega

theorem wells_dvt_bands (score : Int) :
    (dvtLikely score = true ↔ 2 ≤ score) ∧
    (dvtThreeTier score = "low" ↔ score ≤ 0) ∧
    (dvtThreeTier score = "moderate" ↔ 1 ≤ score ∧ score ≤ 2) ∧
    (dvtThreeTier score = "high" ↔ 3 ≤ score) := by
  by_cases low : score ≤ 0 <;> by_cases middle : score ≤ 2 <;>
    simp [dvtLikely, dvtThreeTier, low, middle] <;> omega

theorem perc_rule_out_requires_low_pretest_and_no_failures (applicable : Bool) (failed : List String) :
    percNegative applicable failed = true ↔ applicable = true ∧ failed = [] := by
  cases applicable <;> cases failed <;> simp [percNegative]

theorem age_adjusted_cutoff (age : Nat) :
    (age ≤ 50 → DimerUnit.feu.threshold (ageAdjustedFeu age) = 500) ∧
    (50 < age → DimerUnit.feu.threshold (ageAdjustedFeu age) = age * 10) ∧
    (age ≤ 50 → DimerUnit.ddu.threshold (ageAdjustedFeu age) = 250) ∧
    (50 < age → DimerUnit.ddu.threshold (ageAdjustedFeu age) = age * 5) := by
  by_cases old : 50 < age <;> simp [ageAdjustedFeu, DimerUnit.threshold, old] <;> omega

theorem high_pretest_disables_dimer_interpretation (measured : JsonNum) (threshold : Nat) :
    ageAdjustedBelow .high measured threshold = none := rfl

theorem equal_cutoff_is_never_negative (threshold : Nat) :
    belowThreshold (JsonNum.ofNat threshold) threshold = false := by
  simp [belowThreshold, ExactRat.lt, ExactRat.ofJsonNum, ExactRat.ofNat, JsonNum.ofNat]

theorem years_threshold_scope (pretest : Pretest) (unit : DimerUnit) (count : Nat) :
    (yearsThreshold pretest unit count = none ↔ pretest = .high ∨ unit = .ddu) ∧
    (pretest ≠ .high → yearsThreshold pretest .feu count = some (if count = 0 then 1000 else 500)) := by
  cases pretest <;> cases unit <;> simp [yearsThreshold, yearsFeu]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["weighted_scores_bounded_by_their_tables", "wells_pe_and_dvt_band_cutoffs",
      "perc_requires_low_pretest_and_zero_failed_criteria", "age_adjusted_feu_and_ddu_cutoffs",
      "high_pretest_age_adjustment_has_no_rule_out", "equality_never_below_cutoff", "years_feu_and_ddu_cutoffs"]
    unverifiedScope := #[
      "These are distinct adult diagnostic support strategies. Clinicians independently determine pretest probability and examination findings. No score diagnoses VTE or establishes anticoagulation, and pregnancy-adapted YEARS is a separate algorithm.",
      "PERC uses the hospitalization wording of AHA/ACC 2026 Table 3 and requires all eight negative findings plus clinician-confirmed low pretest probability. The 2008 study questionnaire also counted endotracheal intubation without admission. The 2004 derivation used a general-anesthesia definition. SBC 2025 summarizes the recent procedure or trauma criterion without hospitalization.",
      "ADJUST-PE and YEARS report FEU cutoffs. The ACEP age-adjusted DDU convention applies only to appropriate high-sensitivity assays. YEARS gives no exclusion result in DDU or with high pretest probability.",
      "Wells DVT uses the Wells 2003 model including prior DVT and the 12-week major surgery window. The additional three-tier display groups its score using the conventional low ≤0, moderate 1–2 and high ≥3 bands." ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Entrada inválida para suporte diagnóstico de VTE."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input)

def modeSchema (mode : String) (fields : Array (String × Value)) : Value :=
  Schema.object (#[("mode", .obj #[("const", .str mode)])] ++ fields)

def disjunction (schemas : Array Value) : Value :=
  .obj #[("oneOf", .arr schemas)]

def booleanFields (names : List String) : Array (String × Value) :=
  (names.map fun name => (name, Schema.boolean)).toArray

def dimerUnitSchema : Value := Schema.stringEnum #[DimerUnit.feu.code, DimerUnit.ddu.code]
def pretestSchema : Value := Schema.stringEnum #[Pretest.low.code, Pretest.intermediate.code, Pretest.high.code]

def inputSchema : Value :=
  let age := #[("ageYears", ageRange.schema true)]
  let dimer := #[("dDimer", dimerRange.schema), ("dDimerUnit", dimerUnitSchema)]
  disjunction #[
    modeSchema "wells-pe" (age ++ booleanFields (wellsPeWeights.map Prod.fst)),
    modeSchema "perc" (age ++ booleanFields ("lowClinicalProbability" :: percCriteria.map Prod.fst)),
    modeSchema "age-adjusted-d-dimer" (age ++ dimer ++ #[("pretestProbability", pretestSchema)]),
    modeSchema "years" (age ++ dimer ++ #[("pretestProbability", pretestSchema)] ++ booleanFields (yearsCriteria.map Prod.fst)),
    modeSchema "wells-dvt" (age ++ booleanFields ((wellsDvtWeights.map Prod.fst) ++ ["alternativeDiagnosisAtLeastAsLikely"])) ]

def resultSchema : Value :=
  let interpretation mode fields := modeSchema mode (fields.push ("interpretation", ClinicalInterpretation.schema))
  let tier := Schema.stringEnum #["low", "moderate", "high"]
  let dimer := #[("threshold", Schema.integer), ("dDimer", dimerRange.schema), ("dDimerUnit", dimerUnitSchema)]
  disjunction #[
    interpretation "wells-pe" #[
      ("score", (NumberRange.mk (JsonNum.ofNat 0) (JsonNum.ofScaled 125 1)).schema),
      ("simplifiedProbability", Schema.stringEnum #["pe-unlikely", "pe-likely"]), ("threeTierProbability", tier)],
    interpretation "perc" #[
      ("criteriaNegativeCount", (NumberRange.fromNats 0 8).schema true), ("isApplicable", Schema.boolean),
      ("isPercNegative", Schema.boolean), ("failedCriteria", Schema.array Schema.string)],
    interpretation "age-adjusted-d-dimer" (dimer ++ #[
      ("pretestProbability", pretestSchema), ("isApplicable", Schema.boolean),
      ("isBelowThreshold", .obj #[("type", .arr #[.str "boolean", .str "null"])])]),
    interpretation "years" #[("threshold", .obj #[("type", .arr #[.str "integer", .str "null"]) ]),
      ("dDimer", dimerRange.schema), ("dDimerUnit", dimerUnitSchema), ("pretestProbability", pretestSchema), ("isApplicable", Schema.boolean),
      ("yearsCriteriaCount", (NumberRange.fromNats 0 3).schema true), ("isBelowThreshold", .obj #[("type", .arr #[.str "boolean", .str "null"]) ]),
      ("triggeredCriteria", Schema.array Schema.string)],
    interpretation "wells-dvt" #[
      ("score", (NumberRange.mk (JsonNum.ofInt (-2)) (JsonNum.ofNat 9)).schema true),
      ("probability", Schema.stringEnum #["dvt-unlikely", "dvt-likely"]), ("threeTierProbability", tier)] ]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Wells PS, et al. Ann Intern Med. 2001;135(2):98-107. DOI: 10.7326/0003-4819-135-2-200107170-00010."
        url := "https://doi.org/10.7326/0003-4819-135-2-200107170-00010"
        version := "2001" },
      { id := "ref-2"
        citation := "Kline JA, et al. J Thromb Haemost. 2004;2(8):1247-1255. DOI: 10.1111/j.1538-7836.2004.00790.x."
        url := "https://doi.org/10.1111/j.1538-7836.2004.00790.x"
        version := "2004" },
      { id := "ref-3"
        citation := "Righini M, et al. JAMA. 2014;311(11):1117-1124. DOI: 10.1001/jama.2014.2135."
        url := "https://doi.org/10.1001/jama.2014.2135"
        version := "2014" },
      { id := "ref-4"
        citation := "van der Hulle T, et al. Lancet. 2017;390(10091):289-297. DOI: 10.1016/S0140-6736(17)30885-1."
        url := "https://doi.org/10.1016/S0140-6736(17)30885-1"
        version := "2017" },
      { id := "ref-5"
        citation := "Wells PS, et al. Lancet. 1997;350(9094):1795-1798. DOI: 10.1016/S0140-6736(97)08140-3."
        url := "https://doi.org/10.1016/S0140-6736(97)08140-3"
        version := "1997" },
      { id := "ref-6"
        citation := "Wells PS, et al. N Engl J Med. 2003;349:1227-1235. DOI: 10.1056/NEJMoa023153. Table 1."
        url := "https://doi.org/10.1056/NEJMoa023153"
        version := "2003" },
      { id := "ref-7"
        citation := "Diretriz Conjunta sobre Tromboembolismo Venoso. Arq Bras Cardiol. 2022;118(4):797-857. DOI: 10.36660/abc.20220213."
        url := "https://doi.org/10.36660/abc.20220213"
        version := "2022" },
      { id := "ref-8"
        citation := "Diretriz Brasileira de Atendimento à Dor Torácica na Unidade de Emergência. Arq Bras Cardiol. 2025;122(9):e20250620. DOI: 10.36660/abc.20250620."
        url := "https://doi.org/10.36660/abc.20250620"
        version := "2025" },
      { id := "ref-9"
        citation := "Creager MA, et al. Circulation. 2026;153:e977–e1051. DOI: 10.1161/CIR.0000000000001415. Table 3."
        url := "https://doi.org/10.1161/CIR.0000000000001415"
        version := "2026" },
      { id := "perc-validation"
        citation := "Kline JA, et al. Prospective multicenter evaluation of the pulmonary embolism rule-out criteria. J Thromb Haemost. 2008;6:772–780. DOI: 10.1111/j.1538-7836.2008.02944.x."
        url := "https://sinaiem.org/wp-content/uploads/2016/11/Kline-Prospective-multicenter-evaluation-of-PERC.pdf"
        version := "2008" },
      { id := "nice-ng158"
        citation := "NICE. Venous thromboembolic diseases: diagnosis, management and thrombophilia testing. NG158, tables 1 and 2."
        url := "https://www.nice.org.uk/guidance/ng158/chapter/recommendations"
        version := "2023" },
      { id := "acep-2018"
        citation := "ACEP. Clinical Policy on Suspected Acute Venous Thromboembolic Disease. Ann Emerg Med. 2018;71:e59–e109."
        url := "https://www.acep.org/siteassets/new-pdfs/clinical-policies/clinical.policy.suspected.acute.venous.thromboembolic.disease.pdf"
        version := "2018" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: VTE diagnostic. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/vte-diagnostic.md", sha256 := "a41b1c039edab3d172946d755d8e6e214c03c33278fa4e7dceabbc89b6b4146a" } }
    ]
    claims := #[
      { id := "years-ddu"
        kind := .domain
        statement := "Com um laudo em DDU, o aplicativo só interpreta a via do D-dímero ajustado por idade quando elegível. Não extrapola uma conversão fixa para produzir exclusão por YEARS."
        sources := #[{ sourceId := "documentation-1", locator := "Brazilian and international reconciliation" }]
        declarations := #["MedCalc.Calculators.VteDiagnostic.yearsThreshold"]
        theorems := #["MedCalc.Calculators.VteDiagnostic.years_threshold_scope"]
        support := .projectDecision
        notes := "O registro descreve o comportamento adotado pelo aplicativo diante das diferenças de fonte ou de domínio." },
      { id := "wells-pe-and-dvt"
        kind := .formula
        statement := "Wells PE e Wells TVP têm listas e pesos separados; TVP soma nove itens +1 e −2 para diagnóstico alternativo ao menos tão provável."
        sources := #[{ sourceId := "nice-ng158", locator := "Recommendations 1.1.2 and 1.1.17, Tables 1 and 2" }, { sourceId := "ref-6", locator := "Table 1, modified DVT prediction score" }]
        declarations := #["MedCalc.Calculators.VteDiagnostic.wellsPeWeights", "MedCalc.Calculators.VteDiagnostic.wellsDvtWeights", "MedCalc.Calculators.VteDiagnostic.weightedScore"]
        theorems := #["MedCalc.Calculators.VteDiagnostic.weighted_score_bound"]
        support := .sourceVerified
        notes := "Os nove itens positivos da TVP, o desconto de dois e os sete pesos do TEP foram comparados às duas tabelas da NICE." },
      { id := "wells-bands"
        kind := .classification
        statement := "As interpretações de dois e três níveis são distintas: TVP provável em ≥2, com três faixas ≤0/1–2/≥3; PE segue seus próprios cortes."
        sources := #[{ sourceId := "nice-ng158", locator := "Tables 1 and 2, lower rows: DVT likely/unlikely and PE likely/unlikely" }, { sourceId := "ref-7", locator := "Tabelas dos escores de Wells para TVP e TEP; estratos de probabilidade" }]
        declarations := #["MedCalc.Calculators.VteDiagnostic.peLikely", "MedCalc.Calculators.VteDiagnostic.dvtLikely", "MedCalc.Calculators.VteDiagnostic.peThreeTier", "MedCalc.Calculators.VteDiagnostic.dvtThreeTier"]
        theorems := #["MedCalc.Calculators.VteDiagnostic.wells_pe_bands", "MedCalc.Calculators.VteDiagnostic.wells_dvt_bands"]
        support := .sourceVerified
        notes := "Conferidos os limiares binários ≥2 para TVP e >4 para TEP. A estratificação de três faixas é mostrada como classificação adicional e não como o fluxo binário da NICE." },
      { id := "dimer-rules"
        kind := .formula
        statement := "Ajuste etário em adultos elegíveis: 500 ng/mL FEU até 50 anos e idade×10 depois; em DDU de alta sensibilidade, idade×5 após 50. YEARS em FEU: <1.000 sem itens ou <500 com pelo menos um. A igualdade não exclui TEP."
        sources := #[{ sourceId := "ref-3", locator := "ADJUST-PE, Methods and Results, age-adjusted exclusion in non-high clinical probability" }, { sourceId := "ref-4", locator := "Methods and Findings, three YEARS items and thresholds" }, { sourceId := "acep-2018", locator := "Clinical question 2, Level B recommendation and assay-unit footnote" }, { sourceId := "ref-9", locator := "Clinical evaluation algorithm, Figure 1 and YEARS footnote" }]
        declarations := #["MedCalc.Calculators.VteDiagnostic.ageAdjustedFeu", "MedCalc.Calculators.VteDiagnostic.yearsFeu", "MedCalc.Calculators.VteDiagnostic.DimerUnit.threshold", "MedCalc.Calculators.VteDiagnostic.belowThreshold"]
        theorems := #["MedCalc.Calculators.VteDiagnostic.age_adjusted_cutoff", "MedCalc.Calculators.VteDiagnostic.equal_cutoff_is_never_negative", "MedCalc.Calculators.VteDiagnostic.years_threshold_scope"]
        support := .sourceVerified
        notes := "A conversão de corte por idade para DDU segue a ACEP para ensaios de alta sensibilidade. Essa orientação não valida uma conversão universal do YEARS. Na ausência de um limiar específico para o ensaio, a aplicação não produz saída de exclusão em DDU." },
      { id := "adult-pretest-domain"
        kind := .domain
        statement := "Todos os modos exigem adulto; PERC só pode ser negativo com probabilidade clínica baixa e nenhum critério. Probabilidade alta impede usar D-dímero ajustado como exclusão."
        sources := #[{ sourceId := "perc-validation", locator := "Methods, evaluation of low gestalt plus PERC-negative status" }, { sourceId := "ref-3", locator := "Methods, non-high clinical probability" }, { sourceId := "ref-9", locator := "Figure 1, evaluation of suspected PE; high probability pathway" }]
        declarations := #["MedCalc.Calculators.VteDiagnostic.parseInput", "MedCalc.Calculators.VteDiagnostic.percNegative", "MedCalc.Calculators.VteDiagnostic.ageAdjustedBelow", "MedCalc.Calculators.VteDiagnostic.calculatePerc", "MedCalc.Calculators.VteDiagnostic.calculateAgeAdjusted"]
        theorems := #["MedCalc.Calculators.VteDiagnostic.perc_rule_out_requires_low_pretest_and_no_failures", "MedCalc.Calculators.VteDiagnostic.high_pretest_disables_dimer_interpretation"]
        support := .sourceVerified
        notes := "PERC requer baixa probabilidade clínica. D-dímero e YEARS não produzem exclusão com probabilidade alta definida pelo profissional." },
      { id := "variant-gaps"
        kind := .domain
        statement := "PERC usa no runtime trauma/cirurgia com hospitalização, enquanto o original especifica anestesia geral; Wells TVP usa 12 semanas para cirurgia, divergindo das quatro semanas da tabela brasileira de 2022."
        sources := #[{ sourceId := "ref-2", locator := "Appendix I, operational definition of recent surgery/trauma" }, { sourceId := "perc-validation", locator := "p. 773, pergunta 7, e p. 777, nota da Tabela 4" }, { sourceId := "ref-9", locator := "Tabela 3, PERC, cirurgia ou trauma com hospitalização nas últimas quatro semanas" }, { sourceId := "nice-ng158", locator := "Table 1, recently bedridden or major surgery" }, { sourceId := "ref-7", locator := "Escore de Wells para TVP, linha de imobilização/cirurgia" }]
        declarations := #["MedCalc.Calculators.VteDiagnostic.percCriteria", "MedCalc.Calculators.VteDiagnostic.wellsDvtWeights", "MedCalc.Calculators.VteDiagnostic.calculatePerc", "MedCalc.Calculators.VteDiagnostic.calculateWellsDvt"]
        theorems := #[]
        support := .sourceVerified
        notes := "A pergunta 7 do estudo de 2008 inclui intubação endotraqueal ou hospitalização. A nota da Tabela 4 abrevia o critério para hospitalização em quatro semanas. O aplicativo adota o texto da Tabela 3 da AHA/ACC 2026. A derivação de 2004 usou anestesia geral. A TVP aplica as 12 semanas da NICE." }
    ]
    publicDocs := #[
      { toolId := some "wells-pe"
        claimIds := #["wells-pe-and-dvt", "wells-bands", "adult-pretest-domain"]
        method := "Soma ponderada do Wells para probabilidade pré-teste de TEP."
        population := "Adultos com suspeita de TEP, antes da estratégia diagnóstica."
        variant := "Wells ponderado original, não Wells simplificado de 1 ponto por item."
        calculation := "Sinais de TVP e TEP mais provável: 3 cada; FC >100, imobilização/cirurgia e TEV prévio: 1,5 cada; hemoptise e câncer: 1 cada."
        thresholds := "Duas faixas: ≤4 improvável e >4 provável. Três faixas: <2 baixo, 2–6 moderado, >6 alto."
        interpretation := "Apoia escolha de investigação; não confirma nem exclui TEP sozinho."
        limitations := "Definições clínicas devem ser explícitas; instabilidade e julgamento clínico prevalecem. A idade é uma trava da implementação, não componente do Wells."
        inputs := #[
          { label := "Idade", unit := "anos", notes := some "18–130; aplicabilidade, sem pontuação" },
          { label := "Sete critérios clínicos", unit := "sim/não", notes := some "Sinais de TVP; TEP mais provável; FC >100 bpm; imobilização/cirurgia; TVP/TEP prévio; hemoptise; câncer ativo" }
        ]
        sources := #[
          { id := "wells2001"
            reference := .publicContext "Wells PS, et al. Ann Intern Med. 2001;135:98–107." (some "https://pubmed.ncbi.nlm.nih.gov/11453709/")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário conferido: coorte de suspeita de TEP na emergência e combinação de probabilidade clínica com D-dímero; pesos individuais não constam do resumo." },
          { id := "nice-ng158"
            reference := .publicContext "NICE NG158. Venous thromboembolic diseases, recomendações, tabelas 1 e 2." (some "https://www.nice.org.uk/guidance/ng158/chapter/Recommendations")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabelas oficiais de Wells TVP e TEP conferidas, incluindo pesos, cortes binários e cirurgia de TVP em 12 semanas." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Código e trechos especificados da fonte coincidem nos componentes e limites descritos; não constitui revisão clínica independente." } },
      { toolId := some "perc"
        claimIds := #["adult-pretest-domain", "variant-gaps"]
        method := "Regra de oito condições negativas para dispensar investigação adicional em contexto apropriado."
        population := "Adultos já classificados com baixa probabilidade clínica de TEP."
        variant := "A formulação AHA/ACC 2026 exige cirurgia ou trauma com hospitalização nas quatro semanas anteriores."
        calculation := "Conta condições negativas; PERC negativo exige baixa probabilidade e todas as oito condições. Idade <50 compõe o bloco."
        thresholds := "0 critérios falhados e aplicabilidade confirmada = negativo; qualquer falha = positivo; fora da baixa probabilidade = não aplicável."
        interpretation := "PERC positivo exige continuidade da estratégia diagnóstica, sem diagnosticar TEP."
        limitations := "Não aplicar para risco pré-teste alto ou usar um item ausente como negativo. A formulação original e versões contemporâneas não são textualmente idênticas."
        inputs := #[
          { label := "Idade", unit := "anos", notes := some "18–130" },
          { label := "Probabilidade clínica baixa", unit := "sim/não", notes := some "A interpretação cita <15%" },
          { label := "Demais sete critérios PERC", unit := "sim/não", notes := some "FC <100; SpO₂ ≥95% em ar ambiente; ausências de hemoptise, estrogênio, TEV prévio, edema unilateral e cirurgia/trauma com hospitalização em 4 semanas" }
        ]
        sources := #[
          { id := "kline2004"
            reference := .evidence "ref-2" (some "Kline JA, et al. J Thromb Haemost. 2004;2:1247–1255.") (some "https://onlinelibrary.wiley.com/doi/10.1111/j.1538-7836.2004.00790.x")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Texto integral, critérios do bloco negativo e Apêndice I conferidos. O apêndice define cirurgia/trauma que exigiu anestesia geral nas 4 semanas anteriores." },
          { id := "kline2008"
            reference := .evidence "perc-validation" (some "Kline JA, et al. Prospective multicenter evaluation of the pulmonary embolism rule-out criteria. J Thromb Haemost. 2008;6:772–780.") none
            role := "definition"
            supports := #["population", "inputs", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A pergunta 7 na p. 773 inclui intubação endotraqueal ou hospitalização nas quatro semanas anteriores. A nota da Tabela 4 na p. 777 abrevia o critério para hospitalização." },
          { id := "ahaacc2026"
            reference := .evidence "ref-9" (some "AHA/ACC et al. 2026 Guideline for Acute Pulmonary Embolism in Adults, tabela 3.") none
            role := "definition"
            supports := #["calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A tabela usa hospitalização por cirurgia ou trauma nas quatro semanas anteriores." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "A lista de oito condições segue AHA/ACC 2026. A derivação de Kline usa outro qualificador para cirurgia ou trauma." }
        discrepancies := #[
          { claim := "O qualificador hospitalização reproduz literalmente o PERC de Kline 2004."
            observed := "O núcleo exige ausência de cirurgia ou trauma com hospitalização nas quatro semanas anteriores pela variante AHA/ACC 2026."
            sources := #["kline2004", "ahaacc2026"]
            nature := "O apêndice de Kline define cirurgia ou trauma que exigiu anestesia geral."
            humanDecision := "A escolha da variante deve seguir o protocolo institucional." }
        ] },
      { toolId := some "age-adjusted-d-dimer"
        claimIds := #["dimer-rules", "adult-pretest-domain"]
        method := "Compara D-dímero ao limiar ajustado por idade."
        population := "Adultos com suspeita de TEP e probabilidade pré-teste baixa ou intermediária."
        variant := "ADJUST-PE por idade, com conversão DDU explícita da implementação."
        calculation := "Até 50 anos: 500 ng/mL FEU; >50: idade ×10. O código divide por 2 para DDU e compara valor estritamente menor que o corte."
        thresholds := "Igual ao corte não é negativo. Probabilidade alta bloqueia resultado de exclusão."
        interpretation := "Valor abaixo do corte apoia a estratégia adequada; elevado não confirma TEV."
        limitations := "FEU/DDU têm relação aproximada; confirmar ensaio, unidade e corte do laboratório. Gestação, anticoagulação, câncer, internação e pós-operatório podem modificar desempenho."
        inputs := #[
          { label := "Idade", unit := "anos", notes := some "18–130" },
          { label := "D-dímero", unit := "ng/mL FEU ou ng/mL DDU", notes := some "Unidade obrigatória; valor 0–100000" },
          { label := "Probabilidade pré-teste", unit := "baixa/intermediária/alta" }
        ]
        sources := #[
          { id := "adjust2014"
            reference := .publicContext "Righini M, et al. ADJUST-PE. JAMA. 2014;311:1117–1124." (some "https://jamanetwork.com/journals/jama/fullarticle/1841967")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Conteúdo indexado do artigo original e tabela de probabilidade conferidos; estratégia de corte por idade. A equivalência universal FEU/DDU não foi estabelecida pelo conteúdo consultado." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Código lido diretamente; alcance da comparação externa está limitado às partes descritas nas referências." }
        discrepancies := #[
          { claim := "A divisão fixa FEU/2 está integralmente validada por ADJUST-PE para qualquer ensaio DDU."
            observed := "dduThreshold divide por 2 os cortes FEU."
            sources := #["adjust2014"]
            nature := "Conversão de implementação; universalidade entre ensaios não conferida."
            humanDecision := "Validar unidades/cortes de cada ensaio adotado no protocolo." }
        ] },
      { toolId := some "years"
        claimIds := #["years-ddu", "dimer-rules", "adult-pretest-domain"]
        method := "Algoritmo YEARS com limiar de D-dímero dependente de três critérios."
        population := "Adultos com suspeita de TEP e probabilidade pré-teste baixa ou intermediária."
        variant := "Três itens e cortes do estudo YEARS 2017, com a população elegível do fluxo AHA/ACC 2026."
        calculation := "Zero critérios: corte 1000 ng/mL FEU; ≥1 critério: 500. DDU ou alta probabilidade impedem informar corte ou excluir TEP. Resultado abaixo do corte usa comparação estrita."
        thresholds := "Igual ao corte exige continuar investigação; não há soma de pesos além da contagem 0–3."
        interpretation := "Informa se o D-dímero está abaixo do corte YEARS correspondente."
        limitations := "Não equivale ao YEARS adaptado à gravidez. Deve integrar probabilidade e condições que alteram D-dímero; as faixas deste modo se aplicam a laudos em FEU."
        inputs := #[
          { label := "Idade", unit := "anos", notes := some "18–130; sem pontuação" },
          { label := "Probabilidade pré-teste", unit := "baixa, intermediária ou alta" },
          { label := "Três critérios YEARS", unit := "sim/não", notes := some "Sinais de TVP, hemoptise e TEP como diagnóstico mais provável" },
          { label := "D-dímero", unit := "ng/mL FEU ou ng/mL DDU" }
        ]
        sources := #[
          { id := "years2017"
            reference := .publicContext "van der Hulle T, et al. YEARS. Lancet. 2017;390:289–297." (some "https://pubmed.ncbi.nlm.nih.gov/28549662/")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário conferido: três itens, D-dímero <1000 com zero itens e <500 com pelo menos um; não conferidos integral nem ensaios específicos." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Código lido diretamente; alcance da comparação externa está limitado às partes descritas nas referências." } },
      { toolId := some "wells-dvt"
        claimIds := #["wells-pe-and-dvt", "wells-bands", "adult-pretest-domain", "variant-gaps"]
        method := "Escore clínico ponderado para probabilidade de TVP."
        population := "Adultos com suspeita de TVP."
        variant := "Wells TVP moderno com antecedente de TVP e janela cirúrgica 12 semanas, reproduzido na NICE NG158."
        calculation := "Nove critérios somam 1 cada; diagnóstico alternativo pelo menos tão provável subtrai 2."
        thresholds := "Binário: ≥2 provável; ≤1 improvável. Três faixas: ≤0 baixo, 1–2 moderado, ≥3 alto."
        interpretation := "Orienta sequência diagnóstica com D-dímero/ultrassonografia; não confirma TVP."
        limitations := "O código assume versão com cirurgia maior sob anestesia geral/regional em 12 semanas; não intercambiar com tabelas de 4 semanas."
        inputs := #[
          { label := "Idade", unit := "anos", notes := some "18–130; sem pontuação" },
          { label := "Nove fatores positivos e diagnóstico alternativo", unit := "sim/não", notes := some "Câncer, paresia/gesso, leito/cirurgia, dor venosa, perna toda edemaciada, panturrilha ≥3 cm, edema depressível, colaterais, TVP prévia" }
        ]
        sources := #[
          { id := "nice-ng158"
            reference := .publicContext "NICE NG158. Venous thromboembolic diseases, recomendações, tabelas 1 e 2." (some "https://www.nice.org.uk/guidance/ng158/chapter/Recommendations")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabelas oficiais de Wells TVP e TEP conferidas, incluindo pesos, cortes binários e cirurgia de TVP em 12 semanas." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Código e trechos especificados da fonte coincidem nos componentes e limites descritos; não constitui revisão clínica independente." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Diagnóstico VTE"
    category := "thrombosis-bleeding"
    description := "Suporte prático para Wells PE, PERC, D-dímero ajustado por idade, YEARS e Wells DVT"
    clinicalVersion
    references := #[
      "Wells PS, et al. Ann Intern Med. 2001;135(2):98-107. DOI: 10.7326/0003-4819-135-2-200107170-00010.",
      "Kline JA, et al. J Thromb Haemost. 2004;2(8):1247-1255. DOI: 10.1111/j.1538-7836.2004.00790.x.",
      "Righini M, et al. JAMA. 2014;311(11):1117-1124. DOI: 10.1001/jama.2014.2135.",
      "van der Hulle T, et al. Lancet. 2017;390(10091):289-297. DOI: 10.1016/S0140-6736(17)30885-1.",
      "Wells PS, et al. Lancet. 1997;350(9094):1795-1798. DOI: 10.1016/S0140-6736(97)08140-3.",
      "Wells PS, et al. N Engl J Med. 2003;349:1227-1235. DOI: 10.1056/NEJMoa023153. Table 1.",
      "Diretriz Conjunta sobre Tromboembolismo Venoso. Arq Bras Cardiol. 2022;118(4):797-857. DOI: 10.36660/abc.20220213.",
      "Diretriz Brasileira de Atendimento à Dor Torácica na Unidade de Emergência. Arq Bras Cardiol. 2025;122(9):e20250620. DOI: 10.36660/abc.20250620.",
      "Creager MA, et al. Circulation. 2026;153:e977–e1051. DOI: 10.1161/CIR.0000000000001415. Table 3.",
      "Kline JA, et al. Prospective multicenter evaluation of the pulmonary embolism rule-out criteria. J Thromb Haemost. 2008;6:772–780. DOI: 10.1111/j.1538-7836.2008.02944.x.",
      "NICE. Venous thromboembolic diseases: diagnosis, management and thrombophilia testing. NG158, tables 1 and 2.",
      "ACEP. Clinical Policy on Suspected Acute Venous Thromboembolic Disease. Ann Emerg Med. 2018;71:e59–e109."
    ]
    verification
    inputSchemaJson := inputSchema
    resultSchemaJson := resultSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.VteDiagnostic
