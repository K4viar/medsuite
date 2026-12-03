module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.VancomycinAdjustment

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

attribute [local simp] okEnvelope_getBool_ok errorEnvelope_getBool_ok

def calculatorId := "ajuste-posologico-da-vancomicina"
def clinicalVersion := "2.1.0"

def targetMin : Nat := 400
def targetMax : Nat := 600
def cautionDose : Nat := 4000

private def ageRange := NumberRange.fromNats 18 120
private def currentAucRange := NumberRange.fromNats 100 1500
private def targetRange := NumberRange.fromNats targetMin targetMax

inductive Context where
  | seriousMrsa | localProtocol
  deriving DecidableEq

structure Input where
  currentDailyDose : JsonNum
  currentAuc : JsonNum
  currentAucPositive : 0 < (ExactRat.ofJsonNum currentAuc).num
  targetAuc : JsonNum
  context : Context
  assumesMicOne : Bool
  hasReliableAuc : Bool
  hasStablePharmacokinetics : Bool
  isPregnant : Bool
  isReceivingKidneyReplacementTherapy : Bool

private def Context.parse : String → Option Context
  | "serious-mrsa" => some .seriousMrsa
  | "other-mrsa-local-protocol" => some .localProtocol
  | _ => none

private def Context.code : Context → String
  | .seriousMrsa => "serious-mrsa"
  | .localProtocol => "other-mrsa-local-protocol"

private theorem context_parse_iff (code : String) (context : Context) :
    Context.parse code = some context ↔ code = context.code := by
  by_cases a : code = "serious-mrsa" <;> by_cases b : code = "other-mrsa-local-protocol" <;>
    cases context <;> simp_all [Context.parse, Context.code]

def parseInput (json : Value) : Option Input := do
  let _ ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let dailyDose ← json.getNum? "currentDailyDoseMg"
  let dose := ExactRat.ofJsonNum dailyDose
  if (.ofNat 0 : ExactRat).lt dose && dose.le (.ofNat 10000) then
    let currentAuc ← currentAucRange.read json "currentAuc24"
    let targetAuc ← targetRange.read json "targetAuc24"
    let context ← (json.getStr? "infectionScope").bind Context.parse
    let mic ← json.getBool? "acceptsMicOneMgLAssumption"
    let reliable ← json.getBool? "hasReliableCurrentAuc"
    let stable ← json.getBool? "hasStablePharmacokinetics"
    let pregnant ← json.getBool? "isPregnant"
    let replacement ← json.getBool? "isReceivingKidneyReplacementTherapy"
    if positive : 0 < (ExactRat.ofJsonNum currentAuc).num then
      return ⟨dailyDose, currentAuc, positive, targetAuc, context, mic, reliable, stable, pregnant, replacement⟩
    else none
  else none

set_option maxHeartbeats 800000 in
private theorem parse_matches_projection_inputs (json : Value) (input : Input) :
    parseInput json = some input ↔
      (((NumberRange.fromNats 18 120).read json "ageYears").bind JsonNum.toInt?).isSome = true ∧
      json.getNum? "currentDailyDoseMg" = some input.currentDailyDose ∧
      (ExactRat.ofNat 0).ltProp (.ofJsonNum input.currentDailyDose) ∧
      (ExactRat.ofJsonNum input.currentDailyDose).leProp (.ofNat 10000) ∧
      (NumberRange.fromNats 100 1500).read json "currentAuc24" = some input.currentAuc ∧
      (NumberRange.fromNats 400 600).read json "targetAuc24" = some input.targetAuc ∧
      json.getStr? "infectionScope" = some input.context.code ∧
      json.getBool? "acceptsMicOneMgLAssumption" = some input.assumesMicOne ∧
      json.getBool? "hasReliableCurrentAuc" = some input.hasReliableAuc ∧
      json.getBool? "hasStablePharmacokinetics" = some input.hasStablePharmacokinetics ∧
      json.getBool? "isPregnant" = some input.isPregnant ∧
      json.getBool? "isReceivingKidneyReplacementTherapy" = some input.isReceivingKidneyReplacementTherapy := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff, Option.isSome_iff_exists, ageRange, currentAucRange, targetRange, targetMin, targetMax,
    context_parse_iff, ExactRat.lt_iff_ltProp, ExactRat.le_iff_leProp,
    and_assoc, and_left_comm, and_comm]
  grind

def scopeError (input : Input) : Option String :=
  if !input.assumesMicOne then some
    "O alvo 400-600 deste modo pressupõe MIC de 1 mg/L; use o protocolo de microbiologia/infectologia quando isso não se aplica."
  else if !input.hasReliableAuc then some
    "É necessária AUC24 confiável e vinculada ao regime atual; vale isolado ou AUC presumida não bastam."
  else if !input.hasStablePharmacokinetics then some
    "A projeção proporcional pressupõe depuração estável; use modelagem farmacocinética e monitoramento mais frequente."
  else if input.isPregnant then some
    "Gestação está fora do escopo desta projeção; use protocolo obstétrico e farmácia clínica."
  else if input.isReceivingKidneyReplacementTherapy then some
    "Diálise e CRRT exigem modelo específico da modalidade, fluxo e momento da dose."
  else none

theorem applicable_requires_confirmations_and_exclusions (input : Input) :
    scopeError input = none ↔ input.assumesMicOne = true ∧ input.hasReliableAuc = true ∧
      input.hasStablePharmacokinetics = true ∧ input.isPregnant = false ∧
      input.isReceivingKidneyReplacementTherapy = false := by
  cases input with
  | mk dose auc _ target context mic reliable stable pregnant replacement =>
    cases mic <;> cases reliable <;> cases stable <;> cases pregnant <;> cases replacement <;>
      simp [scopeError]

inductive ExposureBand where
  | below | within | above
  deriving DecidableEq

def classify (auc : ExactRat) : ExposureBand :=
  if auc.lt (ExactRat.ofNat targetMin) then .below
  else if (ExactRat.ofNat targetMax).lt auc then .above
  else .within

theorem exposure_bounds_inclusive (auc : ExactRat) :
    (classify auc = .below ↔ auc.ltProp (ExactRat.ofNat targetMin)) ∧
    (classify auc = .above ↔ ¬auc.ltProp (ExactRat.ofNat targetMin) ∧ (ExactRat.ofNat targetMax).ltProp auc) ∧
    (classify auc = .within ↔ ¬auc.ltProp (ExactRat.ofNat targetMin) ∧ ¬(ExactRat.ofNat targetMax).ltProp auc) := by
  by_cases lower : auc.lt (ExactRat.ofNat targetMin) = true <;>
    by_cases upper : (ExactRat.ofNat targetMax).lt auc = true <;>
    simp [classify, lower, upper, ← ExactRat.lt_iff_ltProp]

theorem reference_range_is_closed (auc : ExactRat) :
    classify auc = .within ↔
      (ExactRat.ofNat targetMin).leProp auc ∧ auc.leProp (ExactRat.ofNat targetMax) := by
  simpa only [ExactRat.ltProp, ExactRat.leProp, Int.not_lt] using (exposure_bounds_inclusive auc).2.2

private def ExposureBand.key : ExposureBand → String
  | .below => "below-target"
  | .within => "in-target"
  | .above => "above-target"

private def ExposureBand.tone : ExposureBand → Tone
  | .below => .warning
  | .within => .success
  | .above => .danger

private def ExposureBand.severity : ExposureBand → Severity
  | .below => .moderate
  | .within => .none
  | .above => .high

private def ExposureBand.label : ExposureBand → String
  | .below => "abaixo da faixa"
  | .within => "na faixa"
  | .above => "acima da faixa"

def exposureRatio (target current : ExactRat) (positive : 0 < current.num) : ExactRat :=
  ⟨target.num * (current.den : Int), target.den * current.num.natAbs,
    Nat.mul_pos target.denPos (Int.natAbs_pos.mpr (Int.ne_of_gt positive))⟩

def projectDailyDose (dailyDose target current : ExactRat) (positive : 0 < current.num) : ExactRat :=
  dailyDose.mul (exposureRatio target current positive)

theorem projection_preserves_dose_exposure_proportion (dose target current : ExactRat)
    (positive : 0 < current.num) :
    ((projectDailyDose dose target current positive).mul current).eqVal (dose.mul target) := by
  have h : (current.num.natAbs : Int) = current.num := by omega
  simp [projectDailyDose, exposureRatio, ExactRat.eqVal, ExactRat.mul, h,
    Int.mul_comm, Int.mul_left_comm, Int.mul_assoc]

theorem projection_is_monotone (dose current lower upper : ExactRat)
    (positive : 0 < current.num) (doseNonnegative : 0 ≤ dose.num)
    (ordered : lower.leProp upper) :
    (projectDailyDose dose lower current positive).leProp (projectDailyDose dose upper current positive) := by
  have cross := Int.mul_le_mul_of_nonneg_right ordered
    (Int.mul_nonneg (Int.mul_nonneg doseNonnegative (Int.natCast_nonneg current.den))
      (Int.mul_nonneg (Int.natCast_nonneg dose.den) (Int.natCast_nonneg current.num.natAbs)))
  simpa [ExactRat.leProp, projectDailyDose, exposureRatio, ExactRat.mul,
    Int.natCast_mul, Int.mul_assoc, Int.mul_comm, Int.mul_left_comm] using cross

theorem projection_preserves_current_dose_and_bounds (dose current target : ExactRat)
    (positive : 0 < current.num) (doseNonnegative : 0 ≤ dose.num)
    (targetInRange : classify target = .within) :
    (projectDailyDose dose (.ofNat 400) current positive).leProp (projectDailyDose dose target current positive) ∧
    (projectDailyDose dose target current positive).leProp (projectDailyDose dose (.ofNat 600) current positive) ∧
    (projectDailyDose dose current current positive).eqVal dose := by
  have ⟨lower, upper⟩ := (reference_range_is_closed target).mp targetInRange
  refine ⟨projection_is_monotone dose current _ _ positive doseNonnegative lower,
    projection_is_monotone dose current _ _ positive doseNonnegative upper, ?_⟩
  have magnitude : (current.num.natAbs : Int) = current.num := by omega
  simp [projectDailyDose, exposureRatio, ExactRat.mul, ExactRat.eqVal, magnitude,
    Int.natCast_mul, Int.mul_comm, Int.mul_left_comm]

private def highDoseMessage :=
  "A dose atual ou a projeção excede 4 g/dia, faixa para a qual o protocolo da SES-MT exige cautela reforçada. Não aplique o novo regime sem modelagem e validação especializada."

def needsHighDoseCaution (dailyDose rawProjectedDose : ExactRat) : Bool :=
  let limit := ExactRat.ofNat cautionDose
  limit.lt dailyDose || limit.lt rawProjectedDose

theorem high_dose_caution_uses_unrounded_projection (dailyDose projection : ExactRat) :
    needsHighDoseCaution dailyDose projection = true ↔
      (.ofNat cautionDose : ExactRat).ltProp dailyDose ∨ (.ofNat cautionDose : ExactRat).ltProp projection := by
  simp [needsHighDoseCaution, ExactRat.lt_iff_ltProp]

def calculate (input : Input) : SimpleClinicalResult :=
  let dose := ExactRat.ofJsonNum input.currentDailyDose
  let current := ExactRat.ofJsonNum input.currentAuc
  let target := ExactRat.ofJsonNum input.targetAuc
  let band := classify current
  let rawProjection := projectDailyDose dose target current input.currentAucPositive
  let projection := rawProjection.roundToJsonNum 0
  let lower := (projectDailyDose dose (.ofNat targetMin) current input.currentAucPositive).roundToJsonNum 0
  let upper := (projectDailyDose dose (.ofNat targetMax) current input.currentAucPositive).roundToJsonNum 0
  let change := (exposureRatio target current input.currentAucPositive).sub (.ofNat 1)
  let percent := (change.mul (.ofNat 100)).roundToJsonNum 1
  let percentText := (if percent.neg || percent.mantissa == 0 then "" else "+") ++ formatInputNumber percent
  let targetText := formatInputNumber input.targetAuc
  let doseWarnings : Array ClinicalWarning := if needsHighDoseCaution dose rawProjection then #[
    { level := .danger
      message := highDoseMessage }
  ] else #[]
  let localWarnings : Array ClinicalWarning := if input.context == .localProtocol then #[
    { level := .caution
      message := "Divergência de escopo: o consenso internacional concentra a meta em MRSA grave; alguns protocolos brasileiros a estendem a outros casos de MRSA. Siga o protocolo institucional responsável." }
  ] else #[]
  { title := "Projeção proporcional de vancomicina por AUC"
    value := .num projection
    unit := some "mg/dia"
    tone := band.tone
    metrics := some #[
      { label := "AUC atual", value := .num input.currentAuc, unit := some "mg·h/L" },
      { label := "Faixa de referência", value := .str s!"{targetMin}-{targetMax}", unit := some "mg·h/L" },
      { label := "Mudança estimada", value := .str percentText, unit := some "%" }
    ]
    breakdown := some #[
      { label := "Dose atual", value := .num input.currentDailyDose, unit := some "mg/dia" },
      { label := s!"Dose para AUC {targetMin}", value := .num lower, unit := some "mg/dia" },
      { label := s!"Dose para AUC {targetText}", value := .num projection, unit := some "mg/dia" },
      { label := s!"Dose para AUC {targetMax}", value := .num upper, unit := some "mg/dia" }
    ]
    interpretation := {
      severity := band.severity
      summary := s!"AUC atual {band.label}; projeção proporcional para AUC {targetText}: {formatInputNumber projection} mg/dia."
      recommendationLevel := .notApplicable
      recommendations := #[
        "Trate o valor como projeção, não como prescrição: escolha dose, intervalo e duração de infusão com software farmacocinético ou farmácia clínica.",
        "Repita o monitoramento por AUC após a alteração e sempre que função renal, hemodinâmica ou regime mudarem.",
        "A meta internacional 400-600 mg·h/L pressupõe MIC por microdiluição de 1 mg/L e foi validada principalmente em MRSA grave."
      ]
      warnings := doseWarnings ++ localWarnings ++ #[
        { level := .caution
          message := "O protocolo da SES-MT orienta calcular e revisar o novo regime com ferramenta farmacocinética que considere dose, intervalo, infusão e níveis; esta projeção isolada não substitui esse processo." },
        { level := .danger
          message := "Não use em farmacocinética instável, terapia renal substitutiva, gestação ou pediatria. Vale isolado não é implementado." }
      ] }
    extraFields := #[
      ("currentExposureBand", .str band.key),
      ("estimatedTargetDailyDoseMg", .num projection),
      ("lowerDailyDoseForAuc400Mg", .num lower),
      ("upperDailyDoseForAuc600Mg", .num upper),
      ("percentChange", .num percent)
    ] }

theorem exposure_band_does_not_recommend_a_dose (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by simp [calculate]

set_option maxHeartbeats 1000000 in
theorem encoded_projection_matches_exact_rounding (input : Input) :
    let dose := ExactRat.ofJsonNum input.currentDailyDose
    let current := ExactRat.ofJsonNum input.currentAuc
    let target := ExactRat.ofJsonNum input.targetAuc
    let result := (calculate input).toJson
    let projection (auc : ExactRat) := (projectDailyDose dose auc current input.currentAucPositive).roundToJsonNum 0
    result.getNum? "estimatedTargetDailyDoseMg" = some (projection target) ∧
    result.getNum? "lowerDailyDoseForAuc400Mg" = some (projection (.ofNat 400)) ∧
    result.getNum? "upperDailyDoseForAuc600Mg" = some (projection (.ofNat 600)) ∧
    result.getNum? "percentChange" = some
      ((((exposureRatio target current input.currentAucPositive).sub (.ofNat 1)).mul (.ofNat 100)).roundToJsonNum 1) := by
  exact ⟨rfl, rfl, rfl, rfl⟩

set_option maxRecDepth 4096 in
private theorem published_high_dose_warning_iff_exact_dose_above_4000 (input : Input) :
    let dose := ExactRat.ofJsonNum input.currentDailyDose
    let projected := projectDailyDose dose (.ofJsonNum input.targetAuc) (.ofJsonNum input.currentAuc)
      input.currentAucPositive
    (calculate input).interpretation.warnings.any (fun warning => warning.message == highDoseMessage) = true ↔
      (ExactRat.ofNat 4000).ltProp dose ∨ (ExactRat.ofNat 4000).ltProp projected := by
  dsimp only
  change _ ↔ (ExactRat.ofNat cautionDose).ltProp _ ∨ (ExactRat.ofNat cautionDose).ltProp _
  rw [← high_dose_caution_uses_unrounded_projection]
  cases scope : input.context <;>
    by_cases high : needsHighDoseCaution (.ofJsonNum input.currentDailyDose)
      (projectDailyDose (.ofJsonNum input.currentDailyDose) (.ofJsonNum input.targetAuc)
        (.ofJsonNum input.currentAuc) input.currentAucPositive) = true <;>
    simp [calculate, scope, high] <;> decide

def verification : VerificationReport :=
  { status := .domainVerified
    provenProperties := #[
      "explicit_mic_reliable_auc_stable_pk_and_pregnancy_and_krt_gates",
      "inclusive_exposure_band_at_400_and_600",
      "4g_caution_uses_unrounded_projection_and_current_dose",
      "exact_projection_times_current_auc_equals_current_dose_times_target_auc",
      "projection_does_not_recommend_a_regimen",
      "accepted_input_and_published_exact_projection_bounds_and_rounding"
    ]
    unverifiedScope := #[
      "The caller establishes a reliable AUC24 already linked to the current regimen, stable pharmacokinetics, and the MRSA/local protocol scope. This does not calculate AUC from concentrations or select a regimen.",
      "The 1 mg/L MIC assumption comes from the 2020 international consensus. SES-MT has broader eligibility, prints mg/mL in its exclusion text, and narrows the AUC target to 400–500 in renal compromise. The app keeps the international unit and 400–600 range, leaving local target selection to the caller and retaining SES-MT caution above 4 g/day.",
      "Proportional dose, the 4 g threshold and displayed rounding use exact decimal arithmetic. The proofs exclude source transcription, clinical judgment and cohort calibration. The formula assumes stable clearance and cannot establish dose safety or predict peaks, troughs, or treatment response."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe adulto, dose e AUC atuais, alvo 400-600 e todos os limites de aplicabilidade."
  | some input => match scopeError input with
    | some reason => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason
    | none => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

theorem evaluate_success_iff_valid_projection_input (json : Value) :
    (evaluateJson json).getBool? "ok" = some true ↔
      ∃ input : Input, parseInput json = some input ∧
        input.assumesMicOne = true ∧ input.hasReliableAuc = true ∧
        input.hasStablePharmacokinetics = true ∧ input.isPregnant = false ∧
        input.isReceivingKidneyReplacementTherapy = false := by
  simp only [← applicable_requires_confirmations_and_exclusions]
  cases parsed : parseInput json with
  | none => simp [evaluateJson, parsed, Value.getBool?, Value.getField?, errorEnvelope]
  | some input =>
    cases scope : scopeError input <;>
      simp [evaluateJson, parsed, scope, Value.getBool?, Value.getField?, okEnvelope, errorEnvelope]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Rybak MJ, et al. Am J Health Syst Pharm. 2020;77(11):835–864. https://pubmed.ncbi.nlm.nih.gov/32191793/"
        url := "https://pubmed.ncbi.nlm.nih.gov/32191793/"
        version := "2020" },
      { id := "ref-2"
        citation := "Sanford Guide. Vanco AUC24 Explained. https://www.sanfordguide.com/vanco-auc24-explained/"
        url := "https://www.sanfordguide.com/vanco-auc24-explained/"
        version := "Vanco AUC24 Explained, consultado em 2026-11-21" },
      { id := "ref-3"
        citation := "SES-MT. Monitoramento terapêutico da vancomicina, seções 3, 7 e 8.2. https://www.saude.mt.gov.br/storage/files/8lMuuma1rlODS0kyXgWuAhBnhm6Z6xSL4j4rezuP.pdf"
        url := "https://www.saude.mt.gov.br/storage/files/8lMuuma1rlODS0kyXgWuAhBnhm6Z6xSL4j4rezuP.pdf"
        version := "Protocolo SES-MT sem ano explícito de edição, consultado em 2026-11-21, seção 8.2" },
      { id := "idsa-summary"
        citation := "ASHP/IDSA/PIDS/SIDP. Revised Consensus Guideline for Therapeutic Monitoring of Vancomycin for Serious MRSA Infections. IDSA executive summary."
        url := "https://www.idsociety.org/practice-guideline/vancomycin/"
        version := "2020 consensus guideline" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Projeção proporcional de vancomicina por AUC. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/ajuste-posologico-da-vancomicina.md", sha256 := "e2f115d1212e7688333b4a27966792eade96ee8cc75555da1527c8a36e24d679" } }
    ]
    claims := #[
      { id := "proportional-projection"
        kind := .formula
        statement := "A projeção de dose diária usa dose atual × AUC alvo/AUC atual, baseada em proporcionalidade sob a mesma depuração."
        sources := #[{ sourceId := "ref-2", locator := "Dose Adjustment Using AUC24, parágrafo sobre proporcionalidade à dose diária" }]
        declarations := #["MedCalc.Calculators.VancomycinAdjustment.projectDailyDose", "MedCalc.Calculators.VancomycinAdjustment.calculate"]
        theorems := #[
          "MedCalc.Calculators.VancomycinAdjustment.projection_preserves_dose_exposure_proportion",
          "MedCalc.Calculators.VancomycinAdjustment.projection_is_monotone",
          "MedCalc.Calculators.VancomycinAdjustment.projection_preserves_current_dose_and_bounds",
          "MedCalc.Calculators.VancomycinAdjustment.encoded_projection_matches_exact_rounding"
        ]
        support := .sourceVerified
        notes := "Relação de proporcionalidade lida na página Sanford em 2026-11-21; a expressão é uma consequência algébrica dessa relação. A projeção não escolhe intervalo, dose individual ou duração de infusão." },
      { id := "consensus-target"
        kind := .classification
        statement := "O consenso de 2020 recomenda AUC/MIC 400–600 para infecções graves por MRSA, assumindo MIC de 1 mg/L por microdiluição; o produto usa o intervalo fechado 400–600."
        sources := #[{ sourceId := "idsa-summary", locator := "Abstract e Executive Summary, target AUC and MIC assumption" }]
        declarations := #["MedCalc.Calculators.VancomycinAdjustment.targetMin", "MedCalc.Calculators.VancomycinAdjustment.targetMax", "MedCalc.Calculators.VancomycinAdjustment.classify"]
        theorems := #["MedCalc.Calculators.VancomycinAdjustment.exposure_bounds_inclusive", "MedCalc.Calculators.VancomycinAdjustment.reference_range_is_closed"]
        support := .sourceVerified
        notes := "Alvo, população e pressuposto de MIC conferidos na publicação oficial IDSA em 2026-11-21. Não confirma extensão a outras infecções nem a validade da AUC fornecida pelo usuário." },
      { id := "projection-domain"
        kind := .domain
        statement := "A interface exige adulto, AUC confiável vinculada ao regime atual, estabilidade farmacocinética, MIC/contexto confirmados e ausência de gestação ou terapia renal substitutiva."
        sources := #[{ sourceId := "documentation-1", locator := "Required public-path confirmations" }]
        declarations := #["MedCalc.Calculators.VancomycinAdjustment.parseInput", "MedCalc.Calculators.VancomycinAdjustment.scopeError"]
        theorems := #[
          "MedCalc.Calculators.VancomycinAdjustment.applicable_requires_confirmations_and_exclusions",
          "MedCalc.Calculators.VancomycinAdjustment.parse_matches_projection_inputs",
          "MedCalc.Calculators.VancomycinAdjustment.context_parse_iff",
          "MedCalc.Calculators.VancomycinAdjustment.evaluate_success_iff_valid_projection_input"
        ]
        support := .projectDecision
        notes := "Restrições conservadoras desta projeção. Não afirmar que o consenso exclui todas essas populações de monitorização de vancomicina em geral." },
      { id := "local-protocol-caution"
        kind := .recommendation
        statement := "O protocolo SES-MT alerta acima de 4 g/dia e exige modelagem de regime/monitorização; a projeção proporcional não reproduz todo seu fluxo."
        sources := #[{ sourceId := "ref-3", locator := "Seção 7, estimativa da AUC e monitorização; seção 8.2, Doses recomendadas, segundo item de manutenção" }]
        declarations := #["MedCalc.Calculators.VancomycinAdjustment.cautionDose", "MedCalc.Calculators.VancomycinAdjustment.needsHighDoseCaution", "MedCalc.Calculators.VancomycinAdjustment.calculate"]
        theorems := #[
          "MedCalc.Calculators.VancomycinAdjustment.high_dose_caution_uses_unrounded_projection",
          "MedCalc.Calculators.VancomycinAdjustment.exposure_band_does_not_recommend_a_dose",
          "MedCalc.Calculators.VancomycinAdjustment.published_high_dose_warning_iff_exact_dose_above_4000"
        ]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: O protocolo qualifica como cautela doses diárias acima de quatro gramas. A projeção não prescreve o intervalo de administração nem substitui a revisão farmacocinética dos níveis." }
    ]
    publicDocs := #[
      { toolId := some "ajuste-posologico-da-vancomicina"
        method := "Projeção proporcional de uma nova dose diária total a partir da dose atual e de uma AUC24 atual confiável, usando um AUC24-alvo informado dentro da faixa permitida."
        population := "Adultos de 18 a 120 anos. O formulário aceita MRSA grave/invasiva ou outro contexto de MRSA explicitamente coberto por protocolo local. Exige assumir MIC 1 mg/L para a faixa 400–600, AUC atual obtida por método farmacocinético confiável, farmacocinética estável, ausência de gestação e ausência de diálise/terapia renal substitutiva."
        variant := "Uma única projeção proporcional de dose diária total com alvo absoluto de AUC24 400–600 sob assunção de MIC 1 mg/L. A referência internacional de exposição não equivale a validação clínica do algoritmo simplificado de ajuste."
        calculation := "Dose diária projetada = dose diária atual × AUC24 alvo / AUC24 atual. O painel calcula também as doses diárias proporcionais correspondentes a AUC24 400 e 600 e a mudança percentual em relação à dose atual. As doses são arredondadas ao mg inteiro; a mudança percentual, a uma casa decimal. Não existe modo inverso de exposição neste destino."
        thresholds := "O schema aceita dose atual >0 até 10.000 mg/dia, AUC24 atual 100–1.500 mg·h/L e AUC24 alvo 400–600 mg·h/L. A exposição atual é classificada como abaixo de 400, entre 400 e 600 inclusive, ou acima de 600. Dose atual ou projeção bruta >4.000 mg/dia gera alerta de cautela; não há bloqueio de 8.000 mg/dia nem aviso por mudança percentual de 50%."
        interpretation := "Projeção aritmética para revisão clínica/farmacocinética. Não escolhe dose individual, intervalo, duração de infusão ou apresentação e não garante que a AUC futura seguirá exatamente a proporcionalidade."
        limitations := "Não é modelo populacional/Bayesiano e não calcula AUC a partir de concentrações. O consenso de 2020 sustenta a faixa 400–600 para MRSA grave/invasiva assumindo MIC 1 mg/L; a opção “outro MRSA coberto por protocolo local” é explicitamente apresentada como divergência de escopo. A função renal, hemodinâmica e o regime podem mudar após o ajuste e exigem nova monitorização."
        inputs := #[
          { label := "Idade", unit := "anos inteiros" },
          { label := "Dose diária atual", unit := "mg/dia" },
          { label := "AUC24 atual", unit := "mg·h/L", notes := some "Deve ter sido obtida por método apropriado; o aplicativo não a calcula a partir de um vale isolado" },
          { label := "AUC24 alvo", unit := "mg·h/L" },
          { label := "Contexto da infecção", unit := "MRSA grave/invasiva ou outro MRSA coberto por protocolo local" },
          { label := "Assunção de MIC 1 mg/L", unit := "Sim/Não explícito" },
          { label := "AUC atual confiável para o regime atual", unit := "Sim/Não explícito" },
          { label := "Farmacocinética estável desde a AUC atual", unit := "Sim/Não explícito" },
          { label := "Gestação", unit := "Sim/Não explícito" },
          { label := "Diálise ou terapia renal substitutiva", unit := "Sim/Não explícito" }
        ]
        sources := #[
          { id := "vancomycin2020"
            reference := .evidence "idsa-summary" (some "Rybak MJ, et al. Therapeutic monitoring of vancomycin for serious methicillin-resistant Staphylococcus aureus infections: revised consensus guideline. Am J Health Syst Pharm. 2020;77:835–864. DOI:10.1093/ajhp/zxaa036.") none
            role := "context"
            supports := #["population", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo executivo oficial conferido: alvo, MIC e população. Não é evidência de validação direta desta regra proporcional." },
          { id := "sanfordAuc"
            reference := .evidence "ref-2" (some "Sanford Guide. Vanco AUC24 Explained.") none
            role := "context"
            supports := #["method", "calculation", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Página técnica conferida: AUC24 é proporcional à dose diária total para ajustes subsequentes, mas o fluxo completo também usa dose, intervalo, infusão e concentrações." },
          { id := "sesMtVanco"
            reference := .evidence "ref-3" (some "Secretaria de Estado de Saúde de Mato Grosso. Monitoramento terapêutico da vancomicina.") none
            role := "context"
            supports := #["thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Trechos pertinentes conferidos: alvo AUC 400–600 e cautela para doses de manutenção acima de 4 g/dia. É protocolo institucional, não estudo de validação deste cálculo." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Faixa-alvo, assunção de MIC e população internacional foram confrontadas ao consenso; a proporcionalidade da dose diária foi conferida no Sanford Guide. Os gates e o alerta >4 g/dia foram confrontados ao código e ao protocolo local. A projeção continua sem validação clínica independente desta interface." }
        discrepancies := #[
          { claim := "Validação clínica do ajuste proporcional e dos limites de saída pelo consenso."
            observed := "A implementação aplica uma regra linear à AUC confiável do regime atual, aceita até 10.000 mg/dia no schema e alerta quando a dose atual ou a projeção bruta ultrapassam 4 g/dia."
            sources := #["vancomycin2020", "sanfordAuc", "sesMtVanco"]
            nature := "O consenso sustenta monitorização/objetivo em contexto específico, e o Sanford descreve proporcionalidade para ajustes, mas nenhuma dessas fontes certifica esta interface simplificada nem todos os guardrails do schema."
            humanDecision := "Revisar a projeção, a AUC de origem, o regime e a monitorização individual antes de qualquer mudança terapêutica." },
          { claim := "A opção “outro MRSA coberto por protocolo local” tem o mesmo suporte do consenso internacional para MRSA grave/invasiva."
            observed := "O código permite esse contexto e exibe um alerta explícito de divergência de escopo; não o trata silenciosamente como equivalente ao consenso."
            sources := #["vancomycin2020", "sesMtVanco"]
            nature := "Escopo institucional mais amplo que o núcleo da evidência internacional usada para a meta."
            humanDecision := "Confirmar o protocolo institucional responsável e a indicação antes de usar a projeção fora do escopo internacional principal." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  let projectionSchema := (NumberRange.fromNats 0 60000).schema true
  { id := calculatorId
    name := "Ajuste posológico da vancomicina"
    category := "renal-electrolytes-acid-base"
    description := "Projeção proporcional adulta por AUC24 confiável, com escopo e validação farmacocinética explícitos"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Rybak MJ, et al. Am J Health Syst Pharm. 2020;77(11):835–864. https://pubmed.ncbi.nlm.nih.gov/32191793/",
      "Sanford Guide. Vanco AUC24 Explained. https://www.sanfordguide.com/vanco-auc24-explained/",
      "SES-MT. Monitoramento terapêutico da vancomicina, seções 3, 7 e 8.2. https://www.saude.mt.gov.br/storage/files/8lMuuma1rlODS0kyXgWuAhBnhm6Z6xSL4j4rezuP.pdf",
      "ASHP/IDSA/PIDS/SIDP. Revised Consensus Guideline for Therapeutic Monitoring of Vancomycin for Serious MRSA Infections. IDSA executive summary."
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true),
      ("currentDailyDoseMg", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0),
        ("maximum", Value.ofNat 10000)]),
      ("currentAuc24", currentAucRange.schema),
      ("targetAuc24", targetRange.schema),
      ("infectionScope", Schema.stringEnum #["serious-mrsa", "other-mrsa-local-protocol"]),
      ("acceptsMicOneMgLAssumption", Schema.boolean),
      ("hasReliableCurrentAuc", Schema.boolean),
      ("hasStablePharmacokinetics", Schema.boolean),
      ("isPregnant", Schema.boolean),
      ("isReceivingKidneyReplacementTherapy", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("currentExposureBand", Schema.stringEnum (#[ExposureBand.below, .within, .above].map ExposureBand.key)),
      ("estimatedTargetDailyDoseMg", projectionSchema),
      ("lowerDailyDoseForAuc400Mg", projectionSchema),
      ("upperDailyDoseForAuc600Mg", projectionSchema),
      ("percentChange", Schema.number)
    ] projectionSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.VancomycinAdjustment
