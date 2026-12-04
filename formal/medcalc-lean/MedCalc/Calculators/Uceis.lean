module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Uceis

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "gravidade-endoscopica-da-colite-ulcerativa-uceis"
def clinicalVersion : String := "1.2.0"

structure DescriptorOption (gradeCount : Nat) where
  code : String
  name : String
  points : Fin gradeCount
  details : Option String := none

def DescriptorOption.title (option : DescriptorOption gradeCount) : String :=
  let label := s!"{option.name} ({option.points.val})"
  match option.details with
  | some text => s!"{label} — {text}"
  | none => label

def vascularOptions : Array (DescriptorOption 3) := #[
  ⟨"normal", "Normal", 0, some "capilares definidos ou apenas margens borradas/perdidas em áreas"⟩,
  ⟨"patchy-obliteration", "Obliteração em áreas do padrão vascular", 1, none⟩,
  ⟨"obliterated", "Obliteração completa do padrão vascular", 2, none⟩
]

def bleedingOptions : Array (DescriptorOption 4) := #[
  ⟨"none", "Nenhum", 0, some "sem sangue visível"⟩,
  ⟨"mucosal", "Mucoso", 1, some "pontos/faixas de sangue coagulado à frente do endoscópio, removíveis por lavagem"⟩,
  ⟨"luminal-mild", "Luminal leve", 2, some "pequena quantidade de sangue líquido livre no lúmen"⟩,
  ⟨"luminal-moderate-severe", "Luminal moderado/intenso", 3,
    some "sangue franco à frente do endoscópio, sangramento ativo após lavagem ou sangramento visível da mucosa hemorrágica"⟩
]

def erosionOptions : Array (DescriptorOption 4) := #[
  ⟨"none", "Nenhuma", 0, some "mucosa sem erosões ou úlceras visíveis"⟩,
  ⟨"erosions", "Erosões", 1, some "defeitos ≤5 mm, brancos/amarelos e com borda plana"⟩,
  ⟨"superficial-ulcer", "Úlcera superficial", 2, some "defeito >5 mm, discreto, coberto por fibrina e ainda superficial"⟩,
  ⟨"deep-ulcer", "Úlcera profunda", 3, some "defeito escavado mais profundo, com borda discretamente elevada"⟩
]

structure Input where
  vascularPattern : DescriptorOption 3
  bleeding : DescriptorOption 4
  erosionsUlcers : DescriptorOption 4

def readDescriptor (json : Value) (field : String) (options : Array (DescriptorOption gradeCount)) :
    Option (DescriptorOption gradeCount) := do
  let code ← json.getStr? field
  options.find? (fun option => option.code == code)

def parseInput (json : Value) : Option Input := do
  return {
    vascularPattern := ← readDescriptor json "vascularPattern" vascularOptions
    bleeding := ← readDescriptor json "bleeding" bleedingOptions
    erosionsUlcers := ← readDescriptor json "erosionsUlcers" erosionOptions }

def score (input : Input) : Nat :=
  input.vascularPattern.points.val + input.bleeding.points.val + input.erosionsUlcers.points.val

def DescriptorOption.toBreakdown (option : DescriptorOption gradeCount) (label : String) : BreakdownItem :=
  { label, value := .str option.code, points := some (JsonNum.ofNat option.points.val) }

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  { title := "UCEIS"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := if total == 0 then .success else .info
    breakdown := some #[
      input.vascularPattern.toBreakdown "Padrão vascular",
      input.bleeding.toBreakdown "Sangramento",
      input.erosionsUlcers.toBreakdown "Erosões/úlceras"
    ]
    interpretation :=
      { severity := .none
        summary := s!"UCEIS {total}/8: escore endoscópico bruto; valores maiores representam achados mais intensos."
        recommendationLevel := .consider
        recommendations := #["Integre o escore com sintomas, biomarcadores, extensão da doença, histologia e plano terapêutico."]
        warnings := #[
          { level := .caution
            message := "Não há cutoff validado de remissão nem faixas validadas de atividade leve, moderada ou grave para o UCEIS; não defina conduta pelo total isolado." },
          { level := .info
            message := "Pontue os três descritores na mesma área mais gravemente afetada; o UCEIS não representa a extensão da doença." }
        ] }
    extraFields := #[("score", Value.ofNat total)] }

theorem published_descriptor_weights :
    vascularOptions.toList.map (fun row => (row.code, row.points.val)) =
      [("normal", 0), ("patchy-obliteration", 1), ("obliterated", 2)] ∧
    bleedingOptions.toList.map (fun row => (row.code, row.points.val)) =
      [("none", 0), ("mucosal", 1), ("luminal-mild", 2), ("luminal-moderate-severe", 3)] ∧
    erosionOptions.toList.map (fun row => (row.code, row.points.val)) =
      [("none", 0), ("erosions", 1), ("superficial-ulcer", 2), ("deep-ulcer", 3)] := by decide

theorem score_le_eight (input : Input) : score input ≤ 8 := by
  have := input.vascularPattern.points.isLt
  have := input.bleeding.points.isLt
  have := input.erosionsUlcers.points.isLt
  unfold score
  omega

theorem zero_iff_each_descriptor_zero (input : Input) :
    score input = 0 ↔ input.vascularPattern.points.val = 0 ∧ input.bleeding.points.val = 0 ∧
      input.erosionsUlcers.points.val = 0 := by
  unfold score
  omega

theorem increasing_bleeding_increases_total (input : Input) (newBleeding : DescriptorOption 4)
    (higher : input.bleeding.points.val < newBleeding.points.val) :
    score input < score { input with bleeding := newBleeding } := by
  simp only [score]
  omega

theorem no_clinical_severity_assignment (input : Input) :
    (calculate input).interpretation.severity = .none := rfl

private theorem accepted_descriptor_preserves_code (json : Value) (key : String)
    (options : Array (DescriptorOption n)) (item : DescriptorOption n)
    (read : readDescriptor json key options = some item) : json.getStr? key = some item.code := by
  cases choice : json.getStr? key with
  | none => simp [readDescriptor, choice] at read
  | some code =>
    simp [readDescriptor, choice] at read
    have codeEq : item.code = code := by simpa using (Array.find?_eq_some_iff_getElem.mp read).1
    simp [codeEq]

theorem accepted_requires_three_documented_descriptors (json : Value) (input : Input)
    (accepted : parseInput json = some input) :
    json.getStr? "vascularPattern" = some input.vascularPattern.code ∧
    json.getStr? "bleeding" = some input.bleeding.code ∧
    json.getStr? "erosionsUlcers" = some input.erosionsUlcers.code := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff] at accepted
  obtain ⟨_, vascular, _, bleeding, _, ulcers, rfl, rfl, rfl⟩ := accepted
  exact ⟨accepted_descriptor_preserves_code _ _ _ _ vascular,
    accepted_descriptor_preserves_code _ _ _ _ bleeding, accepted_descriptor_preserves_code _ _ _ _ ulcers⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["accepted_requires_three_documented_descriptors", "score_at_most_eight", "zero_requires_each_descriptor_to_be_zero",
      "increasing_bleeding_grade_increases_total", "no_clinical_severity_assignment"]
    unverifiedScope := #[
      "The endoscopist must assess all three descriptors in the same worst affected area. Their selection, disease extent, and interpretation prose are outside these proofs.",
      "Observational thresholds are not implemented as severity or remission bands. Bleeding grade 3 includes visible oozing from haemorrhagic mucosa."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Selecione os três domínios do UCEIS."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def descriptorOptionsSchema (options : Array (DescriptorOption gradeCount)) : Value :=
  .obj #[("type", .str "string"), ("oneOf", .arr (options.map fun option => .obj #[
    ("const", .str option.code), ("title", .str option.title)
  ]))]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Brasil. Ministério da Saúde. PCDT de Retocolite Ulcerativa. Portaria Conjunta SAES/SECTICS/MS nº 9/2024; anexo alterado em 18/06/2025."
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/r/retocolite-ulcerativa/view"
        version := "Portaria nº 9/2024; anexo alterado 18/06/2025" },
      { id := "ref-2"
        citation := "Baima JP, et al. Arq Gastroenterol. 2022;59(Suppl 1):51-84. DOI: 10.1590/S0004-2803.2022005S1-03."
        url := "https://doi.org/10.1590/S0004-2803.2022005S1-03"
        version := "2022" },
      { id := "ref-3"
        citation := "Travis SPL, et al. Gut. 2012;61(4):535-542. DOI: 10.1136/gutjnl-2011-300486."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC3292713/"
        version := "Gut 2012;61:535–542" },
      { id := "ref-4"
        citation := "Travis SPL, et al. Gastroenterology. 2013;145(5):987-995. DOI: 10.1053/j.gastro.2013.07.024. PMID: 23891974."
        url := "https://doi.org/10.1053/j.gastro.2013.07.024"
        version := "2013" },
      { id := "ref-5"
        citation := "Yanai H, et al. J Crohns Colitis. 2025;19(7):jjaf107. DOI: 10.1093/ecco-jcc/jjaf107."
        url := "https://doi.org/10.1093/ecco-jcc/jjaf107"
        version := "2025" },
      { id := "ecco-u"
        citation := "ECCO-ESGAR Guideline Part 2 (2019). Table 3.2, UCEIS. DOI: 10.1093/ecco-jcc/jjy114."
        url := "https://academic.oup.com/view-large/123919824"
        version := "2019" },
      { id := "swiss"
        citation := "Burri E, et al. Treatment Algorithm for Mild and Moderate-to-Severe Ulcerative Colitis: An Update. DOI: 10.1159/000504092."
        url := "https://doi.org/10.1159/000504092"
        version := "2020" }
    ]
    claims := #[
      { id := "descriptors"
        kind := .formula
        statement := "Os descritores distinguem padrão vascular, sangramento e erosões/úlceras; erosão é ≤5 mm e úlcera superficial >5 mm, com profundidade avaliada separadamente."
        sources := #[{ sourceId := "ref-3", locator := "Tabela 6, UCEIS descriptors and definitions" }]
        declarations := #["MedCalc.Calculators.Uceis.vascularOptions", "MedCalc.Calculators.Uceis.bleedingOptions", "MedCalc.Calculators.Uceis.erosionOptions"]
        theorems := #["MedCalc.Calculators.Uceis.published_descriptor_weights"]
        support := .sourceVerified
        notes := "Tabela 6 lida no XML integral oficial Europe PMC em 2026-11-21. Os descritores foram conferidos, mas esta publicação ainda usa âncoras numéricas 1–3/1–4; ela não é prova da soma 0–8 da versão posterior." },
      { id := "validated-zero-based-total"
        kind := .formula
        statement := "A versão validada apresentada pela aplicação soma vascular 0–2, sangramento 0–3 e erosões/úlceras 0–3, total 0–8."
        sources := #[{ sourceId := "ecco-u", locator := "Table 3.2, categorias 0–2, 0–3 e 0–3" }, { sourceId := "swiss", locator := "Table 1, UCEIS range 0–8" }]
        declarations := #["MedCalc.Calculators.Uceis.score", "MedCalc.Calculators.Uceis.calculate"]
        theorems := #["MedCalc.Calculators.Uceis.score_le_eight", "MedCalc.Calculators.Uceis.zero_iff_each_descriptor_zero", "MedCalc.Calculators.Uceis.increasing_bleeding_increases_total"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: pontuação zero explícita para os três domínios normais e limites superiores 2, 3 e 3 na tabela ECCO. O consenso suíço confirma a soma de 0 a 8." },
      { id := "same-area"
        kind := .domain
        statement := "Os três descritores devem corresponder à mesma área mais afetada e ser atribuídos por exame endoscópico padronizado; achado ausente não é presumido normal."
        sources := #[{ sourceId := "swiss", locator := "Table 1, UCEIS, assessment of the worst affected area" }, { sourceId := "ref-2", locator := "GEDIIB, Table 3, nota da soma dos três descritores na pior área observada" }]
        declarations := #["MedCalc.Calculators.Uceis.parseInput", "MedCalc.Calculators.Uceis.calculate"]
        theorems := #["MedCalc.Calculators.Uceis.accepted_requires_three_documented_descriptors"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: as duas fontes indicam examinar os três componentes na mesma área mais acometida. O programa requer resposta explícita para cada componente. A prova vincula os três códigos informados aos descritores aceitos. A identificação da área mais afetada e a observação na mesma região cabem ao endoscopista." },
      { id := "no-validated-bands"
        kind := .recommendation
        statement := "O resultado é UCEIS bruto, sem faixas de remissão/leve/moderada/grave ou seleção de tratamento por total; extensão da doença exige avaliação própria."
        sources := #[{ sourceId := "swiss", locator := "Table 1, limitações do UCEIS: extensão e ausência de gradação validada de gravidade" }, { sourceId := "ref-2", locator := "GEDIIB 2022, Tables 1 e 3: faixas observacionais e objetivo endoscópico ≤1" }]
        declarations := #["MedCalc.Calculators.Uceis.calculate"]
        theorems := #["MedCalc.Calculators.Uceis.no_clinical_severity_assignment"]
        support := .projectDecision
        notes := "O produto mostra apenas o escore bruto. O GEDIIB tabula faixas e alvo ≤1, e o consenso suíço descreve limites da gradação e da avaliação de extensão; nenhuma destas observações isoladas determina tratamento." }
    ]
    publicDocs := #[
      { toolId := some "gravidade-endoscopica-da-colite-ulcerativa-uceis"
        method := "UCEIS: soma de três descritores da área endoscópica mais acometida."
        population := "Retocolite ulcerativa com endoscopia disponível."
        variant := "UCEIS bruto sem criar pontos de corte universais."
        calculation := "Vascular 0–2, sangramento 0–3 e erosões/úlceras 0–3; soma 0–8."
        thresholds := "O aplicativo retorna total bruto, sem faixas universais de remissão, leve, moderada ou grave."
        interpretation := "Maior total significa achados endoscópicos mais intensos."
        limitations := "Não representa extensão da doença; exige atribuição padronizada dos descritores e integração clínica/histológica."
        inputs := #[
          { label := "Padrão vascular", unit := "normal; obliteração parcial; completa" },
          { label := "Sangramento", unit := "ausente; mucoso; luminal leve; luminal moderado/intenso" },
          { label := "Erosões e úlceras", unit := "ausentes; erosões; superficiais; profundas" }
        ]
        sources := #[
          { id := "travis2012"
            reference := .publicContext "Travis SPL, et al. Gut. 2012;61:535–542." (some "https://pubmed.ncbi.nlm.nih.gov/21997563/?dopt=Abstract")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário conferido: três descritores e seus níveis; tabela de definições integrais não conferida." },
          { id := "ecco2025"
            reference := .publicContext "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline, Part 2. 2025;19:jjaf107." (some "https://academic.oup.com/ecco-jcc/article/19/7/jjaf107/8220327")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabelas 1–3 consultadas: limitações específicas de CDAI, HBI, Mayo e UCEIS." },
          { id := "ecco-uceis"
            reference := .evidence "ecco-u" (some "ECCO-ESGAR Guideline Part 2. Table 3.2, UCEIS.") none
            role := "definition"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Conferidos os pesos 0–2, 0–3 e 0–3, a lesão de até 5 mm e o sangramento visível da mucosa hemorrágica no grau 3." },
          { id := "swiss-uceis"
            reference := .evidence "swiss" (some "Burri E, et al. Treatment Algorithm for Mild and Moderate-to-Severe Ulcerative Colitis. Table 1.") none
            role := "definition"
            supports := #["calculation", "limitations", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A tabela informa total 0–8 na pior área, limitações para extensão da doença e gradação de gravidade." }
        ]
        correspondence :=
          { status := "matched"
            summary := "A tabela 3.2 da ECCO define os três domínios na escala de base zero. O total 0–8 descreve a área mais acometida." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 8).schema true
  { id := calculatorId
    name := "Índice de Gravidade Endoscópica da Colite Ulcerativa (UCEIS)"
    category := "gastro-hepatology"
    description := "Calcula UCEIS por padrão vascular, sangramento e erosões/úlceras"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Brasil. Ministério da Saúde. PCDT de Retocolite Ulcerativa. Portaria Conjunta SAES/SECTICS/MS nº 9/2024; anexo alterado em 18/06/2025.",
      "Baima JP, et al. Arq Gastroenterol. 2022;59(Suppl 1):51-84. DOI: 10.1590/S0004-2803.2022005S1-03.",
      "Travis SPL, et al. Gut. 2012;61(4):535-542. DOI: 10.1136/gutjnl-2011-300486.",
      "Travis SPL, et al. Gastroenterology. 2013;145(5):987-995. DOI: 10.1053/j.gastro.2013.07.024. PMID: 23891974.",
      "Yanai H, et al. J Crohns Colitis. 2025;19(7):jjaf107. DOI: 10.1093/ecco-jcc/jjaf107.",
      "ECCO-ESGAR Guideline Part 2 (2019). Table 3.2, UCEIS. DOI: 10.1093/ecco-jcc/jjy114.",
      "Burri E, et al. Treatment Algorithm for Mild and Moderate-to-Severe Ulcerative Colitis: An Update. DOI: 10.1159/000504092."
    ]
    inputSchemaJson := Schema.object #[
      ("vascularPattern", descriptorOptionsSchema vascularOptions), ("bleeding", descriptorOptionsSchema bleedingOptions),
      ("erosionsUlcers", descriptorOptionsSchema erosionOptions)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema)] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Uceis
