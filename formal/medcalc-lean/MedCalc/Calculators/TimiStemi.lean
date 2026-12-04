module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.TimiStemi

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "timi-no-iam-com-supra"
def clinicalVersion : String := "1.1.0"

inductive AgeBand where
  | under65 | age65To74 | atLeast75

def AgeBand.code : AgeBand → String
  | .under65 => "under-65"
  | .age65To74 => "65-74"
  | .atLeast75 => "75-or-older"

def AgeBand.label : AgeBand → String
  | .under65 => "<65 anos"
  | .age65To74 => "65-74 anos"
  | .atLeast75 => ">=75 anos"

def AgeBand.points : AgeBand → Fin 4
  | .under65 => 0
  | .age65To74 => 2
  | .atLeast75 => 3

def ageBands : Array AgeBand := #[.under65, .age65To74, .atLeast75]

structure Input where
  ageBand : AgeBand
  hasDiabetesHypertensionOrAngina : Bool
  hasSystolicBpLessThan100 : Bool
  hasHeartRateGreaterThan100 : Bool
  hasKillipClassIiToIv : Bool
  hasWeightLessThan67Kg : Bool
  hasAnteriorStElevationOrLbbb : Bool
  hasTimeToTreatmentGreaterThanFourHours : Bool

def parseInput (json : Value) : Option Input := do
  let ageCode ← json.getStr? "ageBand"
  return {
    ageBand := ← ageBands.find? (·.code == ageCode)
    hasDiabetesHypertensionOrAngina := ← json.getBool? "hasDiabetesHypertensionOrAngina"
    hasSystolicBpLessThan100 := ← json.getBool? "hasSystolicBpLessThan100"
    hasHeartRateGreaterThan100 := ← json.getBool? "hasHeartRateGreaterThan100"
    hasKillipClassIiToIv := ← json.getBool? "hasKillipClassIiToIv"
    hasWeightLessThan67Kg := ← json.getBool? "hasWeightLessThan67Kg"
    hasAnteriorStElevationOrLbbb := ← json.getBool? "hasAnteriorStElevationOrLbbb"
    hasTimeToTreatmentGreaterThanFourHours := ← json.getBool? "hasTimeToTreatmentGreaterThanFourHours" }

structure Criterion where
  key : String
  label : String
  present : Bool
  weight : Nat

def criteria (input : Input) : List Criterion :=
  [ ⟨"hasDiabetesHypertensionOrAngina", "Diabetes, hipertensão ou angina", input.hasDiabetesHypertensionOrAngina, 1⟩
  , ⟨"hasSystolicBpLessThan100", "PAS <100 mmHg", input.hasSystolicBpLessThan100, 3⟩
  , ⟨"hasHeartRateGreaterThan100", "FC >100 bpm", input.hasHeartRateGreaterThan100, 2⟩
  , ⟨"hasKillipClassIiToIv", "Killip II-IV", input.hasKillipClassIiToIv, 2⟩
  , ⟨"hasWeightLessThan67Kg", "Peso <67 kg", input.hasWeightLessThan67Kg, 1⟩
  , ⟨"hasAnteriorStElevationOrLbbb", "Supra anterior ou BRE", input.hasAnteriorStElevationOrLbbb, 1⟩
  , ⟨"hasTimeToTreatmentGreaterThanFourHours", "Tempo até tratamento >4h", input.hasTimeToTreatmentGreaterThanFourHours, 1⟩ ]

def Criterion.points (criterion : Criterion) : Nat := if criterion.present then criterion.weight else 0

def score (input : Input) : Nat := input.ageBand.points.val + ((criteria input).map Criterion.points).sum

def mortalityTenths : Nat → Nat
  | 0 => 8
  | 1 => 16
  | 2 => 22
  | 3 => 44
  | 4 => 73
  | 5 => 124
  | 6 => 161
  | 7 => 234
  | 8 => 268
  | _ => 359

inductive RiskBand where
  | low | intermediate | high
  deriving DecidableEq

def RiskBand.code : RiskBand → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "baixo"
  | .intermediate => "intermediário"
  | .high => "alto"

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .intermediate => .moderate
  | .high => .high

def RiskBand.tone : RiskBand → Tone
  | .low => .info
  | .intermediate => .warning
  | .high => .danger

def classify (total : Nat) : RiskBand :=
  if total ≤ 2 then .low else if total ≤ 4 then .intermediate else .high

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let band := classify total
  let mortality := JsonNum.ofScaled (Int.ofNat (mortalityTenths total)) 1
  let age : BreakdownItem :=
    { label := "Idade", value := .str input.ageBand.code, points := some (JsonNum.ofNat input.ageBand.points.val) }
  { title := "TIMI STEMI"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Mortalidade em 30 dias - coorte original", value := .num mortality, unit := some "%" },
      { label := "Faixa no PCDT brasileiro", value := .str band.label }
    ]
    breakdown := some ((age :: (criteria input).map (fun item =>
      { label := item.label, value := .str (if item.present then "sim" else "não")
        points := some (JsonNum.ofNat item.points) })).toArray)
    interpretation :=
      { severity := band.severity
        summary := s!"TIMI STEMI {total}/14; risco {band.label} segundo as faixas do PCDT brasileiro e mortalidade em 30 dias de ~{mortality.toString}% na coorte fibrinolítica original."
        recommendationLevel := .consider
        recommendations := #["Use como estratificação complementar sem atrasar reperfusão e manejo de IAM com supra."]
        warnings := #[
          { level := .danger
            message := "O escore nunca deve atrasar angioplastia primária, fibrinólise indicada ou suporte hemodinâmico." },
          { level := .caution
            message := "A estimativa de 30 dias foi derivada em pacientes elegíveis para fibrinólise no InTIME II. A calibração pode diferir em populações contemporâneas tratadas predominantemente com angioplastia primária." },
          { level := .info
            message := "O PCDT federal reproduz os mesmos pontos, mas apresenta outra tabela de mortalidade intrahospitalar, internamente não monotônica entre 0 e 1 ponto. Para não misturar desfechos nem propagar esse dado sem validação, o percentual exibido permanece o de mortalidade em 30 dias da fonte original." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("riskBand", .str band.code), ("mortalityRiskPercent", .num mortality)] }

private theorem criterion_bound (item : Criterion) : item.points ≤ item.weight := by
  cases present : item.present <;> simp [Criterion.points, present]

private theorem criterion_sum_bound (rows : List Criterion) :
    (rows.map Criterion.points).sum ≤ (rows.map Criterion.weight).sum := by
  induction rows with
  | nil => decide
  | cons head rest ih =>
    have headBound := criterion_bound head
    simp only [List.map_cons, List.sum_cons]
    omega

theorem score_at_most_14 (input : Input) : score input ≤ 14 := by
  have age := input.ageBand.points.isLt
  have total : ((criteria input).map Criterion.points).sum ≤ 11 := criterion_sum_bound (criteria input)
  unfold score
  omega

theorem systolic_bp_below_100_adds_three (input : Input) :
    score {input with hasSystolicBpLessThan100 := true} = score {input with hasSystolicBpLessThan100 := false} + 3 := by
  simp [score, criteria, Criterion.points]
  omega

theorem pcdt_risk_bands (total : Nat) :
    (classify total = .low ↔ total ≤ 2) ∧ (classify total = .intermediate ↔ 3 ≤ total ∧ total ≤ 4) ∧
    (classify total = .high ↔ 5 ≤ total) := by
  unfold classify
  by_cases low : total ≤ 2 <;> by_cases middle : total ≤ 4 <;> simp [low, middle] <;> omega

theorem intime_ii_30_day_percentages :
    (List.range 9).map mortalityTenths = [8, 16, 22, 44, 73, 124, 161, 234, 268] := by decide

theorem intime_ii_last_group_is_pooled (total : Nat) (high : 9 ≤ total) : mortalityTenths total = 359 := by
  have ⟨rest, eq⟩ := Nat.exists_eq_add_of_le high
  subst total
  change mortalityTenths (9 + rest) = 359
  rw [Nat.add_comm]
  rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_14", "systolic_bp_less_than_100_adds_three", "pcdt_risk_bands",
      "intime_ii_historical_30_day_rates", "intime_ii_scores_over_eight_share_rate"]
    unverifiedScope := #[
      "The clinician independently confirms STEMI and all criterion observations. This is a prognostic score and does not establish STEMI from LBBB or select or delay reperfusion.",
      "Percentages are historical all-cause 30-day mortality in the InTIME II fibrinolytic derivation cohort. The Brazilian PCDT in-hospital mortality table is a different endpoint and prints 0.3% at score 1, where Morrow Table 2 reports 1.3%.",
      "Contemporary primary-PCI calibration and individual prognosis are outside the proofs. The >4-hour criterion refers to time to treatment in the original cohort."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe todos os critérios TIMI para IAM com supra."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Morrow DA, et al. Circulation. 2000;102(17):2031-2037. DOI: 10.1161/01.CIR.102.17.2031. Figura 2."
        url := "https://doi.org/10.1161/01.CIR.102.17.2031"
        version := "2000" },
      { id := "ref-2"
        citation := "Ministério da Saúde. Protocolo Clínico de Síndromes Coronarianas Agudas, Anexo 2."
        url := "https://www.gov.br/conitec/pt-br/midias/protocolos/protocolo_uso/pcdt_sindromescoronarianasagudas.pdf/@@download/file"
        version := "PCDT, Anexo 2" },
      { id := "ref-3"
        citation := "Rao SV, et al. 2025 ACC/AHA Acute Coronary Syndromes Guideline. DOI: 10.1161/CIR.0000000000001309. Tabela 5."
        url := "https://doi.org/10.1161/CIR.0000000000001309"
        version := "2025" },
      { id := "author-calculator"
        citation := "TIMI Study Group. TIMI Risk Score Calculator for STEMI."
        url := "https://timi.org/timi-risk-score-calculator-for-stemi/"
        version := "Página do grupo autor consultada em 2026-11-21" }
    ]
    claims := #[
      { id := "weighted-stemi-score"
        kind := .formula
        statement := "TIMI STEMI usa os pesos de idade, história clínica, PAS <100, FC >100, Killip II–IV, peso <67 kg, elevação anterior do ST ou bloqueio de ramo esquerdo e tratamento após quatro horas, com máximo 14."
        sources := #[{ sourceId := "author-calculator", locator := "Lista de critérios e pesos" }]
        declarations := #["MedCalc.Calculators.TimiStemi.AgeBand.points", "MedCalc.Calculators.TimiStemi.criteria", "MedCalc.Calculators.TimiStemi.score"]
        theorems := #["MedCalc.Calculators.TimiStemi.score_at_most_14", "MedCalc.Calculators.TimiStemi.systolic_bp_below_100_adds_three"]
        support := .sourceVerified
        notes := "Todos os pesos e operadores da lista oficial do grupo TIMI conferidos em 2026-11-21; a lista não define indicação de reperfusão." },
      { id := "thirty-day-table"
        kind := .classification
        statement := "A tabela do grupo autor usa mortalidade em 30 dias: 0,8; 1,6; 2,2; 4,4; 7,3; 12,4; 16,1; 23,4; 26,8 e 35,9%, agrupando escores ≥9."
        sources := #[{ sourceId := "author-calculator", locator := "What Does This Score Mean?, linhas 0–14" }]
        declarations := #["MedCalc.Calculators.TimiStemi.mortalityTenths", "MedCalc.Calculators.TimiStemi.calculate"]
        theorems := #["MedCalc.Calculators.TimiStemi.intime_ii_30_day_percentages", "MedCalc.Calculators.TimiStemi.intime_ii_last_group_is_pooled"]
        support := .sourceVerified
        notes := "Linhas 0–14 e desfecho lidos na página oficial em 2026-11-21. Não representa recalibração para a população atual de angioplastia primária." },
      { id := "pcdt-divergence"
        kind := .classification
        statement := "Os rótulos brasileiros 0–2/3–4/≥5 são distintos da tabela de mortalidade de 30 dias; as porcentagens não monotônicas reproduzidas no PCDT não substituem a tabela primária."
        sources := #[{ sourceId := "ref-2", locator := "PCDT, Anexo 2, página 46, SCACSST, tabela de mortalidade intra-hospitalar e risco" }, { sourceId := "author-calculator", locator := "Grupo TIMI, Risk score for STEMI, mortalidade em 30 dias" }]
        declarations := #["MedCalc.Calculators.TimiStemi.classify", "MedCalc.Calculators.TimiStemi.calculate"]
        theorems := #["MedCalc.Calculators.TimiStemi.pcdt_risk_bands"]
        support := .sourceVerified
        notes := "A tabela do PCDT agrupa 0–2, 3–4 e ≥5; 0 e 1 correspondem a 0,7 e 0,3% de mortalidade hospitalar. A escala do grupo autor fornece o risco em 30 dias." },
      { id := "original-population"
        kind := .domain
        statement := "A calibração provém de pacientes com STEMI elegíveis para fibrinólise no InTIME II; risco não deve retardar reperfusão ou ser tratado como diagnóstico."
        sources := #[{ sourceId := "ref-1", locator := "Morrow et al., Methods and Results, InTIME II, STEMI elegível para terapia fibrinolítica" }, { sourceId := "author-calculator", locator := "TIMI Study Group, Prognosis of patients with ST-elevation MI" }]
        declarations := #["MedCalc.Calculators.TimiStemi.parseInput", "MedCalc.Calculators.TimiStemi.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "A coorte de derivação do InTIME II continha pacientes elegíveis para fibrinólise. O modelo estima mortalidade em 30 dias e não estabelece o diagnóstico de infarto." }
    ]
    publicDocs := #[
      { toolId := some "timi-no-iam-com-supra"
        method := "TIMI STEMI ponderado para mortalidade em 30 dias."
        population := "IAM com supra, derivado em pacientes elegíveis para fibrinólise no InTIME II."
        variant := "TIMI STEMI original; rótulos de faixa atribuídos pelo código ao PCDT brasileiro."
        calculation := "Idade 0/2/3; comorbidade +1; PAS +3; FC +2; Killip +2; peso +1; ECG +1; tempo +1; total 0–14."
        thresholds := "Faixas exibidas 0–2/3–4/≥5. Mortalidade 30 dias para 0–8: 0,8/1,6/2,2/4,4/7,3/12,4/16,1/23,4/26,8%; ≥9:35,9%."
        interpretation := "Prognóstico histórico complementar; não pode atrasar reperfusão."
        limitations := "Calibração não deve ser presumida em angioplastia primária contemporânea. Faixas brasileiras e percentuais originais têm fontes e desfechos distintos."
        inputs := #[
          { label := "Faixa etária", unit := "<65; 65–74; ≥75 anos" },
          { label := "Sete domínios adicionais", unit := "sim/não", notes := some "Comorbidade DM/HAS/angina; PAS<100 mmHg; FC>100 bpm; Killip II–IV; peso<67 kg; supra anterior/BRE; tratamento>4 h" }
        ]
        sources := #[
          { id := "timi-group"
            reference := .evidence "author-calculator" none none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabela oficial dos autores conferida integralmente: oito domínios, pesos e mortalidade em 30 dias por pontuação." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "O grupo TIMI fornece o risco em 30 dias; o PCDT usa desfecho hospitalar e uma classificação qualitativa própria." }
        discrepancies := #[
          { claim := "A tabela de mortalidade do PCDT é intercambiável com a original."
            observed := "Código preserva 30 dias e alerta para tabela PCDT intra-hospitalar divergente/não monotônica."
            sources := #["timi-group"]
            nature := "O PCDT, Anexo 2, p. 46, descreve mortalidade hospitalar. Conferidas as categorias brasileiras e, separadamente, as dez taxas de mortalidade em 30 dias do grupo autor."
            humanDecision := "Preservar distinção de desfecho e revisar o PCDT antes de qualquer harmonização." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 14).schema true
  let bands : Array RiskBand := #[.low, .intermediate, .high]
  let schemaInput : Input := ⟨.under65, false, false, false, false, false, false, false⟩
  let ageSchema := .obj #[("type", .str "string"), ("oneOf", .arr (ageBands.map fun age =>
    let weight := if age.points.val = 0 then "0" else s!"+{age.points.val}"
    .obj #[("const", .str age.code), ("title", .str s!"{age.label} ({weight})")]))]
  { id := calculatorId
    name := "Escore TIMI no IAM Com Supra"
    category := "cardiovascular"
    description := "Calcula TIMI risk score para IAM com supra de ST"
    clinicalVersion := clinicalVersion
    references := #[
      "Morrow DA, et al. Circulation. 2000;102(17):2031-2037. DOI: 10.1161/01.CIR.102.17.2031. Figura 2.",
      "Ministério da Saúde. Protocolo Clínico de Síndromes Coronarianas Agudas, Anexo 2.",
      "Rao SV, et al. 2025 ACC/AHA Acute Coronary Syndromes Guideline. DOI: 10.1161/CIR.0000000000001309. Tabela 5.",
      "TIMI Study Group. TIMI Risk Score Calculator for STEMI."
    ]
    verification := verification
    inputSchemaJson := Schema.object (#[("ageBand", ageSchema)] ++ ((criteria schemaInput).map
      (fun row => (row.key, .obj #[("type", .str "boolean"), ("title", .str row.label)]))).toArray)
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("riskBand", Schema.stringEnum (bands.map RiskBand.code)), ("mortalityRiskPercent", Schema.number)] scoreSchema
    scoreBands := #[
      { key := "low", label := "Baixo risco",
        shortLabel := some "Baixo", min := 0, max := 2, tone := .info },
      { key := "intermediate", label := "Risco intermediário",
        shortLabel := some "Interm.", min := 3, max := 4, tone := .warning },
      { key := "high", label := "Alto risco",
        shortLabel := some "Alto", min := 5, max := 14, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.TimiStemi
