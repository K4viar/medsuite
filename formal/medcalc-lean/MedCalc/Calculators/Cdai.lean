module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Cdai

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "atividade-da-doenca-de-crohn-cdai"
def clinicalVersion := "1.1.1"

private def stoolRange := NumberRange.fromNats 0 9007199254740991
private def painRange := NumberRange.fromNats 0 (7 * 3)
private def wellbeingRange := NumberRange.fromNats 0 (7 * 4)
private def complicationRange := NumberRange.fromNats 0 6

inductive Sex where
  | male | female
  deriving DecidableEq

inductive Mass where
  | none | questionable | definite
  deriving DecidableEq

def Mass.key : Mass → String
  | .none => "none"
  | .questionable => "questionable"
  | .definite => "definite"

structure Input where
  isAdult : Bool
  stools : Nat
  pain : Nat
  wellbeing : Nat
  complications : Nat
  antidiarrheal : Bool
  mass : Mass
  sex : Sex
  hematocrit : JsonNum
  currentWeight : JsonNum
  standardWeight : JsonNum

private def readCount (range : NumberRange) (json : Value) (key : String) : Option Nat := do
  let number ← range.read json key
  return (← number.toInt?).toNat

private def readPositive (json : Value) (key : String) : Option JsonNum := do
  let number ← json.getNum? key
  let value := number.toFloat
  if value.isFinite && decide (0 < value) then some number else none

def parseInput (json : Value) : Option Input := do
  let adult ← json.getBool? "isAdult"
  let stools ← readCount stoolRange json "liquidStoolsSevenDays"
  let pain ← readCount painRange json "abdominalPainSevenDaySum"
  let wellbeing ← readCount wellbeingRange json "wellbeingSevenDaySum"
  let complications ← readCount complicationRange json "complicationsCount"
  let antidiarrheal ← json.getBool? "hasAntidiarrhealUse"
  let mass ← match json.getStr? "abdominalMass" with
    | some "none" => some Mass.none
    | some "questionable" => some Mass.questionable
    | some "definite" => some Mass.definite
    | _ => none
  let sex ← match json.getStr? "sex" with
    | some "male" => some Sex.male
    | some "female" => some Sex.female
    | _ => none
  let hematocrit ← readPositive json "hematocritPercent"
  if hematocrit.toFloat > 100 then none else
    let currentWeight ← readPositive json "currentWeightKg"
    let standardWeight ← readPositive json "standardWeightKg"
    return ⟨adult, stools, pain, wellbeing, complications, antidiarrheal, mass, sex,
      hematocrit, currentWeight, standardWeight⟩

def stoolPoints (count : Nat) : Nat := 2 * count
def painPoints (dailySum : Nat) : Nat := 5 * dailySum
def wellbeingPoints (dailySum : Nat) : Nat := 7 * dailySum
def complicationPoints (groups : Nat) : Nat := 20 * groups

def antidiarrhealPoints (taken : Bool) : Nat := if taken then 30 else 0

def massPoints : Mass → Nat
  | .none => 0
  | .questionable => 20
  | .definite => 50

def referenceHematocrit : Sex → Nat
  | .male => 47
  | .female => 42

theorem one_more_discrete_unit (count : Nat) :
    stoolPoints (count + 1) = stoolPoints count + 2 ∧
    painPoints (count + 1) = painPoints count + 5 ∧
    wellbeingPoints (count + 1) = wellbeingPoints count + 7 ∧
    complicationPoints (count + 1) = complicationPoints count + 20 := by
  simp [stoolPoints, painPoints, wellbeingPoints, complicationPoints, Nat.mul_add]

theorem discrete_daily_bounds (input : Input) (pain : input.pain ≤ 7 * 3)
    (wellbeing : input.wellbeing ≤ 7 * 4) (complications : input.complications ≤ 6) :
    painPoints input.pain ≤ 105 ∧ wellbeingPoints input.wellbeing ≤ 196 ∧
      complicationPoints input.complications ≤ 120 := by
  unfold painPoints wellbeingPoints complicationPoints
  omega

theorem medication_mass_reference_weights :
    antidiarrhealPoints false = 0 ∧ antidiarrhealPoints true = 30 ∧
    massPoints .none = 0 ∧ massPoints .questionable = 2 * 10 ∧ massPoints .definite = 5 * 10 ∧
    referenceHematocrit .male = 47 ∧ referenceHematocrit .female = 42 := by decide

def hematocritPoints (input : Input) : Float :=
  (Float.ofNat (referenceHematocrit input.sex) - input.hematocrit.toFloat) * 6

def weightPoints (input : Input) : Float :=
  (1 - input.currentWeight.toFloat / input.standardWeight.toFloat) * 100

def rawScore (input : Input) : Float :=
  Float.ofNat (stoolPoints input.stools) +
  Float.ofNat (painPoints input.pain) +
  Float.ofNat (wellbeingPoints input.wellbeing) +
  Float.ofNat (complicationPoints input.complications) +
  Float.ofNat (antidiarrhealPoints input.antidiarrheal) +
  Float.ofNat (massPoints input.mass) +
  hematocritPoints input +
  weightPoints input

inductive Activity where
  | remission | mild | moderateSevere | severe
  deriving DecidableEq

def classify (raw : Float) : Activity :=
  if raw < 150 then .remission
  else if raw < 220 then .mild
  else if raw ≤ 450 then .moderateSevere
  else .severe

theorem activity_bands (raw : Float) :
    (classify raw = .remission ↔ raw < 150) ∧
    (classify raw = .mild ↔ ¬raw < 150 ∧ raw < 220) ∧
    (classify raw = .moderateSevere ↔ ¬raw < 150 ∧ ¬raw < 220 ∧ raw ≤ 450) ∧
    (classify raw = .severe ↔ ¬raw < 150 ∧ ¬raw < 220 ∧ ¬raw ≤ 450) := by
  by_cases a : raw < 150 <;> by_cases b : raw < 220 <;> by_cases c : raw ≤ 450 <;>
    simp [classify, a, b, c]

private def Activity.key : Activity → String
  | .remission => "remission"
  | .mild => "mild"
  | .moderateSevere => "moderate-severe"
  | .severe => "severe"

private def Activity.label : Activity → String
  | .remission => "remissão"
  | .mild => "atividade leve"
  | .moderateSevere => "atividade moderada a grave"
  | .severe => "atividade muito grave"

private def Activity.severity : Activity → Severity
  | .remission => .none
  | .mild => .low
  | .moderateSevere => .high
  | .severe => .critical

private def Activity.tone : Activity → Tone
  | .remission => .success
  | .mild => .info
  | .moderateSevere | .severe => .danger

private def row (label : String) (value points : Nat) : BreakdownItem :=
  { label, value := .num (JsonNum.ofNat value), points := some (JsonNum.ofNat points) }

def calculate (input : Input) : Option SimpleClinicalResult := do
  let raw := rawScore input
  let roundedScore := roundFloatTo raw 1
  let roundedWeight := roundFloatTo (weightPoints input) 1
  if !(roundedScore.isFinite && roundedWeight.isFinite) then none else
    let score := toJsonNum roundedScore
    let weight := toJsonNum roundedWeight
    let activity := classify raw
    return {
      title := "CDAI"
      value := .num score
      unit := some "pontos"
      tone := activity.tone
      metrics := some #[
        { label := "Evacuações líquidas", value := .num (JsonNum.ofNat input.stools), unit := some "em 7 dias" },
        { label := "Complicações", value := .num (JsonNum.ofNat input.complications) },
        { label := "Déficit de peso", value := .num weight, unit := some "pontos" }
      ]
      breakdown := some #[
        row "Evacuações líquidas x2" input.stools (stoolPoints input.stools),
        row "Dor abdominal x5" input.pain (painPoints input.pain),
        row "Bem-estar x7" input.wellbeing (wellbeingPoints input.wellbeing),
        row "Complicações listadas x20" input.complications (complicationPoints input.complications),
        { label := "Difenoxilato/loperamida para diarreia"
          value := .str (if input.antidiarrheal then "sim" else "não")
          points := some (JsonNum.ofNat (antidiarrhealPoints input.antidiarrheal)) },
        { label := "Massa abdominal x10", value := .str input.mass.key
          points := some (JsonNum.ofNat (massPoints input.mass)) },
        { label := "Hematócrito", value := .num input.hematocrit, unit := some "%"
          points := some (toJsonNum (roundFloatTo (hematocritPoints input) 1)) },
        { label := "Peso atual/padrão"
          value := .str s!"{formatInputNumber input.currentWeight}/{formatInputNumber input.standardWeight} kg"
          points := some weight }
      ]
      interpretation := {
        severity := activity.severity
        summary := s!"CDAI {formatInputNumber score}: {activity.label}."
        recommendationLevel := if 150 ≤ raw then .recommend else .consider
        recommendations := #[
          "Use preferencialmente com diário de sete dias completo e avaliação objetiva de inflamação quando indicada."
        ]
        warnings := #[
          { level := .info
            message := "O CDAI segue ECCO–ESGAR: remissão abaixo de 150 e atividade leve a partir de 150. A faixa moderada a grave começa em 220, conforme o limiar da FDA. A convenção histórica de Best inclui 150 na remissão." },
          { level := .caution
            message := "Esta implementação do CDAI clássico é restrita a adultos e não deve ser extrapolada para crianças." },
          { level := .info
            message := "CDAI correlaciona-se pouco com inflamação objetiva e é menos preciso em doença fistulizante/estenosante, estoma ou ressecção ileocolônica extensa." }
        ] }
      extraFields := #[("score", .num score), ("activityBand", .str activity.key)] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "incomplete_diary_has_no_input", "response_requires_adult_scope_and_finite_calculation",
      "calculation_requires_finite_score_and_weight_term",
      "source_discrete_domain_weights_and_daily_sum_bounds",
      "fixed_medication_mass_and_sex_specific_hematocrit_weights",
      "four_nonoverlapping_activity_rules_on_the_unrounded_score"
    ]
    unverifiedScope := #[
      "The adult seven-day diary, six complication groups, and choice of standard weight rely on the caller. The score does not establish objective inflammation.",
      "The signed hematocrit and weight deficits, order of binary64 operations, decimal rounding, and runtime agreement are checked empirically. Weight inputs that make the score or weight deficit nonfinite return INVALID_INPUT.",
      "Best et al. described scores up to 150 as quiescent. These presentation bands keep the FDA trial convention of remission below 150 and moderate to severe activity from 220 through 450."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Confirme o escopo adulto e informe os oito domínios do CDAI."
  | some input =>
    if !input.isAdult then errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "CDAI não aplicável a menores de 18 anos nesta implementação adulta."
    else match calculate input with
      | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
          "Os pesos informados excedem o intervalo numérico do cálculo do CDAI."
      | some result => okEnvelope calculatorId clinicalVersion verification result.toJson

private def positiveNumber : Value := .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]

theorem incomplete_diary_has_no_input (json : Value)
    (missing : json.getNum? "liquidStoolsSevenDays" = none ∨ json.getNum? "abdominalPainSevenDaySum" = none ∨
      json.getNum? "wellbeingSevenDaySum" = none) : parseInput json = none := by
  rcases missing with h | h | h <;>
    simp [parseInput, readCount, NumberRange.read, h, Option.bind_assoc]

theorem calculation_requires_finite_score_and_weight_term (input : Input) :
    (∃ result, calculate input = some result) ↔
      (roundFloatTo (rawScore input) 1).isFinite = true ∧ (roundFloatTo (weightPoints input) 1).isFinite = true := by
  cases scoreFinite : (roundFloatTo (rawScore input) 1).isFinite <;>
    cases weightFinite : (roundFloatTo (weightPoints input) 1).isFinite <;>
    simp [calculate, scoreFinite, weightFinite]

theorem response_requires_adult_scope_and_finite_calculation (json : Value) :
    (evaluateJson json).getBool? "ok" = some true ↔ ∃ input result,
      parseInput json = some input ∧ input.isAdult = true ∧ calculate input = some result := by
  cases parsed : parseInput json with
  | none => simp [evaluateJson, parsed]; decide
  | some input =>
    cases adult : input.isAdult <;> cases result : calculate input <;> simp [evaluateJson, parsed, adult, result] <;> first | rfl | decide

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Best WR, et al. Gastroenterology. 1976;70(3):439-444. https://pubmed.ncbi.nlm.nih.gov/1248701/"
        url := "https://pubmed.ncbi.nlm.nih.gov/1248701/"
        version := "1976" },
      { id := "reference-2"
        citation := "FDA. Crohn’s Disease: Developing Drugs for Treatment. Draft guidance, April 2022, Appendix Table 1. https://www.fda.gov/media/158001/download"
        url := "https://www.fda.gov/media/158001/download#page=15"
        version := "FDA draft guidance, abril de 2022; Appendix Table 1" },
      { id := "reference-3"
        citation := "FDA. Adalimumab prescribing information, adult Crohn's disease studies. https://www.accessdata.fda.gov/drugsatfda_docs/label/2023/761219s006s007s008lbl.pdf"
        url := "https://www.accessdata.fda.gov/drugsatfda_docs/label/2023/761219s006s007s008lbl.pdf"
        version := "YUFLYMA (adalimumabe-aaty), bula FDA revisada em 12/2023, BLA 761219, §14.5, estudos em adultos com doença de Crohn" },
      { id := "reference-4"
        citation := "Feuerstein JD, et al. AGA Clinical Practice Guidelines. Gastroenterology. 2021;160(7):2496-2508, Table 1. DOI: 10.1053/j.gastro.2021.04.022"
        url := "https://doi.org/10.1053/j.gastro.2021.04.022"
        version := "2021" },
      { id := "reference-5"
        citation := "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline on Diagnostics and Monitoring of IBD: Part 2. 2025. DOI: 10.1093/ecco-jcc/jjaf107"
        url := "https://doi.org/10.1093/ecco-jcc/jjaf107"
        version := "2025" },
      { id := "ecco-activity"
        citation := "ECCO-ESGAR Guideline Part 2 (2019). Table 1.2, Grading of disease activity in Crohn’s disease. DOI: 10.1093/ecco-jcc/jjy114."
        url := "https://academic.oup.com/view-large/123919283"
        version := "2019" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "CDAI soma oito termos: evacuações×2, dor×5, bem-estar×7, complicações×20, difenoxilato/loperamida×30, massa (0/2/5)×10, (47 ou 42−hematócrito)×6 e 100×(1−peso/peso padrão). Sintomas usam sete dias."
        sources := #[{ sourceId := "reference-2", locator := "Appendix, Table 1, p. impressa 12 (PDF p. 15)" }]
        declarations := #["MedCalc.Calculators.Cdai.stoolPoints", "MedCalc.Calculators.Cdai.painPoints", "MedCalc.Calculators.Cdai.wellbeingPoints", "MedCalc.Calculators.Cdai.complicationPoints", "MedCalc.Calculators.Cdai.antidiarrhealPoints", "MedCalc.Calculators.Cdai.massPoints", "MedCalc.Calculators.Cdai.referenceHematocrit", "MedCalc.Calculators.Cdai.hematocritPoints", "MedCalc.Calculators.Cdai.weightPoints", "MedCalc.Calculators.Cdai.rawScore"]
        theorems := #["MedCalc.Calculators.Cdai.one_more_discrete_unit", "MedCalc.Calculators.Cdai.discrete_daily_bounds", "MedCalc.Calculators.Cdai.medication_mass_reference_weights"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Tabela FDA de abril de 2022 conferida, inclusive sinais dos termos de hematócrito/peso e soma ponderada. É draft de desenvolvimento de fármacos, não diretriz terapêutica vigente." },
      { id := "classification-1"
        kind := .classification
        statement := "Classificação usa <150, 150–<220, 220–450 e >450; atividade por CDAI não substitui avaliação objetiva da inflamação ou complicações."
        sources := #[{ sourceId := "ecco-activity", locator := "Table 1.2, CDAI 150–220, 220–450 e >450" }, { sourceId := "reference-2", locator := "FDA, Developing Drugs for Treatment of Crohn’s Disease, p. 6 do PDF, total de pelo menos 220" }, { sourceId := "reference-1", locator := "Best 1976, Results, limites de quiescência e de atividade grave" }]
        declarations := #["MedCalc.Calculators.Cdai.classify", "MedCalc.Calculators.Cdai.calculate"]
        theorems := #["MedCalc.Calculators.Cdai.activity_bands"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: a ECCO descreve 150–220 e 220–450 com sobreposição gráfica em 220. A FDA usa pelo menos 220 na população de atividade moderada a grave. O runtime atribui 220 a esse grupo e >450 ao superior." },
      { id := "domain-1"
        kind := .domain
        statement := "O avaliador exige adulto, diário de sete dias e valores válidos; não impõe teto inventado para evacuações/peso nem trunca a zero termos negativos da fórmula."
        sources := #[]
        declarations := #["MedCalc.Calculators.Cdai.parseInput", "MedCalc.Calculators.Cdai.rawScore", "MedCalc.Calculators.Cdai.calculate", "MedCalc.Calculators.Cdai.evaluateJson"]
        theorems := #["MedCalc.Calculators.Cdai.incomplete_diary_has_no_input", "MedCalc.Calculators.Cdai.calculation_requires_finite_score_and_weight_term", "MedCalc.Calculators.Cdai.response_requires_adult_scope_and_finite_calculation"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente. Faixas de porcentagem, tipos e finitude são restrições técnicas; peso padrão deve vir do protocolo clínico. As três somas do diário precisam estar presentes. O avaliador exige declaração de adulto e cálculo representável para retornar sucesso. O sistema recebe os totais de sete dias informados." }
    ]
    publicDocs := #[
      { toolId := some "atividade-da-doenca-de-crohn-cdai"
        method := "CDAI clássico de oito domínios com diário de sete dias."
        population := "Adultos com doença de Crohn."
        variant := "CDAI adulto clássico; faixas de exibição contemporâneas."
        calculation := "2 × fezes + 5 × dor + 7 × bem-estar + 20 × complicações + 30 se antidiarreico + 10 × massa (0/2/5) + 6 × [(47 no homem ou 42 na mulher) − hematócrito] + 100 × (1 − peso atual/peso padrão). Contribuições negativas de hematócrito/peso são preservadas."
        thresholds := "<150 remissão; 150 a <220 leve; 220–450 moderada a grave; >450 muito grave. Categoria usa total bruto."
        interpretation := "Atividade clínica, a integrar com medidas objetivas."
        limitations := "Subjetivo e menos adequado para doença fistulizante/estenosante, ressecção extensa ou estoma. O índice complementa a investigação de complicações. A avaliação retorna erro de entrada se valores extremos produzirem um total ou percentual de perda de peso não finito."
        inputs := #[
          { label := "Evacuações líquidas, soma de dor e bem-estar em sete dias", unit := "contagem; 0–21; 0–28" },
          { label := "Grupos de complicações e antidiarreico", unit := "0–6; sim/não", notes := some "Difenoxilato/loperamida; não somar repetidamente o mesmo grupo" },
          { label := "Massa abdominal, sexo e hematócrito", unit := "categoria; categoria; %" },
          { label := "Peso atual e padrão", unit := "kg", notes := some "Peso padrão não é automaticamente peso habitual" },
          { label := "Adulto", unit := "confirmação" }
        ]
        sources := #[
          { id := "best1976"
            reference := .evidence "reference-1" (some "Best WR, et al. Gastroenterology. 1976;70:439–444.") (some "https://pubmed.ncbi.nlm.nih.gov/1248701")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário conferido: índice de oito variáveis, população com Crohn e pontos 150/450. Tabela integral dos coeficientes não disponível nesta consulta." },
          { id := "ecco2025"
            reference := .publicContext "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline, Part 2. 2025;19:jjaf107." (some "https://academic.oup.com/ecco-jcc/article/19/7/jjaf107/8220327")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabelas 1–3 consultadas: limitações específicas de CDAI, HBI, Mayo e UCEIS." },
          { id := "fda-cdai"
            reference := .publicContext "FDA. Crohn’s Disease: Developing Drugs for Treatment. 2022." (some "https://www.fda.gov/media/158001/download")
            role := "definition"
            supports := #["inputs", "calculation", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Anexo, tabela CDAI de oito componentes, e seção Study Population com critério ≥220." },
          { id := "ecco-cdai"
            reference := .evidence "ecco-activity" (some "ECCO-ESGAR Guideline Part 2. Table 1.2, Grading of disease activity.") none
            role := "definition"
            supports := #["thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A tabela descreve 150–220, 220–450 e >450. O estudo da FDA admite 220 no grupo de atividade moderada a grave." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "Os oito termos conferem com a tabela da FDA. A convenção de remissão implementada é <150, enquanto o resumo de Best incluiu 150 entre os valores quiescentes. O limite 220 inicia a atividade moderada a grave." }
        discrepancies := #[
          { claim := "Igualdade em 150 reproduz literalmente o resumo original."
            observed := "Código classifica 150 como atividade leve; o resumo de Best 1976 descreve ≤150 como doença quiescente."
            sources := #["best1976"]
            nature := "Diferença do limite histórico versus convenção implementada; tabela original não reaberta."
            humanDecision := "O aplicativo segue a tabela 1.2 da ECCO-ESGAR para a faixa que começa em 150 e a população descrita pela FDA para a faixa que começa em 220." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Índice de Atividade da Doença de Crohn (CDAI)"
    category := "gastro-hepatology"
    description := "Calcula o CDAI clássico em adultos com definições operacionais dos oito domínios"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Best WR, et al. Gastroenterology. 1976;70(3):439-444. https://pubmed.ncbi.nlm.nih.gov/1248701/",
      "FDA. Crohn’s Disease: Developing Drugs for Treatment. Draft guidance, April 2022, Appendix Table 1. https://www.fda.gov/media/158001/download",
      "FDA. Adalimumab prescribing information, adult Crohn's disease studies. https://www.accessdata.fda.gov/drugsatfda_docs/label/2023/761219s006s007s008lbl.pdf",
      "Feuerstein JD, et al. AGA Clinical Practice Guidelines. Gastroenterology. 2021;160(7):2496-2508, Table 1. DOI: 10.1053/j.gastro.2021.04.022",
      "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline on Diagnostics and Monitoring of IBD: Part 2. 2025. DOI: 10.1093/ecco-jcc/jjaf107",
      "ECCO-ESGAR Guideline Part 2 (2019). Table 1.2, Grading of disease activity in Crohn’s disease. DOI: 10.1093/ecco-jcc/jjy114."
    ]
    inputSchemaJson := Schema.object #[
      ("isAdult", Schema.boolean),
      ("liquidStoolsSevenDays", stoolRange.schema true),
      ("abdominalPainSevenDaySum", painRange.schema true),
      ("wellbeingSevenDaySum", wellbeingRange.schema true),
      ("complicationsCount", complicationRange.schema true),
      ("hasAntidiarrhealUse", Schema.boolean),
      ("abdominalMass", Schema.stringEnum (#[Mass.none, .questionable, .definite].map Mass.key)),
      ("sex", Schema.stringEnum #["male", "female"]),
      ("hematocritPercent", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0),
        ("maximum", Value.ofNat 100)]),
      ("currentWeightKg", positiveNumber),
      ("standardWeightKg", positiveNumber)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", Schema.number),
      ("activityBand", Schema.stringEnum (#[Activity.remission, .mild, .moderateSevere, .severe].map Activity.key))
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Cdai
