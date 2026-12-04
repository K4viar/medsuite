module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Tokuhashi

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "tokuhashi"
def clinicalVersion : String := "1.2.0"

structure Input where
  performanceStatusPoints : Fin 3
  extraspinalBoneMetastasesPoints : Fin 3
  vertebralBodyMetastasesPoints : Fin 3
  visceralMetastasesPoints : Fin 3
  primaryTumorPoints : Fin 6
  spinalCordPalsyPoints : Fin 3

def readPoints (bound : Nat) (json : Value) (field : String) : Option (Fin bound) := do
  let points ← json.getInt? field
  if valid : 0 ≤ points ∧ points < (bound : Int) then some ⟨points.toNat, by omega⟩ else none

def parseInput (json : Value) : Option Input := do
  return {
    performanceStatusPoints := ← readPoints 3 json "performanceStatusPoints"
    extraspinalBoneMetastasesPoints := ← readPoints 3 json "extraspinalBoneMetastasesPoints"
    vertebralBodyMetastasesPoints := ← readPoints 3 json "vertebralBodyMetastasesPoints"
    visceralMetastasesPoints := ← readPoints 3 json "visceralMetastasesPoints"
    primaryTumorPoints := ← readPoints 6 json "primaryTumorPoints"
    spinalCordPalsyPoints := ← readPoints 3 json "spinalCordPalsyPoints" }

def score (input : Input) : Nat :=
  input.performanceStatusPoints.val + input.extraspinalBoneMetastasesPoints.val +
    input.vertebralBodyMetastasesPoints.val + input.visceralMetastasesPoints.val +
    input.primaryTumorPoints.val + input.spinalCordPalsyPoints.val

inductive PrognosisBand where
  | short | intermediate | long
  deriving DecidableEq

def PrognosisBand.code : PrognosisBand → String
  | .short => "short"
  | .intermediate => "intermediate"
  | .long => "long"

def PrognosisBand.label : PrognosisBand → String
  | .short => "sobrevida provável <6 meses (faixa histórica)"
  | .intermediate => "sobrevida provável >=6 meses (faixa histórica)"
  | .long => "sobrevida provável >=1 ano (faixa histórica)"

def PrognosisBand.tone : PrognosisBand → Tone
  | .short => .danger
  | .intermediate => .warning
  | .long => .success

def PrognosisBand.severity : PrognosisBand → Severity
  | .short => .high
  | .intermediate => .moderate
  | .long => .low

def classify (total : Nat) : PrognosisBand :=
  if total ≤ 8 then .short else if total ≤ 11 then .intermediate else .long

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let band := classify total
  let row (label : String) (points : Nat) : BreakdownItem :=
    let number := JsonNum.ofNat points
    { label, value := .num number, points := some number }
  { title := "Tokuhashi revisado"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[{ label := "Faixa prognóstica histórica", value := .str band.label }]
    breakdown := some #[
      row "Condição geral" input.performanceStatusPoints.val,
      row "Metástases ósseas extraespinhais" input.extraspinalBoneMetastasesPoints.val,
      row "Metástases vertebrais" input.vertebralBodyMetastasesPoints.val,
      row "Metástases viscerais" input.visceralMetastasesPoints.val,
      row "Tumor primário" input.primaryTumorPoints.val,
      row "Paresia medular" input.spinalCordPalsyPoints.val
    ]
    interpretation :=
      { severity := band.severity
        summary := s!"Tokuhashi {total}/15: {band.label}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use como apoio prognóstico em metástase vertebral junto com oncologia, radioterapia, estabilidade, neurologia e preferências do paciente.",
          "Correlacione com instabilidade mecânica (SINS), extensão epidural/neurológica (ESCC), radiossensibilidade, controle sistêmico e objetivos do paciente antes de qualquer decisão terapêutica."
        ]
        warnings := #[
          { level := .caution
            message := "A pontuação do tumor primário resume grupos prognósticos do Tokuhashi revisado; confirme o grupo oncológico antes de planejar cirurgia." },
          { level := .caution
            message := "As faixas de sobrevida são do estudo revisado de 2005 e podem não estar calibradas para terapias oncológicas atuais; não use o escore isoladamente para limitar cirurgia, radioterapia ou tratamento sistêmico." },
          { level := .danger
            message := "Suspeita de compressão medular, déficit neurológico progressivo ou instabilidade é uma prioridade clínica e exige avaliação urgente; o Tokuhashi não faz essa triagem." },
          { level := .caution
            message := "Se algum domínio estiver desconhecido ou incompleto, não estime o ponto: não atrase avaliação urgente nem complete o escore às custas do cuidado clínico." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("prognosisBand", .str band.code)] }

theorem score_le_fifteen (input : Input) : score input ≤ 15 := by
  have := input.performanceStatusPoints.isLt
  have := input.extraspinalBoneMetastasesPoints.isLt
  have := input.vertebralBodyMetastasesPoints.isLt
  have := input.visceralMetastasesPoints.isLt
  have := input.primaryTumorPoints.isLt
  have := input.spinalCordPalsyPoints.isLt
  unfold score
  omega

theorem primary_site_maximum_change_adds_five (input : Input) :
    score { input with primaryTumorPoints := 5 } = score { input with primaryTumorPoints := 0 } + 5 := by
  simp only [score]
  omega

theorem historical_prognosis_bands (input : Input) :
    let total := score input
    (classify total = .short ↔ total ≤ 8) ∧
    (classify total = .intermediate ↔ 9 ≤ total ∧ total ≤ 11) ∧
    (classify total = .long ↔ 12 ≤ total ∧ total ≤ 15) := by
  dsimp only
  have valid := score_le_fifteen input
  unfold classify
  split
  · simp_all <;> omega
  · split <;> simp_all <;> omega

theorem prognosis_does_not_issue_treatment_level (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := rfl

def domainSchema (options : Array String) : Value :=
  .obj #[("type", .str "integer"), ("oneOf", .arr (options.mapIdx fun points label =>
    .obj #[("const", Value.ofNat points), ("title", .str s!"{points} - {label}")]))]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_fifteen", "primary_site_span_of_five_points",
      "tokuhashi_2005_historical_prognosis_bands", "no_treatment_recommendation_level"]
    unverifiedScope := #[
      "The revised 2005 instrument uses six primary-site weights, distinct from the original 1990 instrument. The app follows the 2005 prognosis wording; some later summaries use a different convention at exactly six months.",
      "Tumor classification, calibration in the modern oncology setting and management of neurologic or mechanical emergencies are outside these proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe os seis domínios do Tokuhashi revisado."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Tokuhashi Y, et al. Spine. 2005;30(19):2186-2191. PMID: 16205345."
        url := "https://pubmed.ncbi.nlm.nih.gov/16205345/"
        version := "2005" },
      { id := "ref-2"
        citation := "Tokuhashi Y, et al. World J Orthop. 2014;5(3):262-271. PMID: 25035829."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC4095019/"
        version := "2014" },
      { id := "ref-3"
        citation := "NICE NG234. Spinal metastases and metastatic spinal cord compression. 2023."
        url := "https://www.nice.org.uk/guidance/ng234/chapter/Recommendations"
        version := "NICE NG234, 2023, recommendations 1.9.1–1.9.3" },
      { id := "ref-4"
        citation := "Fisher CG, et al. Spine. 2010;35(22):E1221-E1229. DOI: 10.1097/BRS.0b013e3181e16ae2."
        url := "https://doi.org/10.1097/BRS.0b013e3181e16ae2"
        version := "2010" },
      { id := "ref-5"
        citation := "Laufer I, et al. Oncologist. 2013;18(6):744-751. DOI: 10.1634/theoncologist.2012-0293."
        url := "https://doi.org/10.1634/theoncologist.2012-0293"
        version := "2013" }
    ]
    claims := #[
      { id := "revised-score"
        kind := .formula
        statement := "Tokuhashi revisado de 2005 soma seis domínios, com sítio primário de 0–5 e total de 0–15; não usa os pesos do instrumento de 1990."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, Methods: revisão dos seis fatores" }, { sourceId := "ref-2", locator := "Tabela 2: Revised Tokuhashi score (2005), seis fatores e suas subcategorias" }]
        declarations := #["MedCalc.Calculators.Tokuhashi.score", "MedCalc.Calculators.Tokuhashi.parseInput"]
        theorems := #["MedCalc.Calculators.Tokuhashi.score_le_fifteen", "MedCalc.Calculators.Tokuhashi.primary_site_maximum_change_adds_five"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferidos KPS, número de metástases ósseas extraespinhais, vértebras, órgãos maiores, tumor primário e paresia de Frankel. Cinco fatores rendem 0–2, o sítio primário rende 0–5 e a soma alcança 15." },
      { id := "historical-prognosis"
        kind := .classification
        statement := "As faixas históricas 0–8, 9–11 e 12–15 correspondem a <6 meses, ≥6 meses e ≥1 ano no modelo revisado."
        sources := #[{ sourceId := "ref-2", locator := "Tabela 2, linhas Total points e Mean survival periods, e parágrafo seguinte sobre a sobreposição dos grupos" }]
        declarations := #["MedCalc.Calculators.Tokuhashi.classify", "MedCalc.Calculators.Tokuhashi.calculate"]
        theorems := #["MedCalc.Calculators.Tokuhashi.historical_prognosis_bands"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: As bandas da tabela são <6 meses, ≥6 meses e ≥12 meses. Os autores explicam que o grupo intermediário de 9–11 pontos não tem teto de 12 meses." },
      { id := "metastatic-spine-domain"
        kind := .domain
        statement := "O contexto é metástase vertebral estabelecida, para discussão prognóstica; não é diagnóstico de dor lombar nem classificação de tumor primário da coluna."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, objetivo, população e métodos; pacientes com metástases na coluna" }, { sourceId := "ref-3", locator := "NG234, recomendações 1.9.1–1.9.3: estabilidade e prognóstico em metástases espinais" }]
        declarations := #["MedCalc.Calculators.Tokuhashi.parseInput", "MedCalc.Calculators.Tokuhashi.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: O escore foi estudado em pessoas com metástase vertebral. A NICE exige avaliação clínica completa, incluindo saúde geral, dor e imagem, ao utilizá-lo para planejamento." },
      { id := "full-clinical-assessment"
        kind := .recommendation
        statement := "Escores de prognóstico da coluna devem compor uma avaliação clínica completa, com saúde geral, dor e imagem, sem decidir tratamento isoladamente. A avaliação de instabilidade mecânica pelo SINS é distinta da pontuação prognóstica."
        sources := #[{ sourceId := "ref-3", locator := "Recomendações 1.9.1–1.9.3" }, { sourceId := "ref-4", locator := "Resumo, Results: seis domínios da classificação de instabilidade neoplásica da coluna (SINS)" }]
        declarations := #["MedCalc.Calculators.Tokuhashi.calculate"]
        theorems := #["MedCalc.Calculators.Tokuhashi.prognosis_does_not_issue_treatment_level"]
        support := .sourceVerified
        notes := "Recomendações oficiais NICE lidas em 2026-11-21. NICE cita o Tokuhashi revisado como exemplo; Fisher descreve a estabilidade mecânica, avaliada separadamente pelo SINS, e não valida os pontos ou as faixas prognósticas." }
    ]
    publicDocs := #[
      { toolId := some "tokuhashi"
        method := "Tokuhashi revisado 2005 para prognóstico histórico pré-operatório em metástase vertebral, com seis domínios e total 0–15."
        population := "Pessoa com metástase vertebral estabelecida em discussão prognóstica/preoperatória. Não é regra diagnóstica para dor lombar nem via de emergência para compressão medular."
        variant := "Tokuhashi revisado 2005, não versão original 1990; total 0–15 e bandas 0–8/9–11/12–15."
        calculation := "Soma simples dos seis domínios, total 0–15. O runtime preserva os grupos do primário revisado de 0 a 5, KPS 0–2, número de metástases ósseas/vertebrais, metástases viscerais e Frankel."
        thresholds := "0–8: sobrevida histórica <6 meses; 9–11: ≥6 meses; 12–15: ≥1 ano."
        interpretation := "Faixas são prognóstico histórico e devem integrar controle sistêmico, biologia tumoral, neurologia, estabilidade, radiossensibilidade e objetivos. NICE recomenda score prognóstico validado apenas como parte da avaliação completa."
        limitations := "Calibração de 2005 pode ser inadequada a terapias atuais. Não avalia SINS, ESCC, urgência neurológica nem opções sistêmicas modernas. Déficit progressivo ou suspeita de compressão medular exige avaliação urgente independentemente do score."
        inputs := #[
          { label := "Condição geral/KPS", unit := "0–2 pontos" },
          { label := "Metástases ósseas extraespinhais", unit := "0–2 pontos" },
          { label := "Corpos vertebrais metastáticos", unit := "0–2 pontos" },
          { label := "Metástases viscerais", unit := "0–2 pontos" },
          { label := "Grupo prognóstico do tumor primário", unit := "0–5 pontos" },
          { label := "Paresia medular/Frankel", unit := "0–2 pontos" }
        ]
        sources := #[
          { id := "tokuhashi2005"
            reference := .evidence "ref-1" (some "Tokuhashi Y, et al. A revised scoring system for preoperative evaluation of metastatic spine tumor prognosis. Spine. 2005;30:2186–2191. PMID: 16205345.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Publicação revisada conferida para total 0–15 e faixas prognósticas históricas 0–8, 9–11 e 12–15; os seis domínios/pontos foram corroborados em revisão especializada." },
          { id := "spineReview"
            reference := .evidence "ref-2" (some "Tokuhashi Y, et al. Scoring system for prediction of metastatic spine tumor prognosis. World J Orthop. 2014;5:262–271.") none
            role := "context"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Revisão conferida para tabelas completas do Tokuhashi revisado e Tomita, incluindo categorias do tumor primário e pontos dos demais domínios." },
          { id := "niceSpine2023"
            reference := .evidence "ref-3" none none
            role := "context"
            supports := #["population", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendação vigente conferida: usar escore prognóstico validado, como Tokuhashi revisado, somente junto de avaliação clínica completa; sinais de compressão medular exigem via urgente e não podem aguardar score." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Domínios, pontos, total e bandas correspondem ao Tokuhashi revisado declarado; limitações modernas são de aplicabilidade/calibração, não de fórmula." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 15).schema true
  let bands : Array PrognosisBand := #[.short, .intermediate, .long]
  { id := calculatorId
    name := "Escore de Tokuhashi"
    category := "oncology-hematology"
    description := "Pontua o Tokuhashi revisado (faixas históricas) para prognóstico em metástases vertebrais"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Tokuhashi Y, et al. Spine. 2005;30(19):2186-2191. PMID: 16205345.",
      "Tokuhashi Y, et al. World J Orthop. 2014;5(3):262-271. PMID: 25035829.",
      "NICE NG234. Spinal metastases and metastatic spinal cord compression. 2023.",
      "Fisher CG, et al. Spine. 2010;35(22):E1221-E1229. DOI: 10.1097/BRS.0b013e3181e16ae2.",
      "Laufer I, et al. Oncologist. 2013;18(6):744-751. DOI: 10.1634/theoncologist.2012-0293."
    ]
    inputSchemaJson := Schema.object #[
      ("performanceStatusPoints", domainSchema #["ruim, KPS 10-40%", "moderado, KPS 50-70%", "bom, KPS 80-100%"]),
      ("extraspinalBoneMetastasesPoints", domainSchema #[">=3 focos", "1-2 focos", "0 focos"]),
      ("vertebralBodyMetastasesPoints", domainSchema #[">=3 corpos vertebrais", "2 corpos vertebrais", "1 corpo vertebral"]),
      ("visceralMetastasesPoints", domainSchema #["órgão interno maior não removível", "órgão interno maior removível", "ausentes"]),
      ("primaryTumorPoints", domainSchema #["pulmão, osteossarcoma, estômago, bexiga, esôfago ou pâncreas",
        "fígado, vesícula biliar ou primário desconhecido", "outros", "rim ou útero", "reto",
        "tireoide, mama, próstata ou carcinoide"]),
      ("spinalCordPalsyPoints", domainSchema #["completa (Frankel A ou B)", "incompleta (Frankel C ou D)", "ausente (Frankel E)"])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("prognosisBand", Schema.stringEnum (bands.map PrognosisBand.code))] scoreSchema
    scoreBands := #[
      { key := PrognosisBand.short.code, label := PrognosisBand.short.label,
        shortLabel := some "<6 meses", min := 0, max := 8, tone := PrognosisBand.short.tone },
      { key := PrognosisBand.intermediate.code, label := PrognosisBand.intermediate.label,
        shortLabel := some "≥6 meses", min := 9, max := 11, tone := PrognosisBand.intermediate.tone },
      { key := PrognosisBand.long.code, label := PrognosisBand.long.label,
        shortLabel := some "≥1 ano", min := 12, max := 15, tone := PrognosisBand.long.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Tokuhashi
