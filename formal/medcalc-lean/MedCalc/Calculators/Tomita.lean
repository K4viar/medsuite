module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Tomita

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "tomita"
def clinicalVersion : String := "1.2.0"

inductive Growth where
  | slow | moderate | rapid

inductive VisceralMetastases where
  | absent | treatable | untreatable

inductive BoneMetastases where
  | solitary | multiple

structure PointOption where
  points : Nat
  label : String

def Growth.option : Growth → PointOption
  | .slow => ⟨1, "crescimento lento"⟩
  | .moderate => ⟨2, "crescimento moderado"⟩
  | .rapid => ⟨4, "crescimento rápido"⟩

def VisceralMetastases.option : VisceralMetastases → PointOption
  | .absent => ⟨0, "ausentes"⟩
  | .treatable => ⟨2, "tratáveis"⟩
  | .untreatable => ⟨4, "intratáveis"⟩

def BoneMetastases.option : BoneMetastases → PointOption
  | .solitary => ⟨1, "solitária ou isolada"⟩
  | .multiple => ⟨2, "múltiplas"⟩

def growthChoices : Array Growth := #[.slow, .moderate, .rapid]
def visceralChoices : Array VisceralMetastases := #[.absent, .treatable, .untreatable]
def boneChoices : Array BoneMetastases := #[.solitary, .multiple]

structure Input where
  growth : Growth
  visceralMetastases : VisceralMetastases
  boneMetastases : BoneMetastases

def readChoice {α : Type} (json : Value) (field : String) (choices : Array α)
    (describe : α → PointOption) : Option α := do
  let points ← json.getInt? field
  choices.find? (fun choice => Int.ofNat (describe choice).points == points)

def parseInput (json : Value) : Option Input := do
  return {
    growth := ← readChoice json "primaryTumorGrowthPoints" growthChoices Growth.option
    visceralMetastases := ← readChoice json "visceralMetastasesPoints" visceralChoices VisceralMetastases.option
    boneMetastases := ← readChoice json "boneMetastasesPoints" boneChoices BoneMetastases.option }

def score (input : Input) : Nat :=
  input.growth.option.points + input.visceralMetastases.option.points + input.boneMetastases.option.points

inductive StrategyBand where
  | longTerm | middleTerm | palliative | supportive
  deriving DecidableEq

def StrategyBand.code : StrategyBand → String
  | .longTerm => "long-term-local-control"
  | .middleTerm => "middle-term-local-control"
  | .palliative => "palliative"
  | .supportive => "supportive"

def StrategyBand.label : StrategyBand → String
  | .longTerm => "controle local de longo prazo (estratégia histórica)"
  | .middleTerm => "controle local de médio prazo (estratégia histórica)"
  | .palliative => "tratamento paliativo de curto prazo (estratégia histórica)"
  | .supportive => "suporte/controle de sintomas (estratégia histórica)"

def StrategyBand.tone : StrategyBand → Tone
  | .longTerm => .success
  | .middleTerm => .info
  | .palliative => .warning
  | .supportive => .danger

def StrategyBand.severity : StrategyBand → Severity
  | .longTerm => .low
  | .middleTerm => .moderate
  | .palliative | .supportive => .high

def classify (total : Nat) : StrategyBand :=
  if total ≤ 3 then .longTerm else if total ≤ 5 then .middleTerm else if total ≤ 7 then .palliative else .supportive

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let band := classify total
  let row (label : String) (option : PointOption) : BreakdownItem :=
    let points := JsonNum.ofNat option.points
    { label, value := .num points, points := some points }
  { title := "Tomita"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[{ label := "Estratégia histórica do artigo original", value := .str band.label }]
    breakdown := some #[
      row "Crescimento do tumor primário" input.growth.option,
      row "Metástases viscerais" input.visceralMetastases.option,
      row "Metástases ósseas" input.boneMetastases.option
    ]
    interpretation :=
      { severity := band.severity
        summary := s!"Tomita {total}/10: {band.label}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use como apoio prognóstico em metástase vertebral junto com estabilidade, neurologia, terapias sistêmicas e objetivos do paciente.",
          "Correlacione com instabilidade mecânica (SINS), extensão epidural/neurológica (ESCC), radiossensibilidade, controle sistêmico e objetivos do paciente em decisão multidisciplinar."
        ]
        warnings := #[
          { level := .caution
            message := "O escore não substitui avaliação cirúrgica oncológica; categorias de tumor primário devem ser mapeadas corretamente antes do uso." },
          { level := .caution
            message := "As faixas de estratégia derivam do estudo cirúrgico original de 2001 e não são uma indicação contemporânea de cirurgia, radioterapia ou apenas suporte; terapias sistêmicas atuais podem alterar o prognóstico." },
          { level := .danger
            message := "Suspeita de compressão medular, déficit neurológico progressivo ou instabilidade é uma prioridade clínica e exige avaliação urgente; o Tomita não faz essa triagem." },
          { level := .caution
            message := "Se algum domínio estiver desconhecido ou incompleto, não estime o ponto: não atrase avaliação urgente nem complete o escore às custas do cuidado clínico." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("strategyBand", .str band.code)] }

theorem score_bounds (input : Input) : 2 ≤ score input ∧ score input ≤ 10 := by
  cases input with
  | mk growth visceral bone => cases growth <;> cases visceral <;> cases bone <;> decide

theorem multiple_bone_metastases_add_one (input : Input) :
    score { input with boneMetastases := .multiple } = score { input with boneMetastases := .solitary } + 1 := by
  simp only [score, BoneMetastases.option]

theorem historical_strategy_bands (input : Input) :
    let total := score input
    (classify total = .longTerm ↔ 2 ≤ total ∧ total ≤ 3) ∧
    (classify total = .middleTerm ↔ 4 ≤ total ∧ total ≤ 5) ∧
    (classify total = .palliative ↔ 6 ≤ total ∧ total ≤ 7) ∧
    (classify total = .supportive ↔ 8 ≤ total ∧ total ≤ 10) := by
  dsimp only
  have valid := score_bounds input
  unfold classify
  split
  · simp_all <;> omega
  · split <;> (try split) <;> simp_all <;> omega

theorem strategy_does_not_issue_treatment_level (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := rfl

def optionSchema (options : Array PointOption) : Value :=
  .obj #[("type", .str "integer"), ("oneOf", .arr (options.map fun option =>
    .obj #[("const", Value.ofNat option.points), ("title", .str s!"{option.points} - {option.label}")]))]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_bounds_two_to_ten", "multiple_bone_metastases_add_one",
      "tomita_2001_historical_strategy_bands", "no_treatment_recommendation_level"]
    unverifiedScope := #[
      "The 2001 groups describe historical treatment goals. They are not a modern surgical pathway or an individual survival prediction.",
      "The clinician selects the primary growth and visceral treatment categories. This score does not assess spinal cord compression, mechanical stability or modern oncologic treatment eligibility."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe os três domínios do Tomita."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Tomita K, et al. Spine. 2001;26(3):298-306. PMID: 11224867."
        url := "https://pubmed.ncbi.nlm.nih.gov/11224867/"
        version := "2001" },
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
      { id := "tomita-score"
        kind := .formula
        statement := "Tomita soma velocidade de crescimento do tumor, metástases viscerais e ósseas, com amplitude 2–10."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, Methods: três fatores e intervalos de pontos" }, { sourceId := "ref-2", locator := "Tabela 3, Tomita score 2001, fatores Primary tumor, Visceral metastases e Bone metastases" }]
        declarations := #["MedCalc.Calculators.Tomita.Growth.option", "MedCalc.Calculators.Tomita.VisceralMetastases.option", "MedCalc.Calculators.Tomita.BoneMetastases.option", "MedCalc.Calculators.Tomita.score"]
        theorems := #["MedCalc.Calculators.Tomita.score_bounds", "MedCalc.Calculators.Tomita.multiple_bone_metastases_add_one"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Crescimento primário 1/2/4, metástase visceral ausente/tratável/intratável 0/2/4 e doença óssea única/múltipla 1/2. O intervalo total é 2–10." },
      { id := "historical-strategy"
        kind := .classification
        statement := "As faixas 2–3, 4–5, 6–7 e 8–10 são as categorias históricas não sobrepostas de estratégia; não são as janelas de sobrevida sobrepostas do artigo."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, Methods, faixas de estratégia e objetivos: 2–3, 4–5, 6–7 e 8–10" }, { sourceId := "ref-2", locator := "Tabela 3 e comentário, janelas prognósticas sobrepostas" }]
        declarations := #["MedCalc.Calculators.Tomita.classify", "MedCalc.Calculators.Tomita.calculate"]
        theorems := #["MedCalc.Calculators.Tomita.historical_strategy_bands"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: No trabalho original, as quatro faixas não sobrepostas organizam objetivos históricos de tratamento. A Tabela 3 da revisão de 2014 descreve janelas de sobrevida que se sobrepõem nos limites; não as usamos como grupos de estratégia." },
      { id := "metastatic-spine-domain"
        kind := .domain
        statement := "O contexto é metástase vertebral estabelecida, para discussão prognóstica; não é diagnóstico de dor lombar nem classificação de tumor primário da coluna."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, objetivo, população e métodos; pacientes com metástases na coluna" }, { sourceId := "ref-3", locator := "NG234, recomendações 1.9.1–1.9.3: estabilidade e prognóstico em metástases espinais" }]
        declarations := #["MedCalc.Calculators.Tomita.parseInput", "MedCalc.Calculators.Tomita.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: O escore foi estudado em pessoas com metástase vertebral. A NICE exige avaliação clínica completa, incluindo saúde geral, dor e imagem, ao utilizá-lo para planejamento." },
      { id := "full-clinical-assessment"
        kind := .recommendation
        statement := "Escores de prognóstico da coluna devem compor uma avaliação clínica completa, com saúde geral, dor e imagem, sem decidir tratamento isoladamente. A avaliação de instabilidade mecânica pelo SINS é distinta da pontuação prognóstica."
        sources := #[{ sourceId := "ref-3", locator := "Recomendações 1.9.1–1.9.3" }, { sourceId := "ref-4", locator := "Resumo, Results: seis domínios da classificação de instabilidade neoplásica da coluna (SINS)" }]
        declarations := #["MedCalc.Calculators.Tomita.calculate"]
        theorems := #["MedCalc.Calculators.Tomita.strategy_does_not_issue_treatment_level"]
        support := .sourceVerified
        notes := "Recomendações oficiais NICE lidas em 2026-11-21. NICE cita o Tokuhashi revisado como exemplo; Fisher descreve a estabilidade mecânica, avaliada separadamente pelo SINS, e não valida os pontos ou as faixas prognósticas." }
    ]
    publicDocs := #[
      { toolId := some "tomita"
        method := "Escore de Tomita 2001 para enquadramento prognóstico/estratégia histórica em metástases vertebrais, baseado em três fatores."
        population := "Pessoa com tumor metastático vertebral estabelecido em discussão oncológica/cirúrgica. Não substitui diagnóstico, estabilidade mecânica ou avaliação neurológica."
        variant := "Tomita original 2001, três fatores, total 2–10 e bandas de estratégia 2–3/4–5/6–7/8–10."
        calculation := "Soma dos três fatores; mínimo 2 e máximo 10."
        thresholds := "2–3: controle local de longo prazo; 4–5: controle local de médio prazo; 6–7: tratamento paliativo de curto prazo; 8–10: suporte/controle de sintomas — todas como estratégias históricas do estudo de 2001."
        interpretation := "Use apenas como enquadramento histórico junto de estabilidade, neurologia, radiossensibilidade, controle sistêmico e objetivos. As bandas não são indicação contemporânea automática de cirurgia/radioterapia ou de cuidado exclusivo de conforto."
        limitations := "Grupos do tumor primário refletem comportamento histórico; terapias modernas alteram prognóstico. Não avalia SINS, ESCC, urgência neurológica ou resposta sistêmica. Suspeita de compressão medular requer via urgente independentemente do score."
        inputs := #[
          { label := "Velocidade de crescimento do tumor primário", unit := "lento=1; moderado=2; rápido=4" },
          { label := "Metástases viscerais", unit := "ausentes=0; tratáveis=2; intratáveis=4" },
          { label := "Metástases ósseas", unit := "solitária/isolada=1; múltiplas=2" }
        ]
        sources := #[
          { id := "tomita2001"
            reference := .evidence "ref-1" (some "Tomita K, et al. Surgical strategy for spinal metastases. Spine. 2001;26:298–306. PMID: 11224867.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Artigo original conferido: três fatores (crescimento do primário, metástases viscerais e ósseas) e bandas de estratégia 2–3, 4–5, 6–7 e 8–10." },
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
            summary := "Três fatores, pontos e quatro bandas de estratégia correspondem ao estudo original/revisão; são explicitamente rotulados históricos no runtime." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 2 10).schema true
  let bands : Array StrategyBand := #[.longTerm, .middleTerm, .palliative, .supportive]
  { id := calculatorId
    name := "Escore de Tomita"
    category := "oncology-hematology"
    description := "Pontua o Tomita histórico para prognóstico e estratégia em metástases vertebrais"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Tomita K, et al. Spine. 2001;26(3):298-306. PMID: 11224867.",
      "Tokuhashi Y, et al. World J Orthop. 2014;5(3):262-271. PMID: 25035829.",
      "NICE NG234. Spinal metastases and metastatic spinal cord compression. 2023.",
      "Fisher CG, et al. Spine. 2010;35(22):E1221-E1229. DOI: 10.1097/BRS.0b013e3181e16ae2.",
      "Laufer I, et al. Oncologist. 2013;18(6):744-751. DOI: 10.1634/theoncologist.2012-0293."
    ]
    inputSchemaJson := Schema.object #[
      ("primaryTumorGrowthPoints", optionSchema (growthChoices.map Growth.option)),
      ("visceralMetastasesPoints", optionSchema (visceralChoices.map VisceralMetastases.option)),
      ("boneMetastasesPoints", optionSchema (boneChoices.map BoneMetastases.option))
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("strategyBand", Schema.stringEnum (bands.map StrategyBand.code))] scoreSchema
    scoreBands := #[
      { key := StrategyBand.longTerm.code, label := StrategyBand.longTerm.label,
        shortLabel := some "Longo prazo", min := 2, max := 3, tone := StrategyBand.longTerm.tone },
      { key := StrategyBand.middleTerm.code, label := StrategyBand.middleTerm.label,
        shortLabel := some "Médio prazo", min := 4, max := 5, tone := StrategyBand.middleTerm.tone },
      { key := StrategyBand.palliative.code, label := StrategyBand.palliative.label,
        shortLabel := some "Paliativo", min := 6, max := 7, tone := StrategyBand.palliative.tone },
      { key := StrategyBand.supportive.code, label := StrategyBand.supportive.label,
        shortLabel := some "Suporte", min := 8, max := 10, tone := StrategyBand.supportive.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Tomita
