module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Goldman

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "risco-cardiaco-de-goldman"
def clinicalVersion : String := "1.1.0"
def ageRange : NumberRange := NumberRange.fromNats 40 120

structure Input where
  ageYears : Nat
  hasS3GallopOrJvd : Bool
  hasMiWithinSixMonths : Bool
  hasMoreThanFivePvcsPerMinute : Bool
  hasNonSinusRhythmOrPacs : Bool
  hasEmergencyOperation : Bool
  hasIntraperitonealIntrathoracicOrAorticOperation : Bool
  hasImportantAorticStenosis : Bool
  hasPoorGeneralMedicalCondition : Bool

def parseInput (json : Value) : Option Input := do
  let age ← ageRange.read json "ageYears"
  let ageYears ← age.toInt?
  return {
    ageYears := ageYears.toNat
    hasS3GallopOrJvd := ← json.getBool? "hasS3GallopOrJvd"
    hasMiWithinSixMonths := ← json.getBool? "hasMiWithinSixMonths"
    hasMoreThanFivePvcsPerMinute := ← json.getBool? "hasMoreThanFivePvcsPerMinute"
    hasNonSinusRhythmOrPacs := ← json.getBool? "hasNonSinusRhythmOrPacs"
    hasEmergencyOperation := ← json.getBool? "hasEmergencyOperation"
    hasIntraperitonealIntrathoracicOrAorticOperation := ← json.getBool? "hasIntraperitonealIntrathoracicOrAorticOperation"
    hasImportantAorticStenosis := ← json.getBool? "hasImportantAorticStenosis"
    hasPoorGeneralMedicalCondition := ← json.getBool? "hasPoorGeneralMedicalCondition" }

theorem rejects_invalid_age (json : Value)
    (invalid : (NumberRange.fromNats 40 120).read json "ageYears" = none) :
    parseInput json = none := by
  change ageRange.read json "ageYears" = none at invalid
  simp [parseInput, invalid]

structure Criterion where
  label : String
  present : Bool
  weight : Nat

def flagPoints (present : Bool) (weight : Nat) : Nat := if present then weight else 0

def Criterion.points (criterion : Criterion) : Nat := flagPoints criterion.present criterion.weight

def Criterion.toBreakdown (criterion : Criterion) : BreakdownItem :=
  { label := criterion.label, value := .str (if criterion.present then "sim" else "não"),
    points := some (JsonNum.ofNat criterion.points) }

def criteria (input : Input) : List Criterion :=
  [ ⟨"Idade >70 anos", decide (70 < input.ageYears), 5⟩
  , ⟨"B3 ou turgência jugular", input.hasS3GallopOrJvd, 11⟩
  , ⟨"Infarto nos últimos 6 meses", input.hasMiWithinSixMonths, 10⟩
  , ⟨">5 extrassístoles ventriculares/min", input.hasMoreThanFivePvcsPerMinute, 7⟩
  , ⟨"Ritmo não sinusal ou extrassístoles atriais", input.hasNonSinusRhythmOrPacs, 7⟩
  , ⟨"Cirurgia de emergência", input.hasEmergencyOperation, 4⟩
  , ⟨"Cirurgia intraperitoneal, intratorácica ou aórtica", input.hasIntraperitonealIntrathoracicOrAorticOperation, 3⟩
  , ⟨"Estenose aórtica importante", input.hasImportantAorticStenosis, 3⟩
  , ⟨"Estado geral ruim", input.hasPoorGeneralMedicalCondition, 3⟩
  ]

def score (input : Input) : Nat := ((criteria input).map Criterion.points).sum

inductive RiskClass where
  | i | ii | iii | iv
  deriving DecidableEq

def RiskClass.code : RiskClass → String
  | .i => "I"
  | .ii => "II"
  | .iii => "III"
  | .iv => "IV"

def RiskClass.riskPercent : RiskClass → Nat
  | .i => 1
  | .ii => 7
  | .iii => 14
  | .iv => 78

def RiskClass.tone : RiskClass → Tone
  | .i => .success
  | .ii => .warning
  | .iii | .iv => .danger

def RiskClass.severity : RiskClass → Severity
  | .i => .low
  | .ii => .moderate
  | .iii => .high
  | .iv => .critical

def classify (total : Nat) : RiskClass :=
  if total ≤ 5 then .i else if total ≤ 12 then .ii else if total ≤ 25 then .iii else .iv

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let risk := classify total
  let rate := risk.riskPercent
  { title := "Goldman"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := risk.tone
    metrics := some #[
      { label := "Complicação cardíaca grave/óbito (coorte original)", value := .num (JsonNum.ofNat rate), unit := some "%" }
    ]
    breakdown := some ((criteria input).map Criterion.toBreakdown).toArray
    interpretation :=
      { severity := risk.severity
        summary := s!"Índice de Goldman {total}: classe {risk.code}, risco histórico ~{rate}% de complicação cardíaca grave ou morte."
        recommendationLevel := .consider
        recommendations := #[
          "Não use a classe isoladamente para autorizar, cancelar ou adiar uma cirurgia; integre urgência, risco do procedimento, capacidade funcional, condições cardiovasculares ativas e avaliação perioperatória contemporânea."
        ]
        warnings := #[
          { level := .info
            message := "O índice original de Goldman (1977) foi derivado em 1.001 adultos (idade >40 anos) submetidos a procedimentos não cardíacos. As taxas históricas podem não se transportar para populações, procedimentos ou cuidados atuais." },
          { level := .info
            message := "A taxa exibida é a incidência observada na coorte original de complicações cardíacas graves com risco de vida ou morte cardíaca (incluindo infarto, edema pulmonar, arritmia ventricular e morte), não uma previsão individual de todos os eventos cardiovasculares." },
          { level := .info
            message := "Diretrizes SBC 2024, AHA/ACC 2024 e ESC 2022 citam ferramentas contemporâneas (por exemplo, RCRI, NSQIP/MICA ou AUB-HAS2 conforme o cenário) e avaliação clínica estruturada; este índice histórico não substitui essa avaliação." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("riskClass", .str risk.code),
      ("majorCardiacComplicationRiskPercent", Value.ofNat rate)] }

theorem flag_points_bound (present : Bool) (weight : Nat) : flagPoints present weight ≤ weight := by
  cases present <;> simp [flagPoints]

theorem score_le_fifty_three (input : Input) : score input ≤ 53 := by
  have := flag_points_bound (decide (70 < input.ageYears)) 5
  have := flag_points_bound input.hasS3GallopOrJvd 11
  have := flag_points_bound input.hasMiWithinSixMonths 10
  have := flag_points_bound input.hasMoreThanFivePvcsPerMinute 7
  have := flag_points_bound input.hasNonSinusRhythmOrPacs 7
  have := flag_points_bound input.hasEmergencyOperation 4
  have := flag_points_bound input.hasIntraperitonealIntrathoracicOrAorticOperation 3
  have := flag_points_bound input.hasImportantAorticStenosis 3
  have := flag_points_bound input.hasPoorGeneralMedicalCondition 3
  simp only [score, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Criterion.points]
  omega

theorem emergency_adds_four (input : Input) :
    score { input with hasEmergencyOperation := true } = score { input with hasEmergencyOperation := false } + 4 := by
  simp only [score, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Criterion.points,
    flagPoints, Bool.false_eq_true, ite_true, ite_false]
  omega

theorem historical_classes_and_percentages (total : Nat) :
    (classify total = .i ∧ (classify total).riskPercent = 1 ↔ total ≤ 5) ∧
    (classify total = .ii ∧ (classify total).riskPercent = 7 ↔ 6 ≤ total ∧ total ≤ 12) ∧
    (classify total = .iii ∧ (classify total).riskPercent = 14 ↔ 13 ≤ total ∧ total ≤ 25) ∧
    (classify total = .iv ∧ (classify total).riskPercent = 78 ↔ 26 ≤ total) := by
  unfold classify
  split
  · simp_all [RiskClass.riskPercent] <;> omega
  · split <;> (try split) <;> simp_all [RiskClass.riskPercent] <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_fifty_three", "emergency_operation_adds_four",
      "goldman_historical_class_and_rounded_cohort_rates"]
    unverifiedScope := #[
      "The app accepts age 40 as an operational boundary; the original cohort was described as older than 40.",
      "Rates are rounded historical incidences for the combined major complication or cardiac death endpoint. Predictor assessment, individual calibration and treatment decisions are outside these proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe variáveis válidas para o índice de Goldman."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "goldman-outcomes"
      citation := "Bronson DL, Halperin AK, Marwick TH. Evaluating cardiac risk in noncardiac surgery patients. Cleve Clin J Med. 1995;62:391–400."
      url := "https://www.ccjm.org/content/ccjom/62/6/391.full.pdf"
      version := "Cleveland Clinic Journal of Medicine, 1995, volume 62, Tabela 2" },
    { id := "historical-perioperative-tables"
      citation := "Fleisher LA. Pre-operative cardiac evaluation before non-cardiac surgery. Baillière’s Clinical Anaesthesiology. 1998;12:373–390. Tabelas 1–2 e Figura 2. DOI: 10.1016/S0950-3501(98)80058-5."
      url := "https://doi.org/10.1016/S0950-3501(98)80058-5"
      version := "1998, reprodução das tabelas históricas" },
    { id := "reference-1"
      citation := "Goldman L, et al. N Engl J Med. 1977;297(16):845-850. DOI: 10.1056/NEJM197710202971601."
      url := "https://doi.org/10.1056/NEJM197710202971601"
      version := "Ano(s) explicitado(s) na referência: 1977" },
    { id := "reference-2"
      citation := "Gualandro DM, et al. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590."
      url := "https://doi.org/10.36660/abc.20240590"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-3"
      citation := "Thompson A, et al. Circulation. 2024. DOI: 10.1161/CIR.0000000000001285."
      url := "https://doi.org/10.1161/CIR.0000000000001285"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-4"
      citation := "Halvorsen S, et al. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270."
      url := "https://doi.org/10.1093/eurheartj/ehac270"
      version := "Ano(s) explicitado(s) na referência: 2022" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Goldman preserva nove preditores com pesos desiguais, máximo 53, e quatro classes históricas de risco perioperatório para cirurgia não cardíaca."
      sources := #[{ sourceId := "reference-1", locator := "Goldman et al., resumo, nove fatores prognósticos, 1.001 pacientes e quatro classes" }, { sourceId := "historical-perioperative-tables", locator := "Fleisher, Tabela 1, reprodução autorizada dos nove pesos, total de 53" }, { sourceId := "goldman-outcomes", locator := "Bronson et al., Tabelas 1–2, classes e números de eventos por classe; Tabela 2, primeira linha, Goldman 1977" }]
      declarations := #["MedCalc.Calculators.Goldman.criteria", "MedCalc.Calculators.Goldman.Criterion.points", "MedCalc.Calculators.Goldman.score", "MedCalc.Calculators.Goldman.classify", "MedCalc.Calculators.Goldman.RiskClass.riskPercent"]
      theorems := #["MedCalc.Calculators.Goldman.score_le_fifty_three", "MedCalc.Calculators.Goldman.emergency_adds_four", "MedCalc.Calculators.Goldman.historical_classes_and_percentages"]
      support := .sourceVerified
      notes := "A soma máxima é 53. Na coorte original ocorreram 5/537, 21/316, 18/130 e 14/18 mortes ou complicações cardíacas maiores nas classes I a IV. Arredondadas, as frequências são 1%, 7%, 14% e 78%." },
    { id := "domain-2"
      kind := .domain
      statement := "O limite de idade aceito no formulário e as cores são escolhas operacionais; o resultado histórico não autoriza cirurgia nem substitui avaliação perioperatória atual."
      sources := #[]
      declarations := #["MedCalc.Calculators.Goldman.ageRange", "MedCalc.Calculators.Goldman.parseInput", "MedCalc.Calculators.Goldman.calculate"]
      theorems := #["MedCalc.Calculators.Goldman.rejects_invalid_age"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. A coorte original era de adultos acima de 40 anos; aceitar exatamente 40 no formulário não amplia a validação do estudo. A prova liga a faixa de idade à recusa de entradas pelo avaliador." }
  ]
  publicDocs := #[
    { toolId := some "risco-cardiaco-de-goldman"
      method := "Índice multifatorial histórico de Goldman 1977 para complicações cardíacas graves/morte em cirurgia não cardíaca."
      population := "Derivado em 1.001 pacientes >40 anos de cirurgia não cardíaca; runtime aceita idade inteira ≥40 como limite operacional."
      variant := "Goldman original com classes/percentuais históricos arredondados usados no projeto."
      calculation := "Soma dos nove pesos; máximo 53."
      thresholds := "0–5 classe I ~1%; 6–12 II ~7%; 13–25 III ~14%; >25 (≥26) IV ~78% conforme tabela histórica selecionada."
      interpretation := "Somente contexto histórico/Whitebook; para decisão atual usar avaliação perioperatória contemporânea."
      limitations := "Calibração e endpoint de 1977 não representam MACE contemporâneo. Não usar em cirurgia cardíaca."
      inputs := #[
        { label := "Idade >70", unit := "5 pontos" },
        { label := "B3/JVD", unit := "11" },
        { label := "IAM <6 meses", unit := "10" },
        { label := ">5 PVC/min", unit := "7" },
        { label := "Ritmo não sinusal/PAC", unit := "7" },
        { label := "Emergência", unit := "4" },
        { label := "Intraperitoneal/intratorácica/aórtica", unit := "3" },
        { label := "Estenose aórtica importante", unit := "3" },
        { label := "Estado geral ruim", unit := "3" }
      ]
      sources := #[
        { id := "goldman1977"
          reference := .publicContext "Goldman L, et al. Multifactorial index of cardiac risk in noncardiac surgical procedures. N Engl J Med. 1977;297:845–850." (some "https://pubmed.ncbi.nlm.nih.gov/904659/")
          role := "definition"
          supports := #["method", "population", "inputs", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "O resumo do estudo prospectivo identifica os nove preditores em 1.001 pacientes com mais de 40 anos submetidos a cirurgia não cardíaca de grande porte." },
        { id := "fleisher1998"
          reference := .evidence "historical-perioperative-tables" (some "Fleisher LA. Pre-operative cardiac evaluation before non-cardiac surgery. Baillière’s Clinical Anaesthesiology. 1998;12:373–390.") none
          role := "definition"
          supports := #["calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "As Tabelas 1 e 2 reproduzem os pesos de Goldman e Detsky. A Figura 2 usa as três classes de Detsky na avaliação perioperatória." },
        { id := "bronson1995"
          reference := .evidence "goldman-outcomes" none none
          role := "context"
          supports := #["thresholds", "interpretation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "A primeira linha da Tabela 2 reproduz a coorte original. As frequências de morte ou complicação cardíaca maior variaram de 5/537 na classe I a 14/18 na classe IV." },
        { id := "sbc2024"
          reference := .publicContext "Sociedade Brasileira de Cardiologia. Diretriz de Avaliação Cardiovascular Perioperatória 2024." (some "https://www.scielo.br/j/abc/a/NPrb8bhPV5J7bMDcqKT3SQr/")
          role := "context"
          supports := #["population", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Diretriz atual conferida: RCRI/AUB-HAS2 no não-cardíaco; VSG-CRI especificamente em cirurgia vascular arterial; capacidade funcional e condições instáveis permanecem separadas." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Pesos e classes correspondem à tabela histórica auditada; diretriz atual é contexto, não recalibração." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let classes : Array RiskClass := #[.i, .ii, .iii, .iv]
  let scoreSchema := (NumberRange.fromNats 0 53).schema true
  let riskSchema := .obj #[("type", .str "integer"), ("enum", .arr (classes.map fun risk => Value.ofNat risk.riskPercent))]
  { id := calculatorId
    name := "Índice de Risco Cardíaco de Goldman"
    category := "perioperative-anesthesia"
    description := "Índice multifatorial histórico de Goldman (1977) para complicações cardíacas graves ou morte em adultos submetidos a cirurgia não cardíaca; não é uma recomendação de conduta."
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Bronson DL, Halperin AK, Marwick TH. Evaluating cardiac risk in noncardiac surgery patients. Cleve Clin J Med. 1995;62:391–400.",
      "Fleisher LA. Pre-operative cardiac evaluation before non-cardiac surgery. Baillière’s Clinical Anaesthesiology. 1998;12:373–390. Tabelas 1–2 e Figura 2. DOI: 10.1016/S0950-3501(98)80058-5.",
      "Goldman L, et al. N Engl J Med. 1977;297(16):845-850. DOI: 10.1056/NEJM197710202971601.",
      "Gualandro DM, et al. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590.",
      "Thompson A, et al. Circulation. 2024. DOI: 10.1161/CIR.0000000000001285.",
      "Halvorsen S, et al. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270."
    ]
    inputSchemaJson := Schema.object (#[ ("ageYears", ageRange.schema true) ] ++
      (#["hasS3GallopOrJvd", "hasMiWithinSixMonths", "hasMoreThanFivePvcsPerMinute", "hasNonSinusRhythmOrPacs",
        "hasEmergencyOperation", "hasIntraperitonealIntrathoracicOrAorticOperation", "hasImportantAorticStenosis",
        "hasPoorGeneralMedicalCondition"].map fun name => (name, Schema.boolean)))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("riskClass", Schema.stringEnum (classes.map RiskClass.code)),
      ("majorCardiacComplicationRiskPercent", riskSchema)
    ] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Goldman
