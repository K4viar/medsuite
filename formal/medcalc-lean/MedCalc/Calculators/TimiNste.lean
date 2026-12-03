module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.TimiNste

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "timi-no-iam-sem-supra"
def clinicalVersion : String := "1.1.0"

structure Input where
  isAgeAtLeast65 : Bool
  hasAtLeastThreeCadRiskFactors : Bool
  hasKnownCadStenosisAtLeast50Percent : Bool
  hasAspirinUseInPastSevenDays : Bool
  hasSevereAnginaInPast24Hours : Bool
  hasStDeviationAtLeastHalfMm : Bool
  hasPositiveCardiacMarker : Bool

def parseInput (json : Value) : Option Input := do
  return {
    isAgeAtLeast65 := ← json.getBool? "isAgeAtLeast65"
    hasAtLeastThreeCadRiskFactors := ← json.getBool? "hasAtLeastThreeCadRiskFactors"
    hasKnownCadStenosisAtLeast50Percent := ← json.getBool? "hasKnownCadStenosisAtLeast50Percent"
    hasAspirinUseInPastSevenDays := ← json.getBool? "hasAspirinUseInPastSevenDays"
    hasSevereAnginaInPast24Hours := ← json.getBool? "hasSevereAnginaInPast24Hours"
    hasStDeviationAtLeastHalfMm := ← json.getBool? "hasStDeviationAtLeastHalfMm"
    hasPositiveCardiacMarker := ← json.getBool? "hasPositiveCardiacMarker" }

structure Criterion where
  key : String
  label : String
  present : Bool

def criteria (input : Input) : List Criterion :=
  [ ⟨"isAgeAtLeast65", "Idade >=65 anos", input.isAgeAtLeast65⟩
  , ⟨"hasAtLeastThreeCadRiskFactors", ">=3 fatores de risco para DAC", input.hasAtLeastThreeCadRiskFactors⟩
  , ⟨"hasKnownCadStenosisAtLeast50Percent", "DAC conhecida com estenose >=50%", input.hasKnownCadStenosisAtLeast50Percent⟩
  , ⟨"hasAspirinUseInPastSevenDays", "Uso de AAS nos últimos 7 dias", input.hasAspirinUseInPastSevenDays⟩
  , ⟨"hasSevereAnginaInPast24Hours", ">=2 episódios de angina em 24h", input.hasSevereAnginaInPast24Hours⟩
  , ⟨"hasStDeviationAtLeastHalfMm", "Desvio de ST >=0,5 mm", input.hasStDeviationAtLeastHalfMm⟩
  , ⟨"hasPositiveCardiacMarker", "Marcador cardíaco positivo", input.hasPositiveCardiacMarker⟩ ]

def score (input : Input) : Nat := (criteria input).countP Criterion.present

def eventTenths : Nat → Nat
  | 0 | 1 => 47
  | 2 => 83
  | 3 => 132
  | 4 => 199
  | 5 => 262
  | _ => 409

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
  let risk := JsonNum.ofScaled (Int.ofNat (eventTenths total)) 1
  { title := "TIMI UA/NSTEMI"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Desfecho composto em 14 dias", value := .num risk, unit := some "%" },
      { label := "Faixa no PCDT brasileiro", value := .str band.label }
    ]
    breakdown := some ((criteria input).map (fun item =>
      { label := item.label, value := .str (if item.present then "sim" else "não")
        points := some (JsonNum.ofNat item.present.toNat) })).toArray
    interpretation :=
      { severity := band.severity
        summary := s!"TIMI {total}/7 para IAM sem supra/angina instável; risco {band.label} segundo as faixas do PCDT brasileiro e risco de desfecho composto em 14 dias de {risk.toString}% na coorte original."
        recommendationLevel := .consider
        recommendations := #[
          "Use junto com ECG seriado, troponina, GRACE, instabilidade clínica, sangramento e estratégia invasiva local."
        ]
        warnings := #[
          { level := .info
            message := "TIMI UA/NSTEMI estima morte, IAM novo/recorrente ou isquemia recorrente grave com revascularização urgente." },
          { level := .caution
            message := "Pontuação baixa não exclui síndrome coronariana aguda e não autoriza alta isoladamente; mantenha avaliação clínica, ECG e troponina seriados." },
          { level := .info
            message := "As faixas baixo/intermediário/alto seguem o PCDT federal (0-2, 3-4 e 5-7). Os percentuais exibidos preservam os valores com uma casa decimal da publicação original TIMI 11B." },
          { level := .caution
            message := "Diretrizes atuais mantêm o TIMI como escore prognóstico, mas o GRACE oferece melhor discriminação para mortalidade; use o TIMI como complemento, não como decisão isolada de estratégia invasiva." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("riskBand", .str band.code), ("eventRiskPercent", .num risk)] }

theorem score_at_most_seven (input : Input) : score input ≤ 7 := List.countP_le_length

theorem confirmed_boolean_criteria_required (json : Value) (input : Input) :
    parseInput json = some input ↔
      json.getBool? "isAgeAtLeast65" = some input.isAgeAtLeast65 ∧
      json.getBool? "hasAtLeastThreeCadRiskFactors" = some input.hasAtLeastThreeCadRiskFactors ∧
      json.getBool? "hasKnownCadStenosisAtLeast50Percent" = some input.hasKnownCadStenosisAtLeast50Percent ∧
      json.getBool? "hasAspirinUseInPastSevenDays" = some input.hasAspirinUseInPastSevenDays ∧
      json.getBool? "hasSevereAnginaInPast24Hours" = some input.hasSevereAnginaInPast24Hours ∧
      json.getBool? "hasStDeviationAtLeastHalfMm" = some input.hasStDeviationAtLeastHalfMm ∧
      json.getBool? "hasPositiveCardiacMarker" = some input.hasPositiveCardiacMarker := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff, and_assoc, and_left_comm, and_comm]

theorem pcdt_risk_bands (total : Nat) :
    (classify total = .low ↔ total ≤ 2) ∧ (classify total = .intermediate ↔ 3 ≤ total ∧ total ≤ 4) ∧
    (classify total = .high ↔ 5 ≤ total) := by
  unfold classify
  by_cases low : total ≤ 2 <;> by_cases middle : total ≤ 4 <;> simp [low, middle] <;> omega

theorem timi_11b_14_day_outcome_percentages :
    (List.range 8).map eventTenths = [47, 47, 83, 132, 199, 262, 409, 409] := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["all_seven_criteria_require_boolean_answers", "score_at_most_seven", "pcdt_risk_bands",
      "timi_11b_historical_14_day_rates_including_pooled_groups"]
    unverifiedScope := #[
      "The seven items are independently confirmed clinical observations for unstable angina or NSTEMI. The score does not diagnose or exclude ACS, select an invasive strategy or authorize discharge.",
      "Percentages are the 14-day composite of death, new or recurrent MI, or urgent revascularization for severe recurrent ischemia in the original TIMI 11B cohort.",
      "The Brazilian PCDT bands classify 0–2 as low. The ACC/AHA 2025 invasive strategy flowchart uses a TIMI score below 2 as one of several lower-risk markers. These bands do not implement that flowchart."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe todos os critérios TIMI para IAM sem supra."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Antman EM, et al. JAMA. 2000;284(7):835-842. DOI: 10.1001/jama.284.7.835."
        url := "https://pubmed.ncbi.nlm.nih.gov/10938172/"
        version := "Antman et al., 2000" },
      { id := "ref-2"
        citation := "Ministério da Saúde. Protocolo Clínico de Síndromes Coronarianas Agudas, Anexo 2."
        url := "https://www.gov.br/conitec/pt-br/midias/protocolos/protocolo_uso/pcdt_sindromescoronarianasagudas.pdf/@@download/file"
        version := "PCDT, Anexo 2" },
      { id := "ref-3"
        citation := "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180."
        url := "https://doi.org/10.36660/abc.20210180"
        version := "2021" },
      { id := "ref-4"
        citation := "Rao SV, et al. 2025 ACC/AHA Acute Coronary Syndromes Guideline. DOI: 10.1161/CIR.0000000000001309. Tabela 5, Figura 8."
        url := "https://doi.org/10.1161/CIR.0000000000001309"
        version := "2025" },
      { id := "author-calculator"
        citation := "TIMI Study Group. TIMI Risk Score Calculator for UA/NSTEMI."
        url := "https://timi.org/calculators/timi-risk-score-calculator-for-ua-nstemi/"
        version := "Página do grupo autor consultada em 2026-11-21" }
    ]
    claims := #[
      { id := "seven-point-score"
        kind := .formula
        statement := "TIMI UA/NSTEMI soma sete itens de um ponto: idade ≥65, ≥3 fatores coronarianos, estenose conhecida ≥50%, AAS em sete dias, ≥2 anginas/24h, desvio ST ≥0,5 mm e marcador positivo."
        sources := #[{ sourceId := "author-calculator", locator := "Lista dos sete critérios na calculadora oficial" }]
        declarations := #["MedCalc.Calculators.TimiNste.criteria", "MedCalc.Calculators.TimiNste.score"]
        theorems := #["MedCalc.Calculators.TimiNste.score_at_most_seven"]
        support := .sourceVerified
        notes := "Pesos e operadores lidos na página do grupo autor em 2026-11-21. A página arredonda as taxas de eventos; não confirma os decimais da tabela histórica preservada." },
      { id := "event-table"
        kind := .classification
        statement := "As taxas históricas de 14 dias do composto morte/IAM/isquemia com revascularização urgente são 4,7%, 8,3%, 13,2%, 19,9%, 26,2% e 40,9% nos grupos de pontuação originais."
        sources := #[{ sourceId := "ref-1", locator := "Antman et al., Results do resumo, taxas para escores 0–1 até 6–7; Methods, desfecho composto em 14 dias" }]
        declarations := #["MedCalc.Calculators.TimiNste.eventTenths", "MedCalc.Calculators.TimiNste.calculate"]
        theorems := #["MedCalc.Calculators.TimiNste.timi_11b_14_day_outcome_percentages"]
        support := .sourceVerified
        notes := "Conferidas todas as seis taxas na coorte de derivação do TIMI 11B. O desfecho inclui mortalidade por qualquer causa, IAM ou isquemia recorrente grave com revascularização urgente." },
      { id := "pcdt-bands"
        kind := .classification
        statement := "Os rótulos baixo, intermediário e alto seguem o PCDT brasileiro: 0–2, 3–4 e 5–7, separadamente da porcentagem do estudo original."
        sources := #[{ sourceId := "ref-2", locator := "PCDT de Síndromes Coronarianas Agudas, Anexo 2, página 45, quadro de SCASSST" }]
        declarations := #["MedCalc.Calculators.TimiNste.classify"]
        theorems := #["MedCalc.Calculators.TimiNste.pcdt_risk_bands"]
        support := .sourceVerified
        notes := "A tabela reúne escores 0–2, 3–4 e 5–7. As porcentagens brasileiras estão arredondadas e não substituem as taxas da derivação exibidas no aplicativo." },
      { id := "acs-scope"
        kind := .domain
        statement := "O escore estratifica prognóstico em angina instável/IAM sem supra; não diagnostica nem exclui síndrome coronariana e não autoriza alta por um total baixo."
        sources := #[{ sourceId := "ref-1", locator := "Antman et al., Population e Main outcome measure, ensaios TIMI 11B e ESSENCE em AI/IAM sem supra" }]
        declarations := #["MedCalc.Calculators.TimiNste.parseInput", "MedCalc.Calculators.TimiNste.calculate"]
        theorems := #["MedCalc.Calculators.TimiNste.confirmed_boolean_criteria_required"]
        support := .sourceVerified
        notes := "Os participantes já tinham AI ou IAM sem supra. O escore foi desenvolvido para estimar eventos em 14 dias. O modelo não foi desenhado para excluir SCA em dor torácica indiferenciada." }
    ]
    publicDocs := #[
      { toolId := some "timi-no-iam-sem-supra"
        method := "TIMI UA/NSTEMI de sete critérios, um ponto cada."
        population := "Angina instável ou IAM sem supra; desfecho composto em 14 dias."
        variant := "Percentuais com uma casa decimal de TIMI 11B; faixas rotuladas como PCDT brasileiro."
        calculation := "Conta sete critérios; total 0–7. Eventos incluem morte, IAM novo/recorrente ou isquemia grave que exige revascularização urgente."
        thresholds := "0–1:4,7%; 2:8,3%; 3:13,2%; 4:19,9%; 5:26,2%; 6–7:40,9%. Faixas de exibição:0–2 baixo,3–4 intermediário,5–7 alto."
        interpretation := "Complementa ECG/troponina, GRACE, avaliação de sangramento e instabilidade."
        limitations := "Escore baixo não exclui SCA e não autoriza alta isolada. Coorte antecede a era de troponina ultrassensível."
        inputs := #[
          { label := "Sete critérios", unit := "sim/não", notes := some "Idade≥65; ≥3 fatores DAC; estenose≥50%; AAS 7 dias; ≥2 anginas/24 h; ST≥0,5 mm; marcador positivo" }
        ]
        sources := #[
          { id := "antman2000"
            reference := .publicContext "Antman EM, et al. JAMA. 2000;284:835–842." (some "https://jamanetwork.com/journals/jama/fullarticle/192996")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo original, resultados em 14 dias nos seis grupos e sete fatores de risco. Grupos de pontuação 0–2/3–4/5–7 conferidos no PCDT, Anexo 2." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os sete pontos e as taxas de 14 dias correspondem ao estudo de Antman. Os rótulos de risco seguem o Anexo 2 do PCDT." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 7).schema true
  let bands : Array RiskBand := #[.low, .intermediate, .high]
  let schemaInput : Input := ⟨false, false, false, false, false, false, false⟩
  { id := calculatorId
    name := "Escore TIMI no IAM Sem Supra"
    category := "cardiovascular"
    description := "Calcula TIMI risk score para IAM sem supra/angina instável"
    clinicalVersion := clinicalVersion
    references := #[
      "Antman EM, et al. JAMA. 2000;284(7):835-842. DOI: 10.1001/jama.284.7.835.",
      "Ministério da Saúde. Protocolo Clínico de Síndromes Coronarianas Agudas, Anexo 2.",
      "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180.",
      "Rao SV, et al. 2025 ACC/AHA Acute Coronary Syndromes Guideline. DOI: 10.1161/CIR.0000000000001309. Tabela 5, Figura 8.",
      "TIMI Study Group. TIMI Risk Score Calculator for UA/NSTEMI."
    ]
    verification := verification
    inputSchemaJson := Schema.object ((criteria schemaInput).map (fun row =>
      (row.key, Value.obj #[("type", .str "boolean"), ("title", .str row.label)]))).toArray
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("riskBand", Schema.stringEnum (bands.map RiskBand.code)), ("eventRiskPercent", Schema.number)] scoreSchema
    scoreBands := #[
      { key := "low", label := "Baixo risco",
        shortLabel := some "Baixo", min := 0, max := 2, tone := .info },
      { key := "intermediate", label := "Risco intermediário",
        shortLabel := some "Interm.", min := 3, max := 4, tone := .warning },
      { key := "high", label := "Alto risco",
        shortLabel := some "Alto", min := 5, max := 7, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.TimiNste
