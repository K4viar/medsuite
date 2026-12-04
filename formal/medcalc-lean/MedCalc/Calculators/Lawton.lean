module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Lawton

open MedCalc.Json MedCalc.Types

def calculatorId := "lawton"
def clinicalVersion := "1.1.0"

structure Response where
  code : String
  label : String
  points : Fin 2
  deriving DecidableEq

structure Domain where
  key : String
  label : String
  responses : Array Response

def domains : Vector Domain 8 := #v[
  ⟨"telephoneUse", "Telefone", #[
    ⟨"initiates-and-dials", "Usa por iniciativa própria e procura/disca números", 1⟩,
    ⟨"dials-familiar-numbers", "Disca alguns números conhecidos", 1⟩,
    ⟨"answers-only", "Atende, mas não disca", 1⟩,
    ⟨"does-not-use", "Não usa telefone", 0⟩
  ]⟩,
  ⟨"shopping", "Compras", #[
    ⟨"all-shopping-independent", "Cuida de todas as compras sem ajuda", 1⟩,
    ⟨"small-purchases-independent", "Faz pequenas compras sem ajuda", 0⟩,
    ⟨"needs-companion", "Precisa de acompanhante em qualquer compra", 0⟩,
    ⟨"unable-to-shop", "Não consegue fazer compras", 0⟩
  ]⟩,
  ⟨"foodPreparation", "Preparo de alimentos", #[
    ⟨"plans-prepares-serves", "Planeja, prepara e serve refeições adequadas sem ajuda", 1⟩,
    ⟨"ingredients-provided", "Prepara refeições adequadas se receber os ingredientes", 0⟩,
    ⟨"heats-or-inadequate-diet", "Aquece/serve refeições prontas ou prepara alimentação inadequada", 0⟩,
    ⟨"meals-prepared-and-served", "Precisa que preparem e sirvam as refeições", 0⟩
  ]⟩,
  ⟨"housekeeping", "Tarefas domésticas", #[
    ⟨"independent-or-heavy-help", "Mantém a casa sem ajuda ou só recebe ajuda ocasional em tarefas pesadas", 1⟩,
    ⟨"light-daily-tasks", "Executa tarefas leves diárias, como lavar louça ou arrumar a cama", 1⟩,
    ⟨"light-tasks-inadequate-cleanliness", "Executa tarefas leves, mas não mantém limpeza adequada", 1⟩,
    ⟨"needs-help-all-tasks", "Precisa de ajuda em todas as tarefas domésticas", 1⟩,
    ⟨"no-housekeeping", "Não participa das tarefas domésticas", 0⟩
  ]⟩,
  ⟨"laundry", "Lavanderia", #[
    ⟨"all-personal-laundry", "Lava toda a própria roupa", 1⟩,
    ⟨"small-items-only", "Lava apenas peças pequenas", 1⟩,
    ⟨"all-laundry-by-others", "Toda a roupa precisa ser lavada por outra pessoa", 0⟩
  ]⟩,
  ⟨"transportation", "Transporte", #[
    ⟨"public-independent-or-drives", "Usa transporte público sem ajuda ou dirige", 1⟩,
    ⟨"self-arranged-taxi", "Organiza táxi sem ajuda, mas não usa outro transporte público", 1⟩,
    ⟨"public-with-companion", "Usa transporte público quando acompanhado", 1⟩,
    ⟨"assisted-car-or-taxi", "Viaja apenas de carro ou táxi com ajuda", 0⟩,
    ⟨"does-not-travel", "Não viaja", 0⟩
  ]⟩,
  ⟨"medicationManagement", "Medicações", #[
    ⟨"correct-dose-and-time", "Toma doses corretas nos horários corretos sem ajuda", 1⟩,
    ⟨"prearranged-doses", "Toma corretamente se as doses forem preparadas com antecedência", 0⟩,
    ⟨"unable-to-dispense", "Não consegue administrar a própria medicação", 0⟩
  ]⟩,
  ⟨"financialManagement", "Finanças", #[
    ⟨"independent", "Administra as finanças sem ajuda", 1⟩,
    ⟨"daily-purchases-with-help", "Faz compras diárias, mas precisa de ajuda com banco ou grandes compras", 1⟩,
    ⟨"unable-to-handle-money", "Não consegue lidar com dinheiro", 0⟩
  ]⟩
]

def maxScore : Nat := domains.size
abbrev Assessment := Vector (String × Response) 8

def Domain.parseResponse (domain : Domain) (input : Value) : Option (String × Response) := do
  let code ← input.getStr? domain.key
  let response ← domain.responses.find? (·.code == code)
  return (domain.label, response)

def parseInput (input : Value) : Option Assessment :=
  domains.mapM (·.parseResponse input)

def score (assessment : Assessment) : Nat :=
  (assessment.toList.map (·.2.points.val)).sum

private def describeScore (total : Nat) : String :=
  if total = maxScore then "pontuação máxima no sistema dicotômico dos 8 domínios"
  else if total = 0 then "pontuação mínima no sistema dicotômico dos 8 domínios"
  else s!"{total} de {maxScore} pontos; interprete os níveis funcionais no detalhamento por domínio"

def calculate (assessment : Assessment) : SimpleClinicalResult :=
  let total := score assessment
  let numeric := JsonNum.ofNat total
  { title := "Lawton IADL"
    value := .num numeric
    unit := some "pontos"
    tone := if total = maxScore then .success else if total = 0 then .danger else .warning
    breakdown := some (assessment.toArray.map fun (label, response) =>
      { label, value := .str response.label, points := some (JsonNum.ofNat response.points.val) })
    interpretation :=
      { severity := if total = maxScore then .none else .low
        summary := s!"Lawton {total}/{maxScore}: {describeScore total}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use o detalhamento por domínio e avaliações seriadas para planejar suporte conforme contexto social, cognição, segurança e metas de cuidado."
        ]
        warnings := #[
          { level := .info
            message := "Versão moderna neutra por sexo: avalia os 8 domínios para todas as pessoas (0-8). A aplicação histórica pontuava homens em apenas 5 domínios, e versões brasileiras de três níveis (3-2-1) podem usar 9 perguntas e 9-27 pontos; essas variantes não devem ser comparadas diretamente." },
          { level := .caution
            message := "O Lawton-Brody não define faixas universais de gravidade. Interprete o maior nível funcional em cada domínio e a evolução longitudinal, não apenas o total. Não marque dependência apenas porque uma tarefa nunca fazia parte da rotina ou era feita por funcionários; confirme a capacidade provável. Ele mede AIVD em pessoas idosas e não substitui nem é intercambiável com ECOG ou KPS." }
        ] }
    extraFields := #[("score", .num numeric), ("maxScore", Value.ofNat maxScore)] }

theorem hartford_worksheet_scoring :
    domains.toList.map (fun domain => domain.responses.toList.map (·.points.val)) =
      [[1, 1, 1, 0], [1, 0, 0, 0], [1, 0, 0, 0], [1, 1, 1, 1, 0],
        [1, 1, 0], [1, 1, 1, 0, 0], [1, 0, 0], [1, 1, 0]] := by
  simp [domains]

theorem counts_one_point_domains (assessment : Assessment) :
    score assessment = assessment.toList.countP (·.2.points.val == 1) := by
  unfold score
  induction assessment.toList with
  | nil => rfl
  | cons row rest ih =>
    have bound := row.2.points.isLt
    simp only [List.map_cons, List.sum_cons, List.countP_cons, ih]
    split <;> rename_i h <;> simp at h <;> omega

theorem score_at_most_eight (assessment : Assessment) : score assessment ≤ 8 := by
  rw [counts_one_point_domains]
  simpa using List.countP_le_length (p := (·.2.points.val == 1)) (l := assessment.toList)

theorem maximum_requires_all_domains_scored_one (assessment : Assessment) :
    score assessment = 8 ↔ ∀ row ∈ assessment.toList, row.2.points.val = 1 := by
  rw [counts_one_point_domains]
  simpa only [Vector.length_toList, beq_iff_eq] using
    (List.countP_eq_length (p := (·.2.points.val == 1)) (l := assessment.toList))

theorem no_point_means_all_domains_scored_zero (assessment : Assessment) :
    score assessment = 0 ↔ ∀ row ∈ assessment.toList, row.2.points.val = 0 := by
  rw [counts_one_point_domains, List.countP_eq_zero]
  simp only [beq_iff_eq]
  apply forall_congr'
  intro row
  apply forall_congr'
  intro _
  have bound := row.2.points.isLt
  omega

theorem missing_domain_has_no_score (domain : Domain) (input : Value)
    (missing : input.getStr? domain.key = none) :
    domain.parseResponse input = none := by
  simp [Domain.parseResponse, missing]

theorem reported_total_and_item_details (assessment : Assessment) :
    (calculate assessment).value = DisplayValue.num (JsonNum.ofNat (assessment.toList.countP (·.2.points.val == 1))) ∧
    (calculate assessment).breakdown.map (fun rows => rows.map (fun row => (row.label, row.value, row.points))) =
      some (assessment.toArray.map (fun (label, response) =>
        (label, DisplayValue.str response.label, some (JsonNum.ofNat response.points.val)))) := by
  constructor
  · change DisplayValue.num (JsonNum.ofNat (score assessment)) = _
    rw [counts_one_point_domains]
  · simp [calculate, Array.map_map, Function.comp_def]

theorem reported_extremes_require_unanimous_domains (assessment : Assessment) :
    ((calculate assessment).tone = .success ↔ ∀ row ∈ assessment.toList, row.2.points.val = 1) ∧
    ((calculate assessment).tone = .danger ↔ ∀ row ∈ assessment.toList, row.2.points.val = 0) ∧
    ((calculate assessment).tone = .warning ↔ 0 < score assessment ∧ score assessment < 8) := by
  rw [← maximum_requires_all_domains_scored_one, ← no_point_means_all_domains_scored_zero]
  have bound := score_at_most_eight assessment
  by_cases max : score assessment = 8 <;> by_cases min : score assessment = 0 <;>
    simp_all [calculate, show maxScore = 8 from rfl] <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "hartford_worksheet_scoring_for_all_response_levels",
      "sum_equals_number_of_one_point_domains",
      "total_at_most_eight",
      "maximum_iff_all_eight_domains_score_one",
      "minimum_iff_all_eight_domains_score_zero",
      "reported_total_and_item_details",
      "reported_extremes_require_unanimous_domains",
      "missing_domain_cannot_be_scored"
    ]
    unverifiedScope := #[
      "The Hartford revised worksheet supplies the eight-domain, sex-neutral 0–8 variant. The original 1969 paper is cited for provenance, and the historical and Brazilian variants have different item counts and scoring.",
      "The proofs do not assess measurement validity, translate the worksheet, or determine functional capacity. Display tone and severity are MedCalc conventions without clinical severity cutoffs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Selecione o nível funcional nos oito domínios de Lawton-Brody."
  | some assessment => okEnvelope calculatorId clinicalVersion verification (calculate assessment).toJson

private def domainSchema (domain : Domain) : Value :=
  .obj #[
    ("type", .str "string"),
    ("title", .str domain.label),
    ("oneOf", .arr (domain.responses.map fun response =>
      .obj #[("const", .str response.code), ("title", .str s!"{response.label} ({response.points.val})")]))
  ]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Lawton MP, Brody EM. Gerontologist. 1969;9(3):179-186. https://doi.org/10.1093/geront/9.3_Part_1.179"
      url := "https://doi.org/10.1093/geront/9.3_Part_1.179"
      version := "Ano(s) explicitado(s) na referência: 1969" },
    { id := "reference-2"
      citation := "Hartford Institute for Geriatric Nursing. Lawton Instrumental Activities of Daily Living Scale, revised worksheet. https://hign.org/sites/default/files/2020-06/Try_This_General_Assessment_23.pdf"
      url := "https://hign.org/sites/default/files/2020-06/Try_This_General_Assessment_23.pdf"
      version := "HIGN, Try This, Issue 23, Revised 2019" },
    { id := "reference-3"
      citation := "Instituto Paulista de Geriatria e Gerontologia. Avaliação funcional do idoso, pp. 20–22. https://portal.saude.sp.gov.br/resources/ipgg/guias-e-manuais/ipgg-avaliacaofuncionaldoidoso.pdf"
      url := "https://portal.saude.sp.gov.br/resources/ipgg/guias-e-manuais/ipgg-avaliacaofuncionaldoidoso.pdf"
      version := "Instituto Paulista de Geriatria e Gerontologia, 2ª edição, 2015" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "As oito atividades instrumentais têm alternativas específicas que recebem 0 ou 1; respostas intermediárias podem valer um ponto. Soma 0–8, sem imputar domínio ausente."
      sources := #[{ sourceId := "reference-2", locator := "Planilha Try This nº 23, p. 2, seções A–H e Total score" }]
      declarations := #["MedCalc.Calculators.Lawton.domains", "MedCalc.Calculators.Lawton.Domain.parseResponse", "MedCalc.Calculators.Lawton.score"]
      theorems := #["MedCalc.Calculators.Lawton.hartford_worksheet_scoring", "MedCalc.Calculators.Lawton.counts_one_point_domains", "MedCalc.Calculators.Lawton.score_at_most_eight", "MedCalc.Calculators.Lawton.missing_domain_has_no_score"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferidas todas as alternativas e as marcas 0 ou 1. Atender ao telefone, lavar peças pequenas e gerir compras diárias com auxílio em operações bancárias ainda rendem um ponto nos respectivos domínios. O maior nível funcional é escolhido em cada domínio." },
    { id := "domain-2"
      kind := .domain
      statement := "A versão selecionada avalia oito domínios em ambos os sexos, pela maior capacidade em cada domínio; não usa o escore masculino histórico de cinco itens."
      sources := #[{ sourceId := "reference-2", locator := "BEST TOOL, oito domínios e recomendação para ambos os sexos" }]
      declarations := #["MedCalc.Calculators.Lawton.domains", "MedCalc.Calculators.Lawton.maxScore", "MedCalc.Calculators.Lawton.calculate"]
      theorems := #["MedCalc.Calculators.Lawton.hartford_worksheet_scoring", "MedCalc.Calculators.Lawton.score_at_most_eight"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: A p. 1 da edição revisada em 2019 recomenda os oito domínios para todas as pessoas, o maior nível funcional por domínio e a amplitude de 0 a 8. A p. 2 especifica as alternativas de A a H e seus pontos." },
    { id := "classification-3"
      kind := .classification
      statement := "O resultado apresenta o total e as necessidades por domínio, sem criar bandas universais de gravidade ou conversão para a variante brasileira 9–27."
      sources := #[{ sourceId := "reference-2", locator := "Revised 2019, p. 1, Best Tool, e p. 2, escolhas A–H e pontuação" }, { sourceId := "reference-3", locator := "2ª edição, p. 20, Avaliação dos resultados do Índice de Lawton, pontuação de 9 a 27" }]
      declarations := #["MedCalc.Calculators.Lawton.calculate"]
      theorems := #["MedCalc.Calculators.Lawton.reported_total_and_item_details", "MedCalc.Calculators.Lawton.reported_extremes_require_unanimous_domains"]
      support := .projectDecision
      notes := "O resultado devolve os níveis e pontos selecionados nos oito domínios. A apresentação identifica o extremo superior quando os oito itens valem 1 e o inferior quando todos valem 0. Os totais de 1 a 7 recebem a mesma apresentação. A edição paulista usa 3/2/1 em nove questões. A apresentação da escala binária é uma escolha do aplicativo." }
  ]
  publicDocs := #[
    { toolId := some "lawton"
      method := "Lawton-Brody de atividades instrumentais de vida diária em oito domínios, cada domínio reduzido a 0 ou 1 conforme o maior nível funcional selecionado."
      population := "Pessoas idosas em comunidade, ambulatório ou hospital. HIGN ressalta menor utilidade em institucionalizados. A implementação moderna avalia os oito domínios em todas as pessoas, sem omissão histórica por sexo."
      variant := "Lawton-Brody binário moderno 0–8, neutro por sexo, com todos os oito domínios e pontuação por maior nível funcional."
      calculation := "Cada resposta mantém o mapeamento 0/1 da tabela Lawton reproduzida pelo Merck. Oito domínios são somados para total 0–8; maior total significa maior função instrumental. A interface mantém os níveis intermediários em vez de usar apenas “independente/dependente”."
      thresholds := "Não há bandas universais de gravidade dentro de 0–8. O runtime só destaca extremos 0 e 8 e direciona a leitura para o detalhamento por domínio."
      interpretation := "Use o perfil por domínio e sua evolução para identificar necessidades de suporte. Não assumir incapacidade apenas porque a pessoa nunca fazia determinada tarefa por divisão social/rotina; avaliar capacidade provável."
      limitations := "Autorrelato ou relato de informante pode super/subestimar desempenho. A versão original historicamente omitia preparo de alimentos, tarefas domésticas e lavanderia para homens (0–5), enquanto HIGN atualmente recomenda todos os oito domínios. Versões brasileiras 3-2-1/9–27 são instrumentos operacionais diferentes e não são diretamente comparáveis."
      inputs := #[
        { label := "Uso do telefone", unit := "níveis funcionais específicos" },
        { label := "Compras", unit := "níveis funcionais específicos" },
        { label := "Preparo de alimentos", unit := "níveis funcionais específicos" },
        { label := "Tarefas domésticas", unit := "níveis funcionais específicos" },
        { label := "Lavanderia", unit := "níveis funcionais específicos" },
        { label := "Transporte", unit := "níveis funcionais específicos" },
        { label := "Uso de medicações", unit := "níveis funcionais específicos" },
        { label := "Finanças", unit := "níveis funcionais específicos" }
      ]
      sources := #[
        { id := "lawton1969"
          reference := .publicContext "Lawton MP, Brody EM. Assessment of older people: self-maintaining and instrumental activities of daily living. Gerontologist. 1969;9:179–186. PMID: 5349366." (some "https://pubmed.ncbi.nlm.nih.gov/5349366/")
          role := "definition"
          supports := #["method", "population", "variant"]
          checkStatus := "metadata-checked"
          checkedOn := "2026-11-21"
          checkNote := "Publicação original identificada; não há resumo PubMed. A tabela operacional foi conferida em reproduções clínicas que a atribuem explicitamente a Lawton-Brody." },
        { id := "lawtonMerck"
          reference := .publicContext "Merck Manual Professional. Lawton Instrumental Activities of Daily Living Scale." (some "https://www.merckmanuals.com/professional/multimedia/table/lawton-instrumental-activities-of-daily-living-scale")
          role := "definition"
          supports := #["inputs", "calculation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Todos os níveis de resposta e pontuações 0/1 conferidos para telefone, compras, preparo de alimentos, tarefas domésticas, lavanderia, transporte, medicações e finanças." },
        { id := "lawtonHign"
          reference := .publicContext "Hartford Institute for Geriatric Nursing. The Lawton Instrumental Activities of Daily Living (IADL) Scale." (some "https://hign.org/consultgeri/try-this-series/lawton-instrumental-activities-daily-living-iadl-scale")
          role := "context"
          supports := #["population", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Página atual conferida: 8 domínios, maior nível funcional por categoria, 0–8; reconhece omissões históricas por sexo e recomenda atualmente avaliar todos os domínios em ambos os gêneros." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Os níveis e pontos correspondem à tabela Lawton reproduzida pelo Merck, e a escolha de avaliar todos os oito domínios em ambos os gêneros corresponde à recomendação HIGN atual." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := Value.obj #[("type", .str "integer"), ("minimum", Value.ofNat 0),
    ("maximum", Value.ofNat maxScore)]
  { id := calculatorId
    name := "Escala de Lawton"
    category := "functional-palliative"
    description := "Lawton-Brody binário de 8 domínios (0 a 8), versão moderna neutra por sexo"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Lawton MP, Brody EM. Gerontologist. 1969;9(3):179-186. https://doi.org/10.1093/geront/9.3_Part_1.179",
      "Hartford Institute for Geriatric Nursing. Lawton Instrumental Activities of Daily Living Scale, revised worksheet. https://hign.org/sites/default/files/2020-06/Try_This_General_Assessment_23.pdf",
      "Instituto Paulista de Geriatria e Gerontologia. Avaliação funcional do idoso, pp. 20–22. https://portal.saude.sp.gov.br/resources/ipgg/guias-e-manuais/ipgg-avaliacaofuncionaldoidoso.pdf"
    ]
    inputSchemaJson := Schema.object (domains.toArray.map fun domain => (domain.key, domainSchema domain))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema),
      ("maxScore", .obj #[("const", Value.ofNat maxScore)])
    ] (valueSchema := scoreSchema)
    scoreBands := #[
      { key := "minimum", label := "Pontuação mínima",
        shortLabel := some "Mínima", min := 0, max := 0, tone := .danger },
      { key := "intermediate", label := "Pontuação intermediária",
        shortLabel := some "Interm.", min := 1, max := maxScore - 1, tone := .warning },
      { key := "maximum", label := "Pontuação máxima",
        shortLabel := some "Máxima", min := maxScore, max := maxScore, tone := .success }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Lawton
