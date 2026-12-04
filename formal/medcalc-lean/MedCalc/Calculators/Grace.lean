module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Grace

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "grace-escore-infarto-do-miocardio"
def clinicalVersion : String := "1.1.1"

inductive Killip where
  | i | ii | iii | iv
  deriving DecidableEq

def Killip.number : Killip → Nat
  | .i => 1
  | .ii => 2
  | .iii => 3
  | .iv => 4

def Killip.points : Killip → Nat
  | .i => 0
  | .ii => 20
  | .iii => 39
  | .iv => 59

def Killip.label (killip : Killip) : String :=
  let text := match killip with
    | .i => "I - sem insuficiência cardíaca"
    | .ii => "II - estertores/B3/JVP elevada"
    | .iii => "III - edema agudo de pulmão"
    | .iv => "IV - choque cardiogênico"
  let points := killip.points
  if points = 0 then s!"{text} (0)" else s!"{text} (+{points})"

def readKillip (json : Value) : Option Killip :=
  match json.getInt? "killipClass" with
  | some 1 => some .i
  | some 2 => some .ii
  | some 3 => some .iii
  | some 4 => some .iv
  | _ => none

def ageRange := NumberRange.fromNats 18 120
def heartRateRange := NumberRange.fromNats 20 260
def systolicPressureRange := NumberRange.fromNats 40 260
def creatinineRange := NumberRange.fromNats 0 20

structure Input where
  age : JsonNum
  heartRate : JsonNum
  systolicPressure : JsonNum
  creatinine : JsonNum
  killip : Killip
  cardiacArrest : Bool
  stDeviation : Bool
  elevatedMarkers : Bool

def parseInput (json : Value) : Option Input := do
  return {
    age := ← ageRange.read json "ageYears"
    heartRate := ← heartRateRange.read json "heartRateBpm"
    systolicPressure := ← systolicPressureRange.read json "systolicBpMmHg"
    creatinine := ← creatinineRange.read json "creatinineMgDl"
    killip := ← readKillip json
    cardiacArrest := ← json.getBool? "hasCardiacArrestAtAdmission"
    stDeviation := ← json.getBool? "hasStSegmentDeviation"
    elevatedMarkers := ← json.getBool? "hasElevatedCardiacMarkers" }

def agePoints (age : ExactRat) : Nat :=
  if age.lt (.ofNat 30) then 0
  else if age.lt (.ofNat 40) then 8
  else if age.lt (.ofNat 50) then 25
  else if age.lt (.ofNat 60) then 41
  else if age.lt (.ofNat 70) then 58
  else if age.lt (.ofNat 80) then 75
  else if age.lt (.ofNat 90) then 91
  else 100

def heartRatePoints (rate : ExactRat) : Nat :=
  if rate.lt (.ofNat 50) then 0
  else if rate.le (.ofNat 69) then 3
  else if rate.le (.ofNat 89) then 9
  else if rate.le (.ofNat 109) then 15
  else if rate.le (.ofNat 149) then 24
  else if rate.le (.ofNat 199) then 38
  else 46

def systolicPressurePoints (pressure : ExactRat) : Nat :=
  if pressure.lt (.ofNat 80) then 58
  else if pressure.le (.ofNat 99) then 53
  else if pressure.le (.ofNat 119) then 43
  else if pressure.le (.ofNat 139) then 34
  else if pressure.le (.ofNat 159) then 24
  else if pressure.le (.ofNat 199) then 10
  else 0

def creatininePoints (creatinine : ExactRat) : Nat :=
  if creatinine.lt (.ofJsonNum (JsonNum.ofScaled 4 1)) then 1
  else if creatinine.le (.ofJsonNum (JsonNum.ofScaled 79 2)) then 4
  else if creatinine.le (.ofJsonNum (JsonNum.ofScaled 119 2)) then 7
  else if creatinine.le (.ofJsonNum (JsonNum.ofScaled 159 2)) then 10
  else if creatinine.le (.ofJsonNum (JsonNum.ofScaled 199 2)) then 13
  else if creatinine.le (.ofJsonNum (JsonNum.ofScaled 399 2)) then 21
  else 28

def cardiacArrestWeight : Nat := 39
def stDeviationWeight : Nat := 28
def cardiacMarkerWeight : Nat := 14
def flagPoints (present : Bool) (points : Nat) : Nat := if present then points else 0

def score (input : Input) : Nat :=
  agePoints (.ofJsonNum input.age) + heartRatePoints (.ofJsonNum input.heartRate) +
  systolicPressurePoints (.ofJsonNum input.systolicPressure) +
  creatininePoints (.ofJsonNum input.creatinine) + input.killip.points +
  flagPoints input.cardiacArrest cardiacArrestWeight +
  flagPoints input.stDeviation stDeviationWeight +
  flagPoints input.elevatedMarkers cardiacMarkerWeight

def numericItem (label unit : String) (value : JsonNum) (points : ExactRat → Nat) : BreakdownItem :=
  { label, unit := some unit, value := .num value
    points := some (JsonNum.ofNat (points (.ofJsonNum value))) }

def flagItem (label : String) (present : Bool) (points : Nat) : BreakdownItem :=
  { label, value := .str (if present then "sim" else "não")
    points := some (JsonNum.ofNat (flagPoints present points)) }

inductive RiskBand where
  | low | intermediate | high
  deriving DecidableEq

def classify (total : Nat) : RiskBand :=
  if total ≤ 108 then .low else if total ≤ 140 then .intermediate else .high

def RiskBand.code : RiskBand → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "baixo risco"
  | .intermediate => "risco intermediário"
  | .high => "alto risco"

def RiskBand.tone : RiskBand → Tone
  | .low => .success
  | .intermediate => .warning
  | .high => .danger

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .intermediate => .moderate
  | .high => .high

def RiskBand.riskText : RiskBand → String
  | .low => "<1%"
  | .intermediate => "1% a 3%"
  | .high => ">3%"

def RiskBand.recommendation : RiskBand → String
  | .high =>
    "Na SCA sem supradesnível, GRACE >140 é critério de alto risco na SBC 2021 e na ESC 2023: considere estratégia invasiva durante a internação e avaliação para angiografia precoce (até 24 horas), integrada aos demais critérios clínicos."
  | _ =>
    "Use no contexto de síndrome coronariana aguda para estratificação prognóstica inicial e planejamento de cuidado conforme diretrizes locais."

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let points := JsonNum.ofNat total
  let band := classify total
  { title := "GRACE"
    value := .num points
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Risco intrahospitalar", value := .str band.riskText },
      { label := "Categoria", value := .str band.label } ]
    breakdown := some #[
      numericItem "Idade" "anos" input.age agePoints,
      numericItem "Frequência cardíaca" "bpm" input.heartRate heartRatePoints,
      numericItem "Pressão sistólica" "mmHg" input.systolicPressure systolicPressurePoints,
      numericItem "Creatinina" "mg/dL" input.creatinine creatininePoints,
      { label := "Killip", value := .num (JsonNum.ofNat input.killip.number),
        points := some (JsonNum.ofNat input.killip.points) },
      flagItem "Parada cardíaca na admissão" input.cardiacArrest cardiacArrestWeight,
      flagItem "Desvio do segmento ST" input.stDeviation stDeviationWeight,
      flagItem "Marcadores cardíacos elevados" input.elevatedMarkers cardiacMarkerWeight ]
    interpretation :=
      { severity := band.severity
        summary := s!"GRACE {total}: {band.label} de mortalidade intrahospitalar ({band.riskText})."
        recommendationLevel := if band = .high then .recommend else .consider
        recommendations := #[band.recommendation]
        warnings := #[
          { level := .caution
            message := "Este módulo implementa a pontuação GRACE intrahospitalar inicial; não calcula os modelos pós-alta/6 meses/GRACE 2.0." },
          { level := .info
            message := "A ACC/AHA 2025 apresenta o GRACE 2.0 para a estratificação atual. Os pontos e as faixas deste módulo são do modelo original intrahospitalar e não são intercambiáveis com o resultado do GRACE 2.0." },
          { level := .caution
            message := "Não use o GRACE como ferramenta diagnóstica nem como decisão isolada. Instabilidade hemodinâmica, isquemia persistente, arritmia grave ou outras características de muito alto risco exigem a via de cuidado imediata, independentemente do escore." } ] }
    extraFields := #[("score", .num points), ("rawScore", .num points), ("riskBand", .str band.code)] }

theorem nomogram_score_bounds (input : Input) : 1 ≤ score input ∧ score input ≤ 372 := by
  have age : agePoints (.ofJsonNum input.age) ≤ 100 := by
    unfold agePoints
    repeat' (first | split | decide)
  have rate : heartRatePoints (.ofJsonNum input.heartRate) ≤ 46 := by
    unfold heartRatePoints
    repeat' (first | split | decide)
  have pressure : systolicPressurePoints (.ofJsonNum input.systolicPressure) ≤ 58 := by
    unfold systolicPressurePoints
    repeat' (first | split | decide)
  have creatinine : 1 ≤ creatininePoints (.ofJsonNum input.creatinine) ∧
      creatininePoints (.ofJsonNum input.creatinine) ≤ 28 := by
    unfold creatininePoints
    repeat' (first | split | decide)
  have killip : input.killip.points ≤ 59 := by
    cases input.killip <;> decide
  have flagBound (present : Bool) (points : Nat) : flagPoints present points ≤ points := by
    cases present <;> simp [flagPoints]
  have arrest := flagBound input.cardiacArrest cardiacArrestWeight
  have st := flagBound input.stDeviation stDeviationWeight
  have marker := flagBound input.elevatedMarkers cardiacMarkerWeight
  unfold score
  simp only [cardiacArrestWeight, stDeviationWeight, cardiacMarkerWeight] at *
  omega

theorem sbc_2021_hospital_mortality_bands (total : Nat) :
    (classify total = .low ↔ total ≤ 108) ∧
    (classify total = .intermediate ↔ 109 ≤ total ∧ total ≤ 140) ∧
    (classify total = .high ↔ 141 ≤ total) := by
  by_cases low : total ≤ 108 <;> by_cases middle : total ≤ 140 <;>
    simp [classify, low, middle] <;> omega

theorem published_nomogram_example :
    score ⟨.ofNat 65, .ofNat 100, .ofNat 100, .ofNat 1, .ii, false, true, true⟩ = 185 := by decide

theorem creatinine_nomogram_endpoints :
    [39, 40, 79, 80, 119, 120, 159, 160, 199, 200, 399, 400].map
      (fun hundredths => creatininePoints (.ofJsonNum (JsonNum.ofScaled (.ofNat hundredths) 2))) =
      [1, 4, 4, 7, 7, 10, 10, 13, 13, 21, 21, 28] := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_in_1_to_372", "sbc_2021_hospital_mortality_bands",
      "published_granger_nomogram_example", "creatinine_nomogram_hundredth_endpoints"]
    unverifiedScope := #[
      "The score uses the original point nomogram for admission in-hospital mortality in ACS. It does not compute the exact nomogram probability, post-discharge models, or GRACE 2.0.",
      "Fractional age stays in the band for completed years. Heart rate, systolic pressure and creatinine retain their existing comparisons to the published endpoints.",
      "Killip class and laboratory/ECG criteria are clinically confirmed inputs. Timing of angiography and assessment of very-high-risk features remain contextual."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe variáveis válidas para o GRACE."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "pcdt-acs"
      citation := "Ministério da Saúde. Protocolo de Síndromes Coronarianas Agudas. Anexo 1, Escore GRACE, p. 44."
      url := "https://www.gov.br/conitec/pt-br/midias/protocolos/protocolo_uso/pcdt_sindromescoronarianasagudas.pdf/@@download/file"
      version := "Ministério da Saúde, Anexo 1" },
    { id := "reference-1"
      citation := "Granger CB, et al. Arch Intern Med. 2003;163(19):2345-2353. DOI: 10.1001/archinte.163.19.2345. Figure 2."
      url := "https://doi.org/10.1001/archinte.163.19.2345"
      version := "Ano(s) explicitado(s) na referência: 2003" },
    { id := "reference-2"
      citation := "Amsterdam EA, et al. 2014 AHA/ACC NSTE-ACS guideline. DOI: 10.1161/CIR.0000000000000134. Figure 2 reproduces the in-hospital nomogram."
      url := "https://doi.org/10.1161/CIR.0000000000000134"
      version := "Ano(s) explicitado(s) na referência: 2014" },
    { id := "reference-3"
      citation := "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180. Figura 1.4."
      url := "https://doi.org/10.36660/abc.20210180"
      version := "Ano(s) explicitado(s) na referência: 2021" },
    { id := "reference-4"
      citation := "Byrne RA, et al. 2023 ESC ACS guideline. DOI: 10.1093/eurheartj/ehad191."
      url := "https://doi.org/10.1093/eurheartj/ehad191"
      version := "Ano(s) explicitado(s) na referência: 2023" },
    { id := "reference-5"
      citation := "Rao SV, et al. 2025 ACC/AHA ACS guideline. DOI: 10.1161/CIR.0000000000001309. Table 5 and Figure 8."
      url := "https://doi.org/10.1161/CIR.0000000000001309"
      version := "Ano(s) explicitado(s) na referência: 2025" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "O GRACE implementado é o nomograma inteiro de mortalidade hospitalar: idade, pulso, pressão sistólica, creatinina, Killip, parada cardíaca, desvio de ST e marcador cardíaco; não é o modelo GRACE 2.0 contínuo."
      sources := #[{ sourceId := "reference-1", locator := "Granger et al., 2003, Figura 2, nomograma de risco hospitalar" }, { sourceId := "pcdt-acs", locator := "Anexo 1, p. 44, oito componentes e pesos do nomograma hospitalar" }]
      declarations := #["MedCalc.Calculators.Grace.agePoints", "MedCalc.Calculators.Grace.heartRatePoints", "MedCalc.Calculators.Grace.systolicPressurePoints", "MedCalc.Calculators.Grace.creatininePoints", "MedCalc.Calculators.Grace.Killip.points", "MedCalc.Calculators.Grace.score"]
      theorems := #["MedCalc.Calculators.Grace.nomogram_score_bounds", "MedCalc.Calculators.Grace.published_nomogram_example", "MedCalc.Calculators.Grace.creatinine_nomogram_endpoints"]
      support := .sourceVerified
      notes := "Conferidas as tabelas por idade, frequência, pressão, creatinina, Killip e pesos 39/28/14 para parada, desvio de ST e marcadores. Adota-se a última faixa também em 200 bpm, evitando a lacuna tipográfica do PCDT." },
    { id := "classification-2"
      kind := .classification
      statement := "As faixas hospitalares SBC são ≤108, 109–140 e >140; prognóstico e estratégia clínica permanecem dependentes da síndrome coronariana e das diretrizes atuais."
      sources := #[{ sourceId := "reference-3", locator := "SBC 2021, seção sobre modelos prognósticos, escore GRACE e interpretação do risco hospitalar segundo os limites de 108 e 140 pontos" }]
      declarations := #["MedCalc.Calculators.Grace.classify", "MedCalc.Calculators.Grace.RiskBand.recommendation", "MedCalc.Calculators.Grace.calculate"]
      theorems := #["MedCalc.Calculators.Grace.sbc_2021_hospital_mortality_bands"]
      support := .sourceVerified
      notes := "A diretriz distingue baixo risco até 108, intermediário de 109 a 140 e alto acima de 140 na SCA sem supra. Esses valores descrevem prognóstico hospitalar." }
  ]
  publicDocs := #[
    { toolId := some "grace-escore-infarto-do-miocardio"
      method := "Soma dos pontos discretos do GRACE inicial intra-hospitalar."
      population := "Adultos com síndrome coronariana aguda, prognóstico de mortalidade durante internação."
      variant := "GRACE hospitalar original de 2003; não calcula pós-alta, seis meses ou GRACE 2.0."
      calculation := "Tabelas de idade (0–100), FC (0–46), PAS (0–58), creatinina (1–28), Killip I/II/III/IV =0/20/39/59; PCR +39, desvio ST +28, marcadores +14. Soma inteira, sem GRACE 2.0."
      thresholds := "≤108 baixo (<1%); 109–140 intermediário (1–3%); >140 alto (>3%)."
      interpretation := "Prognóstico complementar; código contextualiza >140 em estratégia invasiva para SCA sem supra."
      limitations := "Não é diagnóstico nem regra isolada de angiografia; urgências e instabilidade prevalecem. Limites discretos do código usam valores inteiros nas variáveis clínicas, embora schema aceite números fracionários."
      inputs := #[
        { label := "Idade", unit := "anos", notes := some "18–120. A faixa muda no início da idade indicada, em anos completos." },
        { label := "FC e PAS", unit := "bpm; mmHg" },
        { label := "Creatinina", unit := "mg/dL" },
        { label := "Killip", unit := "I–IV" },
        { label := "PCR na admissão, desvio ST e marcadores elevados", unit := "sim/não" }
      ]
      sources := #[
        { id := "pcdt2021-grace"
          reference := .evidence "pcdt-acs" (some "Ministério da Saúde. Protocolo de Síndromes Coronarianas Agudas, Anexo 1, p. 44.") none
          role := "definition"
          supports := #["calculation", "thresholds", "interpretation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Oito variáveis e os pesos do nomograma de risco hospitalar." },
        { id := "granger2003"
          reference := .publicContext "Granger CB, et al. Arch Intern Med. 2003;163:2345–2353." (some "https://jamanetwork.com/journals/jamainternalmedicine/fullarticle/216232")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "População, desfecho hospitalar e oito preditores conferidos. O protocolo federal reproduz a tabela inteira do nomograma." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Os componentes do nomograma foram confrontados com o protocolo federal. A classificação ≤108/109–140/>140 segue a SBC 2021." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.low, .intermediate, .high]
  let killipLevels : Array Killip := #[.i, .ii, .iii, .iv]
  let killipSchema := Value.obj #[("type", .str "integer"), ("oneOf", .arr (killipLevels.map fun level =>
    Value.obj #[("const", Value.ofNat level.number), ("title", .str level.label)]))]
  let scoreSchema := (NumberRange.fromNats 1 372).schema true
  { id := calculatorId
    name := "GRACE (Escore Infarto do Miocárdio)"
    category := "cardiovascular"
    description := "Estratifica mortalidade intrahospitalar em síndrome coronariana aguda pelo GRACE"
    clinicalVersion
    references := #[
      "Ministério da Saúde. Protocolo de Síndromes Coronarianas Agudas. Anexo 1, Escore GRACE, p. 44.",
      "Granger CB, et al. Arch Intern Med. 2003;163(19):2345-2353. DOI: 10.1001/archinte.163.19.2345. Figure 2.",
      "Amsterdam EA, et al. 2014 AHA/ACC NSTE-ACS guideline. DOI: 10.1161/CIR.0000000000000134. Figure 2 reproduces the in-hospital nomogram.",
      "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180. Figura 1.4.",
      "Byrne RA, et al. 2023 ESC ACS guideline. DOI: 10.1093/eurheartj/ehad191.",
      "Rao SV, et al. 2025 ACC/AHA ACS guideline. DOI: 10.1161/CIR.0000000000001309. Table 5 and Figure 8."
    ]
    verification
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema),
      ("heartRateBpm", heartRateRange.schema),
      ("systolicBpMmHg", systolicPressureRange.schema),
      ("creatinineMgDl", creatinineRange.schema),
      ("killipClass", killipSchema),
      ("hasCardiacArrestAtAdmission", Schema.boolean),
      ("hasStSegmentDeviation", Schema.boolean),
      ("hasElevatedCardiacMarkers", Schema.boolean) ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema), ("rawScore", scoreSchema),
      ("riskBand", Schema.stringEnum (bands.map RiskBand.code))] scoreSchema
    scoreBands := #[
      { key := RiskBand.low.code, label := RiskBand.low.label,
        shortLabel := some "Baixo", min := 1, max := 108, tone := RiskBand.low.tone },
      { key := RiskBand.intermediate.code, label := RiskBand.intermediate.label,
        shortLabel := some "Interm.", min := 109, max := 140, tone := RiskBand.intermediate.tone },
      { key := RiskBand.high.code, label := RiskBand.high.label,
        shortLabel := some "Alto", min := 141, max := 372, tone := RiskBand.high.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Grace
