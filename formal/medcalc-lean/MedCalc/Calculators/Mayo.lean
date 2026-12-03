module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Mayo

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "mayo-completo-para-ucu"
def clinicalVersion : String := "1.2.0"

abbrev Subscore := Fin 4

structure Input where
  stoolFrequencyScore : Subscore
  rectalBleedingScore : Subscore
  endoscopyScore : Subscore
  physicianGlobalScore : Subscore

def readSubscore (json : Value) (field : String) : Option Subscore := do
  let value ← json.getInt? field
  if valid : 0 ≤ value ∧ value < 4 then some ⟨value.toNat, by omega⟩ else none

def parseInput (json : Value) : Option Input := do
  return {
    stoolFrequencyScore := ← readSubscore json "stoolFrequencyScore"
    rectalBleedingScore := ← readSubscore json "rectalBleedingScore"
    endoscopyScore := ← readSubscore json "endoscopyScore"
    physicianGlobalScore := ← readSubscore json "physicianGlobalScore" }

def score (input : Input) : Nat :=
  input.stoolFrequencyScore.val + input.rectalBleedingScore.val + input.endoscopyScore.val +
    input.physicianGlobalScore.val

inductive ActivityBand where
  | remission | unclassified | mild | moderate | severe
  deriving DecidableEq

def ActivityBand.code : ActivityBand → String
  | .remission => "remission"
  | .unclassified => "unclassified"
  | .mild => "mild"
  | .moderate => "moderate"
  | .severe => "severe"

def ActivityBand.label : ActivityBand → String
  | .remission => "remissão"
  | .unclassified => "fora das faixas históricas"
  | .mild => "atividade leve"
  | .moderate => "atividade moderada"
  | .severe => "atividade grave"

def ActivityBand.tone : ActivityBand → Tone
  | .remission => .success
  | .unclassified => .info
  | .mild => .info
  | .moderate => .warning
  | .severe => .danger

def ActivityBand.severity : ActivityBand → Severity
  | .remission | .unclassified => .none
  | .mild => .low
  | .moderate => .moderate
  | .severe => .high

def classify (input : Input) : ActivityBand :=
  let total := score input
  if total ≤ 2 then
    if input.stoolFrequencyScore.val ≤ 1 ∧ input.rectalBleedingScore.val ≤ 1 ∧
        input.endoscopyScore.val ≤ 1 ∧ input.physicianGlobalScore.val ≤ 1 then .remission else .unclassified
  else if total ≤ 5 then .mild
  else if total ≤ 10 then .moderate
  else .severe

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let band := classify input
  let row (label : String) (subscore : Subscore) : BreakdownItem :=
    let points := JsonNum.ofNat subscore.val
    { label, value := .num points, points := some points }
  { title := "Mayo completo"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[{ label := "Faixa histórica", value := .str band.label }]
    breakdown := some #[
      row "Frequência evacuatória" input.stoolFrequencyScore,
      row "Sangramento retal" input.rectalBleedingScore,
      row "Endoscopia" input.endoscopyScore,
      row "Avaliação global médica" input.physicianGlobalScore
    ]
    interpretation :=
      { severity := band.severity
        summary := if band = .unclassified then
          "Mayo completo 2/12 com um domínio de 2 pontos: o critério de remissão não é preenchido e a faixa leve publicada começa em 3."
        else s!"Mayo completo {total}/12: faixa histórica de {band.label} em retocolite ulcerativa."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Interprete com extensão da doença, biomarcadores, histologia, tratamento atual e objetivo clínico/endoscópico."
        ]
        warnings := #[
          { level := .caution
            message := "O PCDT brasileiro usa critérios clínicos de Truelove-Witts para orientar a gravidade terapêutica; não transforme esta faixa histórica do Mayo em decisão de tratamento isolada." },
          { level := .info
            message := "O Mayo completo não foi validado contra uma medida independente; a orientação regulatória contemporânea usa Mayo modificado, sem avaliação global médica e sem friabilidade no subescore endoscópico 1." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("activityBand", .str band.code)] }

theorem score_le_twelve (input : Input) : score input ≤ 12 := by
  have := input.stoolFrequencyScore.isLt
  have := input.rectalBleedingScore.isLt
  have := input.endoscopyScore.isLt
  have := input.physicianGlobalScore.isLt
  unfold score
  omega

theorem remission_iff (input : Input) :
    classify input = .remission ↔ score input ≤ 2 ∧ input.stoolFrequencyScore.val ≤ 1 ∧
      input.rectalBleedingScore.val ≤ 1 ∧ input.endoscopyScore.val ≤ 1 ∧ input.physicianGlobalScore.val ≤ 1 := by
  by_cases low : score input ≤ 2 <;>
    by_cases clear : input.stoolFrequencyScore.val ≤ 1 ∧ input.rectalBleedingScore.val ≤ 1 ∧
      input.endoscopyScore.val ≤ 1 ∧ input.physicianGlobalScore.val ≤ 1 <;>
    simp [classify, low, clear] <;> split <;> (try split) <;> simp

theorem historic_activity_bands (input : Input) :
    let total := score input
    (classify input = .mild ↔ 3 ≤ total ∧ total ≤ 5) ∧
    (classify input = .moderate ↔ 6 ≤ total ∧ total ≤ 10) ∧
    (classify input = .severe ↔ 11 ≤ total ∧ total ≤ 12) ∧
    (classify input = .unclassified ↔ total = 2 ∧
      (1 < input.stoolFrequencyScore.val ∨ 1 < input.rectalBleedingScore.val ∨
       1 < input.endoscopyScore.val ∨ 1 < input.physicianGlobalScore.val)) := by
  dsimp only
  have bounds := score_le_twelve input
  unfold classify
  dsimp only
  split
  · split <;> simp_all <;> unfold score at * <;> omega
  · split <;> (try split) <;> simp_all <;> unfold score at * <;> omega

def stoolFrequencyOptions : Array String := #[
  "normal", "1 a 2 evacuações/dia acima do habitual", "3 a 4 evacuações/dia acima do habitual",
  "mais de 4 evacuações/dia acima do habitual"
]

def rectalBleedingOptions : Array String := #[
  "nenhum", "estrias de sangue em menos da metade das evacuações",
  "sangue evidente nas fezes na maior parte das evacuações", "elimina somente sangue, sem fezes"
]

def endoscopyOptions : Array String := #[
  "normal ou doença inativa", "doença leve: eritema, padrão vascular reduzido, friabilidade leve",
  "doença moderada: eritema marcado, padrão vascular ausente, friabilidade, erosões",
  "doença grave: sangramento espontâneo ou ulceração"
]

def physicianGlobalOptions : Array String := #["normal", "doença leve", "doença moderada", "doença grave"]

def subscoreSchema (options : Array String) : Value :=
  .obj #[("type", .str "integer"), ("oneOf", .arr (options.mapIdx fun points label => .obj #[
    ("const", Value.ofNat points), ("title", .str s!"{points} - {label}")
  ]))]

private theorem subscore_matches_explicit_integer (json : Value) (key : String) (item : Subscore) :
    readSubscore json key = some item ↔ json.getInt? key = some (Int.ofNat item.val) := by
  cases raw : json.getInt? key with
  | none => simp [readSubscore, raw]
  | some value =>
    by_cases within : 0 ≤ value ∧ value < 4
    · simp [readSubscore, raw, within, Fin.ext_iff]
      omega
    · have bound := item.isLt
      simp [readSubscore, raw, within]
      omega

theorem accepted_requires_all_four_subscores (json : Value) (input : Input) :
    parseInput json = some input ↔
      json.getInt? "stoolFrequencyScore" = some (Int.ofNat input.stoolFrequencyScore.val) ∧
      json.getInt? "rectalBleedingScore" = some (Int.ofNat input.rectalBleedingScore.val) ∧
      json.getInt? "endoscopyScore" = some (Int.ofNat input.endoscopyScore.val) ∧
      json.getInt? "physicianGlobalScore" = some (Int.ofNat input.physicianGlobalScore.val) := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff, subscore_matches_explicit_integer, and_assoc, and_left_comm, and_comm]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["accepted_requires_all_four_subscores", "score_at_most_twelve", "remission_requires_total_at_most_two_and_each_subscore_at_most_one",
      "published_activity_bands_and_unclassified_total_two"]
    unverifiedScope := #[
      "This is the original full Mayo variant with physician global assessment and mild friability in the endoscopic subscore of 1. The regulatory modified Mayo is outside scope.",
      "GEDIIB does not assign a band to a total of 2 with a subscore of 2. The result states this explicitly.",
      "Descriptor assignment, clinical validity of the historical bands, and treatment decisions are outside these proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe os quatro subescores de 0 a 3."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Brasil. Ministério da Saúde. PCDT de Retocolite Ulcerativa. Portaria Conjunta SAES/SECTICS/MS nº 9/2024; anexo alterado em 18/06/2025."
      url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/r/retocolite-ulcerativa/view"
      version := "Ano(s) explicitado(s) na referência: 2024, 2025" },
    { id := "reference-2"
      citation := "Baima JP, et al. Arq Gastroenterol. 2022;59(Suppl 1):51-84. DOI: 10.1590/S0004-2803.2022005S1-03."
      url := "https://doi.org/10.1590/S0004-2803.2022005S1-03"
      version := "Ano(s) explicitado(s) na referência: 2022" },
    { id := "reference-3"
      citation := "Schroeder KW, Tremaine WJ, Ilstrup DM. N Engl J Med. 1987;317(26):1625-1629. DOI: 10.1056/NEJM198712243172603."
      url := "https://doi.org/10.1056/NEJM198712243172603"
      version := "Ano(s) explicitado(s) na referência: 1987" },
    { id := "reference-4"
      citation := "FDA. Ulcerative Colitis: Developing Drugs for Treatment. Draft Guidance for Industry. 2022."
      url := "https://www.fda.gov/regulatory-information/search-fda-guidance-documents/ulcerative-colitis-developing-drugs-treatment"
      version := "Ano(s) explicitado(s) na referência: 2022" },
    { id := "reference-5"
      citation := "Yanai H, et al. J Crohns Colitis. 2025;19(7):jjaf107. DOI: 10.1093/ecco-jcc/jjaf107."
      url := "https://doi.org/10.1093/ecco-jcc/jjaf107"
      version := "Ano(s) explicitado(s) na referência: 2025" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Mayo completo soma quatro domínios 0–3: evacuações, sangramento, endoscopia e avaliação global médica. A variante original mantém friabilidade leve no subescore endoscópico 1."
      sources := #[{ sourceId := "reference-2", locator := "Baima et al. 2022, Table 2, Mayo Score for ulcerative colitis" }]
      declarations := #["MedCalc.Calculators.Mayo.score", "MedCalc.Calculators.Mayo.stoolFrequencyOptions", "MedCalc.Calculators.Mayo.rectalBleedingOptions", "MedCalc.Calculators.Mayo.endoscopyOptions", "MedCalc.Calculators.Mayo.physicianGlobalOptions"]
      theorems := #["MedCalc.Calculators.Mayo.score_le_twelve"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: os quatro domínios, os pesos 0–3, o máximo 12 e a friabilidade leve no item endoscópico 1 estão na tabela." },
    { id := "classification-2"
      kind := .classification
      statement := "Remissão exige total ≤2 e nenhum componente >1; faixas históricas leve, moderada e grave não são uma via terapêutica direta."
      sources := #[{ sourceId := "reference-2", locator := "Baima et al. 2022, Table 2, rodapé Clinical remission e Disease activity" }]
      declarations := #["MedCalc.Calculators.Mayo.classify", "MedCalc.Calculators.Mayo.calculate"]
      theorems := #["MedCalc.Calculators.Mayo.remission_iff", "MedCalc.Calculators.Mayo.historic_activity_bands"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: remissão exige total ≤2 e nenhum item >1. Leve 3–5, moderada 6–10, grave 11–12. Com total 2 e um domínio de 2, o resultado explicita que nenhuma faixa publicada se aplica." },
    { id := "domain-3"
      kind := .domain
      statement := "Mayo completo difere do Mayo modificado usado em ensaios; sem endoscopia não se fabrica o escore completo. O PCDT usa critérios clínicos próprios."
      sources := #[{ sourceId := "reference-1", locator := "PCDT, seção 3, gravidade clínica pelos critérios de Truelove e Witts" }, { sourceId := "reference-2", locator := "GEDIIB 2022, tabelas 1, 2 e 4" }, { sourceId := "reference-4", locator := "FDA 2022, PDF p. 7, linhas 139–145: três componentes e exclusão de friabilidade" }]
      declarations := #["MedCalc.Calculators.Mayo.parseInput", "MedCalc.Calculators.Mayo.calculate"]
      theorems := #["MedCalc.Calculators.Mayo.accepted_requires_all_four_subscores"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: o Mayo completo inclui avaliação médica e endoscopia. A FDA emprega uma variante de três itens e modifica a friabilidade. A via terapêutica do PCDT considera gravidade clínica própria. A prova formal exige que os quatro subescores inteiros de 0 a 3 tenham sido informados, inclusive os de endoscopia e avaliação médica." }
  ]
  publicDocs := #[
    { toolId := some "mayo-completo-para-ucu"
      method := "Mayo completo de quatro subescores."
      population := "Retocolite ulcerativa com avaliação clínica, endoscópica e global médica."
      variant := "Mayo completo original, não Mayo parcial ou modificado sem avaliação global."
      calculation := "Soma os quatro subescores, total 0–12."
      thresholds := "Remissão exige total ≤2 e cada domínio ≤1. Leve 3–5, moderada 6–10 e grave 11–12. Com total 2 e um domínio de 2, a tabela não atribui faixa."
      interpretation := "Faixas históricas, sem prescrição automática de tratamento."
      limitations := "A escala completa não foi avaliada contra medida independente; o PCDT brasileiro utiliza Truelove-Witts para gravidade terapêutica."
      inputs := #[
        { label := "Frequência evacuatória, sangramento retal, endoscopia e avaliação médica", unit := "0–3 por domínio", notes := some "Frequência relativa ao normal do paciente; não omitir domínio" }
      ]
      sources := #[
        { id := "schroeder1987"
          reference := .publicContext "Schroeder KW, et al. N Engl J Med. 1987;317:1625–1629." (some "https://pubmed.ncbi.nlm.nih.gov/3317057/")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Resumo primário conferido: estudo em RCU leve/moderada; tabela completa do índice e faixas não rechecadas." },
        { id := "ecco2025"
          reference := .publicContext "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline, Part 2. 2025;19:jjaf107." (some "https://academic.oup.com/ecco-jcc/article/19/7/jjaf107/8220327")
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Tabelas 1–3 consultadas: limitações específicas de CDAI, HBI, Mayo e UCEIS." },
        { id := "pcdt-rcu2025"
          reference := .publicContext "Ministério da Saúde. PCDT Retocolite Ulcerativa, anexo alterado em 18/06/2025." (some "https://www.gov.br/saude/pt-br/assuntos/pcdt/r/retocolite-ulcerativa/@@download/file")
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "PDF oficial, classificação de gravidade e seção terapêutica consultadas: emprega Truelove-Witts; não converte faixa Mayo automaticamente em terapia." },
        { id := "gediib-mayo"
          reference := .evidence "reference-2" (some "Baima JP, et al. Second Brazilian Consensus on the Management of Ulcerative Colitis in Adults. Table 2.") none
          role := "definition"
          supports := #["inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabela e rodapé conferidos quanto a itens, friabilidade leve, remissão e faixas históricas." }
      ]
      correspondence :=
        { status := "matched"
          summary := "A tabela 2 do GEDIIB confirma os quatro componentes, os cortes de remissão e as faixas 3–5, 6–10 e 11–12. A combinação total 2 com um subescore de 2 não recebe grau de atividade." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 12).schema true
  { id := calculatorId
    name := "Escore de Mayo Completo para RCU"
    category := "gastro-hepatology"
    description := "Soma os quatro subescores do Mayo completo para atividade da retocolite ulcerativa"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Brasil. Ministério da Saúde. PCDT de Retocolite Ulcerativa. Portaria Conjunta SAES/SECTICS/MS nº 9/2024; anexo alterado em 18/06/2025.",
      "Baima JP, et al. Arq Gastroenterol. 2022;59(Suppl 1):51-84. DOI: 10.1590/S0004-2803.2022005S1-03.",
      "Schroeder KW, Tremaine WJ, Ilstrup DM. N Engl J Med. 1987;317(26):1625-1629. DOI: 10.1056/NEJM198712243172603.",
      "FDA. Ulcerative Colitis: Developing Drugs for Treatment. Draft Guidance for Industry. 2022.",
      "Yanai H, et al. J Crohns Colitis. 2025;19(7):jjaf107. DOI: 10.1093/ecco-jcc/jjaf107."
    ]
    inputSchemaJson := Schema.object #[
      ("stoolFrequencyScore", subscoreSchema stoolFrequencyOptions), ("rectalBleedingScore", subscoreSchema rectalBleedingOptions),
      ("endoscopyScore", subscoreSchema endoscopyOptions), ("physicianGlobalScore", subscoreSchema physicianGlobalOptions)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema),
      ("activityBand", Schema.stringEnum (#[ActivityBand.remission, .unclassified, .mild, .moderate, .severe].map ActivityBand.code))
    ] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Mayo
