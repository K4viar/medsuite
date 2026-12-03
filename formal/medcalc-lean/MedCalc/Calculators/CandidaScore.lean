module

public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.CandidaScore

open MedCalc.Json MedCalc.Types

def calculatorId : String := "candida-escore"
def clinicalVersion : String := "1.3.0"
def screeningCutoff : Nat := 3

structure Input where
  isAdult : Bool
  isNonNeutropenic : Bool
  hasAtLeastSevenDaysInIcu : Bool
  isCandidaColonizationAssessed : Bool
  hasSevereSepsis : Bool
  hasSurgery : Bool
  hasMultifocalCandidaColonization : Bool
  hasTotalParenteralNutrition : Bool

def applicabilityFailures (input : Input) : List String :=
  [ (input.isAdult, "paciente menor de 18 anos")
  , (input.isNonNeutropenic, "neutropenia presente")
  , (input.hasAtLeastSevenDaysInIcu, "permanência em UTI inferior a 7 dias")
  , (input.isCandidaColonizationAssessed, "colonização por Candida não avaliada")
  ].filterMap fun (eligible, reason) => if eligible then none else some reason

def severeSepsisPoints (present : Bool) : Nat := 2 * present.toNat

def score (input : Input) : Nat :=
  severeSepsisPoints input.hasSevereSepsis + input.hasSurgery.toNat +
    input.hasMultifocalCandidaColonization.toNat + input.hasTotalParenteralNutrition.toNat

def meetsCutoff (score : Nat) : Bool := decide (screeningCutoff ≤ score)

def incidenceTenths (score : Nat) : Nat :=
  if score < screeningCutoff then 23 else
  match score with
  | 3 => 85
  | 4 => 168
  | _ => 236

def observedIncidence (score : Nat) : String :=
  let incidence := incidenceTenths score
  let band := if meetsCutoff score then s!"escore {score}" else s!"escores <{screeningCutoff}"
  s!"{incidence / 10},{incidence % 10}% para {band}"

def screeningResult (atOrAbove : Bool) : String :=
  if atOrAbove then "at-or-above-threshold" else "below-threshold"

def interpret (score : Nat) (atOrAbove : Bool) : ClinicalInterpretation :=
  let label := if atOrAbove then "no ponto de corte ou acima dele" else "abaixo do ponto de corte"
  { severity := if atOrAbove then .moderate else .low
    summary := s!"Candida score {score}; resultado {label}."
    recommendationLevel := .consider
    recommendations := #[if atOrAbove then
      "Use o resultado como apoio à avaliação de risco; integre culturas, sítios de colonização, evolução clínica, controle de foco, epidemiologia e protocolo antifúngico local."
      else
      "Na coorte de 2009, escores menores que 3 tiveram baixa incidência observada; o resultado não exclui candidíase invasiva quando a suspeita clínica ou microbiológica permanece forte."]
    warnings := #[
      { level := .caution
        message := "Aplicabilidade restrita a adultos não neutropênicos, internados em UTI por pelo menos 7 dias e com colonização por Candida avaliada prospectivamente." },
      { level := .info
        message := "Sepse grave é o termo histórico Sepsis-2 usado no estudo original para sepse com disfunção orgânica; não o interprete como categoria atual Sepsis-3." },
      { level := .caution
        message := "O ponto de corte não é indicação autônoma para iniciar ou suspender antifúngico empírico e não confirma candidíase invasiva." },
      { level := .info
        message := "Diretrizes internacionais divergem: a ECMM/ISHAM/ASM 2025 considera terapia empírica em choque séptico ou deterioração com fatores adicionais, enquanto a ATS 2025 e a Surviving Sepsis Campaign 2026 desaconselham o uso empírico rotineiro e reservam decisões a casos selecionados." },
      { level := .info
        message := "Não foi confirmada diretriz nacional brasileira vigente que valide o Candida score como gatilho terapêutico; o protocolo Ebserh HC-UFMG de 2025 para infecções fúngicas invasivas também não o adota para essa finalidade." }
    ] }

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let atOrAbove := meetsCutoff total
  let row (label : String) (present : Bool) (points : Nat) : BreakdownItem :=
    { label, value := .str (if present then "sim" else "não"), points := some (JsonNum.ofNat points) }
  { title := "Candida score"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := if atOrAbove then .warning else .info
    metrics := some #[
      { label := "Ponto de corte do escore arredondado", value := .str s!"≥{screeningCutoff} pontos" },
      { label := "Incidência em pacientes colonizados ou com candidíase invasiva (2009)", value := .str (observedIncidence total) }
    ]
    breakdown := some #[
      row "Sepse grave (Sepsis-2, termo histórico)" input.hasSevereSepsis (severeSepsisPoints input.hasSevereSepsis),
      row "Admissão cirúrgica ou cirurgia de grande porte durante a UTI" input.hasSurgery input.hasSurgery.toNat,
      row "Colonização multifocal por Candida" input.hasMultifocalCandidaColonization input.hasMultifocalCandidaColonization.toNat,
      row "Nutrição parenteral total" input.hasTotalParenteralNutrition input.hasTotalParenteralNutrition.toNat
    ]
    interpretation := interpret total atOrAbove
    extraFields := #[
      ("score", Value.ofNat total),
      ("screeningResult", .str (screeningResult atOrAbove)),
      ("isAtOrAboveThreshold", .bool atOrAbove)
    ] }

def parseInput (json : Value) : Option Input := do
  return {
    isAdult := ← json.getBool? "isAdult"
    isNonNeutropenic := ← json.getBool? "isNonNeutropenic"
    hasAtLeastSevenDaysInIcu := ← json.getBool? "hasAtLeastSevenDaysInIcu"
    isCandidaColonizationAssessed := ← json.getBool? "isCandidaColonizationAssessed"
    hasSevereSepsis := ← json.getBool? "hasSevereSepsis"
    hasSurgery := ← json.getBool? "hasSurgery"
    hasMultifocalCandidaColonization := ← json.getBool? "hasMultifocalCandidaColonization"
    hasTotalParenteralNutrition := ← json.getBool? "hasTotalParenteralNutrition" }

theorem applicability_iff (input : Input) :
    applicabilityFailures input = [] ↔
      input.isAdult = true ∧ input.isNonNeutropenic = true ∧
      input.hasAtLeastSevenDaysInIcu = true ∧ input.isCandidaColonizationAssessed = true := by
  cases input with
  | mk adult nonNeutropenic stay assessed _ _ _ _ =>
    cases adult <;> cases nonNeutropenic <;> cases stay <;> cases assessed <;> decide +revert

theorem score_le_five (input : Input) : score input ≤ 5 := by
  cases input with
  | mk _ _ _ _ sepsis surgery multifocal nutrition =>
    cases sepsis <;> cases surgery <;> cases multifocal <;> cases nutrition <;> decide +revert

theorem rounded_screen_iff (input : Input) :
    meetsCutoff (score input) = true ↔
      (input.hasSevereSepsis = true ∧ (input.hasSurgery = true ∨
        input.hasMultifocalCandidaColonization = true ∨ input.hasTotalParenteralNutrition = true)) ∨
      (input.hasSurgery = true ∧ input.hasMultifocalCandidaColonization = true ∧
        input.hasTotalParenteralNutrition = true) := by
  cases input with
  | mk _ _ _ _ sepsis surgery multifocal nutrition =>
    cases sepsis <;> cases surgery <;> cases multifocal <;> cases nutrition <;> decide +revert

theorem observed_incidence_table (input : Input) :
    let total := score input
    (total < 3 → incidenceTenths total = 23) ∧
    (total = 3 → incidenceTenths total = 85) ∧
    (total = 4 → incidenceTenths total = 168) ∧
    (total = 5 → incidenceTenths total = 236) := by
  cases input with
  | mk _ _ _ _ sepsis surgery multifocal nutrition =>
    cases sepsis <;> cases surgery <;> cases multifocal <;> cases nutrition <;> decide +revert

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["all_four_applicability_flags_required", "score_at_most_five",
      "source_rounded_screen_criterion_combinations", "leon_2009_observed_incidence_table"]
    unverifiedScope := #[
      "Clinical measurement, prose, external validity and antifungal decisions are outside these proofs.",
      "The 2009 observed rates describe patients with Candida colonization or invasive candidiasis; the app gate requires assessment, which may be negative."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe todos os critérios do Candida score."
  | some input =>
    match applicabilityFailures input with
    | [] => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
    | reasons => errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE"
        s!"Candida score não aplicável: {String.intercalate "; " reasons}."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "León C, et al. Crit Care Med. 2006;34(3):730-737. DOI: 10.1097/01.CCM.0000202208.37364.7D."
        url := "https://doi.org/10.1097/01.CCM.0000202208.37364.7D"
        version := "2006" },
      { id := "reference-2"
        citation := "León C, et al. Crit Care Med. 2009;37(5):1624-1633. DOI: 10.1097/CCM.0b013e31819daa14."
        url := "https://www.researchgate.net/publication/24238102_Usefulness_of_the_Candida_score_for_discriminating_between_Candida_colonization_and_invasive_candidiasis_in_non-neutropenic_critically_ill_patients_A_prospective_multicenter_study"
        version := "León et al. Crit Care Med. 2009;37(5):1624–1633" },
      { id := "reference-3"
        citation := "Cornely OA, et al. Lancet Infect Dis. 2025;25(5):e280-e293. DOI: 10.1016/S1473-3099(24)00749-7."
        url := "https://www.splm.cz/_download/00000196-ecee-d7b3-abb6-fcfeb50b0000"
        version := "2025" },
      { id := "reference-4"
        citation := "Epelbaum O, et al. Am J Respir Crit Care Med. 2025;211(1):34-53. DOI: 10.1164/rccm.202410-2045ST."
        url := "https://doi.org/10.1164/rccm.202410-2045ST"
        version := "2025" },
      { id := "reference-5"
        citation := "ESICM/SCCM. Surviving Sepsis Campaign 2026. DOI: 10.1007/s00134-026-08361-1."
        url := "https://www.sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-campaign-international-guidelines-for-management-of-sepsis-and-septic-shock-2026"
        version := "2026" },
      { id := "reference-6"
        citation := "Ebserh HC-UFMG. Diagnóstico e manejo das infecções fúngicas oportunistas invasivas. PRT.UVS.191, versão 02, 2025."
        url := "https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-sudeste/hc-ufmg/saude/protocolos-assistenciais-hc-ufmg-ebserh/PRT_UVS_191_Diagnostico_manejo_infeccoes_fungicas_oportunistas_invasivas_V02.pdf"
        version := "PRT.UVS.191, versão 02, 2025" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "A versão arredondada de 2009 atribui 1 a nutrição parenteral, cirurgia e colonização multifocal, 2 a sepse grave; limiar ≥3. A população estudada era adulta, não neutropênica, em UTI ≥7 dias."
        sources := #[{ sourceId := "reference-2", locator := "pp. 1625–1626, Study Population, Candida Score e Definitions of Colonization and Infection" }]
        declarations := #["MedCalc.Calculators.CandidaScore.severeSepsisPoints", "MedCalc.Calculators.CandidaScore.score", "MedCalc.Calculators.CandidaScore.meetsCutoff", "MedCalc.Calculators.CandidaScore.applicabilityFailures"]
        theorems := #["MedCalc.Calculators.CandidaScore.score_le_five", "MedCalc.Calculators.CandidaScore.rounded_screen_iff"]
        support := .sourceVerified
        notes := "Conferidos pesos 1/1/1/2, corte ≥3, vigilância de colonização e UTI por pelo menos sete dias. O método classifica como cirúrgico também o paciente clínico submetido a cirurgia de grande porte durante a internação. A colonização multifocal decorre de isolamento simultâneo em focos não contíguos." },
      { id := "classification-1"
        kind := .classification
        statement := "Incidências históricas exibidas são 2,3% para <3, 8,5% para 3, 16,8% para 4 e 23,6% para 5; não representam probabilidade individual calibrada."
        sources := #[{ sourceId := "reference-2", locator := "p. 1629, Tabela 4; Tabela 6, denominadores dos estratos" }]
        declarations := #["MedCalc.Calculators.CandidaScore.incidenceTenths", "MedCalc.Calculators.CandidaScore.observedIncidence", "MedCalc.Calculators.CandidaScore.screeningResult"]
        theorems := #["MedCalc.Calculators.CandidaScore.observed_incidence_table"]
        support := .sourceVerified
        notes := "Conferidas as taxas 2,3%, 8,5%, 16,8% e 23,6%. A análise por estrato abrangeu 892 pacientes colonizados ou com candidíase invasiva, usando os máximos observados; a aplicação aceita avaliação de colonização negativa." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "O escore apoia avaliação de risco junto à avaliação microbiológica. A indicação de antifúngico depende do cenário clínico."
        sources := #[{ sourceId := "reference-2", locator := "pp. 1625–1626, assessment and antifungal treatment decisions" }, { sourceId := "reference-3", locator := "p. e285, Fever-driven treatment" }, { sourceId := "reference-4", locator := "Question 2, Recommendation" }, { sourceId := "reference-5", locator := "Infection, empirical antifungal therapy recommendation and remark" }, { sourceId := "reference-6", locator := "PRT.UVS.191, versão 02, tabelas Infecção por Candida" }]
        declarations := #["MedCalc.Calculators.CandidaScore.applicabilityFailures", "MedCalc.Calculators.CandidaScore.interpret", "MedCalc.Calculators.CandidaScore.calculate"]
        theorems := #["MedCalc.Calculators.CandidaScore.applicability_iff"]
        support := .sourceVerified
        notes := "León 2009, pp. 1625–1626, descreve culturas de vigilância e decisão de tratamento independente do escore no estudo observacional. ATS 2025, Question 2, desaconselha uso rotineiro em críticos não neutropênicos e sem transplante. ECMM/ISHAM/ASM considera choque séptico ou deterioração com fatores adicionais; SSC 2026 desaconselha o uso empírico de rotina e ressalva casos selecionados. As tabelas de infecção por Candida do protocolo Ebserh descrevem opções por diagnóstico, sem gatilho pelo escore." }
    ]
    publicDocs := #[
      { method := "Candida score arredondado para triagem de candidíase invasiva."
        population := "Adultos não neutropênicos, ≥7 dias em UTI e colonização avaliada prospectivamente; avaliação bloqueia demais contextos."
        variant := "Pesos inteiros da validação 2009; não coeficientes decimais da derivação 2006."
        calculation := "Sepse grave histórica=2; cirurgia, colonização e NPT=1 cada; total 0–5."
        thresholds := "≥3 identifica grupo de maior risco; <3 teve incidência 2,3% na coorte de 2009. Taxas por ponto do runtime são históricas, não probabilidades individuais."
        interpretation := "Ajuda a avaliar risco com microbiologia e evolução; não confirma doença nem inicia/suspende antifúngico."
        limitations := "Colonização multifocal refere-se a sítios não contíguos; sepse grave preserva definição Sepsis-2. Aplicabilidade e todos os itens precisam de resposta."
        inputs := #[
          { label := "Aplicabilidade", unit := "quatro confirmações explícitas" },
          { label := "Sepse grave Sepsis-2, admissão cirúrgica ou cirurgia de grande porte durante a UTI, colonização multifocal, NPT", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "candida2009"
            reference := .evidence "reference-2" (some "León C, et al. Usefulness of the Candida score. Crit Care Med. 2009;37:1624–1633. DOI: 10.1097/CCM.0b013e31819daa14.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Métodos e Tabela 4 conferidos na cópia integral depositada pelo primeiro autor." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Métodos, pesos, limiar ≥3 e as quatro taxas da Tabela 4 conferidos. As taxas se referem ao subgrupo com colonização ou candidíase invasiva." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Candida Escore"
    category := "critical-care-sepsis"
    description := "Candida score arredondado em adultos não neutropênicos após pelo menos 7 dias de UTI e avaliação da colonização"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "León C, et al. Crit Care Med. 2006;34(3):730-737. DOI: 10.1097/01.CCM.0000202208.37364.7D.",
      "León C, et al. Crit Care Med. 2009;37(5):1624-1633. DOI: 10.1097/CCM.0b013e31819daa14.",
      "Cornely OA, et al. Lancet Infect Dis. 2025;25(5):e280-e293. DOI: 10.1016/S1473-3099(24)00749-7.",
      "Epelbaum O, et al. Am J Respir Crit Care Med. 2025;211(1):34-53. DOI: 10.1164/rccm.202410-2045ST.",
      "ESICM/SCCM. Surviving Sepsis Campaign 2026. DOI: 10.1007/s00134-026-08361-1.",
      "Ebserh HC-UFMG. Diagnóstico e manejo das infecções fúngicas oportunistas invasivas. PRT.UVS.191, versão 02, 2025."
    ]
    inputSchemaJson := Schema.object (#["isAdult", "isNonNeutropenic", "hasAtLeastSevenDaysInIcu",
      "isCandidaColonizationAssessed", "hasSevereSepsis", "hasSurgery", "hasMultifocalCandidaColonization",
      "hasTotalParenteralNutrition"].map fun name => (name, Schema.boolean))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", Schema.integer),
      ("screeningResult", Schema.stringEnum (#[false, true].map screeningResult)),
      ("isAtOrAboveThreshold", Schema.boolean)
    ] Schema.integer
    scoreBands := #[
      { key := "below-cutoff", label := "Abaixo do ponto de corte",
        shortLabel := some "Abaixo", min := 0, max := screeningCutoff - 1, tone := .info },
      { key := "meets-cutoff", label := "No ponto de corte ou acima",
        shortLabel := some "≥ corte", min := screeningCutoff, max := 5, tone := .warning }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.CandidaScore
