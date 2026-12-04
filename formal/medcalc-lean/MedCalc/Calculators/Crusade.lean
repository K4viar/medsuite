module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Crusade

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "crusade-sangramento-pos-iam"
def clinicalVersion : String := "1.1.0"

def hematocritRange := NumberRange.fromNats 10 70
def clearanceRange := NumberRange.fromNats 0 250
def heartRateRange := NumberRange.fromNats 20 250
def systolicPressureRange := NumberRange.fromNats 40 300

structure Input where
  hematocrit : JsonNum
  creatinineClearance : JsonNum
  heartRate : JsonNum
  female : Bool
  chfSigns : Bool
  priorVascularDisease : Bool
  diabetes : Bool
  systolicPressure : JsonNum

def parseInput (json : Value) : Option Input := do
  let sex ← json.getStr? "sex"
  let female ← match sex with
    | "female" => some true
    | "male" => some false
    | _ => none
  return {
    hematocrit := ← hematocritRange.read json "hematocritPercent"
    creatinineClearance := ← clearanceRange.read json "creatinineClearanceMlMin"
    heartRate := ← heartRateRange.read json "heartRateBpm"
    female
    chfSigns := ← json.getBool? "hasChfSignsAtPresentation"
    priorVascularDisease := ← json.getBool? "hasPriorVascularDisease"
    diabetes := ← json.getBool? "hasDiabetes"
    systolicPressure := ← systolicPressureRange.read json "systolicBpMmHg" }

def hematocritPoints (n : ExactRat) : Nat :=
  if n.lt (.ofNat 31) then 9
  else if n.lt (.ofNat 34) then 7
  else if n.lt (.ofNat 37) then 3
  else if n.lt (.ofNat 40) then 2
  else 0

def clearancePoints (n : ExactRat) : Nat :=
  if n.le (.ofNat 15) then 39
  else if n.le (.ofNat 30) then 35
  else if n.le (.ofNat 60) then 28
  else if n.le (.ofNat 90) then 17
  else if n.le (.ofNat 120) then 7
  else 0

def heartRatePoints (n : ExactRat) : Nat :=
  if n.le (.ofNat 70) then 0
  else if n.le (.ofNat 80) then 1
  else if n.le (.ofNat 90) then 3
  else if n.le (.ofNat 100) then 6
  else if n.le (.ofNat 110) then 8
  else if n.le (.ofNat 120) then 10
  else 11

def systolicPressurePoints (n : ExactRat) : Nat :=
  if n.le (.ofNat 90) then 10
  else if n.le (.ofNat 100) then 8
  else if n.le (.ofNat 120) then 5
  else if n.le (.ofNat 180) then 1
  else if n.le (.ofNat 200) then 3
  else 5

def femaleWeight : Nat := 8
def chfWeight : Nat := 7
def vascularWeight : Nat := 6
def diabetesWeight : Nat := 6

def flagPoints (present : Bool) (points : Nat) := if present then points else 0

def numericItem (label unit : String) (value : JsonNum) (points : ExactRat → Nat) : BreakdownItem :=
  { label, unit := some unit, value := .num value
    points := some (JsonNum.ofNat (points (.ofJsonNum value))) }

def flagItem (label : String) (present : Bool) (points : Nat) : BreakdownItem :=
  { label, value := .str (if present then "sim" else "não")
    points := some (JsonNum.ofNat (flagPoints present points)) }

def score (input : Input) : Nat :=
  hematocritPoints (.ofJsonNum input.hematocrit) +
  clearancePoints (.ofJsonNum input.creatinineClearance) +
  heartRatePoints (.ofJsonNum input.heartRate) +
  flagPoints input.female femaleWeight +
  flagPoints input.chfSigns chfWeight +
  flagPoints input.priorVascularDisease vascularWeight +
  flagPoints input.diabetes diabetesWeight +
  systolicPressurePoints (.ofJsonNum input.systolicPressure)

inductive RiskBand where
  | veryLow | low | moderate | high | veryHigh
  deriving DecidableEq

def RiskBand.code : RiskBand → String
  | .veryLow => "very-low"
  | .low => "low"
  | .moderate => "moderate"
  | .high => "high"
  | .veryHigh => "very-high"

def RiskBand.label : RiskBand → String
  | .veryLow => "muito baixo"
  | .low => "baixo"
  | .moderate => "moderado"
  | .high => "alto"
  | .veryHigh => "muito alto"

def RiskBand.severity : RiskBand → Severity
  | .veryLow | .low => .low
  | .moderate => .moderate
  | .high => .high
  | .veryHigh => .critical

def RiskBand.tone : RiskBand → Tone
  | .veryLow => .success
  | .low => .info
  | .moderate => .warning
  | .high | .veryHigh => .danger

def RiskBand.recommendationLevel : RiskBand → RecommendationLevel
  | .veryLow | .low => .consider
  | _ => .recommend

def classify (total : Nat) : RiskBand :=
  if total ≤ 20 then .veryLow
  else if total ≤ 30 then .low
  else if total ≤ 40 then .moderate
  else if total ≤ 50 then .high
  else .veryHigh

def RiskBand.bleedingRiskTenths : RiskBand → Nat
  | .veryLow => 31
  | .low => 55
  | .moderate => 86
  | .high => 119
  | .veryHigh => 195

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let band := classify total
  let bleeding := JsonNum.ofScaled (Int.ofNat band.bleedingRiskTenths) 1
  { title := "CRUSADE"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[{ label := "Sangramento maior intra-hospitalar", value := .num bleeding, unit := some "%" }]
    breakdown := some #[
      numericItem "Hematócrito basal" "%" input.hematocrit hematocritPoints,
      numericItem "Clearance de creatinina" "mL/min" input.creatinineClearance clearancePoints,
      numericItem "Frequência cardíaca" "bpm" input.heartRate heartRatePoints,
      flagItem "Sexo feminino" input.female femaleWeight,
      flagItem "Sinais de IC na apresentação" input.chfSigns chfWeight,
      flagItem "Doença vascular prévia" input.priorVascularDisease vascularWeight,
      flagItem "Diabetes mellitus" input.diabetes diabetesWeight,
      numericItem "Pressão sistólica" "mmHg" input.systolicPressure systolicPressurePoints
    ]
    interpretation :=
      { severity := band.severity
        summary := s!"CRUSADE {total}: risco {band.label} de sangramento maior intra-hospitalar (~{bleeding.toString}%)."
        recommendationLevel := band.recommendationLevel
        recommendations := #[
          "Use na apresentação de IAM sem supra para reconhecer risco hemorrágico basal, corrigir fatores modificáveis e revisar doses renais, sem retirar terapia antitrombótica indicada apenas pelo escore." ]
        warnings := #[
          { level := .info
            message := "O escore foi derivado em NSTEMI e depende de clearance de creatinina estimado de forma clinicamente adequada." },
          { level := .info
            message := "A Diretriz SBC 2021 reproduz o CRUSADE para sangramento maior intrahospitalar. A ESC 2023 prioriza ARC-HBR para alto risco hemorrágico e usa PRECISE-DAPT no planejamento da duração da dupla antiagregação; esses instrumentos não são intercambiáveis." },
          { level := .caution
            message := "O CRUSADE não inclui história prévia de sangramento ou diátese hemorrágica e excluiu pacientes em uso de varfarina na derivação. Integre fatores não representados, acesso vascular e tratamento contemporâneo." } ] }
    extraFields := #[("score", Value.ofNat total), ("riskBand", .str band.code),
      ("majorBleedingRiskPercent", .num bleeding)] }

theorem score_bounds (input : Input) : 1 ≤ score input ∧ score input ≤ 96 := by
  have hct : hematocritPoints (.ofJsonNum input.hematocrit) ≤ 9 := by
    unfold hematocritPoints
    repeat' (first | split | decide)
  have clearance : clearancePoints (.ofJsonNum input.creatinineClearance) ≤ 39 := by
    unfold clearancePoints
    repeat' (first | split | decide)
  have heartRate : heartRatePoints (.ofJsonNum input.heartRate) ≤ 11 := by
    unfold heartRatePoints
    repeat' (first | split | decide)
  have systolic : 1 ≤ systolicPressurePoints (.ofJsonNum input.systolicPressure) ∧
      systolicPressurePoints (.ofJsonNum input.systolicPressure) ≤ 10 := by
    unfold systolicPressurePoints
    repeat' (first | split | decide)
  have flagBound (present : Bool) (points : Nat) : flagPoints present points ≤ points := by
    cases present <;> simp [flagPoints]
  have female := flagBound input.female femaleWeight
  have chf := flagBound input.chfSigns chfWeight
  have vascular := flagBound input.priorVascularDisease vascularWeight
  have diabetes := flagBound input.diabetes diabetesWeight
  unfold score
  simp only [femaleWeight, chfWeight, vascularWeight, diabetesWeight] at *
  omega

theorem derivation_quintile_rates (total : Nat) :
    let incidence := (classify total).bleedingRiskTenths
    (incidence = 31 ↔ total ≤ 20) ∧ (incidence = 55 ↔ 21 ≤ total ∧ total ≤ 30) ∧
    (incidence = 86 ↔ 31 ≤ total ∧ total ≤ 40) ∧
    (incidence = 119 ↔ 41 ≤ total ∧ total ≤ 50) ∧ (incidence = 195 ↔ 51 ≤ total) := by
  dsimp only
  by_cases c20 : total ≤ 20 <;> by_cases c30 : total ≤ 30 <;>
    by_cases c40 : total ≤ 40 <;> by_cases c50 : total ≤ 50 <;>
    simp [classify, c20, c30, c40, c50, RiskBand.bleedingRiskTenths] <;> omega

theorem table_4_category_boundary_values :
    ([30, 31, 34, 37, 40].map (hematocritPoints ∘ ExactRat.ofNat) = [9, 7, 3, 2, 0]) ∧
    ([15, 16, 30, 31, 60, 61, 90, 91, 120, 121].map (clearancePoints ∘ ExactRat.ofNat) =
      [39, 35, 35, 28, 28, 17, 17, 7, 7, 0]) ∧
    ([70, 71, 80, 81, 90, 91, 100, 101, 110, 111, 120, 121].map (heartRatePoints ∘ ExactRat.ofNat) =
      [0, 1, 1, 3, 3, 6, 6, 8, 8, 10, 10, 11]) ∧
    ([90, 91, 100, 101, 120, 121, 180, 181, 200, 201].map (systolicPressurePoints ∘ ExactRat.ofNat) =
      [10, 8, 8, 5, 5, 1, 1, 3, 3, 5]) := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["positive_score_bounded_by_table_4_maximum_96",
      "figure_2_derivation_cohort_rate_matches_all_five_score_intervals",
      "sampled_table_4_integer_boundary_values"]
    unverifiedScope := #[
      "Admission values and confirmed binary criteria are selected clinically. Creatinine clearance is supplied in mL/min using Cockcroft–Gault, and prior vascular disease means prior stroke or peripheral artery disease.",
      "Continuous inputs use contiguous cutoffs without rounding. CRUSADE Table 4 prints whole-number heart rate and pressure intervals and tenths of a percent for hematocrit.",
      "Estimates are observed risks by band in the original NSTEMI derivation cohort, which excluded patients taking warfarin at home. The model is not calibrated here for contemporary treatment or for standalone antithrombotic decisions."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe variáveis de apresentação válidas para CRUSADE."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Subherwal S, et al. Circulation. 2009;119(14):1873-1882. DOI: 10.1161/CIRCULATIONAHA.108.828541. Table 4 and Figure 2."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC3767035/"
        version := "Subherwal et al. Circulation. 2009;119:1873–1882" },
      { id := "reference-2"
        citation := "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180. Tabela 1.6."
        url := "https://doi.org/10.36660/abc.20210180"
        version := "2021" },
      { id := "reference-3"
        citation := "Byrne RA, et al. ESC Guidelines for the management of acute coronary syndromes. Eur Heart J. 2023;44:3720-3826. DOI: 10.1093/eurheartj/ehad191."
        url := "https://doi.org/10.1093/eurheartj/ehad191"
        version := "2023" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "CRUSADE soma as categorias de hematócrito, clearance Cockcroft-Gault, frequência cardíaca, sexo, IC na apresentação, doença vascular prévia, diabetes e pressão sistólica, preservando os pesos da tabela publicada."
        sources := #[{ sourceId := "reference-1", locator := "Table 4: Algorithm Used To Determine the Risk Score of CRUSADE In-hospital Major Bleeding" }]
        declarations := #["MedCalc.Calculators.Crusade.hematocritPoints", "MedCalc.Calculators.Crusade.clearancePoints", "MedCalc.Calculators.Crusade.heartRatePoints", "MedCalc.Calculators.Crusade.systolicPressurePoints", "MedCalc.Calculators.Crusade.score"]
        theorems := #["MedCalc.Calculators.Crusade.score_bounds", "MedCalc.Calculators.Crusade.table_4_category_boundary_values"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Tabela primária lida integralmente no PMC, inclusive extremos e nota do Cockcroft-Gault. População original: IAM sem supra; não é risco hemorrágico universal." },
      { id := "classification-1"
        kind := .classification
        statement := "Faixas ≤20, 21–30, 31–40, 41–50 e >50 exibem taxas da coorte de derivação de 3,1%, 5,5%, 8,6%, 11,9% e 19,5%."
        sources := #[{ sourceId := "reference-1", locator := "Figure 2 e parágrafo imediatamente anterior" }]
        declarations := #["MedCalc.Calculators.Crusade.classify", "MedCalc.Calculators.Crusade.RiskBand.bleedingRiskTenths"]
        theorems := #["MedCalc.Calculators.Crusade.derivation_quintile_rates"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferidas faixas e taxas históricas da derivação, sem tratá-las como probabilidade contemporânea individual." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "A interpretação preserva o contexto de SCA sem supra e limitações de transporte do modelo; o escore não seleciona tratamento antitrombótico sozinho."
        sources := #[{ sourceId := "reference-1", locator := "Subherwal et al., Methods, Study population e Discussion, pacientes com NSTEMI e risco hemorrágico basal" }]
        declarations := #["MedCalc.Calculators.Crusade.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "A coorte original inclui IAM sem supradesnivelamento. Os autores descrevem uso adjunto para ponderar risco hemorrágico e isquêmico em seus diferentes tratamentos." }
    ]
    publicDocs := #[
      { toolId := some "crusade-sangramento-pos-iam"
        method := "Soma ponderada de oito variáveis basais do CRUSADE."
        population := "Apresentação de IAM sem supra; sangramento maior intra-hospitalar."
        variant := "CRUSADE original, antes do procedimento e tratamento hospitalar."
        calculation := "Hematócrito <31/<34/<37/<40/≥40:9/7/3/2/0. ClCr ≤15/30/60/90/120/>120:39/35/28/17/7/0. FC ≤70/80/90/100/110/120/>120:0/1/3/6/8/10/11. Feminino+8, IC+7, vascular+6, DM+6. PAS≤90/100/120/180/200/>200:10/8/5/1/3/5."
        thresholds := "≤20/21–30/31–40/41–50/>50: muito baixo/baixo/moderado/alto/muito alto; código exibe 3,1/5,5/8,6/11,9/19,5%."
        interpretation := "Reconhece risco hemorrágico e apoia revisão de fatores/doses, sem retirar antitrombótico indicado só pelo escore."
        limitations := "Derivação excluiu usuários de varfarina; história hemorrágica não é componente. Não intercambiar com ARC-HBR ou PRECISE-DAPT."
        inputs := #[
          { label := "Hematócrito basal", unit := "%" },
          { label := "Clearance de creatinina", unit := "mL/min", notes := some "Estimado antes de entrada; fonte original usa Cockcroft-Gault" },
          { label := "FC e PAS", unit := "bpm; mmHg" },
          { label := "Sexo, sinais de IC, doença vascular e diabetes", unit := "categoria; sim/não" }
        ]
        sources := #[
          { id := "subherwal2009"
            reference := .evidence "reference-1" (some "Subherwal S, et al. Circulation. 2009;119:1873–1882.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 5, oito preditores; Figura 3, estratos de risco e taxas de sangramento maior na coorte de derivação." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Estratos de sangramento conforme a coorte original de IAM sem supra. O escore é um apoio à avaliação de risco hemorrágico." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.veryLow, .low, .moderate, .high, .veryHigh]
  let scoreSchema := (NumberRange.fromNats 1 100).schema true
  { id := calculatorId
    name := "Escore CRUSADE"
    category := "cardiovascular"
    description := "Estratifica risco basal de sangramento maior intra-hospitalar no IAM sem supra"
    clinicalVersion
    references := #[
      "Subherwal S, et al. Circulation. 2009;119(14):1873-1882. DOI: 10.1161/CIRCULATIONAHA.108.828541. Table 4 and Figure 2.",
      "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180. Tabela 1.6.",
      "Byrne RA, et al. ESC Guidelines for the management of acute coronary syndromes. Eur Heart J. 2023;44:3720-3826. DOI: 10.1093/eurheartj/ehad191."
    ]
    verification
    inputSchemaJson := Schema.object #[
      ("hematocritPercent", hematocritRange.schema),
      ("creatinineClearanceMlMin", clearanceRange.schema),
      ("heartRateBpm", heartRateRange.schema),
      ("sex", Schema.stringEnum #["male", "female"]),
      ("hasChfSignsAtPresentation", Schema.boolean),
      ("hasPriorVascularDisease", Schema.boolean),
      ("hasDiabetes", Schema.boolean),
      ("systolicBpMmHg", systolicPressureRange.schema) ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("riskBand", Schema.stringEnum (bands.map RiskBand.code)),
      ("majorBleedingRiskPercent", Schema.number)] scoreSchema
    scoreBands := #[
      { key := RiskBand.veryLow.code, label := RiskBand.veryLow.label,
        shortLabel := some "Muito baixo", min := 1, max := 20, tone := RiskBand.veryLow.tone },
      { key := RiskBand.low.code, label := RiskBand.low.label,
        shortLabel := some "Baixo", min := 21, max := 30, tone := RiskBand.low.tone },
      { key := RiskBand.moderate.code, label := RiskBand.moderate.label,
        shortLabel := some "Moderado", min := 31, max := 40, tone := RiskBand.moderate.tone },
      { key := RiskBand.high.code, label := RiskBand.high.label,
        shortLabel := some "Alto", min := 41, max := 50, tone := RiskBand.high.tone },
      { key := RiskBand.veryHigh.code, label := RiskBand.veryHigh.label,
        shortLabel := some "Muito alto", min := 51, max := 96, tone := RiskBand.veryHigh.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Crusade
