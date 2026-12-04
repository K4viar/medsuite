module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Detsky

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "risco-cardiaco-de-detsky"
def clinicalVersion : String := "1.1.0"
def ageRange : NumberRange := NumberRange.fromNats 40 120

structure Finding (unitCount : Nat) where
  code : String
  label : String
  units : Fin unitCount

def infarctionOptions : Array (Finding 3) := #[
  ⟨"none", "não", 0⟩, ⟨"more-than-6-months", ">6 meses", 1⟩, ⟨"within-6-months", "≤6 meses", 2⟩
]

def anginaOptions : Array (Finding 5) := #[⟨"none", "não", 0⟩, ⟨"ccs-iii", "CCS III", 2⟩, ⟨"ccs-iv", "CCS IV", 4⟩]

def edemaOptions : Array (Finding 3) := #[
  ⟨"none", "não", 0⟩, ⟨"ever", "prévio (>1 semana)", 1⟩, ⟨"within-week", "≤1 semana", 2⟩
]

structure Input where
  ageYears : Nat
  miTiming : Finding 3
  hasUnstableAnginaWithinSixMonths : Bool
  anginaStatus : Finding 5
  pulmonaryEdemaTiming : Finding 3
  hasSuspectedCriticalAorticStenosis : Bool
  hasNonSinusRhythmOrMoreThanPacs : Bool
  hasMoreThanFivePvcsPerMinute : Bool
  hasEmergencySurgery : Bool
  hasPoorGeneralMedicalStatus : Bool

def readFinding (json : Value) (key : String) (options : Array (Finding unitCount)) : Option (Finding unitCount) := do
  let code ← json.getStr? key
  options.find? (fun option => option.code == code)

def parseInput (json : Value) : Option Input := do
  let age ← ageRange.read json "ageYears"
  let ageYears ← age.toInt?
  return {
    ageYears := ageYears.toNat
    miTiming := ← readFinding json "miTiming" infarctionOptions
    hasUnstableAnginaWithinSixMonths := ← json.getBool? "hasUnstableAnginaWithinSixMonths"
    anginaStatus := ← readFinding json "anginaStatus" anginaOptions
    pulmonaryEdemaTiming := ← readFinding json "pulmonaryEdemaTiming" edemaOptions
    hasSuspectedCriticalAorticStenosis := ← json.getBool? "hasSuspectedCriticalAorticStenosis"
    hasNonSinusRhythmOrMoreThanPacs := ← json.getBool? "hasNonSinusRhythmOrMoreThanPacs"
    hasMoreThanFivePvcsPerMinute := ← json.getBool? "hasMoreThanFivePvcsPerMinute"
    hasEmergencySurgery := ← json.getBool? "hasEmergencySurgery"
    hasPoorGeneralMedicalStatus := ← json.getBool? "hasPoorGeneralMedicalStatus" }

structure Criterion where
  name : String
  answer : String
  units : Nat

def flagUnits (present : Bool) (weight : Nat) : Nat := if present then weight else 0

def Criterion.flag (name : String) (present : Bool) (weight : Nat) : Criterion :=
  { name, answer := if present then "sim" else "não", units := flagUnits present weight }

def Finding.criterion (finding : Finding unitCount) (name : String) : Criterion :=
  { name, answer := finding.label, units := finding.units.val }

def Criterion.toBreakdown (criterion : Criterion) : BreakdownItem :=
  { label := criterion.name, value := .str criterion.answer, points := some (JsonNum.ofNat (5 * criterion.units)) }

def criteria (input : Input) : List Criterion :=
  [ .flag "Idade >70 anos" (decide (70 < input.ageYears)) 1
  , input.miTiming.criterion "Infarto prévio"
  , .flag "Angina instável nos últimos 6 meses" input.hasUnstableAnginaWithinSixMonths 2
  , input.anginaStatus.criterion "Angina"
  , input.pulmonaryEdemaTiming.criterion "Edema pulmonar alveolar"
  , .flag "Estenose aórtica crítica suspeita" input.hasSuspectedCriticalAorticStenosis 4
  , .flag "Ritmo não sinusal ou extrassístoles atriais" input.hasNonSinusRhythmOrMoreThanPacs 1
  , .flag ">5 extrassístoles ventriculares/min" input.hasMoreThanFivePvcsPerMinute 1
  , .flag "Cirurgia de emergência" input.hasEmergencySurgery 2
  , .flag "Estado geral ruim" input.hasPoorGeneralMedicalStatus 1
  ]

def score (input : Input) : Nat := 5 * ((criteria input).map Criterion.units).sum

inductive RiskClass where
  | i | ii | iii
  deriving DecidableEq

def RiskClass.code : RiskClass → String
  | .i => "I"
  | .ii => "II"
  | .iii => "III"

def RiskClass.label : RiskClass → String
  | .i => "baixo"
  | .ii => "moderado"
  | .iii => "alto"

def RiskClass.tone : RiskClass → Tone
  | .i => .success
  | .ii => .warning
  | .iii => .danger

def RiskClass.severity : RiskClass → Severity
  | .i => .low
  | .ii => .moderate
  | .iii => .high

def classify (total : Nat) : RiskClass :=
  if total ≤ 15 then .i else if total ≤ 30 then .ii else .iii

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let risk := classify total
  { title := "Detsky"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := risk.tone
    metrics := some #[{ label := "Classe de risco", value := .str risk.code }]
    breakdown := some ((criteria input).map Criterion.toBreakdown).toArray
    interpretation :=
      { severity := risk.severity
        summary := s!"Índice de Detsky {total}: classe {risk.code}, risco histórico {risk.label}."
        recommendationLevel := .consider
        recommendations := #[
          "Não use a classe isoladamente para autorizar, cancelar ou adiar uma cirurgia; integre urgência, risco do procedimento, capacidade funcional, condições cardiovasculares ativas e avaliação perioperatória contemporânea."
        ]
        warnings := #[
          { level := .info
            message := "O índice modificado de Detsky (1986) foi derivado/validado em adultos com idade ≥40 anos encaminhados para avaliação antes de cirurgia não cardíaca. As estimativas podem não se transportar para populações, procedimentos ou cuidados atuais." },
          { level := .info
            message := "O endpoint histórico inclui infarto, edema pulmonar agudo, taquicardia ou fibrilação ventricular que exigisse cardioversão, morte cardíaca e piora ou novo quadro de insuficiência cardíaca/coronária; a classe não é uma probabilidade individual." },
          { level := .info
            message := "No algoritmo ACP histórico, classes II e III foram tratadas como maior risco; classe I ainda dependia de variáveis clínicas adicionais. Diretrizes SBC 2024, AHA/ACC 2024 e ESC 2022 priorizam avaliação clínica estruturada e ferramentas contemporâneas conforme o cenário." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("riskClass", .str risk.code)] }

theorem flag_units_bound (present : Bool) (weight : Nat) : flagUnits present weight ≤ weight := by
  cases present <;> simp [flagUnits]

theorem score_le_one_hundred (input : Input) : score input ≤ 100 := by
  have := input.miTiming.units.isLt
  have := input.anginaStatus.units.isLt
  have := input.pulmonaryEdemaTiming.units.isLt
  have := flag_units_bound (decide (70 < input.ageYears)) 1
  have := flag_units_bound input.hasUnstableAnginaWithinSixMonths 2
  have := flag_units_bound input.hasSuspectedCriticalAorticStenosis 4
  have := flag_units_bound input.hasNonSinusRhythmOrMoreThanPacs 1
  have := flag_units_bound input.hasMoreThanFivePvcsPerMinute 1
  have := flag_units_bound input.hasEmergencySurgery 2
  have := flag_units_bound input.hasPoorGeneralMedicalStatus 1
  simp only [score, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Criterion.flag, Finding.criterion]
  omega

theorem score_multiple_of_five (input : Input) : 5 ∣ score input := ⟨_, rfl⟩

theorem historical_class_bands (input : Input) :
    (classify (score input) = .i ↔ score input ≤ 15) ∧
    (classify (score input) = .ii ↔ 20 ≤ score input ∧ score input ≤ 30) ∧
    (classify (score input) = .iii ↔ 35 ≤ score input) := by
  obtain ⟨steps, exactScore⟩ := score_multiple_of_five input
  unfold classify
  split
  · simp_all <;> omega
  · split <;> simp_all <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_one_hundred", "all_totals_are_multiples_of_five",
      "historical_0_to_15_20_to_30_and_35_plus_class_bands"]
    unverifiedScope := #[
      "The app retains the six-month unstable-angina question in the AAFP adaptation. An authorized reproduction of the JGIM 1986 table instead uses less than three months.",
      "The app retains inclusive MI and edema timings and the existing separate unstable-angina and CCS terms. Clinical descriptor assessment, perioperative transportability and treatment decisions are outside these proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe variáveis válidas para o índice de Detsky."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "historical-perioperative-tables"
        citation := "Fleisher LA. Pre-operative cardiac evaluation before non-cardiac surgery. Baillière’s Clinical Anaesthesiology. 1998;12:373–390. Tabelas 1–2 e Figura 2. DOI: 10.1016/S0950-3501(98)80058-5."
        url := "https://doi.org/10.1016/S0950-3501(98)80058-5"
        version := "1998, reprodução das tabelas históricas" },
      { id := "reference-1"
        citation := "Detsky AS, et al. Arch Intern Med. 1986;146(11):2131-2134. PMID: 3778043."
        url := "https://pubmed.ncbi.nlm.nih.gov/3778043/"
        version := "1986" },
      { id := "reference-2"
        citation := "Detsky AS, et al. J Gen Intern Med. 1986;1:211-219. DOI: 10.1007/BF02596184."
        url := "https://doi.org/10.1007/BF02596184"
        version := "1986" },
      { id := "reference-3"
        citation := "Karnath BM. Am Fam Physician. 2002;66(10):1889-1896. https://www.aafp.org/pubs/afp/issues/2002/1115/p1889.html"
        url := "https://www.aafp.org/pubs/afp/issues/2002/1115/p1889.html"
        version := "2002" },
      { id := "reference-4"
        citation := "Gualandro DM, et al. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590."
        url := "https://doi.org/10.36660/abc.20240590"
        version := "2024" },
      { id := "reference-5"
        citation := "Thompson A, et al. Circulation. 2024. DOI: 10.1161/CIR.0000000000001285."
        url := "https://doi.org/10.1161/CIR.0000000000001285"
        version := "2024" },
      { id := "reference-6"
        citation := "Halvorsen S, et al. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270."
        url := "https://doi.org/10.1093/eurheartj/ehac270"
        version := "2022" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Detsky soma pesos de idade, infarto, angina CCS/instável, edema pulmonar, estenose aórtica, arritmia, urgência e estado clínico geral; pesos são múltiplos de 5 e total máximo 100."
        sources := #[{ sourceId := "reference-2", locator := "Detsky et al., avaliação prospectiva do índice multifatorial modificado em cirurgia não cardíaca" }, { sourceId := "reference-3", locator := "AAFP, Tabela 1, reprodução autorizada da tabela de Detsky, J Gen Intern Med 1986, p. 213" }]
        declarations := #["MedCalc.Calculators.Detsky.criteria", "MedCalc.Calculators.Detsky.score", "MedCalc.Calculators.Detsky.infarctionOptions", "MedCalc.Calculators.Detsky.anginaOptions", "MedCalc.Calculators.Detsky.edemaOptions"]
        theorems := #["MedCalc.Calculators.Detsky.score_le_one_hundred", "MedCalc.Calculators.Detsky.score_multiple_of_five"]
        support := .sourceVerified
        notes := "Conferidos os pesos de cada item, incluindo 5/10 para idade do infarto e edema pulmonar, 10/20 para angina III/IV e 20 para estenose aórtica crítica. O teto de 100 decorre desses pesos e da exclusão mútua das alternativas de cada item." },
      { id := "classification-1"
        kind := .classification
        statement := "Classes históricas: 0–15 I, 20–30 II, >30 III; o domínio do app começa aos 40 anos e a classe não autoriza nem cancela cirurgia."
        sources := #[{ sourceId := "reference-1", locator := "Detsky et al., avaliação pré-operatória de adultos encaminhados para cirurgia não cardíaca" }, { sourceId := "historical-perioperative-tables", locator := "Figura 2, via do American College of Physicians de Palda e Detsky, classe I 0–15, II 20–30, III maior que 30" }]
        declarations := #["MedCalc.Calculators.Detsky.classify", "MedCalc.Calculators.Detsky.parseInput", "MedCalc.Calculators.Detsky.calculate"]
        theorems := #["MedCalc.Calculators.Detsky.historical_class_bands"]
        support := .sourceVerified
        notes := "A soma só produz múltiplos de cinco. O intervalo da classe II inicia em 20. A decisão de operar exige a avaliação completa e não decorre do escore de forma isolada." }
    ]
    publicDocs := #[
      { toolId := some "risco-cardiaco-de-detsky"
        method := "Índice cardíaco modificado de Detsky 1986 para eventos perioperatórios em cirurgia não cardíaca."
        population := "Validação em 455 adultos referenciados antes de cirurgia maior/menor; runtime exige idade ≥40 conforme população auditada."
        variant := "Detsky modificado 1986 com tabela de pontos e três classes históricas."
        calculation := "Soma dos pesos; fatores como angina instável e classe CCS são aditivos quando ambos informados."
        thresholds := "0–15 classe I; 20–30 classe II; >30 classe III. Pontos vêm em múltiplos de 5, portanto 16–19 não ocorre com a tabela implementada."
        interpretation := "Índice histórico; não é porcentagem nem autorização/cancelamento de cirurgia ou pedido de exame."
        limitations := "Ferramentas/guidelines atuais superam esse modelo para muitas decisões. Não foi derivado em pediatria ou cirurgia cardíaca."
        inputs := #[
          { label := "Idade >70", unit := "5" },
          { label := "IAM ≤6m/>6m", unit := "10/5" },
          { label := "Angina instável <6m", unit := "10" },
          { label := "CCS III/IV", unit := "10/20" },
          { label := "Edema pulmonar ≤1 semana/prévio", unit := "10/5" },
          { label := "Estenose aórtica crítica", unit := "20" },
          { label := "Ritmo/PVC", unit := "5 cada" },
          { label := "Emergência", unit := "10" },
          { label := "Estado geral ruim", unit := "5" }
        ]
        sources := #[
          { id := "detsky1986"
            reference := .publicContext "Detsky AS, et al. Predicting cardiac complications in patients undergoing non-cardiac surgery. J Gen Intern Med. 1986;1:211–219." (some "https://pubmed.ncbi.nlm.nih.gov/3772593/")
            role := "definition"
            supports := #["method", "population", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Validação prospectiva em 455 pacientes e natureza do índice modificado confirmadas; tabela de pontos/classes foi conferida em resumo clínico citado pelo projeto." },
          { id := "fleisher1998"
            reference := .evidence "historical-perioperative-tables" (some "Fleisher LA. Pre-operative cardiac evaluation before non-cardiac surgery. Baillière’s Clinical Anaesthesiology. 1998;12:373–390.") none
            role := "definition"
            supports := #["calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "As Tabelas 1 e 2 reproduzem os pesos de Goldman e Detsky. A Figura 2 usa as três classes de Detsky na avaliação perioperatória." },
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
            summary := "Pesos e classes do runtime correspondem à tabela modificada auditada; contexto atual é mantido separado." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0),
    ("maximum", Value.ofNat 100), ("multipleOf", Value.ofNat 5)]
  { id := calculatorId
    name := "Índice de Risco Cardíaco de Detsky"
    category := "perioperative-anesthesia"
    description := "Índice histórico modificado de Detsky (1986) para eventos cardíacos perioperatórios em adultos submetidos a cirurgia não cardíaca; não é uma recomendação de conduta."
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Fleisher LA. Pre-operative cardiac evaluation before non-cardiac surgery. Baillière’s Clinical Anaesthesiology. 1998;12:373–390. Tabelas 1–2 e Figura 2. DOI: 10.1016/S0950-3501(98)80058-5.",
      "Detsky AS, et al. Arch Intern Med. 1986;146(11):2131-2134. PMID: 3778043.",
      "Detsky AS, et al. J Gen Intern Med. 1986;1:211-219. DOI: 10.1007/BF02596184.",
      "Karnath BM. Am Fam Physician. 2002;66(10):1889-1896. https://www.aafp.org/pubs/afp/issues/2002/1115/p1889.html",
      "Gualandro DM, et al. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590.",
      "Thompson A, et al. Circulation. 2024. DOI: 10.1161/CIR.0000000000001285.",
      "Halvorsen S, et al. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270."
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true), ("miTiming", Schema.stringEnum (infarctionOptions.map Finding.code)),
      ("hasUnstableAnginaWithinSixMonths", Schema.boolean), ("anginaStatus", Schema.stringEnum (anginaOptions.map Finding.code)),
      ("pulmonaryEdemaTiming", Schema.stringEnum (edemaOptions.map Finding.code)),
      ("hasSuspectedCriticalAorticStenosis", Schema.boolean), ("hasNonSinusRhythmOrMoreThanPacs", Schema.boolean),
      ("hasMoreThanFivePvcsPerMinute", Schema.boolean), ("hasEmergencySurgery", Schema.boolean), ("hasPoorGeneralMedicalStatus", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("riskClass", Schema.stringEnum (#[RiskClass.i, .ii, .iii].map RiskClass.code))] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Detsky
