module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Gelf

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "criterios-gelf-linfoma-folicular"
def clinicalVersion : String := "1.1.0"

structure Input where
  hasAnyMassGreaterThan7Cm : Bool
  hasAtLeastThreeNodalSitesGreaterThan3Cm : Bool
  hasBsymptoms : Bool
  hasSymptomaticSplenomegaly : Bool
  hasCompressionOrOrganThreat : Bool
  hasPleuralOrPeritonealEffusion : Bool
  hasLeukemicPhase : Bool
  hasCytopenia : Bool
  hasElevatedLdhOrBeta2Microglobulin : Bool

def parseInput (json : Value) : Option Input := do
  return {
    hasAnyMassGreaterThan7Cm := ← json.getBool? "hasAnyMassGreaterThan7Cm"
    hasAtLeastThreeNodalSitesGreaterThan3Cm := ← json.getBool? "hasAtLeastThreeNodalSitesGreaterThan3Cm"
    hasBsymptoms := ← json.getBool? "hasBsymptoms"
    hasSymptomaticSplenomegaly := ← json.getBool? "hasSymptomaticSplenomegaly"
    hasCompressionOrOrganThreat := ← json.getBool? "hasCompressionOrOrganThreat"
    hasPleuralOrPeritonealEffusion := ← json.getBool? "hasPleuralOrPeritonealEffusion"
    hasLeukemicPhase := ← json.getBool? "hasLeukemicPhase"
    hasCytopenia := ← json.getBool? "hasCytopenia"
    hasElevatedLdhOrBeta2Microglobulin := ← json.getBool? "hasElevatedLdhOrBeta2Microglobulin" }

structure Criterion where
  key : String
  label : String
  present : Bool

def criteria (input : Input) : List Criterion :=
  [ ⟨"hasAnyMassGreaterThan7Cm", "Massa nodal/extranodal >7 cm", input.hasAnyMassGreaterThan7Cm⟩
  , ⟨"hasAtLeastThreeNodalSitesGreaterThan3Cm", ">=3 áreas nodais distintas, cada uma >3 cm",
      input.hasAtLeastThreeNodalSitesGreaterThan3Cm⟩
  , ⟨"hasBsymptoms", "Sintomas B", input.hasBsymptoms⟩
  , ⟨"hasSymptomaticSplenomegaly", "Esplenomegalia sintomática", input.hasSymptomaticSplenomegaly⟩
  , ⟨"hasCompressionOrOrganThreat", "Compressão/comprometimento de órgão", input.hasCompressionOrOrganThreat⟩
  , ⟨"hasPleuralOrPeritonealEffusion", "Derrame pleural/peritoneal", input.hasPleuralOrPeritonealEffusion⟩
  , ⟨"hasLeukemicPhase", "Fase leucêmica: >5 x 10^9/L células malignas circulantes", input.hasLeukemicPhase⟩
  , ⟨"hasCytopenia", "Citopenia: neutrófilos <1 ou plaquetas <100 x 10^9/L", input.hasCytopenia⟩
  , ⟨"hasElevatedLdhOrBeta2Microglobulin", "LDH ou beta-2-microglobulina acima do normal",
      input.hasElevatedLdhOrBeta2Microglobulin⟩ ]

def criteriaCount (input : Input) : Nat := (criteria input).countP Criterion.present

def highTumorBurden (input : Input) : Bool := 0 < criteriaCount input

def calculate (input : Input) : SimpleClinicalResult :=
  let count := criteriaCount input
  let high := highTumorBurden input
  let countNumber := JsonNum.ofNat count
  { title := "Critérios GELF"
    value := .str (if high then "alto volume tumoral" else "sem critério GELF")
    tone := if high then .warning else .success
    metrics := some #[{ label := "Critérios presentes", value := .num countNumber }]
    breakdown := some ((criteria input).map (fun criterion =>
      { label := criterion.label
        value := .str (if criterion.present then "sim" else "não")
        points := some (JsonNum.ofNat criterion.present.toNat) })).toArray
    interpretation :=
      { severity := if high then .moderate else .low
        summary := if high then s!"{count} critério(s) GELF presente(s): alta carga tumoral."
          else "Nenhum critério GELF de alta carga tumoral identificado."
        recommendationLevel := if high then .recommend else .consider
        recommendations := #[
          if high then
            "Use o resultado para discutir tratamento sistêmico com hematologia; não é uma indicação automática de tratamento."
          else
            "Integre estádio, sintomas, ritmo de progressão, histologia e preferência do paciente antes de considerar observação."
        ]
        warnings := #[
          { level := .caution
            message := "GELF rastreia carga tumoral e não substitui estadiamento, avaliação hematológica, confirmação de transformação histológica ou julgamento clínico." },
          { level := .info
            message := "Cada item deve ser confirmado por história, exame, imagem ou laboratório apropriado; não marque “Não” quando o domínio não tiver sido avaliado." }
        ] }
    extraFields := #[("criteriaCount", .num countNumber), ("hasHighTumorBurden", .bool high)] }

theorem criteria_count_at_most_nine (input : Input) : criteriaCount input ≤ 9 :=
  List.countP_le_length

theorem high_burden_iff_any_positive_criterion (input : Input) :
    highTumorBurden input = true ↔ ∃ criterion ∈ criteria input, criterion.present = true := by
  unfold highTumorBurden
  exact decide_eq_true_iff.trans List.countP_pos_iff

theorem all_criteria_must_be_answered (json : Value) (input : Input) :
    parseInput json = some input ↔
      json.getBool? "hasAnyMassGreaterThan7Cm" = some input.hasAnyMassGreaterThan7Cm ∧
      json.getBool? "hasAtLeastThreeNodalSitesGreaterThan3Cm" = some input.hasAtLeastThreeNodalSitesGreaterThan3Cm ∧
      json.getBool? "hasBsymptoms" = some input.hasBsymptoms ∧
      json.getBool? "hasSymptomaticSplenomegaly" = some input.hasSymptomaticSplenomegaly ∧
      json.getBool? "hasCompressionOrOrganThreat" = some input.hasCompressionOrOrganThreat ∧
      json.getBool? "hasPleuralOrPeritonealEffusion" = some input.hasPleuralOrPeritonealEffusion ∧
      json.getBool? "hasLeukemicPhase" = some input.hasLeukemicPhase ∧
      json.getBool? "hasCytopenia" = some input.hasCytopenia ∧
      json.getBool? "hasElevatedLdhOrBeta2Microglobulin" = some input.hasElevatedLdhOrBeta2Microglobulin := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff, and_assoc, and_left_comm, and_comm]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["criteria_count_at_most_nine", "high_burden_iff_any_positive_criterion",
      "all_nine_criteria_require_boolean_answers"]
    unverifiedScope := #[
      "This is the ESMO 2021 modified GELF/BNLI screen, with strict greater-than size thresholds. Other GELF variants can use different criteria or inequalities.",
      "Clinicians confirm each finding and its attribution. The total counts affirmative fields and is not a graded prognostic scale or a treatment decision."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Selecione Sim ou Não para todos os 9 critérios GELF antes de calcular."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Dreyling M, et al. Ann Oncol. 2021;32(3):298-308. DOI: 10.1016/j.annonc.2020.11.008. Tabela 5."
      url := "https://doi.org/10.1016/j.annonc.2020.11.008"
      version := "Ano(s) explicitado(s) na referência: 2021, 2020" },
    { id := "reference-2"
      citation := "Brice P, et al. J Clin Oncol. 1997;15(3):1110-1117. DOI: 10.1200/JCO.1997.15.3.1110."
      url := "https://doi.org/10.1200/JCO.1997.15.3.1110"
      version := "Ano(s) explicitado(s) na referência: 1997" },
    { id := "reference-3"
      citation := "Brasil. Ministério da Saúde. DDT do Linfoma Folicular. Portaria SAS/MS nº 1.051/2014."
      url := "https://www.gov.br/conitec/pt-br/midias/artigos_publicacoes/ddt_linfomafolicular_10102014.pdf"
      version := "Ano(s) explicitado(s) na referência: 2014" },
    { id := "reference-4"
      citation := "Brasil. Ministério da Saúde. PCDT do Linfoma Folicular. Portaria Conjunta SAES/SCTIE nº 99/2026, seção 7.3.2."
      url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/l/linfoma-folicular/@@download/file"
      version := "2026" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "GELF é uma lista de critérios de alta carga tumoral em linfoma folicular: um critério positivo basta; a contagem não é uma escala graduada de benefício terapêutico."
      sources := #[{ sourceId := "reference-1", locator := "Tabela 5, critérios de alta carga tumoral modificados do GELF e BNLI; seção Advanced stages III–IV" }, { sourceId := "reference-4", locator := "Seção 7.3.2, paciente sintomático, lista GELF e marcador do GELF modificado" }]
      declarations := #["MedCalc.Calculators.Gelf.criteria", "MedCalc.Calculators.Gelf.criteriaCount", "MedCalc.Calculators.Gelf.highTumorBurden"]
      theorems := #["MedCalc.Calculators.Gelf.criteria_count_at_most_nine", "MedCalc.Calculators.Gelf.high_burden_iff_any_positive_criterion"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: A tabela ESMO reúne nove achados quando os itens compostos são desmembrados. Um achado basta. O PCDT 2026 explicita o caráter modificado de LDH/β2-microglobulina, exige baço sintomático >16 cm e não reproduz toda a lista ESMO." },
    { id := "domain-2"
      kind := .domain
      statement := "Todos os critérios exigem resposta explícita; caixas não respondidas não representam ausência de alta carga tumoral."
      sources := #[]
      declarations := #["MedCalc.Calculators.Gelf.parseInput", "MedCalc.Calculators.Gelf.calculate"]
      theorems := #["MedCalc.Calculators.Gelf.all_criteria_must_be_answered"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. A elegibilidade e a escolha de tratamento não decorrem automaticamente da contagem." }
  ]
  publicDocs := #[
    { method := "Triagem de alta carga tumoral em linfoma folicular por nove critérios GELF/BNLI modificados; qualquer critério positivo torna a triagem positiva."
      population := "Pessoas com linfoma folicular já diagnosticado, em avaliação de carga tumoral/necessidade de discutir tratamento. Não é ferramenta diagnóstica, estadiamento ou score prognóstico."
      variant := "GELF/BNLI modificado ESMO 2021 com nove itens, incluindo LDH ou β2-microglobulina acima do normal."
      calculation := "Conta os nove itens positivos apenas para detalhamento. `alta carga tumoral` é verdadeiro quando pelo menos um item está presente; não existe soma ponderada nem cutoff adicional."
      thresholds := "Qualquer um dos nove critérios positivos = triagem de alta carga tumoral na variante ESMO modificada implementada."
      interpretation := "Resultado positivo apoia discussão de tratamento com hematologia no contexto de sintomas, estágio, ritmo de progressão, histologia, função de órgãos e preferências. Resultado negativo não prova ausência de indicação terapêutica."
      limitations := "Há variantes publicadas. O protocolo HC-UFMG/EBSERH 2026 lista oito itens e omite LDH/β2-microglobulina; o runtime seleciona a tabela ESMO de nove itens. Citopenia/fase leucêmica requerem atribuição clínica ao linfoma e suspeita de transformação exige avaliação própria."
      inputs := #[
        { label := "Massa nodal/extranodal >7 cm", unit := "Sim/Não" },
        { label := "≥3 áreas nodais, cada uma >3 cm", unit := "Sim/Não" },
        { label := "Sintomas B", unit := "Sim/Não" },
        { label := "Esplenomegalia sintomática", unit := "Sim/Não" },
        { label := "Compressão/ameaça a órgão", unit := "Sim/Não" },
        { label := "Derrame pleural/peritoneal", unit := "Sim/Não" },
        { label := "Fase leucêmica >5×10⁹/L", unit := "Sim/Não" },
        { label := "Citopenia: neutrófilos <1 ou plaquetas <100×10⁹/L", unit := "Sim/Não" },
        { label := "LDH ou β2-microglobulina acima do LSN", unit := "Sim/Não" }
      ]
      sources := #[
        { id := "esmoGelf2021"
          reference := .publicContext "Dreyling M, et al. Newly diagnosed and relapsed follicular lymphoma: ESMO Clinical Practice Guidelines. Ann Oncol. 2021;32:298–308." (some "https://www.annalsofoncology.org/article/S0923-7534(20)43163-1/fulltext")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabela de alta carga tumoral conferida para a variante modificada GELF/BNLI, incluindo massa >7 cm, ≥3 áreas >3 cm, sintomas B, comprometimento/derrame, fase leucêmica/citopenias e LDH ou β2-microglobulina elevada." },
        { id := "brazilGelf2026"
          reference := .publicContext "HC-UFMG/EBSERH. Diagnóstico e tratamento do linfoma folicular. PRT.UHON.341 V02. 04/02/2026." (some "https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-sudeste/hc-ufmg/saude/protocolos-assistenciais-hc-ufmg-ebserh/PRT_UHON_341_Diagnostico_tratamento_linfoma_folicular_V02.pdf")
          role := "context"
          supports := #["inputs", "thresholds", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Protocolo brasileiro vigente conferido na revisão do projeto: lista oito critérios GELF e não inclui o item sérico LDH/β2-microglobulina da tabela ESMO modificada." },
        { id := "pcdtGelf2026"
          reference := .evidence "reference-4" (some "Ministério da Saúde. PCDT do Linfoma Folicular. Portaria Conjunta SAES/SCTIE nº 99/2026.") none
          role := "context"
          supports := #["inputs", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Seção 7.3.2. O protocolo nacional exige esplenomegalia sintomática >16 cm, identifica LDH ou β2-microglobulina como critério do GELF modificado e não lista compressão de órgão como item separado." }
      ]
      correspondence :=
        { status := "matched"
          summary := "O runtime corresponde à variante ESMO de nove itens declarada. O HC-UFMG tem oito itens. A seção 7.3.2 do PCDT nacional de 2026 também tem redação própria." }
      discrepancies := #[
        { claim := "O protocolo brasileiro HC-UFMG/EBSERH 2026 e a tabela ESMO selecionada têm os mesmos itens."
          observed := "O runtime/ESMO inclui LDH ou β2-microglobulina elevada como nono item; o protocolo brasileiro consultado publica oito itens sem esse marcador sérico."
          sources := #["esmoGelf2021", "brazilGelf2026"]
          nature := "Diferença de variante GELF de alta carga tumoral."
          humanDecision := "Definir a variante normativa da implantação local antes de tratar o nono item como regra institucional." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  let schemaInput : Input := ⟨false, false, false, false, false, false, false, false, false⟩
  { id := calculatorId
    name := "Critérios GELF (Linfoma Folicular)"
    category := "oncology-hematology"
    description := "Rastreia alta carga tumoral no linfoma folicular pelo GELF modificado"
    clinicalVersion := clinicalVersion
    references := #[
      "Dreyling M, et al. Ann Oncol. 2021;32(3):298-308. DOI: 10.1016/j.annonc.2020.11.008. Tabela 5.",
      "Brice P, et al. J Clin Oncol. 1997;15(3):1110-1117. DOI: 10.1200/JCO.1997.15.3.1110.",
      "Brasil. Ministério da Saúde. DDT do Linfoma Folicular. Portaria SAS/MS nº 1.051/2014.",
      "Brasil. Ministério da Saúde. PCDT do Linfoma Folicular. Portaria Conjunta SAES/SCTIE nº 99/2026, seção 7.3.2."
    ]
    verification := verification
    inputSchemaJson := Schema.object ((criteria schemaInput).map (fun criterion =>
      (criterion.key, Value.obj #[("type", .str "boolean"), ("title", .str criterion.label)]))).toArray
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("criteriaCount", (NumberRange.fromNats 0 9).schema true), ("hasHighTumorBurden", Schema.boolean)]
      (Schema.stringEnum #["alto volume tumoral", "sem critério GELF"])
    evaluate := evaluateJson }

end MedCalc.Calculators.Gelf
