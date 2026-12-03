module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.PneumoniaDisposition

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "pneumonia-disposition"
def clinicalVersion := "1.1.0"

inductive Sex where
  | male | female

inductive BunUnit where
  | bunMgDl | ureaMgDl | ureaMmolL

structure Bun where
  value : JsonNum
  unit : BunUnit

inductive OxygenUnit where
  | pao2 | spo2

structure Oxygenation where
  value : JsonNum
  unit : OxygenUnit

structure Input where
  ageYears : Nat
  sex : Sex
  nursingHomeResident : Bool
  neoplasticDisease : Bool
  liverDisease : Bool
  congestiveHeartFailure : Bool
  cerebrovascularDisease : Bool
  renalDisease : Bool
  alteredMentalStatus : Bool
  respiratoryRate : JsonNum
  systolicBloodPressure : JsonNum
  temperatureC : JsonNum
  pulse : JsonNum
  arterialPh : JsonNum
  bun : Bun
  sodium : JsonNum
  glucose : JsonNum
  hematocrit : JsonNum
  oxygenation : Oxygenation
  pleuralEffusion : Bool

private def ageRange := NumberRange.fromNats 18 130
private def respiratoryRange := NumberRange.fromNats 4 80
private def pressureRange := NumberRange.fromNats 40 300
private def temperatureRange := NumberRange.fromNats 25 45
private def pulseRange := NumberRange.fromNats 20 250
private def arterialPhRange : NumberRange := ⟨JsonNum.ofScaled 65 1, JsonNum.ofNat 8⟩
private def bunRange := NumberRange.fromNats 0 300
private def sodiumRange := NumberRange.fromNats 90 180
private def glucoseRange := NumberRange.fromNats 0 1000
private def hematocritRange := NumberRange.fromNats 5 70
private def pao2Range := NumberRange.fromNats 0 700
private def spo2Range := NumberRange.fromNats 0 100

private def parseBun (json : Value) : Option Bun := do
  let value ← bunRange.read json "value"
  let unit ← match json.getStr? "unit" with
    | some "bun-mg-dl" => some BunUnit.bunMgDl
    | some "urea-mg-dl" => some BunUnit.ureaMgDl
    | some "urea-mmol-l" => some BunUnit.ureaMmolL
    | _ => none
  return ⟨value, unit⟩

private def parseOxygenation (json : Value) : Option Oxygenation := do
  match json.getStr? "unit" with
  | some "pao2-mm-hg" => return ⟨← pao2Range.read json "value", .pao2⟩
  | some "spo2-percent" => return ⟨← spo2Range.read json "value", .spo2⟩
  | _ => none

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let sex ← match json.getStr? "sex" with
    | some "male" => some Sex.male
    | some "female" => some Sex.female
    | _ => none
  return {
    ageYears := age.toNat
    sex
    nursingHomeResident := ← json.getBool? "nursingHomeResident"
    neoplasticDisease := ← json.getBool? "neoplasticDisease"
    liverDisease := ← json.getBool? "liverDisease"
    congestiveHeartFailure := ← json.getBool? "congestiveHeartFailure"
    cerebrovascularDisease := ← json.getBool? "cerebrovascularDisease"
    renalDisease := ← json.getBool? "renalDisease"
    alteredMentalStatus := ← json.getBool? "alteredMentalStatus"
    respiratoryRate := ← respiratoryRange.read json "respiratoryRate"
    systolicBloodPressure := ← pressureRange.read json "systolicBloodPressure"
    temperatureC := ← temperatureRange.read json "temperatureC"
    pulse := ← pulseRange.read json "pulse"
    arterialPh := ← arterialPhRange.read json "arterialPh"
    bun := ← (json.getField? "bun").bind parseBun
    sodium := ← sodiumRange.read json "sodium"
    glucose := ← glucoseRange.read json "glucose"
    hematocrit := ← hematocritRange.read json "hematocrit"
    oxygenation := ← (json.getField? "oxygenation").bind parseOxygenation
    pleuralEffusion := ← json.getBool? "pleuralEffusion" }

def bunMgDl (bun : Bun) : Float :=
  let value := bun.value.toFloat
  match bun.unit with
  | .bunMgDl => value
  | .ureaMgDl => value / 2.14
  | .ureaMmolL => value * 2.8

private def lessThan (value : JsonNum) (limit : Nat) : Bool :=
  (ExactRat.ofJsonNum value).lt (ExactRat.ofNat limit)

private def atLeast (value : JsonNum) (limit : Nat) : Bool :=
  (ExactRat.ofJsonNum value).ge (ExactRat.ofNat limit)

def psiHypoxemia (oxygenation : Oxygenation) : Bool :=
  match oxygenation.unit with
  | .pao2 => lessThan oxygenation.value 60
  | .spo2 => lessThan oxygenation.value 90

def admissionHypoxemia (oxygenation : Oxygenation) : Bool :=
  match oxygenation.unit with
  | .pao2 => lessThan oxygenation.value 60
  | .spo2 => lessThan oxygenation.value 92

theorem psi_hypoxemia_implies_admission_override (oxygenation : Oxygenation)
    (h : psiHypoxemia oxygenation = true) : admissionHypoxemia oxygenation = true := by
  cases oxygenation with
  | mk value unit =>
    cases unit with
    | pao2 => exact h
    | spo2 =>
      have positive := (ExactRat.ofJsonNum value).denPos
      simp [psiHypoxemia, admissionHypoxemia, lessThan, ExactRat.lt_iff_ltProp,
        ExactRat.ltProp, ExactRat.ofNat] at h ⊢
      omega

theorem saturation_ninety_one_changes_disposition_only :
    psiHypoxemia ⟨JsonNum.ofNat 91, .spo2⟩ = false ∧
      admissionHypoxemia ⟨JsonNum.ofNat 91, .spo2⟩ = true := by
  simp [psiHypoxemia, admissionHypoxemia, lessThan, ExactRat.lt, ExactRat.ofNat, ExactRat.ofJsonNum,
    JsonNum.ofNat]

structure Factor where
  key : String
  weight : Nat
  present : Input → Bool

private def nursingHomeFactor : Factor :=
  ⟨"nursingHome", 10, Input.nursingHomeResident⟩

def comorbidityFactors : List Factor := [
  ⟨"neoplasticDisease", 30, Input.neoplasticDisease⟩,
  ⟨"liverDisease", 20, Input.liverDisease⟩,
  ⟨"congestiveHeartFailure", 10, Input.congestiveHeartFailure⟩,
  ⟨"cerebrovascularDisease", 10, Input.cerebrovascularDisease⟩,
  ⟨"renalDisease", 10, Input.renalDisease⟩
]

def examinationFactors : List Factor := [
  ⟨"alteredMentalStatus", 20, Input.alteredMentalStatus⟩,
  ⟨"respiratoryRate", 20, fun input => atLeast input.respiratoryRate 30⟩,
  ⟨"systolicBloodPressure", 20, fun input => lessThan input.systolicBloodPressure 90⟩,
  ⟨"temperature", 15, fun input => lessThan input.temperatureC 35 || atLeast input.temperatureC 40⟩,
  ⟨"pulse", 10, fun input => atLeast input.pulse 125⟩
]

private def clinicalFactors : List Factor :=
  [nursingHomeFactor] ++ comorbidityFactors ++ examinationFactors ++ [
    ⟨"arterialPh", 30, fun input =>
      (ExactRat.ofJsonNum input.arterialPh).lt (ExactRat.ofJsonNum (JsonNum.ofScaled 735 2))⟩,
    ⟨"bun", 20, fun input => decide (30 ≤ bunMgDl input.bun)⟩,
    ⟨"sodium", 20, fun input => lessThan input.sodium 130⟩,
    ⟨"glucose", 10, fun input => atLeast input.glucose 250⟩,
    ⟨"hematocrit", 10, fun input => lessThan input.hematocrit 30⟩,
    ⟨"oxygenation", 10, fun input => psiHypoxemia input.oxygenation⟩,
    ⟨"pleuralEffusion", 10, Input.pleuralEffusion⟩
  ]

private def Factor.points (factor : Factor) (input : Input) : Nat :=
  if factor.present input then factor.weight else 0

def demographics (input : Input) : Nat :=
  match input.sex with
  | .male => input.ageYears
  | .female => input.ageYears - 10

def score (input : Input) : Nat :=
  demographics input + (clinicalFactors.map (·.points input)).sum

theorem demographics_male_female_offset (input : Input) (h : 10 ≤ input.ageYears) :
    demographics { input with sex := .female } + 10 =
      demographics { input with sex := .male } := by
  simp [demographics]
  omega

private theorem sum_points_le_sum_weights (input : Input) (factors : List Factor) :
    (factors.map (·.points input)).sum ≤ (factors.map (·.weight)).sum := by
  induction factors with
  | nil => simp
  | cons first rest ih =>
    have term : first.points input ≤ first.weight := by
      by_cases h : first.present input <;> simp [Factor.points, h]
    simpa only [List.map_cons, List.sum_cons] using Nat.add_le_add term ih

theorem score_bound (input : Input) (age : input.ageYears ≤ 130) : score input ≤ 415 := by
  have person : demographics input ≤ input.ageYears := by
    cases h : input.sex <;> simp [demographics, h]
  have weights := sum_points_le_sum_weights input clinicalFactors
  have total : (clinicalFactors.map (·.weight)).sum = 285 := by
    simp [clinicalFactors, nursingHomeFactor, comorbidityFactors, examinationFactors]
  rw [total] at weights
  unfold score
  omega

def classIByRule (input : Input) : Bool :=
  decide (input.ageYears ≤ 50) &&
    !(comorbidityFactors.any (·.present input)) &&
    !(examinationFactors.any (·.present input))

theorem class_i_rule_excludes_comorbidities_and_abnormal_examination (input : Input) :
    classIByRule input = true ↔ input.ageYears ≤ 50 ∧
      comorbidityFactors.any (·.present input) = false ∧
      examinationFactors.any (·.present input) = false := by
  simp [classIByRule, and_assoc]

theorem class_i_rule_independent_of_labs_and_oxygenation (input : Input) (ph : JsonNum)
    (bloodUrea : Bun) (sodium glucose hematocrit : JsonNum) (oxygenation : Oxygenation)
    (effusion : Bool) :
    classIByRule { input with
      arterialPh := ph
      bun := bloodUrea
      sodium := sodium
      glucose := glucose
      hematocrit := hematocrit
      oxygenation := oxygenation
      pleuralEffusion := effusion } =
      classIByRule input := by
  simp [classIByRule, comorbidityFactors, examinationFactors, List.any_cons]

inductive RiskClass where
  | i | ii | iii | iv | v
  deriving DecidableEq

def classify (points : Nat) (classI : Bool) : RiskClass :=
  if classI then .i
  else if points ≤ 70 then .ii
  else if points ≤ 90 then .iii
  else if points ≤ 130 then .iv
  else .v

theorem risk_class_cutoffs (points : Nat) :
    classify points true = .i ∧
    (classify points false = .ii ↔ points ≤ 70) ∧
    (classify points false = .iii ↔ 71 ≤ points ∧ points ≤ 90) ∧
    (classify points false = .iv ↔ 91 ≤ points ∧ points ≤ 130) ∧
    (classify points false = .v ↔ 131 ≤ points) := by
  by_cases a : points ≤ 70 <;> by_cases b : points ≤ 90 <;> by_cases c : points ≤ 130 <;>
    simp [classify, a, b, c] <;> omega

private def RiskClass.key : RiskClass → String
  | .i => "I"
  | .ii => "II"
  | .iii => "III"
  | .iv => "IV"
  | .v => "V"

inductive Disposition where
  | outpatient | observation | inpatient
  deriving DecidableEq

def placeOfCare (riskClass : RiskClass) (override : Bool) : Disposition :=
  if override then .inpatient else
    match riskClass with
    | .i | .ii => .outpatient
    | .iii => .observation
    | .iv | .v => .inpatient

theorem disposition_rules (riskClass : RiskClass) :
    placeOfCare riskClass true = .inpatient ∧
    (placeOfCare riskClass false = .outpatient ↔ riskClass = .i ∨ riskClass = .ii) ∧
    (placeOfCare riskClass false = .observation ↔ riskClass = .iii) ∧
    (placeOfCare riskClass false = .inpatient ↔ riskClass = .iv ∨ riskClass = .v) := by
  cases riskClass <;> simp [placeOfCare]

private def Disposition.key : Disposition → String
  | .outpatient => "outpatient"
  | .observation => "observation"
  | .inpatient => "inpatient"

private def interpret (points : Nat) (riskClass : RiskClass) (disposition : Disposition)
    (override : Bool) (unit : OxygenUnit) : ClinicalInterpretation :=
  let guidance := if override then
    "Apesar da classe PSI formal, a hipoxemia exige avaliação hospitalar e impede recomendar manejo ambulatorial pelo escore."
    else match disposition with
      | .outpatient =>
        "Classes I-II podem apoiar tratamento ambulatorial quando julgamento clínico, estabilidade, via oral e contexto domiciliar também forem favoráveis."
      | .observation => "Classe III costuma exigir observação, curta internação ou decisão individualizada."
      | .inpatient => "Classes IV-V favorecem internação e avaliação de maior gravidade."
  let (severity, level) := match disposition with
    | .outpatient => (Severity.low, RecommendationLevel.none)
    | .observation => (.moderate, .consider)
    | .inpatient => (.high, .recommend)
  let overrideWarnings := if override then #[
    { level := WarningLevel.danger
      message := match unit with
        | .spo2 => "SpO₂ abaixo de 92% indica internação pela diretriz SBPT. A classe PSI permanece a classificação prognóstica formal."
        | .pao2 => "PaO₂ abaixo de 60 mmHg indica hipoxemia e aciona avaliação hospitalar. A classe PSI permanece a classificação prognóstica formal." }
  ] else #[]
  { severity
    summary := s!"PSI/PORT classe {riskClass.key}, {points} ponto(s)."
    recommendationLevel := level
    recommendations := #[guidance]
    warnings := overrideWarnings ++ #[
      { level := .caution
        message := "O PSI e o pathway IDSA usam SpO₂ <90% para hipoxemia. Com medida de SpO₂, a disposição segue o limiar de internação da SBPT (<92%). Os pontos do PSI seguem seu próprio limiar." },
      { level := .caution
        message := "Use em adultos imunocompetentes com pneumonia adquirida na comunidade confirmada. O PSI estima mortalidade em 30 dias e não substitui avaliação de sepse, critérios de PAC grave, descompensação, via oral, funcionalidade ou suporte domiciliar." }
    ] }

def calculate (input : Input) : Value :=
  let points := score input
  let classI := classIByRule input
  let riskClass := classify points classI
  let override := admissionHypoxemia input.oxygenation
  let disposition := placeOfCare riskClass override
  let components := #[("demographics", Value.ofNat (demographics input))]
    ++ clinicalFactors.toArray.map (fun factor => (factor.key, Value.ofNat (factor.points input)))
  .obj #[
    ("score", Value.ofNat points),
    ("riskClass", .str riskClass.key),
    ("disposition", .str disposition.key),
    ("classIByRule", .bool classI),
    ("admissionOverrideReasons", .arr (if override then #[.str "hypoxemia"] else #[])),
    ("components", .obj components),
    ("bunMgDl", .num (toJsonNum (roundFloatTo (bunMgDl input.bun) 1))),
    ("interpretation", (interpret points riskClass disposition override input.oxygenation.unit).toJson)
  ]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "ten_point_demographic_offset_for_female_inputs",
      "bounded_weighted_total_for_adult_age_range",
      "class_i_is_independent_of_laboratory_findings_and_requires_no_comorbidity_or_abnormal_examination",
      "class_i_override_and_exact_inclusive_70_90_130_risk_class_cutoffs",
      "hypoxemia_forces_inpatient_disposition_without_changing_the_psi_class_rule",
      "psi_hypoxemia_implies_admission_hypoxemia_and_spo2_91_only_triggers_admission"
    ]
    unverifiedScope := #[
      "The caller establishes confirmed community-acquired pneumonia in immunocompetent adults and applicable oxygen measurement context. Fine's additional admission safety consideration refers to room-air measurements.",
      "The SBPT 2018 SpO₂ <92% disposition override is distinct from the PSI SpO₂ <90% alternative. Severe pneumonia and other contraindications to outpatient care are outside this score.",
      "The BUN/urea conversion and display rounding retain the earlier binary64 operations and are checked empirically. Fine et al. list the equivalent molar threshold as 11 mmol/L; this adapter converts to mg/dL before applying the original threshold."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Entrada inválida para PSI/PORT."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input)

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Fine MJ, et al. N Engl J Med. 1997;336(4):243-250, Figure 1, Tables 2–3 and p. 249. DOI: 10.1056/NEJM199701233360402"
        url := "https://pubmed.ncbi.nlm.nih.gov/8995086/"
        version := "1997; PMID 8995086" },
      { id := "ref-2"
        citation := "Corrêa RA, et al. J Bras Pneumol. 2018;44(5):405-423. https://pmc.ncbi.nlm.nih.gov/articles/PMC6467584/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC6467584/"
        version := "2018; PMC6467584" },
      { id := "ref-3"
        citation := "Metlay JP, et al. Am J Respir Crit Care Med. 2019;200(7):e45-e67. https://pmc.ncbi.nlm.nih.gov/articles/PMC6812437/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC6812437/"
        version := "2019; PMC6812437" },
      { id := "ref-4"
        citation := "IDSA CAP Clinical Pathway. https://www.idsociety.org/globalassets/idsa/practice-guidelines/community-acquired-pneumonia-in-adults/cap-clinical-pathway-final-online.pdf"
        url := "https://www.idsociety.org/globalassets/idsa/practice-guidelines/community-acquired-pneumonia-in-adults/cap-clinical-pathway-final-online.pdf"
        version := "Baseado em ATS/IDSA 2019; consultado em 2026-11-21" },
      { id := "ref-5"
        citation := "Jones BE, et al. Am J Respir Crit Care Med. 2026;212(1):24-44. DOI: 10.1164/rccm.202507-1692ST"
        url := "https://pubmed.ncbi.nlm.nih.gov/40679934/"
        version := "2026; PMID 40679934" },
      { id := "ref-6"
        citation := "Merck Manual Professional. Community-Acquired Pneumonia: Risk Stratification for Community-Acquired Pneumonia (PSI table). https://www.merckmanuals.com/professional/pulmonary-disorders/pneumonia/community-acquired-pneumonia"
        url := "https://www.merckmanuals.com/professional/pulmonary-disorders/pneumonia/community-acquired-pneumonia"
        version := "Tabela clínica consultada em 2026-11-21" },
      { id := "ref-7"
        citation := "Aronsky D, Haug PJ. Assessing clinical data for the Pneumonia Severity Index. J Am Med Inform Assoc. 2000;7:55–65. https://pubmed.ncbi.nlm.nih.gov/10641963/"
        url := "https://pubmed.ncbi.nlm.nih.gov/10641963/"
        version := "2000; Figure 1 reproduced with permission" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Pneumonia Disposition. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/pneumonia-disposition.md", sha256 := "afe4de308e143b4896fa118ba42502f52daf2e2bf29b7c2c26d1e3f92dbf8cd7" } }
    ]
    claims := #[
      { id := "psi-class-i"
        kind := .classification
        statement := "A primeira etapa do PSI identifica classe I em idade ≤50, sem as cinco comorbidades e sem os cinco achados anormais do exame. Residência institucional e exames complementares não entram nessa etapa."
        sources := #[{ sourceId := "ref-7", locator := "Figura 1: reprodução autorizada da árvore de decisão de Fine" }]
        declarations := #["MedCalc.Calculators.PneumoniaDisposition.classIByRule", "MedCalc.Calculators.PneumoniaDisposition.comorbidityFactors", "MedCalc.Calculators.PneumoniaDisposition.examinationFactors"]
        theorems := #["MedCalc.Calculators.PneumoniaDisposition.class_i_rule_excludes_comorbidities_and_abnormal_examination", "MedCalc.Calculators.PneumoniaDisposition.class_i_rule_independent_of_labs_and_oxygenation"]
        support := .sourceVerified
        notes := "A árvore verifica idade, comorbidades e exame antes da etapa quantitativa. O total também é exibido na classe I como decisão de apresentação do MedCalc." },
      { id := "psi-rule-and-table"
        kind := .formula
        statement := "O escore PSI soma idade ajustada por sexo, residência institucional, comorbidades, exame físico e exames complementares. Após a etapa de classe I, os limites superiores de II, III e IV são 70, 90 e 130 pontos."
        sources := #[{ sourceId := "ref-6", locator := "Risk Stratification for Community-Acquired Pneumonia: tabela completa de pesos, limiares e faixas de pontuação" }, { sourceId := "ref-1", locator := "Resumo PubMed: cinco classes prognósticas de mortalidade em 30 dias" }]
        declarations := #["MedCalc.Calculators.PneumoniaDisposition.demographics", "MedCalc.Calculators.PneumoniaDisposition.comorbidityFactors", "MedCalc.Calculators.PneumoniaDisposition.examinationFactors", "MedCalc.Calculators.PneumoniaDisposition.score", "MedCalc.Calculators.PneumoniaDisposition.classify"]
        theorems := #["MedCalc.Calculators.PneumoniaDisposition.demographics_male_female_offset", "MedCalc.Calculators.PneumoniaDisposition.score_bound", "MedCalc.Calculators.PneumoniaDisposition.risk_class_cutoffs"]
        support := .sourceVerified
        notes := "Comparação direta de todos os componentes, pesos e operadores com a tabela Merck. A figura reproduzida por Aronsky e Haug confirma a precedência da etapa de classe I. O artigo integral de Fine de 1997 não foi consultado." },
      { id := "hospitalization-context"
        kind := .recommendation
        statement := "A decisão de internação deve combinar PSI e julgamento clínico; a diretriz ATS/IDSA 2019 prefere PSI como regra prognóstica e descreve impedimentos clínicos e sociais ao cuidado ambulatorial; a atualização ATS 2026 trata outros quatro tópicos e não substitui essa recomendação."
        sources := #[
          { sourceId := "ref-3", locator := "Question 6 (PMC6812437): Should a Clinical Prediction Rule for Prognosis Plus Clinical Judgment Be Used to Determine Inpatient versus Outpatient Treatment Location?" },
          { sourceId := "ref-5", locator := "Resumo PubMed (PMID 40679934): atualização focada em ultrassonografia pulmonar, antibacterianos em vírus positivo, duração de antibiótico e corticosteroides sistêmicos" }
        ]
        declarations := #["MedCalc.Calculators.PneumoniaDisposition.placeOfCare", "MedCalc.Calculators.PneumoniaDisposition.calculate"]
        theorems := #["MedCalc.Calculators.PneumoniaDisposition.disposition_rules"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 no texto integral de ATS/IDSA 2019 (PMC6812437, Question 6) e no resumo PubMed de Jones et al. 2026 (PMID 40679934; texto integral retornou 403). Essa conferência não valida o conjunto completo de pontos de Fine 1997." },
      { id := "hypoxemia-context"
        kind := .classification
        statement := "O limiar de SpO₂ para hipoxemia no PSI/pathway IDSA é <90% (ou PaO₂ <60 mmHg), enquanto a diretriz brasileira SBPT 2018 indica internação com SpO₂ <92%; o segundo altera apenas o local de cuidado, sem alterar a classe PSI."
        sources := #[
          { sourceId := "ref-2", locator := "Seção Systems for the assessment of CAP severity (PMC6467584): SpO₂ <92% deve indicar internação hospitalar" },
          { sourceId := "ref-4", locator := "Figure 1 e Table 1 (p. 2): Adults ≥18 sem imunossupressão; Hypoxia (< 90%) direciona internação hospitalar" },
          { sourceId := "ref-6", locator := "Table Risk Stratification (PSI): PaO₂ <60 mmHg ou SpO₂ <90% (+10 pontos)" }
        ]
        declarations := #["MedCalc.Calculators.PneumoniaDisposition.psiHypoxemia", "MedCalc.Calculators.PneumoniaDisposition.admissionHypoxemia", "MedCalc.Calculators.PneumoniaDisposition.placeOfCare"]
        theorems := #["MedCalc.Calculators.PneumoniaDisposition.psi_hypoxemia_implies_admission_override", "MedCalc.Calculators.PneumoniaDisposition.saturation_ninety_one_changes_disposition_only"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 no texto integral da SBPT 2018 (PMC6467584), no PDF oficial IDSA CAP Clinical Pathway (Figure 1 e Table 1, p. 2) e na tabela PSI do Merck Manual. A página 249 do PDF NEJM 1997 retornou HTTP 403 e não foi aberta diretamente; a separação entre pontuação PSI (<90%) e override brasileiro de disposição (<92%) é explícita." },
      { id := "adult-complete-input"
        kind := .domain
        statement := "O fluxo completo do PSI exige idade adulta, dados clínicos e laboratoriais e medições com valor e unidade. A elegibilidade por pneumonia adquirida na comunidade é avaliada clinicamente."
        sources := #[{ sourceId := "documentation-1", locator := "Implemented scope" }]
        declarations := #["MedCalc.Calculators.PneumoniaDisposition.parseInput", "MedCalc.Calculators.PneumoniaDisposition.evaluateJson"]
        theorems := #["MedCalc.Calculators.PneumoniaDisposition.parseInput_rejects_missing_required_field", "MedCalc.Calculators.PneumoniaDisposition.parseInput_rejects_incomplete_measurement", "MedCalc.Calculators.PneumoniaDisposition.parseInput_rejects_underage", "MedCalc.Calculators.PneumoniaDisposition.class_i_rule_independent_of_labs_and_oxygenation"]
        support := .projectDecision
        notes := "A versão completa exige exames mesmo quando a etapa clínica identifica classe I sem depender dos valores laboratoriais. O JSON exige um par valor/unidade para ureia ou BUN e outro para PaO₂ ou SpO₂. A idade é checada no núcleo. A confirmação clínica de PAC e a qualidade das medidas dependem da equipe." }
    ]
    publicDocs := #[
      { toolId := some "pneumonia-disposition"
        method := "Pneumonia Severity Index (PSI/PORT) para prognóstico em PAC, preservando a classe formal do escore e aplicando separadamente uma regra brasileira de disposição por hipoxemia."
        population := "Adultos imunocompetentes com pneumonia adquirida na comunidade confirmada. A implementação exige o conjunto completo de dados; o schema aceita idade inteira de 18 a 130 anos e não trata dado ausente como normal."
        variant := "PSI/PORT clássico com limites inclusivos reproduzidos pelo runtime e modificação explícita de disposição brasileira: SpO₂ <92% ou PaO₂ <60 impede recomendação ambulatorial, sem somar pontos extras ou mudar a classe formal."
        calculation := "Demografia: homem = idade; mulher = idade −10; instituição +10. Comorbidades: neoplasia +30, hepatopatia +20, IC +10, cerebrovascular +10, renal +10. Exame: estado mental +20, FR ≥30 +20, PAS <90 +20, T <35 ou ≥40 +15, pulso ≥125 +10. Exames: pH <7,35 +30, BUN ≥30 +20, Na <130 +20, glicose ≥250 +10, Ht <30 +10, PaO₂ <60 ou SpO₂ <90 +10, derrame +10. Ureia é convertida para BUN antes de pontuar."
        thresholds := "Classe I pela regra original: idade ≤50, sem as cinco comorbidades e sem achado físico anormal da regra; residência institucional não elimina essa classe, embora acrescente 10 pontos quantitativos. Fora dela: II ≤70, III 71–90, IV 91–130, V >130. O runtime mantém a classe prognóstica, mas força disposição hospitalar se PaO₂ <60 ou SpO₂ <92 pela recomendação SBPT."
        interpretation := "Classes I–II podem apoiar tratamento ambulatorial quando estabilidade, via oral e contexto são favoráveis; III costuma demandar observação/decisão individualizada; IV–V favorecem internação. ATS/IDSA 2019 recomenda PSI mais julgamento clínico para necessidade de hospitalização, mas não para decidir UTI. A regra SBPT <92% é aplicada apenas à disposição, sem alterar pontos/classe PSI."
        limitations := "PSI foi derivado como prognóstico de mortalidade em 30 dias e pode subestimar necessidade de suporte em pacientes jovens. Não define PAC grave/UTI, sepse nem segurança domiciliar. O uso de SpO₂ <90% como equivalente do componente de oxigenação é uma adaptação clínica comum; a regra brasileira <92% cria uma segunda fronteira deliberadamente separada no mesmo fluxo."
        inputs := #[
          { label := "Idade e sexo", unit := "anos; masculino/feminino" },
          { label := "Residência em instituição", unit := "Sim/Não explícito" },
          { label := "Neoplasia, hepatopatia, insuficiência cardíaca, doença cerebrovascular e doença renal", unit := "Sim/Não explícito" },
          { label := "Alteração do estado mental", unit := "Sim/Não explícito" },
          { label := "Frequência respiratória", unit := "respirações/min" },
          { label := "Pressão arterial sistólica", unit := "mmHg" },
          { label := "Temperatura", unit := "°C" },
          { label := "Pulso", unit := "bpm" },
          { label := "pH arterial", unit := "sem unidade" },
          { label := "BUN/ureia", unit := "mg/dL BUN, mg/dL ureia ou mmol/L ureia" },
          { label := "Sódio", unit := "mEq/L" },
          { label := "Glicose", unit := "mg/dL" },
          { label := "Hematócrito", unit := "%" },
          { label := "Oxigenação", unit := "PaO₂ mmHg ou SpO₂ %" },
          { label := "Derrame pleural", unit := "Sim/Não explícito" }
        ]
        sources := #[
          { id := "fine1997"
            reference := .evidence "ref-1" (some "Fine MJ, Auble TE, Yealy DM, et al. A Prediction Rule to Identify Low-Risk Patients with Community-Acquired Pneumonia. N Engl J Med. 1997;336(4):243–250. DOI: 10.1056/NEJM199701233360402.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 8995086) conferido: população adulta, cinco classes de risco de morte em 30 dias e exemplos de cortes (FR ≥30, T ≥40 °C, pH <7,35, BUN ≥30 mg/dL [11 mmol/L], Na <130). PDF integral NEJM retornou HTTP 403; tabela completa conferida no Merck Manual Professional." },
          { id := "merckPsi2026"
            reference := .evidence "ref-6" (some "Merck Manual Professional. Community-Acquired Pneumonia: Pneumonia Severity Index table.") none
            role := "context"
            supports := #["inputs", "calculation", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela clínica completa conferida: todos os 19 pesos e operadores do runtime, incluindo RR ≥30, temperatura ≥40 ou <35, FC ≥125, BUN ≥30 (11 mmol/L), glicose ≥250, SpO₂ <90% e faixas ≤70 / 71–90 / 91–130 / >130." },
          { id := "atsIdsaCap2019"
            reference := .evidence "ref-3" (some "Metlay JP, Waterer GW, Long AC, et al. Diagnosis and Treatment of Adults with Community-acquired Pneumonia. Official ATS/IDSA guideline. Am J Respir Crit Care Med. 2019;200(7):e45–e67. DOI: 10.1164/rccm.201908-1581ST.") none
            role := "context"
            supports := #["population", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral (PMC6812437, Question 6) conferido: usar regra prognóstica validada mais julgamento clínico e preferir PSI a CURB-65 para necessidade de hospitalização; PSI/CURB não definem necessidade de UTI." },
          { id := "sbpt2018"
            reference := .evidence "ref-2" (some "Corrêa RA, Costa AN, Lundgren F, et al. Recomendações para o manejo da pneumonia adquirida na comunidade 2018. J Bras Pneumol. 2018;44(5):405–423. DOI: 10.1590/S1806-37562018000000130.") none
            role := "context"
            supports := #["method", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral (PMC6467584) conferido: seção CURB-65/CRB-65 e Figuras 1–2 usam ureia >50 mg/dL, FR >30 e PAD <60; o texto recomenda internação quando SpO₂ <92%. Chart 1 de PSI tem divergências de redação/unidades e não define o runtime." },
          { id := "atsCap2026"
            reference := .evidence "ref-5" (some "Jones BE, et al. Diagnosis and Management of Community-acquired Pneumonia: An Official American Thoracic Society Clinical Practice Guideline. Am J Respir Crit Care Med. 2026;212(1):24–44. DOI: 10.1164/rccm.202507-1692ST.") none
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 40679934) conferido: atualiza quatro tópicos (ultrassonografia pulmonar, antibacterianos em vírus positivo, duração de antibiótico e corticosteroides sistêmicos) e não substitui a recomendação de 2019 sobre PSI/local de cuidado. Texto integral retornou HTTP 403." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "O escore formal e as classes correspondem ao PSI/PORT. A saída de disposição, porém, combina intencionalmente a fronteira PSI/IDSA de hipoxemia com a recomendação brasileira mais conservadora de SpO₂ <92%; portanto o instrumento publicado não é uma reprodução pura do PSI original." }
        discrepancies := #[
          { claim := "A recomendação de disposição da ferramenta deriva exclusivamente do PSI/PORT original."
            observed := "O score/classe permanece PSI, mas qualquer SpO₂ <92% (ou PaO₂ <60) impõe disposição hospitalar; entre 90% e <92% isso ocorre sem pontos formais de oxigenação no PSI."
            sources := #["fine1997", "atsIdsaCap2019", "sbpt2018"]
            nature := "Modificação híbrida e explícita de site of care, não mudança do escore prognóstico."
            humanDecision := "Confirmar se a política brasileira de <92% deve permanecer como override institucional; não reclassificar o PSI para fazê-la parecer parte da regra original." }
        ] }
    ] }

def requiredInputFields : Array (String × Value) :=
  let oxygenationSchema := .obj #[("oneOf", .arr #[
    Schema.object #[("value", pao2Range.schema), ("unit", Schema.stringEnum #["pao2-mm-hg"])],
    Schema.object #[("value", spo2Range.schema), ("unit", Schema.stringEnum #["spo2-percent"])]
  ])]
  #[
    ("ageYears", ageRange.schema true),
    ("sex", Schema.stringEnum #["male", "female"]),
    ("nursingHomeResident", Schema.boolean),
    ("neoplasticDisease", Schema.boolean),
    ("liverDisease", Schema.boolean),
    ("congestiveHeartFailure", Schema.boolean),
    ("cerebrovascularDisease", Schema.boolean),
    ("renalDisease", Schema.boolean),
    ("alteredMentalStatus", Schema.boolean),
    ("respiratoryRate", respiratoryRange.schema),
    ("systolicBloodPressure", pressureRange.schema),
    ("temperatureC", temperatureRange.schema),
    ("pulse", pulseRange.schema),
    ("arterialPh", arterialPhRange.schema),
    ("bun", Schema.object #[
      ("value", bunRange.schema),
      ("unit", Schema.stringEnum #["bun-mg-dl", "urea-mg-dl", "urea-mmol-l"])
    ]),
    ("sodium", sodiumRange.schema),
    ("glucose", glucoseRange.schema),
    ("hematocrit", hematocritRange.schema),
    ("oxygenation", oxygenationSchema),
    ("pleuralEffusion", Schema.boolean)
  ]

theorem parseInput_rejects_missing_required_field (json : Value) (key : String)
    (required : key ∈ (requiredInputFields.map Prod.fst).toList)
    (missing : json.getField? key = none ∨ json.getField? key = some .null) : parseInput json = none := by
  have nullBun : parseBun .null = none := rfl
  have nullOxygen : parseOxygenation .null = none := rfl
  simp [requiredInputFields] at required
  repeat' rcases required with rfl | required
  all_goals try subst key
  all_goals rcases missing with missing | missing <;>
    simp [parseInput, NumberRange.read, Value.getBool?, Value.getNum?, Value.getStr?, missing, nullBun, nullOxygen]
  all_goals (intros; split <;> rfl)

theorem parseInput_rejects_incomplete_measurement (json measurement : Value) (key : String)
    (clinicalMeasurement : key = "bun" ∨ key = "oxygenation")
    (supplied : json.getField? key = some measurement)
    (missing : measurement.getNum? "value" = none ∨ measurement.getStr? "unit" = none) :
    parseInput json = none := by
  have bun : parseBun measurement = none := by
    rcases missing with h | h <;>
      simp [parseBun, NumberRange.read, h]
  have oxygen : parseOxygenation measurement = none := by
    rcases missing with h | h
    · unfold parseOxygenation
      split <;> simp [NumberRange.read, h]
    · simp [parseOxygenation, h]
  rcases clinicalMeasurement with rfl | rfl <;> simp [parseInput, supplied, bun, oxygen]
  all_goals (intros; split <;> rfl)

theorem parseInput_rejects_underage (json : Value) (age : JsonNum)
    (reported : json.getNum? "ageYears" = some age)
    (underage : (ExactRat.ofNat 18).le (ExactRat.ofJsonNum age) = false) :
    parseInput json = none := by
  have outside : ageRange.read json "ageYears" = none := by
    unfold NumberRange.read
    rw [reported]
    change (if (ExactRat.ofNat 18).le (ExactRat.ofJsonNum age) && _ then _ else _) = _
    simp [underage]
  simp [parseInput, outside]

def descriptor : CalculatorDescriptor :=
  let componentsSchema := Schema.object (#[
    ("demographics", (NumberRange.fromNats 0 130).schema)
  ] ++ clinicalFactors.toArray.map (fun factor => (factor.key, (NumberRange.fromNats 0 factor.weight).schema)))
  { id := calculatorId
    name := "PSI/PORT Pneumonia"
    category := "respiratory-oxygenation"
    description := "Pneumonia Severity Index para risco e disposição em pneumonia adquirida na comunidade"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Fine MJ, et al. N Engl J Med. 1997;336(4):243-250, Figure 1, Tables 2–3 and p. 249. DOI: 10.1056/NEJM199701233360402",
      "Corrêa RA, et al. J Bras Pneumol. 2018;44(5):405-423. https://pmc.ncbi.nlm.nih.gov/articles/PMC6467584/",
      "Metlay JP, et al. Am J Respir Crit Care Med. 2019;200(7):e45-e67. https://pmc.ncbi.nlm.nih.gov/articles/PMC6812437/",
      "IDSA CAP Clinical Pathway. https://www.idsociety.org/globalassets/idsa/practice-guidelines/community-acquired-pneumonia-in-adults/cap-clinical-pathway-final-online.pdf",
      "Jones BE, et al. Am J Respir Crit Care Med. 2026;212(1):24-44. DOI: 10.1164/rccm.202507-1692ST",
      "Merck Manual Professional. Community-Acquired Pneumonia: Risk Stratification for Community-Acquired Pneumonia (PSI table). https://www.merckmanuals.com/professional/pulmonary-disorders/pneumonia/community-acquired-pneumonia",
      "Aronsky D, Haug PJ. Assessing clinical data for the Pneumonia Severity Index. J Am Med Inform Assoc. 2000;7:55–65. https://pubmed.ncbi.nlm.nih.gov/10641963/"
    ]
    inputSchemaJson := Schema.object requiredInputFields
    resultSchemaJson := Schema.object #[
      ("score", (NumberRange.fromNats 0 500).schema true),
      ("riskClass", Schema.stringEnum #["I", "II", "III", "IV", "V"]),
      ("disposition", Schema.stringEnum #["outpatient", "observation", "inpatient"]),
      ("classIByRule", Schema.boolean),
      ("admissionOverrideReasons", .obj #[("type", .str "array"),
        ("items", Schema.stringEnum #["hypoxemia"]), ("maxItems", Value.ofNat 1)]),
      ("components", componentsSchema),
      ("bunMgDl", (NumberRange.fromNats 0 840).schema),
      ("interpretation", ClinicalInterpretation.schema)
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.PneumoniaDisposition
