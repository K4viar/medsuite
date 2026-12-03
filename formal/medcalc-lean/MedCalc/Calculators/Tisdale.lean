module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Tisdale

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "risco-de-arritmia-ventricular"
def clinicalVersion := "1.1.0"

private def ageRange := NumberRange.fromNats 18 120
private def potassiumRange := NumberRange.fromNats 1 8
private def qtcRange := NumberRange.fromNats 250 700

inductive Drugs where
  | none | one | multiple
  deriving DecidableEq

def Drugs.points : Drugs → Nat
  | .none => 0
  | .one => 3
  | .multiple => 6

def Drugs.label : Drugs → String
  | .none => "nenhum"
  | .one => "1"
  | .multiple => "2 ou mais"

structure Input where
  ageYears : Nat
  isInCardiacCareUnit : Bool
  qtcIsAdmissionBazett : Bool
  hasFullyPacedVentricularRhythm : Bool
  female : Bool
  isTakingLoopDiuretic : Bool
  potassiumMeqL : JsonNum
  qtcMs : JsonNum
  hasAcuteMyocardialInfarction : Bool
  hasSepsis : Bool
  hasHeartFailure : Bool
  drugs : Drugs

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let careUnit ← json.getBool? "isInCardiacCareUnit"
  let bazett ← json.getBool? "qtcIsAdmissionBazett"
  let paced ← json.getBool? "hasFullyPacedVentricularRhythm"
  let female ← match json.getStr? "sex" with
    | some "female" => some true
    | some "male" => some false
    | _ => none
  let loop ← json.getBool? "isTakingLoopDiuretic"
  let potassium ← potassiumRange.read json "potassiumMeqL"
  let qtc ← qtcRange.read json "qtcMs"
  let infarction ← json.getBool? "hasAcuteMyocardialInfarction"
  let sepsis ← json.getBool? "hasSepsis"
  let failure ← json.getBool? "hasHeartFailure"
  let drugs ← match json.getStr? "qtcProlongingDrugCount" with
    | some "none" => some Drugs.none
    | some "one" => some Drugs.one
    | some "two-or-more" => some Drugs.multiple
    | _ => none
  return ⟨age.toNat, careUnit, bazett, paced, female, loop, potassium, qtc, infarction, sepsis, failure, drugs⟩

def olderAge (input : Input) : Bool := decide (68 ≤ input.ageYears)

def lowPotassium (input : Input) : Bool :=
  (ExactRat.ofJsonNum input.potassiumMeqL).le (ExactRat.ofJsonNum (JsonNum.ofScaled 35 1))

def elevatedAdmissionQtc (input : Input) : Bool :=
  (ExactRat.ofJsonNum input.qtcMs).ge (ExactRat.ofNat 450)

structure Points where
  age : Nat
  sex : Nat
  diuretic : Nat
  potassium : Nat
  qtc : Nat
  infarction : Nat
  sepsis : Nat
  heartFailure : Nat
  drugs : Nat

def points (input : Input) : Points :=
  { age := (olderAge input).toNat
    sex := input.female.toNat
    diuretic := input.isTakingLoopDiuretic.toNat
    potassium := 2 * (lowPotassium input).toNat
    qtc := 2 * (elevatedAdmissionQtc input).toNat
    infarction := 2 * input.hasAcuteMyocardialInfarction.toNat
    sepsis := 3 * input.hasSepsis.toNat
    heartFailure := 3 * input.hasHeartFailure.toNat
    drugs := input.drugs.points }

def Points.total (p : Points) : Nat :=
  p.age + p.sex + p.diuretic + p.potassium + p.qtc + p.infarction + p.sepsis + p.heartFailure + p.drugs

inductive Band where
  | low | moderate | high
  deriving DecidableEq

def classify (score : Nat) : Band :=
  if score ≤ 6 then .low else if score ≤ 10 then .moderate else .high

def Band.details : Band → String × String × Nat × Severity × Tone
  | .low => ("low", "baixo", 15, .low, .info)
  | .moderate => ("moderate", "moderado", 37, .moderate, .warning)
  | .high => ("high", "alto", 73, .high, .danger)

private def booleanRow (label : String) (flag : Bool) (points : Nat) : BreakdownItem :=
  { label, value := .str (if flag then "sim" else "não"), points := some (JsonNum.ofNat points) }

def calculate (input : Input) : SimpleClinicalResult :=
  let p := points input
  let total := p.total
  let band := classify total
  let (code, label, incidence, severity, tone) := band.details
  { title := "Tisdale — prolongamento do QTc"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone
    metrics := some #[
      { label := "Incidência no grupo de validação", value := .num (JsonNum.ofNat incidence), unit := some "%" }
    ]
    breakdown := some #[
      booleanRow "Idade ≥68 anos" (olderAge input) p.age,
      booleanRow "Sexo feminino" input.female p.sex,
      booleanRow "Diurético de alça" input.isTakingLoopDiuretic p.diuretic,
      { label := "Potássio ≤3,5 mEq/L", value := .num input.potassiumMeqL, unit := some "mEq/L",
        points := some (JsonNum.ofNat p.potassium) },
      { label := "QTc de admissão ≥450 ms", value := .num input.qtcMs, unit := some "ms",
        points := some (JsonNum.ofNat p.qtc) },
      booleanRow "IAM agudo" input.hasAcuteMyocardialInfarction p.infarction,
      booleanRow "Sepse" input.hasSepsis p.sepsis,
      booleanRow "Insuficiência cardíaca" input.hasHeartFailure p.heartFailure,
      { label := "Fármacos que prolongam QTc", value := .str input.drugs.label,
        points := some (JsonNum.ofNat p.drugs) }
    ]
    interpretation :=
      { severity
        summary := s!"Tisdale {total}: faixa de risco {label}; incidência de ~{incidence}% no grupo de validação original."
        recommendationLevel := if band == .low then .consider else .recommend
        recommendations := #[
          "Use como apoio à revisão de fármacos, correção eletrolítica e decisão sobre ECG/telemetria na unidade de cuidados cardíacos; o escore não prescreve uma conduta isoladamente."
        ]
        warnings := #[
          { level := .caution
            message := "O desfecho original foi QTc ≥500 ms ou aumento ≥60 ms. O escore não prediz torsades diretamente e não substitui a avaliação de síncope, arritmia ou QT longo congênito." },
          { level := .caution
            message := "Calibração limitada: derivação e validação ocorreram em unidades críticas cardíacas de um único hospital, com QTc de admissão por Bazett e sem ritmo ventricular totalmente estimulado." },
          { level := .info
            message := "O artigo apresenta uma inconsistência tipográfica na faixa alta: resumo e uso consolidado adotam 11–21 pontos, enquanto a Tabela 6 imprime >11; esta calculadora usa ≥11 pontos." }
        ] }
    extraFields := #[
      ("score", Value.ofNat total), ("riskBand", .str code), ("qtcProlongationIncidencePercent", Value.ofNat incidence)
    ] }

theorem table_five_cutoffs (input : Input) :
    (olderAge input = true ↔ 68 ≤ input.ageYears) ∧
    (lowPotassium input = true ↔
      (ExactRat.ofJsonNum input.potassiumMeqL).leProp (ExactRat.ofJsonNum (JsonNum.ofScaled 35 1))) ∧
    (elevatedAdmissionQtc input = true ↔
      (ExactRat.ofNat 450).leProp (ExactRat.ofJsonNum input.qtcMs)) := by
  simp [olderAge, lowPotassium, elevatedAdmissionQtc, ExactRat.ge, ExactRat.le_iff_leProp]

theorem additional_qt_drug_points :
    Drugs.none.points = 0 ∧ Drugs.one.points = 3 ∧ Drugs.multiple.points = 6 := by decide

private theorem boolPointBound (flag : Bool) : flag.toNat ≤ 1 := by cases flag <;> decide

theorem score_at_most_twenty_one (input : Input) : (points input).total ≤ 21 := by
  have age := boolPointBound (olderAge input)
  have sex := boolPointBound input.female
  have loop := boolPointBound input.isTakingLoopDiuretic
  have potassium := boolPointBound (lowPotassium input)
  have qtc := boolPointBound (elevatedAdmissionQtc input)
  have mi := boolPointBound input.hasAcuteMyocardialInfarction
  have sepsis := boolPointBound input.hasSepsis
  have failure := boolPointBound input.hasHeartFailure
  have drug : input.drugs.points ≤ 6 := by cases input.drugs <;> decide
  simp only [Points.total, points]
  omega

theorem risk_thresholds (score : Nat) :
    (classify score = .low ↔ score ≤ 6) ∧
    (classify score = .moderate ↔ 7 ≤ score ∧ score ≤ 10) ∧
    (classify score = .high ↔ 11 ≤ score) := by
  unfold classify
  split
  · simp
    omega
  · split <;> (simp; omega)

def applicabilityReason (input : Input) : Option String :=
  if !input.isInCardiacCareUnit then some
    "O Tisdale original foi derivado e validado em unidades de cuidados cardíacos; não extrapole automaticamente para outro cenário."
  else if !input.qtcIsAdmissionBazett then some
    "Use o QTc de admissão corrigido por Bazett para reproduzir o escore de Tisdale original."
  else if input.hasFullyPacedVentricularRhythm then some
    "Ritmo ventricular totalmente estimulado exige avaliação específica do QT/JT e não é aceito neste fluxo."
  else none

theorem original_scope (input : Input) :
    (applicabilityReason input = none ↔ input.isInCardiacCareUnit = true ∧
      input.qtcIsAdmissionBazett = true ∧ input.hasFullyPacedVentricularRhythm = false) := by
  cases care : input.isInCardiacCareUnit <;> cases bazett : input.qtcIsAdmissionBazett <;>
    cases paced : input.hasFullyPacedVentricularRhythm <;> simp [applicabilityReason, care, bazett, paced]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "table_five_age_potassium_and_qtc_cutoffs", "drug_points_zero_three_and_six", "score_at_most_twenty_one",
      "risk_bands_at_seven_and_eleven", "cardiac_care_admission_bazett_and_no_fully_paced_rhythm"
    ]
    unverifiedScope := #[
      "Table 5 provides the inclusive thresholds. The printed Table 6 high band conflicts with the abstract and score use; the app applies 11–21.",
      "The cohort's outcome was QTc prolongation, and the original proportions are not estimates of individual torsades risk. Clinical variable ascertainment is outside the proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe variáveis válidas para o escore de Tisdale em paciente adulto hospitalizado."
  | some input =>
    match applicabilityReason input with
    | some reason => errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE" reason
    | none => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Tisdale JE, et al. Circ Cardiovasc Qual Outcomes. 2013;6:479–487. DOI: 10.1161/CIRCOUTCOMES.113.000152."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC3788679/"
        version := "Tisdale et al., 2013" },
      { id := "ref-2"
        citation := "Tisdale JE, et al. Circulation. 2020;142:e214–e233. DOI: 10.1161/CIR.0000000000000905."
        url := "https://doi.org/10.1161/CIR.0000000000000905"
        version := "2020" }
    ]
    claims := #[
      { id := "risk-points"
        kind := .formula
        statement := "Tisdale usa idade ≥68, sexo feminino, diurético de alça, K ≤3,5, QTc de entrada ≥450, IAM, sepse, insuficiência cardíaca e fármacos que prolongam QT; duas ou mais drogas somam as duas linhas pertinentes."
        sources := #[{ sourceId := "ref-1", locator := "Tisdale et al., Tabela 5, dez linhas e escore máximo de 21" }]
        declarations := #["MedCalc.Calculators.Tisdale.olderAge", "MedCalc.Calculators.Tisdale.lowPotassium", "MedCalc.Calculators.Tisdale.elevatedAdmissionQtc", "MedCalc.Calculators.Tisdale.Drugs.points", "MedCalc.Calculators.Tisdale.points"]
        theorems := #["MedCalc.Calculators.Tisdale.table_five_cutoffs", "MedCalc.Calculators.Tisdale.additional_qt_drug_points", "MedCalc.Calculators.Tisdale.score_at_most_twenty_one"]
        support := .sourceVerified
        notes := "Conferidos pesos e limites inclusive K ≤3,5 e QTc de admissão ≥450. A pontuação máxima publicada é 21, alcançada somando as duas linhas de fármacos quando há pelo menos dois." },
      { id := "cardiac-inpatient-domain"
        kind := .domain
        statement := "O recorte corresponde a adultos de unidade cardíaca hospitalar, QTc basal por Bazett e ausência de ritmo ventricular totalmente estimulado."
        sources := #[{ sourceId := "ref-1", locator := "Methods, Study Participants e Calculation of QTc: admissões em unidades cardíacas, Bazett e exclusão do ritmo ventricular completamente estimulado" }]
        declarations := #["MedCalc.Calculators.Tisdale.applicabilityReason", "MedCalc.Calculators.Tisdale.parseInput"]
        theorems := #["MedCalc.Calculators.Tisdale.original_scope"]
        support := .sourceVerified
        notes := "A população foi conferida nos métodos. A definição operacional do desfecho usa QTc ≥500 ms ou aumento ≥60 ms." },
      { id := "risk-groups"
        kind := .classification
        statement := "As faixas 0–6, 7–10 e ≥11 representam grupos históricos de incidência de prolongamento QTc, não ocorrência individual de torsades."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, Results e Tabela 6, estratos e incidências na validação" }]
        declarations := #["MedCalc.Calculators.Tisdale.classify", "MedCalc.Calculators.Tisdale.Band.details", "MedCalc.Calculators.Tisdale.calculate"]
        theorems := #["MedCalc.Calculators.Tisdale.risk_thresholds"]
        support := .sourceVerified
        notes := "Os grupos na validação apresentaram 15%, 37% e 73% de prolongamento do QTc. O intervalo alto começa em 11 no resumo. O sinal >11 impresso na Tabela 6 deixaria 11 fora dos estratos." }
    ]
    publicDocs := #[
      { toolId := some "risco-de-arritmia-ventricular"
        method := "Tisdale para risco de prolongamento do QTc, sem estimativa direta da probabilidade de torsades."
        population := "Adultos em unidade de cuidados cardíacos, com QTc de admissão por Bazett e sem ritmo ventricular totalmente estimulado."
        variant := "Tisdale 2013 com itens de fármacos cumulativos e faixa alta ≥11."
        calculation := "Idade ≥68, sexo feminino e diurético de alça: 1 cada. Potássio ≤3,5, QTc ≥450 e IAM: 2 cada. Sepse e IC: 3 cada. Um fármaco que prolonga QT: 3; dois ou mais: 6. Total máximo 21."
        thresholds := "0–6 baixo, 7–10 moderado, ≥11 alto; incidências de validação exibidas: 15%, 37% e 73%."
        interpretation := "Apoia revisão medicamentosa/eletrolítica e monitorização; não estima diretamente arritmia fatal."
        limitations := "Derivação em um hospital e unidades cardíacas. O resumo primário contém operadores estritos diferentes dos usados no código; tabelas integrais e errata precisam de conferência."
        inputs := #[
          { label := "Idade, sexo e contexto de cuidados/ECG", unit := "anos; categoria; sim/não" },
          { label := "Potássio e QTc de admissão", unit := "mEq/L; ms" },
          { label := "Diurético de alça, IAM, sepse e IC", unit := "sim/não" },
          { label := "Fármacos que prolongam QT", unit := "0, 1 ou ≥2" }
        ]
        sources := #[
          { id := "tisdale2013"
            reference := .evidence "ref-1" (some "Tisdale JE, et al. Circ Cardiovasc Qual Outcomes. 2013;6:479–487.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabelas 5–6 e Métodos: dez pesos, máximo 21, critérios inclusivos, incidências de 15%, 37% e 73% e contexto da unidade cardíaca." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "A Tabela 5 contém os operadores inclusivos utilizados. O resumo define o grupo alto a partir de 11; o sinal >11 da Tabela 6 deixaria uma lacuna." }
        discrepancies := #[
          { claim := "A redação resumida e as tabelas do artigo seriam idênticas em todos os limites."
            observed := "A Tabela 5 explicita ≥68 anos, K≤3,5 e QTc basal ≥450. Methods define desfecho ≥500/≥60. O resumo e a Tabela 6 divergem no sinal que inicia o estrato alto."
            sources := #["tisdale2013"]
            nature := "Divergência tipográfica entre seções do artigo."
            humanDecision := "O aplicativo segue os métodos para o desfecho de prolongamento de QTc, a Tabela 5 para os cortes de entrada e o resumo para incluir 11 no grupo alto." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Tisdale — risco de prolongamento do QTc"
    category := "cardiovascular"
    description := "Estratifica prolongamento importante do QTc em unidades de cuidados cardíacos"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Tisdale JE, et al. Circ Cardiovasc Qual Outcomes. 2013;6:479–487. DOI: 10.1161/CIRCOUTCOMES.113.000152.",
      "Tisdale JE, et al. Circulation. 2020;142:e214–e233. DOI: 10.1161/CIR.0000000000000905."
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true), ("isInCardiacCareUnit", Schema.boolean),
      ("qtcIsAdmissionBazett", Schema.boolean), ("hasFullyPacedVentricularRhythm", Schema.boolean),
      ("sex", Schema.stringEnum #["male", "female"]), ("isTakingLoopDiuretic", Schema.boolean),
      ("potassiumMeqL", potassiumRange.schema), ("qtcMs", qtcRange.schema),
      ("hasAcuteMyocardialInfarction", Schema.boolean), ("hasSepsis", Schema.boolean), ("hasHeartFailure", Schema.boolean),
      ("qtcProlongingDrugCount", Schema.stringEnum #["none", "one", "two-or-more"])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 21).schema true), ("riskBand", Schema.stringEnum #["low", "moderate", "high"]),
      ("qtcProlongationIncidencePercent", Schema.integer)
    ] (valueSchema := Schema.integer)
    scoreBands := #[
      { key := "low", label := "Baixo risco",
        shortLabel := some "Baixo", min := 0, max := 6, tone := .info },
      { key := "moderate", label := "Risco moderado",
        shortLabel := some "Moderado", min := 7, max := 10, tone := .warning },
      { key := "high", label := "Alto risco",
        shortLabel := some "Alto", min := 11, max := 21, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Tisdale
