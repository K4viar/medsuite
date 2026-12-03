module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Caprini

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "caprini-risco-de-tvp"
def clinicalVersion := "3.0.0"

structure FlagDefinition where
  key : String
  label : String

structure Group (size : Nat) where
  weight : Nat
  flags : Vector FlagDefinition size

private def onePoint : Group 14 := ⟨1, #v[
  ⟨"pastMajorSurgeryWithinMonth", "Cirurgia maior >45 min no último mês"⟩,
  ⟨"swollenLegs", "Edema atual em uma ou ambas as pernas"⟩,
  ⟨"varicoseVeins", "Varizes salientes visíveis"⟩,
  ⟨"pregnantOrPostpartum", "Gestação atual ou parto no último mês"⟩,
  ⟨"estrogenTherapy", "Contracepção hormonal, reposição ou fármaco elegível"⟩,
  ⟨"obstetricComplicationHistory", "Antecedente obstétrico elegível"⟩,
  ⟨"recentSeriousInfection", "Infecção grave com internação e antibiótico IV, incluindo pneumonia ou sepse, no último mês"⟩,
  ⟨"recentMi", "IAM no último mês"⟩,
  ⟨"recentOrTreatedHeartFailure", "Episódio de insuficiência cardíaca no último mês ou tratamento atual"⟩,
  ⟨"inflammatoryBowelDisease", "Doença inflamatória intestinal"⟩,
  ⟨"smokingWithinMonth", "Fumo ou vaporização no último mês"⟩,
  ⟨"insulinDiabetes", "Diabetes em uso de insulina"⟩,
  ⟨"chemotherapy", "Quimioterapia"⟩,
  ⟨"bloodTransfusion", "Transfusão sanguínea"⟩
]⟩

private def twoPoint : Group 2 := ⟨2, #v[
  ⟨"immobilizingCast", "Imobilização que impede a ação da panturrilha no último mês"⟩,
  ⟨"centralVenousAccess", "Acesso venoso central no último mês"⟩
]⟩

private def fivePoint : Group 4 := ⟨5, #v[
  ⟨"recentStroke", "AVC ou ataque isquêmico transitório no último mês"⟩,
  ⟨"hipPelvisLegFracture", "Fratura de quadril, pelve ou perna no último mês"⟩,
  ⟨"majorTrauma", "Trauma maior no último mês"⟩,
  ⟨"acuteSpinalCordInjury", "Lesão medular aguda com paralisia no último mês"⟩
]⟩

private def Group.read (group : Group size) (json : Value) : Option (Vector Bool size) :=
  group.flags.mapM fun flag => json.getBool? flag.key

private def Group.schemaFields (group : Group size) : Array (String × Value) :=
  group.flags.toArray.map fun flag => (flag.key, Schema.boolean)

private def Group.points (group : Group size) (present : Vector Bool size) : Nat :=
  group.weight * present.count true

inductive IndexProcedure where
  | none | under45 | over45 | over120 | jointReplacement
  deriving DecidableEq

def IndexProcedure.points : IndexProcedure → Nat
  | .none | .jointReplacement => 0
  | .under45 => 1 | .over45 => 2 | .over120 => 3

private def IndexProcedure.label : IndexProcedure → String
  | .none => "nenhuma elegível" | .under45 => "<45 min" | .over45 => ">45 min"
  | .over120 => ">2 h de duração real" | .jointReplacement => "artroplastia incluída na contagem de procedimentos"

theorem indexed_duration_points :
    IndexProcedure.none.points = 0 ∧ IndexProcedure.under45.points = 1 ∧
    IndexProcedure.over45.points = 2 ∧ IndexProcedure.over120.points = 2 + 1 ∧
    IndexProcedure.jointReplacement.points = 0 := by decide

inductive Mobility where
  | unrestricted | under72 | atLeast72
  deriving DecidableEq

def Mobility.points : Mobility → Nat
  | .unrestricted => 0 | .under72 => 1 | .atLeast72 => 2

private def Mobility.label : Mobility → String
  | .unrestricted => "sem restrição" | .under72 => "<72 h" | .atLeast72 => "≥72 h"

theorem mobility_duration_exclusive (mobility : Mobility) :
    (mobility.points = 0 ↔ mobility = .unrestricted) ∧
    (mobility.points = 1 ↔ mobility = .under72) ∧
    (mobility.points = 2 ↔ mobility = .atLeast72) := by cases mobility <;> decide

structure Input where
  ageYears : Nat
  bmi : JsonNum
  onePointFactors : Vector Bool 14
  hivInfection : Bool
  lungDiagnosisCount : Nat
  arthroplastyCount : Nat
  indexProcedure : IndexProcedure
  mobility : Mobility
  twoPointFactors : Vector Bool 2
  malignancyEpisodeCount : Nat
  familyHistoryVte : Bool
  vteEventCount : Nat
  thrombophiliaMarkerCount : Nat
  fivePointFactors : Vector Bool 4

private def countSchema : Value := .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0)]

private def readCount (json : Value) (key : String) : Option Nat := do
  let count ← json.getInt? key
  guard (0 ≤ count)
  return count.toNat

private def readIndexProcedure (json : Value) (jointCount : Nat) : Option IndexProcedure := do
  if (json.getField? "indexProcedure").isSome then
    match ← json.getStr? "indexProcedure" with
    | "none" => return .none | "under45" => return .under45 | "over45" => return .over45
    | "over120" => return .over120
    | "jointReplacement" => guard (0 < jointCount); return .jointReplacement
    | _ => none
  else
    let minor ← json.getBool? "minorSurgery"
    let major ← json.getBool? "majorSurgeryOver45Minutes"
    let lap ← json.getBool? "laparoscopicSurgeryOver45Minutes"
    let arth ← json.getBool? "arthroscopicSurgery"
    let long ← json.getBool? "surgeryOver2Hours"
    let over45 := major || lap || arth || long
    guard (!(minor && over45) && !(jointCount > 0 && (minor || over45)))
    return if long then .over120 else if over45 then .over45 else if minor then .under45 else .none

private def readMobility (json : Value) : Option Mobility := do
  if (json.getField? "mobility").isSome then
    match ← json.getStr? "mobility" with
    | "unrestricted" => return .unrestricted | "under72" => return .under72
    | "atLeast72" => return .atLeast72 | _ => none
  else
    let short ← json.getBool? "medicalBedRest"
    let extended ← json.getBool? "bedRestAtLeast72Hours"
    guard (!(short && extended))
    return if extended then .atLeast72 else if short then .under72 else .unrestricted

def eligibleThrombophiliaCount (inherited acquired : Nat) : Option Nat :=
  if acquired ≤ 1 then some (inherited + acquired) else none

theorem thrombophilia_count_scope (inherited acquired : Nat) :
    eligibleThrombophiliaCount inherited 0 = some inherited ∧
    eligibleThrombophiliaCount inherited 1 = some (inherited + 1) ∧
    (eligibleThrombophiliaCount inherited acquired = none ↔ 1 < acquired) := by
  simp [eligibleThrombophiliaCount]

private def readThrombophiliaCount (json : Value) : Option Nat := do
  if (json.getField? "geneticThrombophiliaCount").isSome || (json.getField? "acquiredThrombophiliaCount").isSome then
    let inherited ← readCount json "geneticThrombophiliaCount"
    let acquired ← readCount json "acquiredThrombophiliaCount"
    eligibleThrombophiliaCount inherited acquired
  else
    let total ← readCount json "thrombophiliaMarkerCount"
    guard (total ≤ 1)
    return total

def parseInput (json : Value) : Option Input := do
  let ageYears ← readCount json "ageYears"
  guard (18 ≤ ageYears)
  let bmi ← json.getNum? "bmi"
  guard ((ExactRat.ofNat 0).lt (ExactRat.ofJsonNum bmi))
  let onePointFactors ← onePoint.read json
  let hivInfection ← json.getBool? "hivInfection"
  let lungDiagnosisCount ← readCount json "lungDiagnosisCount"
  let arthroplastyCount ← readCount json "arthroplastyCount"
  let indexProcedure ← readIndexProcedure json arthroplastyCount
  let mobility ← readMobility json
  let twoPointFactors ← twoPoint.read json
  let malignancyEpisodeCount ← readCount json "malignancyEpisodeCount"
  let familyHistoryVte ← json.getBool? "familyHistoryVte"
  let vteEventCount ← readCount json "vteEventCount"
  let thrombophiliaMarkerCount ← readThrombophiliaCount json
  let fivePointFactors ← fivePoint.read json
  return ⟨ageYears, bmi, onePointFactors, hivInfection, lungDiagnosisCount, arthroplastyCount,
    indexProcedure, mobility, twoPointFactors, malignancyEpisodeCount, familyHistoryVte, vteEventCount,
    thrombophiliaMarkerCount, fivePointFactors⟩

def agePoints (ageYears : Nat) : Nat :=
  if 75 ≤ ageYears then 3 else if 61 ≤ ageYears then 2 else if 41 ≤ ageYears then 1 else 0

theorem age_bands_2013 (ageYears : Nat) :
    (agePoints ageYears = 0 ↔ ageYears < 41) ∧
    (agePoints ageYears = 1 ↔ 41 ≤ ageYears ∧ ageYears < 61) ∧
    (agePoints ageYears = 2 ↔ 61 ≤ ageYears ∧ ageYears < 75) ∧
    (agePoints ageYears = 3 ↔ 75 ≤ ageYears) := by
  unfold agePoints
  split <;> (try split) <;> (try split) <;> (simp_all <;> omega)

def bmiOver25 (bmi : JsonNum) : Bool := (ExactRat.ofNat 25).lt (ExactRat.ofJsonNum bmi)
def bmiOver40 (bmi : JsonNum) : Bool := (ExactRat.ofNat 40).lt (ExactRat.ofJsonNum bmi)

theorem strict_bmi_triggers (bmi : JsonNum) :
    (bmiOver25 bmi = true ↔ (ExactRat.ofNat 25).ltProp (ExactRat.ofJsonNum bmi)) ∧
    (bmiOver40 bmi = true ↔ (ExactRat.ofNat 40).ltProp (ExactRat.ofJsonNum bmi)) := by
  simp [bmiOver25, bmiOver40, ExactRat.lt_iff_ltProp]

def familyPoints (input : Input) : Nat := if input.familyHistoryVte then 3 else 0

def malignancyPoints (input : Input) : Nat := input.malignancyEpisodeCount * 2
def vtePoints (input : Input) : Nat := input.vteEventCount * 3
def thrombophiliaPoints (input : Input) : Nat := input.thrombophiliaMarkerCount * 3

def score (input : Input) : Nat :=
  agePoints input.ageYears + (bmiOver25 input.bmi).toNat + (bmiOver40 input.bmi).toNat +
  onePoint.points input.onePointFactors + input.hivInfection.toNat + input.lungDiagnosisCount + 5 * input.arthroplastyCount +
  input.indexProcedure.points + input.mobility.points + twoPoint.points input.twoPointFactors +
  malignancyPoints input + familyPoints input + vtePoints input + thrombophiliaPoints input +
  fivePoint.points input.fivePointFactors

theorem checklist_contribution (input : Input) :
    score input = score { input with
      onePointFactors := Vector.replicate 14 false
      twoPointFactors := Vector.replicate 2 false
      fivePointFactors := Vector.replicate 4 false } +
      input.onePointFactors.count true + 2 * input.twoPointFactors.count true +
      5 * input.fivePointFactors.count true := by
  have emptyOne : (Vector.replicate 14 false).count true = 0 := by decide
  have emptyTwo : (Vector.replicate 2 false).count true = 0 := by decide
  have emptyFive : (Vector.replicate 4 false).count true = 0 := by decide
  simp [score, Group.points, onePoint, twoPoint, fivePoint, malignancyPoints, vtePoints,
    thrombophiliaPoints, familyPoints, emptyOne, emptyTwo, emptyFive] <;> omega

theorem cumulative_events_add_their_weight (input : Input) :
    score { input with malignancyEpisodeCount := input.malignancyEpisodeCount + 1 } = score input + 2 ∧
    score { input with vteEventCount := input.vteEventCount + 1 } = score input + 3 ∧
    score { input with thrombophiliaMarkerCount := input.thrombophiliaMarkerCount + 1 } = score input + 3 := by
  simp only [score, malignancyPoints, vtePoints, thrombophiliaPoints, familyPoints]
  omega

private theorem age_bound (ageYears : Nat) : agePoints ageYears ≤ 3 := by
  unfold agePoints
  split <;> (try split) <;> (try split) <;> decide

private theorem group_bound (group : Group size) (flags : Vector Bool size) :
    group.points flags ≤ group.weight * size :=
  Nat.mul_le_mul_left _ Vector.count_le_size

theorem hiv_figure_two_scores_once (input : Input) :
    score { input with hivInfection := true } = score { input with hivInfection := false } + 1 := by
  simp [score, familyPoints, malignancyPoints, vtePoints, thrombophiliaPoints] <;> omega

theorem distinct_lung_diagnosis_adds_one (input : Input) :
    score { input with lungDiagnosisCount := input.lungDiagnosisCount + 1 } = score input + 1 := by
  simp only [score, familyPoints, malignancyPoints, vtePoints, thrombophiliaPoints]
  omega

theorem additional_arthroplasty_adds_five (input : Input) :
    score { input with arthroplastyCount := input.arthroplastyCount + 1 } = score input + 5 := by
  simp only [score, familyPoints, malignancyPoints, vtePoints, thrombophiliaPoints]
  omega

theorem score_bound_for_counts (input : Input) :
    score input ≤ 52 + input.lungDiagnosisCount + 5 * input.arthroplastyCount +
      2 * input.malignancyEpisodeCount + 3 * input.vteEventCount + 3 * input.thrombophiliaMarkerCount := by
  have age := age_bound input.ageYears
  have bmi25 : (bmiOver25 input.bmi).toNat ≤ 1 := by cases bmiOver25 input.bmi <;> decide
  have bmi40 : (bmiOver40 input.bmi).toNat ≤ 1 := by cases bmiOver40 input.bmi <;> decide
  have hiv : input.hivInfection.toNat ≤ 1 := by cases input.hivInfection <;> decide
  have one : onePoint.points input.onePointFactors ≤ 14 := group_bound onePoint input.onePointFactors
  have two : twoPoint.points input.twoPointFactors ≤ 4 := group_bound twoPoint input.twoPointFactors
  have procedure : input.indexProcedure.points ≤ 3 := by cases input.indexProcedure <;> decide
  have mobility : input.mobility.points ≤ 2 := by cases input.mobility <;> decide
  have five : fivePoint.points input.fivePointFactors ≤ 20 := group_bound fivePoint input.fivePointFactors
  have family : familyPoints input ≤ 3 := by
    cases present : input.familyHistoryVte <;> simp [familyPoints, present]
  simp only [score, malignancyPoints, vtePoints, thrombophiliaPoints]
  omega

inductive RiskBand where
  | veryLow | low | moderate | high
  deriving DecidableEq

def classify (points : Nat) : RiskBand :=
  if points = 0 then .veryLow else if points ≤ 2 then .low else if points ≤ 4 then .moderate else .high

def RiskBand.key : RiskBand → String
  | .veryLow => "very-low" | .low => "low" | .moderate => "moderate" | .high => "high"

def RiskBand.label : RiskBand → String
  | .veryLow => "muito baixo" | .low => "baixo" | .moderate => "moderado" | .high => "alto"

def RiskBand.tone : RiskBand → Tone
  | .veryLow | .low => .info
  | .moderate => .warning
  | .high => .danger

def RiskBand.severity : RiskBand → Severity
  | .veryLow => .none | .low => .low | .moderate => .moderate | .high => .high

theorem app_risk_bands (points : Nat) :
    (classify points = .veryLow ↔ points = 0) ∧
    (classify points = .low ↔ 1 ≤ points ∧ points ≤ 2) ∧
    (classify points = .moderate ↔ 3 ≤ points ∧ points ≤ 4) ∧
    (classify points = .high ↔ 5 ≤ points) := by
  unfold classify
  split <;> (try split) <;> (try split) <;> (simp_all <;> omega)

private def row (label : String) (value : DisplayValue) (points : Nat) : BreakdownItem :=
  { label, value, points := some (JsonNum.ofNat points) }

private def booleanRow (label : String) (present : Bool) (points : Nat) : BreakdownItem :=
  row label (.str (if present then "sim" else "não")) points

private def Group.breakdown (group : Group size) (flags : Vector Bool size) : Array BreakdownItem :=
  (group.flags.zipWith (fun flag present =>
    booleanRow flag.label present (if present then group.weight else 0)) flags).toArray

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let risk := classify points
  let bmi := s!"{formatInputNumber input.bmi} kg/m²"
  let rows := #[
    row "Idade" (.str s!"{input.ageYears} anos") (agePoints input.ageYears),
    row "IMC >25 kg/m²" (.str bmi) (bmiOver25 input.bmi).toNat,
    row "IMC >40 kg/m² (adicional)" (.str bmi) (bmiOver40 input.bmi).toNat
  ] ++ onePoint.breakdown input.onePointFactors ++ #[
    booleanRow "Infecção pelo HIV (Figura 2)" input.hivInfection input.hivInfection.toNat,
    row "Diagnósticos pulmonares distintos" (.num (JsonNum.ofNat input.lungDiagnosisCount)) input.lungDiagnosisCount,
    row "Artroplastias de quadril ou joelho" (.num (JsonNum.ofNat input.arthroplastyCount)) (5 * input.arthroplastyCount),
    row "Cirurgia atual" (.str input.indexProcedure.label) input.indexProcedure.points,
    row "Duração da mobilidade restrita" (.str input.mobility.label) input.mobility.points
  ] ++ twoPoint.breakdown input.twoPointFactors ++ #[
    row "Câncer atual/prévio (episódios distintos)" (.num (JsonNum.ofNat input.malignancyEpisodeCount))
      (malignancyPoints input),
    booleanRow "História familiar de TEV" input.familyHistoryVte (familyPoints input),
    row "História prévia de TEV/SVT (eventos não simultâneos)" (.num (JsonNum.ofNat input.vteEventCount))
      (vtePoints input),
    row "Marcadores de trombofilia conhecidos" (.num (JsonNum.ofNat input.thrombophiliaMarkerCount))
      (thrombophiliaPoints input)
  ] ++ fivePoint.breakdown input.fivePointFactors
  { title := "Caprini"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := risk.tone
    metrics := some #[{ label := "Faixa ACCP em cirurgia geral ou abdominopélvica", value := .str risk.label }]
    breakdown := some rows
    interpretation :=
      { severity := risk.severity
        summary := s!"Caprini {points} pontos. Faixa de risco {risk.label} nas recomendações para cirurgia geral e abdominopélvica."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Avalie risco de sangramento, tipo de cirurgia e protocolo institucional antes de escolher a profilaxia. Reavalie o escore se o quadro mudar."
        ]
        warnings := #[
          { level := .info
            message := "Esta implementação segue o Caprini RAM 2013 (61–74 anos = 2 pontos). Protocolos locais podem adotar outra versão; o protocolo EBSERH HC-UFMG 2022 resume 60–74 anos. Use o formulário institucional validado." }
        ] }
    extraFields := #[("score", Value.ofNat points), ("riskBand", .str risk.key)] }

theorem score_never_assigns_prophylaxis (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "2013_age_intervals_and_strict_bmi_cutoffs",
      "exclusive_index_procedure_and_mobility_durations",
      "one_point_for_HIV_and_for_each_distinct_lung_diagnosis",
      "five_per_replacement_separate_from_current_procedure_duration",
      "distinct_cancer_vte_and_thrombophilia_counts_add_their_weights",
      "score_bound_in_terms_of_source_defined_counts",
      "general_and_abdominal_pelvic_surgery_AT9_bands_and_no_direct_prescription"
    ]
    unverifiedScope := #[
      "The primary publication differs between forms on HIV, hormonal methods, obstetric history and the timing of edema. The documented convention identifies the form or completion instruction used.",
      "The source leaves an indexed operation of exactly 45 minutes and multiple distinct acquired thrombophilias unresolved. Those cases require the institutional protocol.",
      "The added 2013 factors lacked individual testing in the cited validation studies. Predictive calibration and prophylaxis thresholds vary by surgical population."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" <|
      if json.getStr? "indexProcedure" == some "exact45" then
        "A edição de 2013 descreve menos de 45 e mais de 45 minutos. Para exatamente 45 minutos, consulte o protocolo institucional."
      else if (json.getInt? "acquiredThrombophiliaCount").any (· > 1) then
        "A publicação não individualiza a soma de múltiplas trombofilias adquiridas. Consulte o protocolo institucional."
      else "Revise os fatores de risco, a cirurgia atual, a contagem de artroplastias e a duração da restrição de mobilidade."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Cronin M, et al. Clin Appl Thromb Hemost. 2019;25:1076029619838052, Figure 2 and completion instructions. DOI: 10.1177/1076029619838052"
        url := "https://capriniriskscore.org/wp-content/uploads/2025/02/Completion-of-the-Updated-Caprini-Risk-Assessment-Model-2013-Version.pdf"
        version := "Cronin et al. 2019; modelo Caprini 2013" },
      { id := "reference-2"
        citation := "Gould MK, et al. Chest. 2012;141(2 Suppl):e227S-e277S, Recommendations 3.6.1–3.6.7. DOI: 10.1378/chest.11-2297"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC3278061/"
        version := "2012" },
      { id := "reference-3"
        citation := "EBSERH HC-UFMG. Protocolo 304 de profilaxia de TEV na UTI do adulto, 2022, Tabela 2."
        url := "https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-sudeste/hc-ufmg/saude/protocolos-assistenciais-hc-ufmg-ebserh/PR_304_Profilaxia_tromboembolismo_venoso_pacientes_clinicos_cirurgicos_UTI_V01.pdf"
        version := "Protocolo 304, versão 01, 2022" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: docs/clinical-references/medcalc/references/caprini-risco-de-tvp.md. Interpretação documentada; não é a publicação científica original."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/caprini-risco-de-tvp.md", sha256 := "ebdc4de199dd520b320b1fcac02859bcf3b58e4fb48074155bd0ac4a27301a0d" } }
    ]
    claims := #[
      { id := "convencao-hiv"
        kind := .domain
        statement := "O formulário usa HIV +1, contracepção hormonal conforme a Figura 2, três ou mais abortos espontâneos e edema presente à avaliação. A cirurgia não artroplástica de exatos 45 min e múltiplas trombofilias adquiridas exigem adjudicação institucional."
        sources := #[{ sourceId := "reference-1", locator := "Figuras 1–2 (pp. 3–5), instruções de edema, hormônios, obstetrícia, cirurgia e trombofilias (pp. 6–8)" }, { sourceId := "documentation-1", locator := "Convenções que afetam o resultado" }]
        declarations := #["MedCalc.Calculators.Caprini.parseInput", "MedCalc.Calculators.Caprini.score"]
        theorems := #["MedCalc.Calculators.Caprini.hiv_figure_two_scores_once"]
        support := .projectDecision
        notes := "O HIV também aparece entre as trombofilias na p. 8. A Figura 2 enumera contraceptivos hormonais e a p. 7 detalha estrogênios e quatro medicamentos. A Figura 1 diz mais de três abortos; a Figura 2 e a p. 7 dizem três ou mais. O item do paciente cobre edema no mês, enquanto a orientação clínica da p. 6 especifica edema atual. Os limites da fonte são apresentados no formulário." },
      { id := "formula-1"
        kind := .formula
        statement := "Soma ponderada dos fatores presentes. Idade 41–60, 61–74 e ≥75 vale 1, 2 e 3. IMC estritamente acima de 25 e de 40 acrescenta um por limiar. Cânceres distintos valem 2 cada, episódios distintos de TVP/EP/TVS e marcadores elegíveis valem 3. Mobilidade <72 ou ≥72 horas vale 1 ou 2. Uma cirurgia atual <45, >45 ou efetivamente >120 min vale 1, 2 ou 3, salvo artroplastia."
        sources := #[{ sourceId := "reference-1", locator := "Figura 2, itens 1–10, pp. 4–5. Completion Guidelines, fatores de 1 ponto pp. 6–7, de 2 pontos pp. 7–8, de 3 e 5 pontos pp. 8–9" }]
        declarations := #["MedCalc.Calculators.Caprini.score", "MedCalc.Calculators.Caprini.agePoints", "MedCalc.Calculators.Caprini.IndexProcedure.points", "MedCalc.Calculators.Caprini.Mobility.points"]
        theorems := #["MedCalc.Calculators.Caprini.age_bands_2013", "MedCalc.Calculators.Caprini.strict_bmi_triggers", "MedCalc.Calculators.Caprini.cumulative_events_add_their_weight", "MedCalc.Calculators.Caprini.indexed_duration_points", "MedCalc.Calculators.Caprini.mobility_duration_exclusive", "MedCalc.Calculators.Caprini.checklist_contribution", "MedCalc.Calculators.Caprini.thrombophilia_count_scope", "MedCalc.Calculators.Caprini.score_bound_for_counts"]
        support := .sourceVerified
        notes := "Cotejados todos os campos das duas faces da Figura 2 e todas as linhas de orientação das pp. 6–9, incluindo janelas, tempos, exceções, critérios de entrevista e pesos. Os acréscimos de 2013 são identificados pelos autores como sem teste individual nos estudos de validação citados. As provas cobrem aritmética e classificação." },
      { id := "classification-1"
        kind := .classification
        statement := "Faixas apresentadas: 0 muito baixo, 1–2 baixo, 3–4 moderado e ≥5 alto; o resultado não prescreve profilaxia, pois ações dependem da população e do protocolo."
        sources := #[{ sourceId := "reference-2", locator := "General and abdominal-pelvic surgery, recommendations 3.6.1–3.6.7" }, { sourceId := "reference-3", locator := "Protocolo 304, tabelas 2–3, pp. 3–5" }]
        declarations := #["MedCalc.Calculators.Caprini.classify", "MedCalc.Calculators.Caprini.calculate"]
        theorems := #["MedCalc.Calculators.Caprini.app_risk_bands", "MedCalc.Calculators.Caprini.score_never_assigns_prophylaxis"]
        support := .sourceVerified
        notes := "As faixas 0, 1–2, 3–4 e ≥5 constam das recomendações do ACCP para cirurgia geral e abdominopélvica. O contexto de UTI do protocolo institucional tem escopo próprio." },
      { id := "domain-1"
        kind := .domain
        statement := "Cada diagnóstico pulmonar elegível distinto vale 1; cada artroplastia elegível vale 5. A duração não é somada à mesma artroplastia. A folha de pontuação da Figura 2 inclui HIV entre os itens de um ponto."
        sources := #[{ sourceId := "reference-1", locator := "Figura 2, item 10, e instruções clínicas pp. 6–9: pulmão, cirurgia, artroplastia e trombofilia" }]
        declarations := #["MedCalc.Calculators.Caprini.parseInput", "MedCalc.Calculators.Caprini.score"]
        theorems := #["MedCalc.Calculators.Caprini.distinct_lung_diagnosis_adds_one", "MedCalc.Calculators.Caprini.additional_arthroplasty_adds_five", "MedCalc.Calculators.Caprini.indexed_duration_points"]
        support := .sourceVerified
        notes := "Conferidos os exemplos de dois diagnósticos pulmonares (2 pontos) e artroplastias bilaterais (10). O HIV tem interpretações conflitantes no próprio artigo. A atribuição de um ponto uma única vez segue expressamente a Figura 2." }
    ]
    publicDocs := #[
      { toolId := some "caprini-risco-de-tvp"
        method := "Soma de fatores do Caprini RAM 2013, incluindo contagens cumulativas."
        population := "Adultos cirúrgicos. O ACCP descreve as faixas de risco para cirurgia geral e abdominopélvica. Outras especialidades podem ter limiares diferentes."
        variant := "Caprini RAM 2013 com faixas do ACCP para cirurgia geral e abdominopélvica; protocolo local EBSERH imprime 60–74 para 2 pontos."
        calculation := "Idade de 41–60, 61–74 e ≥75 anos acrescenta 1, 2 e 3 pontos. Cada limiar de IMC excedido (>25 e >40) soma 1. Diagnóstico pulmonar +1 por condição elegível e HIV +1 pela Figura 2. Mobilidade restrita <72 h ou ≥72 h soma 1 ou 2. A cirurgia atual soma 1 se <45 min, 2 se >45 min e 3 se a duração real excedeu duas horas. Na artroplastia de quadril ou joelho contam-se cinco pontos por articulação, com a duração já incluída. Cada câncer distinto soma 2. TVP, EP ou TVS em episódios separados e marcadores de trombofilia elegíveis somam 3 cada. TVP e EP simultâneas são um episódio."
        thresholds := "0 muito baixo; 1–2 baixo; 3–4 moderado; ≥5 alto."
        interpretation := "Na população indicada pelo ACCP, a escolha de profilaxia depende do risco de sangramento e da operação. Reavalie se o quadro mudar."
        limitations := "A entrevista identifica diagnósticos, medicamentos, antecedentes familiares e períodos. A fonte não especifica a soma de várias trombofilias adquiridas nem a pontuação de uma operação não artroplástica de exatamente 45 min. Nesses casos, o aplicativo solicita o protocolo institucional. A validação individual dos fatores adicionais de 2013 não foi demonstrada nos estudos citados."
        inputs := #[
          { label := "Idade e IMC", unit := "anos; kg/m²", notes := some "Idade inteira a partir de 18 anos e IMC positivo." },
          { label := "Antecedentes, mobilidade e procedimentos", unit := "sim/não ou categoria" },
          { label := "Diagnósticos pulmonares, artroplastias, câncer, eventos TEV/SVT e marcadores de trombofilia", unit := "contagens", notes := some "Conte eventos distintos e informe separadamente os marcadores hereditários e as trombofilias adquiridas pessoais." }
        ]
        sources := #[
          { id := "accp2012"
            reference := .evidence "reference-2" (some "Gould MK et al. CHEST 2012. Prevention of VTE in nonorthopedic surgical patients.") none
            role := "definition"
            supports := #["thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendações 3.6.1–3.6.7, cirurgia geral e abdominopélvica." },
          { id := "cronin2019"
            reference := .evidence "reference-1" (some "Cronin M, et al. Completion of the Updated Caprini RAM (2013 Version). Clin Appl Thromb Hemost. 2019;25.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PDF original no portal do instrumento. Conferidos os dez itens da Figura 2 (pp. 4–5), todas as linhas de preenchimento por peso (pp. 6–9) e as diferenças com a Figura 1 (p. 3). A p. 2 delimita as faixas por população." },
          { id := "ebserh304"
            reference := .evidence "reference-3" (some "HC-UFMG/Ebserh. Protocolo 304, profilaxia de TEV, 2022.") none
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PDF oficial conferido, páginas 3–5: população institucional de UTI adulta, tabela Padua, faixas Caprini e idade Caprini 60–74. Não representa diretriz nacional." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "Cada item da Figura 2 e das instruções profissionais foi comparado ao formulário e ao cálculo. As diferenças entre as figuras, as ambiguidades das instruções e a variante institucional estão descritas abaixo." }
        discrepancies := #[
          { claim := "HIV na folha de pontuação de 2013."
            observed := "A Figura 2 atribui +1. O texto também inclui HIV entre trombofilias adquiridas. O módulo conta HIV uma única vez, pela Figura 2."
            sources := #["cronin2019"]
            nature := "Diferença dentro da publicação original."
            humanDecision := "A ficha identifica a convenção utilizada. O risco absoluto depende da população." },
          { claim := "Contracepção hormonal, perdas gestacionais e edema."
            observed := "A Figura 2 inclui DIU hormonal e injetáveis. A p. 7 menciona estrogênio e quatro outros medicamentos, que também entram no formulário. A Figura 2 e a p. 7 usam ≥3 abortos espontâneos, a Figura 1 usa >3. Para edema, o app segue o achado atual da p. 6, enquanto a pergunta da Figura 2 abrange o mês."
            sources := #["cronin2019"]
            nature := "Diferenças entre o questionário do paciente e as instruções profissionais."
            humanDecision := "Conferir a versão institucional ao interpretar o resultado." },
          { claim := "Duração de exatamente 45 minutos e múltiplas trombofilias adquiridas."
            observed := "O artigo usa <45 e >45 min. A p. 8 atribui três pontos por marcador genético e cita entidades adquiridas sem definir a soma de múltiplas entidades adquiridas."
            sources := #["cronin2019"]
            nature := "Combinações sem pontuação única explícita na fonte primária."
            humanDecision := "A versão 3 pede o protocolo institucional nessas entradas." },
          { claim := "Faixas etárias são iguais a todos os protocolos brasileiros."
            observed := "Código 61–74; EBSERH 60–74."
            sources := #["ebserh304", "cronin2019"]
            nature := "Diferença de versão institucional já exposta no aplicativo."
            humanDecision := "Preservar a variante nominal e orientar conferência institucional." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.veryLow, .low, .moderate, .high]
  let scoreSchema := countSchema
  { id := calculatorId
    name := "Escore de Caprini"
    category := "thrombosis-bleeding"
    description := "Risco de tromboembolismo venoso em adultos cirúrgicos pelo Caprini RAM 2013"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Cronin M, et al. Clin Appl Thromb Hemost. 2019;25:1076029619838052, Figure 2 and completion instructions. DOI: 10.1177/1076029619838052",
      "Gould MK, et al. Chest. 2012;141(2 Suppl):e227S-e277S, Recommendations 3.6.1–3.6.7. DOI: 10.1378/chest.11-2297",
      "EBSERH HC-UFMG. Protocolo 304 de profilaxia de TEV na UTI do adulto, 2022, Tabela 2."
    ]
    inputSchemaJson := Schema.object (#[
      ("ageYears", .obj #[ ("type", .str "integer"), ("minimum", Value.ofNat 18) ]),
      ("bmi", .obj #[ ("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0) ]),
      ("hivInfection", Schema.boolean), ("lungDiagnosisCount", countSchema), ("arthroplastyCount", countSchema),
      ("indexProcedure", Schema.stringEnum #["none", "under45", "over45", "over120", "jointReplacement"]),
      ("mobility", Schema.stringEnum #["unrestricted", "under72", "atLeast72"]),
      ("malignancyEpisodeCount", countSchema), ("vteEventCount", countSchema),
      ("familyHistoryVte", Schema.boolean), ("geneticThrombophiliaCount", countSchema),
      ("acquiredThrombophiliaCount", .obj #[ ("type", .str "integer"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat 1) ])
    ] ++ onePoint.schemaFields ++ twoPoint.schemaFields ++ fivePoint.schemaFields)
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("riskBand", Schema.stringEnum (bands.map RiskBand.key))
    ] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Caprini
