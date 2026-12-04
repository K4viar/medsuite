module

public import MedCalc.Calculators.CapurroSomatic

public section

namespace MedCalc.Calculators.CapurroNeurologic

open MedCalc.Json MedCalc.Types MedCalc.Calculators.Capurro

def calculatorId := "ig-por-capurro-neurologico"
def clinicalVersion := "1.2.0"
def baseDays : Nat := 200
def maximumScore : Nat := 109

def scarf : Sign 18 := ⟨"scarf", "Sinal do xale", #[
  ⟨"opposite-axillary", "cotovelo alcança a linha axilar anterior contralateral", 0, by decide⟩,
  ⟨"between-opposite-and-midline", "cotovelo entre a linha axilar anterior contralateral e a linha média", 6, by decide⟩,
  ⟨"midline", "cotovelo na linha média", 12, by decide⟩,
  ⟨"same-axillary", "cotovelo entre a linha média e a linha axilar anterior ipsilateral", 18, by decide⟩
]⟩

def headDrop : Sign 12 := ⟨"headDrop", "Queda da cabeça", #[
  ⟨"more-than-270", "deflexão completa da cabeça (cerca de 270°)", 0, by decide⟩,
  ⟨"180-to-270", "ângulo cérvico-torácico entre 180° e 270°", 4, by decide⟩,
  ⟨"about-180", "ângulo cérvico-torácico de 180°", 8, by decide⟩,
  ⟨"less-than-180", "ângulo cérvico-torácico < 180°", 12, by decide⟩
]⟩

structure Input where
  common : CommonSigns
  scarfFinding : Observation 18
  headDropFinding : Observation 12

def parseInput (input : Value) : Option Input := do
  let common ← CommonSigns.parse input
  let scarfFinding ← scarf.parse input
  let headDropFinding ← headDrop.parse input
  return { common, scarfFinding, headDropFinding }

def score (input : Input) : Nat :=
  input.common.score + input.scarfFinding.points + input.headDropFinding.points

def gestationalAgeDays (input : Input) : Nat :=
  baseDays + score input

def calculate (input : Input) : SimpleClinicalResult :=
  buildResult "Capurro somatoneurológico" (score input) (gestationalAgeDays input)
    (input.common.breakdown ++ #[scarf.breakdown input.scarfFinding, headDrop.breakdown input.headDropFinding])
    "O manual do Ministério da Saúde admite o exame em recém-nascido saudável após 6 horas e apresenta o quadro às 24 horas. No estudo original, os autores indicaram esta variante após 12 horas. Compare a estimativa com a datação obstétrica."
    #[
      { level := .caution
        message := "O componente neurológico pode ser distorcido por sedação, hipóxia, hipotonia, convulsões, lesão neurológica ou instabilidade neonatal." },
      { level := .info
        message := s!"A fórmula somatoneurológica produz de {baseDays} a {baseDays + maximumScore} dias. O erro padrão da estimativa no estudo original foi de 8,4 dias." },
      { level := .info
        message := "O guia brasileiro do Ministério da Saúde prioriza o Capurro somático quando a DUM é desconhecida; esta variante histórica não substitui datação obstétrica confiável." }
    ]

theorem scarf_and_head_lag_observations :
    scarf.observations.toList.map (fun o => (o.code, o.points)) =
      [("opposite-axillary", 0), ("between-opposite-and-midline", 6), ("midline", 12), ("same-axillary", 18)] ∧
    headDrop.observations.toList.map (fun o => (o.code, o.points)) =
      [("more-than-270", 0), ("180-to-270", 4), ("about-180", 8), ("less-than-180", 12)] := by decide

theorem ministry_neurologic_formula (input : Input) :
    gestationalAgeDays input = 200 + input.common.skinFinding.points + input.common.earFinding.points +
      input.common.breastFinding.points + input.common.plantarFinding.points +
      input.scarfFinding.points + input.headDropFinding.points := by
  simp [gestationalAgeDays, baseDays, score, common_score_is_sum, Nat.add_assoc]

theorem neurologic_age_interval (input : Input) :
    200 ≤ gestationalAgeDays input ∧ gestationalAgeDays input ≤ 309 := by
  have commonBound := common_score_at_most_seventy_nine input.common
  have scarfBound := input.scarfFinding.bounded
  have headDropBound := input.headDropFinding.bounded
  unfold gestationalAgeDays baseDays score
  omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "federal_newborn_assistance_manual_scarf_and_head_drop_points",
      "federal_manual_formula_four_physical_two_neurological_signs_plus_200_days",
      "somatoneurological_output_in_200_to_309_days"
    ] ++ sharedProvenProperties
    unverifiedScope := #[
      "O Quadro 1, p. 35, traz 18 para a última posição do xale. A descrição anatômica na p. 36 traz 8. O aplicativo usa os pontos do quadro e descreve o cotovelo entre a linha média e a linha axilar anterior ipsilateral.",
      "A idade pós-natal e a estabilidade são avaliadas pelo profissional. A classificação de um achado no exame e a precisão clínica na população local ficam fora das provas."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe achados somáticos e neurológicos válidos do Capurro."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Capurro H, et al. J Pediatr. 1978;93(1):120–122. https://pubmed.ncbi.nlm.nih.gov/650322/"
        url := "https://doi.org/10.1016/S0022-3476(78)80621-0"
        version := "1978" },
      { id := "reference-2"
        citation := "Ministério da Saúde. Manual de assistência ao recém-nascido, Quadro 1, Capurro somático e neurológico. https://bvsms.saude.gov.br/bvs/publicacoes/0104manual_assistencia.pdf"
        url := "https://bvsms.saude.gov.br/bvs/publicacoes/0104manual_assistencia.pdf"
        version := "Ministério da Saúde, Manual de assistência ao recém-nascido, 1994" },
      { id := "reference-3"
        citation := "Ministério da Saúde. Atenção à saúde do recém-nascido, volume I, Quadro 11. https://bvsms.saude.gov.br/bvs/publicacoes/atencao_saude_recem_nascido_v1.pdf"
        url := "https://bvsms.saude.gov.br/bvs/publicacoes/atencao_saude_recem_nascido_v1.pdf"
        version := "2ª edição atualizada, 2014" },
      { id := "reference-4"
        citation := "WHO, ICD-11 Reference Guide, section 2.25.4.3. https://icdcdn.who.int/icd11referenceguide/en-2025-01/refguide.pdf"
        url := "https://icdcdn.who.int/icd11referenceguide/en-2025-01/refguide.pdf"
        version := "ICD-11 Reference Guide, janeiro de 2025" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: docs/clinical-references/medcalc/references/ig-por-capurro-neurologico.md. Interpretação documentada; não é a publicação científica original."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/ig-por-capurro-neurologico.md", sha256 := "49608f13c49c0b38f31397433c10c39283a73eed8cb5285209b8c1fdad1e7d11" } }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Capurro somatoneurológico soma quatro sinais somáticos e dois neurológicos; idade em dias = 200 + pontos, convertida em semanas completas e dias restantes."
        sources := #[{ sourceId := "reference-1", locator := "p. 122, método B, fórmula e exemplo com 284 dias" }, { sourceId := "reference-2", locator := "Quadro 1, p. 35, pontuações e K = 200. P. 36, descrição dos achados" }]
        declarations := #["MedCalc.Calculators.CapurroNeurologic.baseDays", "MedCalc.Calculators.CapurroNeurologic.scarf", "MedCalc.Calculators.CapurroNeurologic.headDrop", "MedCalc.Calculators.CapurroNeurologic.score", "MedCalc.Calculators.CapurroNeurologic.gestationalAgeDays"]
        theorems := #["MedCalc.Calculators.CapurroNeurologic.scarf_and_head_lag_observations", "MedCalc.Calculators.CapurroNeurologic.ministry_neurologic_formula", "MedCalc.Calculators.CapurroNeurologic.neurologic_age_interval"]
        support := .sourceVerified
        notes := "Leitura direta da imagem do Quadro 1. No xale o app segue os 18 pontos da última coluna. A p. 36 imprime 8 ao descrever a mesma posição, entre a linha média e a axila ipsilateral. A fórmula e o exemplo numérico foram conferidos no artigo original." },
      { id := "domain-1"
        kind := .domain
        statement := "O manual brasileiro admite o exame somatoneurológico em recém-nascidos saudáveis após 6 horas e apresenta o quadro para 24 horas. O estudo original indica esta variante após 12 horas e relata erro padrão de 8,4 dias."
        sources := #[{ sourceId := "reference-1", locator := "p. 122, método B, população, idade pós-natal e erro padrão" }, { sourceId := "reference-2", locator := "p. 35, parágrafo anterior ao Quadro 1 e cabeçalho, 24 h/vida" }, { sourceId := "reference-3", locator := "p. 172, Capurro somático quando a DUM é desconhecida" }]
        declarations := #["MedCalc.Calculators.CapurroNeurologic.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "O resultado identifica o horário aceito pelo manual federal e o horário descrito pelos autores em 1978. O guia de 2014 prioriza o exame somático na ausência de DUM." },
      { id := "classification-1"
        kind := .classification
        statement := "Idade abaixo de 259 dias classifica como pré-termo, de 259 a 293 como termo e a partir de 294 como pós-termo."
        sources := #[{ sourceId := "reference-4", locator := "ICD-11 Reference Guide, § 2.25.4.3, Preterm, Term e Post-term" }]
        declarations := #["MedCalc.Calculators.Capurro.classify"]
        theorems := #["MedCalc.Calculators.Capurro.icd11_maturity_boundaries"]
        support := .sourceVerified
        notes := "A OMS especifica os dois limites em dias e semanas completas. A classificação utiliza a idade estimada e herda a incerteza do exame." },
      { id := "presentation-1"
        kind := .domain
        statement := "Todos os sinais exigem resposta. A interface apresenta semanas completas, dias de resto e semanas decimais arredondadas ao décimo."
        sources := #[{ sourceId := "documentation-1", locator := "Sources and formulas, apresentação do resultado e sinais obrigatórios" }]
        declarations := #["MedCalc.Calculators.Capurro.Sign.parse", "MedCalc.Calculators.Capurro.decimalWeeksTenths"]
        theorems := #["MedCalc.Calculators.Capurro.missing_observation_is_not_zero", "MedCalc.Calculators.Capurro.week_day_decomposition", "MedCalc.Calculators.Capurro.decimal_weeks_rounded_to_nearest_tenth"]
        support := .projectDecision
        notes := "A ausência de um sinal não equivale a uma pontuação zero. A apresentação decimal não acrescenta precisão clínica." }
    ]
    publicDocs := #[
      { toolId := some "ig-por-capurro-neurologico"
        method := "Estimativa por quatro sinais físicos e duas respostas neurológicas."
        population := "RN estável com exame neurológico confiável; preferir datação pré-natal confiável."
        variant := "Capurro somatoneurológico, constante 200, segundo o Quadro 1 do manual brasileiro de 1994. O quadro atribui 18 ao último grau do xale e o texto imprime 8. O aplicativo segue o quadro."
        calculation := "Dias=200+soma dos pontos;0–109 resulta em 200–309 dias. Exibe semanas completas+restante e decimal arredondado."
        thresholds := "Maturidade:<37,37–<42,≥42 semanas pelo valor em dias. Não cria conduta a partir da faixa."
        interpretation := "Estimativa histórica com incerteza exibida de ±8,4 dias; não representa precisão de um dia."
        limitations := "Hipóxia, sedação, convulsões e doença neuromuscular invalidam inferências simples de tônus. O manual brasileiro indica RN saudável após 6 h, com exame previsto na rotina de 24 h. O trabalho original avaliou os sinais neurológicos após 12 h."
        inputs := #[
          { label := "Orelha, mama, pele, pregas plantares", unit := "categorias físicas" },
          { label := "Sinal do cachecol e queda da cabeça", unit := "categorias neurológicas" }
        ]
        sources := #[
          { id := "capurro1978"
            reference := .evidence "reference-1" (some "Capurro H, et al. A simplified method for diagnosis of gestational age in the newborn infant. J Pediatr. 1978;93:120–122. DOI: 10.1016/S0022-3476(78)80621-0.") (some "https://www.scribd.com/document/246301150/Gestational-Age")
            role := "definition"
            supports := #["variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Reprodução digital da p. 122, Results of the simplification. Foram conferidas as constantes de 204 e 200 dias e os erros-padrão de 9,2 e 8,4 dias para as variantes somática e combinada, respectivamente." },
          { id := "ms1994"
            reference := .evidence "reference-2" (some "Ministério da Saúde. Manual de assistência ao recém-nascido. 1994. Quadro 1, pp. 35–36.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Seis itens, posição dos sinais, constante 200, momento do exame e conflito entre 18 no quadro e 8 no texto." },
          { id := "ms-newborn"
            reference := .evidence "reference-3" (some "Ministério da Saúde. Atenção à saúde do recém-nascido: guia para profissionais. Vol. I.") none
            role := "definition"
            supports := #["method", "population", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PDF oficial conferido; quadro 11 traz cinco sinais do Capurro somático e constante 204. Não é fonte de validação da variante neurológica." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "Conferidos os seis itens no Quadro 1, p. 35 e o texto na p. 36. A última posição do xale recebe os 18 pontos do quadro. O exemplo original de 284 dias foi reproduzido." }
        discrepancies := #[
          { claim := "A última posição do sinal do xale recebe a mesma pontuação no quadro e no texto."
            observed := "O Quadro 1 da página 35 atribui 18 pontos. O texto da página 36 imprime 8."
            sources := #["ms1994"]
            nature := "Divergência de transcrição no manual."
            humanDecision := "Atribuir os 18 pontos do quadro à última posição do xale." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "IG por Capurro neurológico"
    category := "neonatal-pediatrics"
    description := "Estimativa neonatal de idade gestacional pelo Capurro somatoneurológico"
    clinicalVersion := clinicalVersion
    verification
    references := #[
      "Capurro H, et al. J Pediatr. 1978;93(1):120–122. https://pubmed.ncbi.nlm.nih.gov/650322/",
      "Ministério da Saúde. Manual de assistência ao recém-nascido, Quadro 1, Capurro somático e neurológico. https://bvsms.saude.gov.br/bvs/publicacoes/0104manual_assistencia.pdf",
      "Ministério da Saúde. Atenção à saúde do recém-nascido, volume I, Quadro 11. https://bvsms.saude.gov.br/bvs/publicacoes/atencao_saude_recem_nascido_v1.pdf",
      "WHO, ICD-11 Reference Guide, section 2.25.4.3. https://icdcdn.who.int/icd11referenceguide/en-2025-01/refguide.pdf"
    ]
    inputSchemaJson := inputSchema (commonSignSchemas ++ #[scarf.schema, headDrop.schema])
      s!"Manual do Ministério da Saúde (1994), Quadro 1. Use os quatro sinais físicos e os dois neurológicos em recém-nascido saudável com mais de 6 horas de vida. O estudo original aplicou esta variante após 12 horas."
    resultSchemaJson := resultSchema maximumScore baseDays
    evaluate := evaluateJson }

end MedCalc.Calculators.CapurroNeurologic
