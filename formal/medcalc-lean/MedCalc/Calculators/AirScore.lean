module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.AirScore

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "appendicitis-risk"
def clinicalVersion : String := "1.1.0"

def temperatureRange := NumberRange.fromNats 25 45
def neutrophilRange := NumberRange.fromNats 0 100
def feverThreshold := JsonNum.ofScaled 385 1
def neutrophilThresholds : Nat × Nat := (70, 85)
def wbcThresholds : Nat × Nat := (10, 15)
def crpThresholds : Nat × Nat := (10, 50)

inductive Rebound where
  | none | light | medium | strong
  deriving DecidableEq

def Rebound.points : Rebound → Nat
  | .none => 0
  | .light => 1
  | .medium => 2
  | .strong => 3

def Rebound.code : Rebound → String
  | .none => "none"
  | .light => "light"
  | .medium => "medium"
  | .strong => "strong"

def Rebound.label : Rebound → String
  | .none => "Ausente"
  | .light => "Leve"
  | .medium => "Moderada"
  | .strong => "Intensa"

def reboundGrades : Array Rebound := #[.none, .light, .medium, .strong]

structure Input where
  vomiting : Bool
  rlqPain : Bool
  rebound : Rebound
  temperature : JsonNum
  neutrophils : JsonNum
  wbc : JsonNum
  crp : JsonNum

def readLab (json : Value) (key : String) : Option JsonNum := do
  let value ← json.getNum? key
  if value.toFloat.isFinite && (!value.neg || value.mantissa == 0) then some value else none

def parseInput (json : Value) : Option Input := do
  let reboundCode ← json.getStr? "reboundOrDefense"
  let rebound ← reboundGrades.find? (fun grade => grade.code == reboundCode)
  return {
    vomiting := ← json.getBool? "vomiting"
    rlqPain := ← json.getBool? "rightLowerQuadrantPain"
    rebound
    temperature := ← temperatureRange.read json "temperatureC"
    neutrophils := ← neutrophilRange.read json "neutrophilPercent"
    wbc := ← readLab json "wbc"
    crp := ← readLab json "crp" }

def fever (temperature : JsonNum) : Bool :=
  (ExactRat.ofJsonNum temperature).ge (.ofJsonNum feverThreshold)

def labPoints (thresholds : Nat × Nat) (value : JsonNum) : Nat :=
  let number := ExactRat.ofJsonNum value
  if number.ge (.ofNat thresholds.2) then 2
  else if number.ge (.ofNat thresholds.1) then 1
  else 0

structure Component where
  key : String
  label : String
  value : DisplayValue
  unit : Option String := none
  points : Nat

def Component.toBreakdown (component : Component) : BreakdownItem :=
  { label := component.label, value := component.value, unit := component.unit
    points := some (JsonNum.ofNat component.points) }

def flag (key label : String) (present : Bool) : Component :=
  { key, label, value := .str (if present then "Presente" else "Ausente"), points := present.toNat }

def numeric (key label unit : String) (value : JsonNum) (points : Nat) : Component :=
  { key, label, value := .num value, unit := some unit, points }

def components (input : Input) : List Component := [
  flag "vomiting" "Vômitos" input.vomiting,
  flag "rightLowerQuadrantPain" "Dor em fossa ilíaca direita" input.rlqPain,
  { key := "reboundOrDefense", label := "Descompressão/defesa", value := .str input.rebound.label
    points := input.rebound.points },
  numeric "temperature" "Temperatura corporal" "°C" input.temperature (fever input.temperature).toNat,
  numeric "neutrophils" "Neutrófilos" "%" input.neutrophils (labPoints neutrophilThresholds input.neutrophils),
  numeric "wbc" "Leucócitos" "×10⁹/L" input.wbc (labPoints wbcThresholds input.wbc),
  numeric "crp" "PCR" "mg/L" input.crp (labPoints crpThresholds input.crp) ]

def scoreComponents (values : List Component) : Nat := (values.map Component.points).sum

inductive RiskBand where
  | low | intermediate | high
  deriving DecidableEq

def classify (total : Nat) : RiskBand :=
  if total ≤ 3 then .low else if total ≤ 8 then .intermediate else .high

def RiskBand.code : RiskBand → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "Baixa (0–3)"
  | .intermediate => "Intermediária (4–8)"
  | .high => "Alta (9–12)"

def RiskBand.summary : RiskBand → String
  | .low => "baixa probabilidade (0–3)"
  | .intermediate => "probabilidade intermediária (4–8)"
  | .high => "alta probabilidade (9–12)"

def RiskBand.tone : RiskBand → Tone
  | .low => .success
  | .intermediate => .warning
  | .high => .danger

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .intermediate => .moderate
  | .high => .high

def RiskBand.recommendationLevel : RiskBand → RecommendationLevel
  | .low => .none
  | .intermediate => .consider
  | .high => .recommend

def RiskBand.recommendation : RiskBand → String
  | .low => "Zona baixa revisada (0–3): apendicite complicada é improvável, mas apendicite não está excluída. Considere seguimento/reavaliação planejada e orientação de retorno se o paciente estiver estável."
  | .intermediate => "Zona intermediária (4–8): realize exame seriado e investigação diagnóstica oportuna, geralmente com imagem conforme idade, sexo, gestação e protocolo local."
  | .high => "Zona alta (9–12): solicite avaliação cirúrgica imediata e individualize a imagem; o AIR isolado não define apendicectomia nem diferencia com segurança doença complicada."

def calculate (input : Input) : SimpleClinicalResult :=
  let rows := components input
  let total := scoreComponents rows
  let band := classify total
  { title := "AIR Score"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[{ label := "Zona AIR revisada", value := .str band.label }]
    breakdown := some (rows.map Component.toBreakdown).toArray
    interpretation :=
      { severity := band.severity
        summary := s!"AIR Score {total}/12: {band.summary}."
        recommendationLevel := band.recommendationLevel
        recommendations := #[band.recommendation]
        warnings := #[
          { level := .caution
            message := "A revisão prospectiva incluiu pacientes com mais de 5 anos, mas as diretrizes dão maior suporte ao AIR em adultos. Em crianças, não diagnostique por escore isolado e prefira ultrassonografia quando houver indicação de imagem." },
          { level := .caution
            message := "Na gestação, em idosos, pessoas imunossuprimidas ou com apresentação atípica, use uma via diagnóstica própria. Instabilidade ou sinais de peritonite exigem avaliação urgente sem aguardar escore ou imagem." } ] }
    extraFields := #[
      ("score", Value.ofNat total), ("riskBand", .str band.code),
      ("components", .obj (rows.map (fun row => (row.key, Value.ofNat row.points))).toArray) ] }

theorem score_bound (input : Input) : scoreComponents (components input) ≤ 12 := by
  have binary (present : Bool) : present.toNat ≤ 1 := by cases present <;> decide
  have lab (thresholds : Nat × Nat) (value : JsonNum) : labPoints thresholds value ≤ 2 := by
    unfold labPoints
    dsimp only
    repeat' (first | split | decide)
  have vomiting := binary input.vomiting
  have pain := binary input.rlqPain
  have temp := binary (fever input.temperature)
  have neutrophils := lab neutrophilThresholds input.neutrophils
  have wbc := lab wbcThresholds input.wbc
  have crp := lab crpThresholds input.crp
  have rebound : input.rebound.points ≤ 3 := by cases input.rebound <;> decide
  simp [scoreComponents, components, flag, numeric]
  omega

theorem revised_risk_bands (total : Nat) :
    (classify total = .low ↔ total ≤ 3) ∧
    (classify total = .intermediate ↔ 4 ≤ total ∧ total ≤ 8) ∧
    (classify total = .high ↔ 9 ≤ total) := by
  by_cases low : total ≤ 3 <;> by_cases middle : total ≤ 8 <;>
    simp [classify, low, middle] <;> omega

theorem source_lab_and_temperature_cutoffs :
    ([69, 70, 84, 85].map (labPoints neutrophilThresholds ∘ JsonNum.ofNat) = [0, 1, 1, 2]) ∧
    ([9, 10, 14, 15].map (labPoints wbcThresholds ∘ JsonNum.ofNat) = [0, 1, 1, 2]) ∧
    ([9, 10, 49, 50].map (labPoints crpThresholds ∘ JsonNum.ofNat) = [0, 1, 1, 2]) ∧
    fever (JsonNum.ofScaled 384 1) = false ∧ fever (JsonNum.ofScaled 385 1) = true := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["air_score_at_most_twelve", "andersson_2021_revised_strata",
      "sampled_lab_and_temperature_cutoff_values"]
    unverifiedScope := #[
      "The 2021 prospective validation revised the low zone from 0–4 to 0–3. It enrolled patients older than five with recent lower abdominal pain. The implementation requires all seven findings and does not impute missing values.",
      "AIR assists probability stratification. It does not by itself diagnose appendicitis, distinguish its complications, or establish a surgical indication. Pregnancy, children, older adults, immunosuppression and atypical presentations may require distinct pathways." ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Revise as entradas do AIR Score: temperatura deve estar entre 25 e 45 °C; neutrófilos entre 0 e 100%; leucócitos e PCR não podem ser negativos."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def helper (text : String) : String × Value :=
  ("x-medcalc-display", .obj #[("helper", .str text)])

def withHelper (schema : Value) (text : String) : Value :=
  match schema with
  | .obj fields => .obj (fields.push (helper text))
  | other => other

def labSchema : Value := .obj #[("type", .str "number"), ("minimum", Value.ofNat 0)]

def labHint (thresholds : Nat × Nat) (unit : String) : String :=
  s!"{thresholds.1}–{thresholds.2 - 1},9{unit} +1; ≥{thresholds.2}{unit} +2."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Andersson M, Andersson RE. World J Surg. 2008;32(8):1843-1849. DOI: 10.1007/s00268-008-9649-y."
        url := "https://doi.org/10.1007/s00268-008-9649-y"
        version := "2008" },
      { id := "reference-2"
        citation := "Andersson M, Kolodziej B, Andersson RE. World J Surg. 2021;45:2081-2091. DOI: 10.1007/s00268-021-06042-2. Table 1 and Figure 1."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC8154764/"
        version := "Andersson et al. 2021;45:2081–2091, versão PMC 1" },
      { id := "reference-3"
        citation := "Andersson RE, Stark J. World J Emerg Surg. 2025;20:12. DOI: 10.1186/s13017-025-00582-x."
        url := "https://doi.org/10.1186/s13017-025-00582-x"
        version := "2025" },
      { id := "reference-4"
        citation := "Podda M, et al. JAMA Surg. 2026;161(3):283-295. DOI: 10.1001/jamasurg.2025.6218."
        url := "https://doi.org/10.1001/jamasurg.2025.6218"
        version := "2026" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "AIR agrega vômitos, dor em fossa ilíaca direita, defesa/descompressão, febre, leucócitos, neutrófilos e PCR; total máximo 12."
        sources := #[{ sourceId := "reference-2", locator := "Andersson et al. 2021, Table 1, The AIR score" }]
        declarations := #["MedCalc.Calculators.AirScore.Rebound.points", "MedCalc.Calculators.AirScore.components", "MedCalc.Calculators.AirScore.scoreComponents"]
        theorems := #["MedCalc.Calculators.AirScore.score_bound"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: a tabela atribui 1 para vômito, dor em FID e temperatura ≥38,5 °C; 0–3 para defesa e 0–2 para neutrófilos, leucócitos e PCR. Total 0–12." },
      { id := "classification-1"
        kind := .classification
        statement := "AIR usa temperatura ≥38,5 °C; leucócitos 10/15 ×10⁹/L, neutrófilos 70/85% e PCR 10/50 mg/L como cortes. As faixas revisadas são 0–3, 4–8 e 9–12."
        sources := #[{ sourceId := "reference-2", locator := "Tabela 1 e nota da revisão das três faixas de probabilidade" }]
        declarations := #["MedCalc.Calculators.AirScore.fever", "MedCalc.Calculators.AirScore.labPoints", "MedCalc.Calculators.AirScore.classify"]
        theorems := #["MedCalc.Calculators.AirScore.revised_risk_bands", "MedCalc.Calculators.AirScore.source_lab_and_temperature_cutoffs"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Tabela primária de Andersson 2021 recuperada na indexação PMC; conferidos cortes laboratoriais, temperatura e faixas revisadas. As recomendações de 2026 não foram conferidas." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "As orientações de observação, imagem e avaliação cirúrgica dependem da faixa e do contexto; o escore isolado não confirma apendicite."
        sources := #[{ sourceId := "reference-2", locator := "Andersson et al. 2021, Management algorithm, Figure 1 e discussão da reclassificação do grupo baixo" }, { sourceId := "reference-4", locator := "WSES 2025, JAMA Surgery 2026, Findings, item 1" }]
        declarations := #["MedCalc.Calculators.AirScore.RiskBand.recommendation", "MedCalc.Calculators.AirScore.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: a validação descreve reavaliação planejada no grupo baixo, observação/imagem no intermediário e avaliação cirúrgica no alto. A WSES confirma o uso contextual de escores e imagem. O resultado individual não estabelece diagnóstico." }
    ]
    publicDocs := #[
      { toolId := some "appendicitis-risk"
        method := "AIR Score inflamatório para suspeita de apendicite."
        population := "Validação 2021 incluiu pacientes>5 anos; não autoriza diagnóstico pediátrico isolado."
        variant := "Pesos AIR 2008 com zonas revisadas 2021; não Adult Appendicitis Score."
        calculation := "Vômito, dor FID, temp≥38,5:1 cada; defesa 1–3; neutrófilos 70–<85/≥85:1/2; WBC10–<15/≥15:1/2; PCR10–<50/≥50:1/2. Total 0–12."
        thresholds := "Revisão 2021:0–3 baixo,4–8 intermediário,9–12 alto; diferente da zona baixa original 0–4."
        interpretation := "Ajuda a organizar observação/imagem/avaliação cirúrgica, sem decidir operação sozinho."
        limitations := "PCR em mg/dL exige conversão antes da entrada. Forte suspeita ou instabilidade prevalecem. Score baixo não exclui toda apendicite."
        inputs := #[
          { label := "Vômito/dor FID", unit := "Sim/Não" },
          { label := "Defesa/rebote", unit := "ausente/leve/moderado/intenso" },
          { label := "Temperatura", unit := "°C" },
          { label := "Neutrófilos", unit := "%" },
          { label := "Leucócitos", unit := "10⁹/L" },
          { label := "PCR", unit := "mg/L" }
        ]
        sources := #[
          { id := "air2021"
            reference := .evidence "reference-2" (some "Andersson M, Kolodziej B, Andersson RE. Validation of the Appendicitis Inflammatory Response score. World J Surg.2021;45:2081–2091. DOI:10.1007/s00268-021-06042-2.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Conferidos os sete itens, os pesos e as faixas 0–3, 4–8 e 9–12 da revisão na tabela 1. O estudo incluiu pessoas com mais de cinco anos." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os sete componentes, os pesos e as faixas revisadas de 2021 coincidem com a tabela 1. A figura 1 descreve a conduta por probabilidade e o papel da reavaliação." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.low, .intermediate, .high]
  let scoreSchema := (NumberRange.fromNats 0 12).schema true
  let binarySchema := (NumberRange.fromNats 0 1).schema true
  let labPointsSchema := (NumberRange.fromNats 0 2).schema true
  let reboundSchema := Value.obj #[("type", .str "string"), ("oneOf", .arr (reboundGrades.map fun grade =>
    Value.obj #[("const", .str grade.code), ("title", .str grade.label)])),
    helper s!"Use o achado de maior intensidade: leve +{Rebound.light.points}, moderado +{Rebound.medium.points}, intenso +{Rebound.strong.points}."]
  let tempText := feverThreshold.toString.replace "." ","
  { id := calculatorId
    name := "AIR Score (apendicite)"
    category := "emergency-trauma"
    description := "AIR Score revisado para apoio à estratificação de pacientes com suspeita de apendicite aguda"
    clinicalVersion
    references := #[
      "Andersson M, Andersson RE. World J Surg. 2008;32(8):1843-1849. DOI: 10.1007/s00268-008-9649-y.",
      "Andersson M, Kolodziej B, Andersson RE. World J Surg. 2021;45:2081-2091. DOI: 10.1007/s00268-021-06042-2. Table 1 and Figure 1.",
      "Andersson RE, Stark J. World J Emerg Surg. 2025;20:12. DOI: 10.1186/s13017-025-00582-x.",
      "Podda M, et al. JAMA Surg. 2026;161(3):283-295. DOI: 10.1001/jamasurg.2025.6218."
    ]
    verification
    inputSchemaJson := Schema.object #[
      ("vomiting", Schema.boolean), ("rightLowerQuadrantPain", Schema.boolean),
      ("reboundOrDefense", reboundSchema), ("temperatureC", withHelper temperatureRange.schema s!"1 ponto se ≥{tempText} °C."),
      ("neutrophilPercent", withHelper neutrophilRange.schema (labHint neutrophilThresholds "%")),
      ("wbc", withHelper labSchema (labHint wbcThresholds " ×10⁹/L")),
      ("crp", withHelper labSchema (labHint crpThresholds " mg/L")) ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("riskBand", Schema.stringEnum (bands.map RiskBand.code)),
      ("components", Schema.object #[
        ("vomiting", binarySchema), ("rightLowerQuadrantPain", binarySchema),
        ("reboundOrDefense", (NumberRange.fromNats 0 3).schema true), ("temperature", binarySchema),
        ("neutrophils", labPointsSchema), ("wbc", labPointsSchema), ("crp", labPointsSchema) ]) ] scoreSchema
    scoreBands := #[
      { key := RiskBand.low.code, label := RiskBand.low.label,
        shortLabel := some "Baixa", min := 0, max := 3, tone := RiskBand.low.tone },
      { key := RiskBand.intermediate.code, label := RiskBand.intermediate.label,
        shortLabel := some "Interm.", min := 4, max := 8, tone := RiskBand.intermediate.tone },
      { key := RiskBand.high.code, label := RiskBand.high.label,
        shortLabel := some "Alta", min := 9, max := 12, tone := RiskBand.high.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.AirScore
