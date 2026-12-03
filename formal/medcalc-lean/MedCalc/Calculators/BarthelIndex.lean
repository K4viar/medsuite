module

public import MedCalc.OrdinalQuestion

@[expose] public section

namespace MedCalc.Calculators.BarthelIndex

open MedCalc.Json MedCalc.Types

def calculatorId := "barthel-index"
def clinicalVersion := "1.0.0"

def feeding : OrdinalQuestion :=
  { key := "feeding", label := "Alimentação"
    options := #[
      "Não consegue alimentar-se sem ajuda substancial",
      "Alimenta-se com ajuda para cortar, preparar os alimentos no prato ou manusear utensílios",
      "Alimenta-se sozinho com a comida ao alcance, inclusive corta os alimentos e usa os utensílios"]
    step := 5 }

def transfer : OrdinalQuestion :=
  { key := "transfer", label := "Transferência cama-cadeira"
    options := #[
      "Não consegue transferir-se ou manter-se sentado",
      "Senta-se sem apoio e precisa de grande ajuda para transferir-se",
      "Transfere-se com ajuda mínima ou supervisão",
      "Faz toda a transferência e volta à cama sem ajuda, inclusive prepara a cadeira e ajusta os apoios"]
    step := 5 }

def grooming : OrdinalQuestion :=
  { key := "grooming", label := "Higiene pessoal"
    options := #[
      "Precisa de ajuda com a higiene pessoal",
      "Lava o rosto e as mãos, penteia-se, escova os dentes e faz a barba quando aplicável, sem ajuda"]
    step := 5 }

def toilet : OrdinalQuestion :=
  { key := "toilet", label := "Uso do vaso sanitário"
    options := #[
      "Depende de ajuda substancial para usar o vaso",
      "Realiza parte da tarefa e precisa de ajuda para equilíbrio, roupas ou higiene",
      "Usa o vaso, ajusta as roupas e faz a higiene sem ajuda. Se usa comadre, consegue esvaziá-la e limpá-la"]
    step := 5 }

def bathing : OrdinalQuestion :=
  { key := "bathing", label := "Banho"
    options := #[
      "Precisa de ajuda para tomar banho",
      "Toma banho de banheira, chuveiro ou esponja sem ajuda ou supervisão"]
    step := 5 }

def mobility : OrdinalQuestion :=
  { key := "mobility", label := "Mobilidade em superfície plana"
    options := #[
      "Não atinge os critérios de marcha ou cadeira de rodas",
      "Não deambula e percorre pelo menos 50 jardas (45,72 m) em cadeira de rodas sem ajuda, contorna obstáculos, vira e posiciona a cadeira",
      "Caminha pelo menos 50 jardas (45,72 m) com pouca ajuda ou supervisão",
      "Caminha pelo menos 50 jardas (45,72 m) sem ajuda ou supervisão. Maneja órteses, próteses, bengala, muletas ou andador sem rodas se necessários"]
    step := 5 }

def stairs : OrdinalQuestion :=
  { key := "stairs", label := "Escadas"
    options := #[
      "Não consegue subir e descer um lance de escadas",
      "Sobe e desce com ajuda ou supervisão",
      "Sobe e desce um lance sem ajuda ou supervisão e transporta o dispositivo de marcha se necessário"]
    step := 5 }

def dressing : OrdinalQuestion :=
  { key := "dressing", label := "Vestir-se"
    options := #[
      "Realiza menos da metade da tarefa",
      "Realiza pelo menos metade da tarefa com ajuda",
      "Veste-se e despe-se sem ajuda, inclusive fecha roupas, calça sapatos e coloca órteses quando prescritas"]
    step := 5 }

def bowel : OrdinalQuestion :=
  { key := "bowel", label := "Continência fecal"
    options := #[
      "Incontinência frequente ou dependência no manejo intestinal",
      "Tem acidentes ocasionais ou precisa de ajuda com supositório ou enema",
      "Controla as evacuações e maneja supositórios ou enemas sozinho quando necessários"]
    step := 5 }

def bladder : OrdinalQuestion :=
  { key := "bladder", label := "Continência urinária"
    options := #[
      "Incontinência frequente ou dependência no manejo urinário",
      "Tem acidentes ocasionais ou precisa de ajuda com dispositivo coletor",
      "Controla a urina dia e noite e maneja sozinho o dispositivo coletor quando necessário"]
    step := 5 }

def fields : Array (String × Value) := #[
  feeding.field, transfer.field, grooming.field, toilet.field, bathing.field, mobility.field, stairs.field, dressing.field, bowel.field, bladder.field]

structure Input where
  feeding : Fin feeding.options.size
  transfer : Fin transfer.options.size
  grooming : Fin grooming.options.size
  toilet : Fin toilet.options.size
  bathing : Fin bathing.options.size
  mobility : Fin mobility.options.size
  stairs : Fin stairs.options.size
  dressing : Fin dressing.options.size
  bowel : Fin bowel.options.size
  bladder : Fin bladder.options.size

def parseInput (json : Value) : Option Input := do
  return ⟨← feeding.read json, ← transfer.read json, ← grooming.read json, ← toilet.read json, ← bathing.read json, ← mobility.read json, ← stairs.read json, ← dressing.read json, ← bowel.read json, ← bladder.read json⟩

def score (input : Input) : Nat :=
  feeding.points input.feeding + transfer.points input.transfer + grooming.points input.grooming +
    toilet.points input.toilet + bathing.points input.bathing + mobility.points input.mobility +
    stairs.points input.stairs + dressing.points input.dressing + bowel.points input.bowel +
    bladder.points input.bladder

theorem score_domain (input : Input) : score input ≤ 100 ∧ score input % 5 = 0 := by
  have h0 : input.feeding.val < 3 := input.feeding.isLt
  have h1 : input.transfer.val < 4 := input.transfer.isLt
  have h2 : input.grooming.val < 2 := input.grooming.isLt
  have h3 : input.toilet.val < 3 := input.toilet.isLt
  have h4 : input.bathing.val < 2 := input.bathing.isLt
  have h5 : input.mobility.val < 4 := input.mobility.isLt
  have h6 : input.stairs.val < 3 := input.stairs.isLt
  have h7 : input.dressing.val < 3 := input.dressing.isLt
  have h8 : input.bowel.val < 3 := input.bowel.isLt
  have h9 : input.bladder.val < 3 := input.bladder.isLt
  simp only [score, OrdinalQuestion.points, feeding, transfer, grooming, toilet, bathing, mobility, stairs, dressing, bowel, bladder, Nat.zero_add]
  omega

def scoreBands : Array ScoreBand := #[
  ⟨"no-points", "Nenhum ponto nas dez atividades", 0, 0, .danger, some "Nenhum ponto"⟩,
  ⟨"assistance", "Alguma assistência ou limitação nas atividades avaliadas", 5, 95, .warning, some "Assistência ou limitação"⟩,
  ⟨"independent", "Independência nas atividades avaliadas", 100, 100, .success, some "Independência"⟩]

def band (n : Nat) : ScoreBand :=
  (scoreBands.findRev? (fun entry => n ≥ entry.min)).getD scoreBands[0]

theorem band_partition : ∀ points : Fin 21,
    let n := 5 * points.val
    ((band n).key = "no-points" ↔ n = 0) ∧
    ((band n).key = "assistance" ↔ 5 ≤ n ∧ n ≤ 95) ∧
    ((band n).key = "independent" ↔ n = 100) := by
  simp only [band, scoreBands, Array.findRev?_eq_find?_reverse, ← Array.find?_toList, Array.toList_reverse]
  decide

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let category := band total
  { title := "Índice de Barthel"
    value := .num (JsonNum.ofNat total)
    unit := some "/ 100 pontos"
    tone := category.tone
    interpretation := {
      severity := .none
      summary := category.label ++ "."
      recommendationLevel := .notApplicable
      recommendations := #[]
      warnings := #[⟨.info, "Interprete o perfil de cada atividade. Um total de 100 descreve independência nas atividades avaliadas e, sozinho, não determina capacidade para morar sem apoio."⟩] }
    breakdown := some #[
      feeding.breakdown input.feeding, transfer.breakdown input.transfer,
      grooming.breakdown input.grooming, toilet.breakdown input.toilet,
      bathing.breakdown input.bathing, mobility.breakdown input.mobility,
      stairs.breakdown input.stairs, dressing.breakdown input.dressing,
      bowel.breakdown input.bowel, bladder.breakdown input.bladder]
    extraFields := #[("score", Value.ofNat total), ("dependencyBand", .str category.key)] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["score-0-to-100-in-steps-of-5", "functional-band-partition"],
    #["A avaliação depende do desempenho observado nas atividades e das condições em que foram realizadas."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Selecione uma opção válida para cada uma das dez atividades."

def references : Array EvidenceSource := #[
  ⟨"mahoney", "Mahoney FI, Barthel DW. Md State Med J. 1965;14:61–65.", "https://wiki.ihe.net/images/2/22/Barthel_reprint.pdf", "1965, reimpressão autorizada", none⟩,
  ⟨"shah", "Shah S et al. J Clin Epidemiol. 1989;42(8):703–709.", "https://pubmed.ncbi.nlm.nih.gov/2760661/", "1989", none⟩,
  ⟨"minosso", "Minosso JSM et al. Acta Paul Enferm. 2010;23(2):218–223.", "https://www.scielo.br/j/ape/a/7n8WhRb6Wvcs3QdrWx3ywJn/?lang=pt", "2010", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "original-weights", kind := .formula
        statement := "Some os dez itens de autocuidado e mobilidade nos pesos da versão original. O total vai de 0 a 100 em múltiplos de cinco."
        sources := #[⟨"mahoney", "Barthel Index e Definition and Discussion of Scoring, itens 1–10"⟩]
        declarations := #["MedCalc.Calculators.BarthelIndex.fields", "MedCalc.Calculators.BarthelIndex.score", "MedCalc.Calculators.BarthelIndex.calculate"]
        theorems := #["MedCalc.Calculators.BarthelIndex.score_domain"]
        support := .sourceVerified
        notes := "Conferidos os pesos, os dez domínios, a ajuda mínima e a necessidade de registrar o desempenho por atividade." },
      { id := "mobility", kind := .classification
        statement := "Marcha e cadeira de rodas são alternativas no mesmo item. A distância original é de pelo menos 50 jardas, equivalentes a 45,72 m."
        sources := #[⟨"mahoney", "Definition and Discussion of Scoring, itens 6 e 6a"⟩]
        declarations := #["MedCalc.Calculators.BarthelIndex.mobility", "MedCalc.Calculators.BarthelIndex.calculate"]
        support := .sourceVerified
        notes := "A cadeira de rodas vale 5 se a pessoa não deambula, percorre a distância e faz as manobras sem ajuda. Marcha usa os critérios originais de apoio." },
      { id := "functional-description", kind := .implementation
        statement := "O modo barthel-index da suíte functional-performance-status exibe 0 como nenhum ponto, 5–95 como assistência ou limitação e 100 como independência nas atividades avaliadas."
        sources := #[⟨"mahoney", "Barthel Index, parágrafo após a tabela"⟩, ⟨"shah", "Registro bibliográfico da modificação do instrumento"⟩]
        declarations := #["MedCalc.Calculators.BarthelIndex.calculatorId", "MedCalc.Calculators.BarthelIndex.parseInput", "MedCalc.Calculators.BarthelIndex.scoreBands", "MedCalc.Calculators.BarthelIndex.calculate"]
        theorems := #["MedCalc.Calculators.BarthelIndex.band_partition"]
        support := .projectDecision
        notes := "As três faixas são descritores do aplicativo. O escore máximo não determina capacidade de morar sem apoio. A adaptação de Shah é uma variante distinta." }]
    publicDocs := #[{
      toolId := some calculatorId
      claimIds := #["original-weights", "mobility", "functional-description"]
      method := "Índice funcional de dez atividades básicas de autocuidado e mobilidade."
      population := "Pessoas submetidas à avaliação funcional com base no desempenho observado."
      variant := "Índice de Barthel original de 1965."
      inputs := #[
        ⟨"Alimentação, uso do vaso, escadas, vestuário, continência fecal e urinária", "0, 5 ou 10 por item", none⟩,
        ⟨"Transferência cama-cadeira e mobilidade", "0, 5, 10 ou 15 por item", some "Em mobilidade, escolha marcha ou cadeira segundo a capacidade observada. Use pelo menos 50 jardas (45,72 m)."⟩,
        ⟨"Higiene pessoal e banho", "0 ou 5 por item", none⟩]
      calculation := "Some os pesos das dez respostas. O total vai de 0 a 100 em múltiplos de cinco."
      thresholds := "0: nenhum ponto nas dez atividades. 5–95: alguma assistência ou limitação. 100: independência nas atividades avaliadas."
      interpretation := "Leia o perfil por item. A pontuação máxima descreve as atividades avaliadas, e morar sem apoio requer avaliação própria."
      limitations := "Um item ausente impede a soma. A adaptação brasileira de Minosso et al. usa 50 m para marcha. Este modo mantém 50 jardas."
      sources := #[
        ⟨"mahoney", .evidence "mahoney" none none, "definition", #["method", "inputs", "calculation", "interpretation"], "relevant-content-checked", "2026-11-22", "Tabela Barthel Index e Definition and Discussion of Scoring conferidas na reimpressão. PMID 14258950."⟩,
        ⟨"shah", .evidence "shah" none none, "context", #["variant"], "metadata-checked", "2026-11-22", "Referência da modificação do índice, identificada pelo DOI 10.1016/0895-4356(89)90065-6."⟩,
        ⟨"minosso", .evidence "minosso" none none, "context", #["variant", "population"], "relevant-content-checked", "2026-11-22", "Métodos, item Deambulação, apresenta a referência de 50 m na adaptação brasileira."⟩]
      correspondence := ⟨"matched", "Preserva os itens e os pesos da versão original. Os descritores da faixa intermediária são uma escolha de apresentação."⟩
      discrepancies := #[
        ⟨"Distância para marcha", "O original usa pelo menos 50 jardas. A adaptação brasileira usa 50 m.", #["mahoney", "minosso"], "Diferença entre versões.", "Mantém 50 jardas na versão original."⟩]
    }] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "Índice de Barthel", category := "functional-palliative"
    description := "Avalia independência em dez atividades básicas pela versão original do Índice de Barthel."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := Schema.object fields
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.boundedNat 0 100),
      ("dependencyBand", Schema.stringEnum (scoreBands.map (·.key)))] Schema.integer
    scoreBands,
    evaluate := evaluateJson }

end MedCalc.Calculators.BarthelIndex
