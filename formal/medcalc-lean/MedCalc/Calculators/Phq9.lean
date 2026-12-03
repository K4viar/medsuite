module

public import MedCalc.OrdinalQuestion

@[expose] public section

namespace MedCalc.Calculators.Phq9

open MedCalc.Json MedCalc.Types

def calculatorId := "phq-9"
def clinicalVersion := "1.0.0"

def interest := OrdinalQuestion.twoWeekFrequency "interest"
  "Pouco interesse ou prazer em fazer as coisas"
def mood := OrdinalQuestion.twoWeekFrequency "mood"
  "Sentir-se para baixo, deprimido ou sem esperança"
def sleep := OrdinalQuestion.twoWeekFrequency "sleep"
  "Dificuldade para dormir, manter o sono ou dormir demais"
def energy := OrdinalQuestion.twoWeekFrequency "energy"
  "Cansaço ou falta de energia"
def appetite := OrdinalQuestion.twoWeekFrequency "appetite"
  "Pouco apetite ou comer em excesso"
def selfWorth := OrdinalQuestion.twoWeekFrequency "selfWorth"
  "Sentir-se mal consigo, achar que é um fracasso ou que decepcionou a si ou à família"
def concentration := OrdinalQuestion.twoWeekFrequency "concentration"
  "Dificuldade para se concentrar, por exemplo, ao ler ou assistir à televisão"
def psychomotor := OrdinalQuestion.twoWeekFrequency "psychomotor"
  "Mover-se ou falar devagar a ponto de outras pessoas notarem, ou ficar mais inquieto e agitado que o habitual"
def selfHarm := OrdinalQuestion.twoWeekFrequency "selfHarm"
  "Item 9. Pensar que seria melhor estar morto ou em se ferir de alguma forma"

def fields : Array (String × Value) := #[
  interest.field, mood.field, sleep.field, energy.field, appetite.field, selfWorth.field, concentration.field, psychomotor.field, selfHarm.field]

structure Input where
  interest : Fin interest.options.size
  mood : Fin mood.options.size
  sleep : Fin sleep.options.size
  energy : Fin energy.options.size
  appetite : Fin appetite.options.size
  selfWorth : Fin selfWorth.options.size
  concentration : Fin concentration.options.size
  psychomotor : Fin psychomotor.options.size
  selfHarm : Fin selfHarm.options.size
  functionalImpact : Option (Fin OrdinalQuestion.functionalImpact.options.size)

def parseInput (json : Value) : Option Input := do
  return ⟨← interest.read json, ← mood.read json, ← sleep.read json, ← energy.read json, ← appetite.read json, ← selfWorth.read json, ← concentration.read json, ← psychomotor.read json, ← selfHarm.read json, ← OrdinalQuestion.functionalImpact.readOptional json⟩

def score (input : Input) : Nat :=
  interest.points input.interest + mood.points input.mood + sleep.points input.sleep +
    energy.points input.energy + appetite.points input.appetite + selfWorth.points input.selfWorth +
    concentration.points input.concentration + psychomotor.points input.psychomotor + selfHarm.points input.selfHarm

theorem score_bounded (input : Input) : score input ≤ 27 := by
  have h0 : input.interest.val < 4 := input.interest.isLt
  have h1 : input.mood.val < 4 := input.mood.isLt
  have h2 : input.sleep.val < 4 := input.sleep.isLt
  have h3 : input.energy.val < 4 := input.energy.isLt
  have h4 : input.appetite.val < 4 := input.appetite.isLt
  have h5 : input.selfWorth.val < 4 := input.selfWorth.isLt
  have h6 : input.concentration.val < 4 := input.concentration.isLt
  have h7 : input.psychomotor.val < 4 := input.psychomotor.isLt
  have h8 : input.selfHarm.val < 4 := input.selfHarm.isLt
  simp only [score, OrdinalQuestion.points, interest, mood, sleep, energy, appetite, selfWorth, concentration, psychomotor, selfHarm, Nat.zero_add, Nat.one_mul, OrdinalQuestion.twoWeekFrequency]
  omega

def scoreBands : Array ScoreBand := #[
  ⟨"minimal", "Mínima", 0, 4, .success, none⟩,
  ⟨"mild", "Leve", 5, 9, .info, none⟩,
  ⟨"moderate", "Moderada", 10, 14, .warning, none⟩,
  ⟨"moderately-severe", "Moderadamente grave", 15, 19, .rose, some "Mod. grave"⟩,
  ⟨"severe", "Grave", 20, 27, .danger, none⟩]

def band (score : Nat) : ScoreBand :=
  (scoreBands.findRev? (fun entry => score ≥ entry.min)).getD scoreBands[0]

theorem band_partition : ∀ offset : Fin 28,
    let n := offset.val
    ((band n).key = "minimal" ↔ 0 ≤ n ∧ n ≤ 4) ∧
    ((band n).key = "mild" ↔ 5 ≤ n ∧ n ≤ 9) ∧
    ((band n).key = "moderate" ↔ 10 ≤ n ∧ n ≤ 14) ∧
    ((band n).key = "moderately-severe" ↔ 15 ≤ n ∧ n ≤ 19) ∧
    ((band n).key = "severe" ↔ 20 ≤ n ∧ n ≤ 27) := by
  simp only [band, scoreBands, Array.findRev?_eq_find?_reverse, ← Array.find?_toList, Array.toList_reverse]
  decide

def brazilianScreen (score : Nat) : Bool := score ≥ 9
def originalScreen (score : Nat) : Bool := score ≥ 10

theorem screening_cutoffs (n : Nat) :
    (brazilianScreen n = true ↔ 9 ≤ n) ∧ (originalScreen n = true ↔ 10 ≤ n) := by
  simp [brazilianScreen, originalScreen]

def safetyWarning (answer : Option (Fin selfHarm.options.size)) : ClinicalWarning :=
  match answer with
  | none => ⟨.caution, "Item 9 sem resposta. Os pensamentos de morte ou autolesão ainda não foram avaliados por este item."⟩
  | some response =>
    if response.val > 0 then
      ⟨.danger, "Item 9 positivo. Avalie imediatamente a segurança e o risco de suicídio, independentemente do escore total. Se houver risco iminente, acione a via de urgência."⟩
    else
      ⟨.info, "Item 9 sem frequência relatada. Sinais clínicos de risco ainda exigem avaliação de segurança."⟩

theorem positive_item_nine_is_danger (answer : Fin selfHarm.options.size) (positive : 0 < answer.val) :
    (safetyWarning (some answer)).level = .danger := by
  simp [safetyWarning, positive]

theorem missing_item_nine_is_caution : (safetyWarning none).level = .caution := rfl

def calculate (input : Option Input) (partialItemNine : Option (Fin selfHarm.options.size)) : SimpleClinicalResult :=
  let total := input.map score
  let category := total.map band
  let warning := safetyWarning (input.map (·.selfHarm) <|> partialItemNine)
  let urgent := warning.level == .danger
  let screenBr := total.map brazilianScreen
  let screenOriginal := total.map originalScreen
  let metric (label : String) (screen : Bool) : ResultMetric :=
    ⟨label, .str (if screen then "Rastreio positivo" else "Abaixo do limiar"), none⟩
  { title := "PHQ-9"
    value := (total.map fun n => DisplayValue.num (JsonNum.ofNat n)).getD (.str "Incompleto")
    unit := total.map fun _ => "/ 27 pontos"
    tone := if urgent then .danger else (category.map (·.tone)).getD .neutral
    metrics := total.map fun n => #[
      metric "Ministério da Saúde (≥9)" (brazilianScreen n),
      metric "Referência original (≥10)" (originalScreen n)
    ] ++ (input.bind (·.functionalImpact)).toArray.map (fun answer =>
      ⟨"Impacto funcional", .str OrdinalQuestion.functionalImpact.options[answer], none⟩)
    interpretation := {
      severity := if urgent then .critical else match category.map (·.key) with
        | some "severe" | some "moderately-severe" => .high
        | some "moderate" => .moderate
        | some "mild" => .low
        | _ => .none
      summary := match category with
        | some b => "Intensidade dos sintomas nas últimas duas semanas: " ++ b.label.toLower ++ "."
        | none => "Responda aos nove itens para obter o escore e o resultado de rastreio."
      recommendationLevel := if urgent then .urgent else if screenBr == some true then .consider else .none
      recommendations := if screenBr == some true then #["Avalie clinicamente a possibilidade de episódio depressivo."] else #[]
      warnings := #[warning] }
    extraFields := #[
      ("score", (total.map Value.ofNat).getD .null),
      ("severityBand", (category.map fun b => Value.str b.key).getD .null),
      ("brazilianScreenPositive", (screenBr.map Value.bool).getD .null),
      ("originalScreenPositive", (screenOriginal.map Value.bool).getD .null),
      ("itemNineStatus", .str (if urgent then "positive" else if warning.level == .caution then "unanswered" else "negative"))] }

theorem positive_item_nine_is_urgent_when_incomplete (answer : Fin selfHarm.options.size) (positive : 0 < answer.val) :
    (calculate none (some answer)).interpretation.recommendationLevel = .urgent := by
  simp [calculate, safetyWarning, positive]

theorem positive_item_nine_is_urgent (input : Input) (positive : 0 < input.selfHarm.val) :
    (calculate (some input) none).interpretation.recommendationLevel = .urgent := by
  simp [calculate, safetyWarning, positive]

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["score-bounded", "symptom-band-partition", "distinct-screening-cutoffs", "item-nine-alert-without-total"],
    #["O PHQ-9 auxilia rastreio e avaliação clínica. A resposta ao item 9 exige avaliação de segurança quando indicada."]⟩

def evaluateJson (json : Value) : Value :=
  let respond (result : SimpleClinicalResult) := okEnvelope calculatorId clinicalVersion verification result.toJson
  let invalid := errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Use respostas inteiras de 0 a 3. Deixe os itens sem resposta fora da entrada."
  match json with
  | .obj _ =>
    match parseInput json with
    | some input => respond (calculate (some input) none)
    | none =>
      let questions := #[interest, mood, sleep, energy, appetite, selfWorth, concentration, psychomotor, selfHarm,
        OrdinalQuestion.functionalImpact]
      if questions.all (fun q => (q.readOptional json).isSome) then respond (calculate none (selfHarm.read json))
      else invalid
  | _ => invalid

def references : Array EvidenceSource := #[
  ⟨"kroenke", "Kroenke K et al. J Gen Intern Med. 2001;16(9):606–613.", "https://onlinelibrary.wiley.com/doi/full/10.1046/j.1525-1497.2001.016009606.x", "2001", none⟩,
  ⟨"santos", "Santos IS et al. Cad Saúde Pública. 2013;29(8):1533–1543.", "https://www.scielosp.org/pdf/csp/2013.v29n8/1533-1543/pt", "2013", none⟩,
  ⟨"ms-screening", "Ministério da Saúde. Linha de Cuidado para Depressão no Adulto. Avaliação e conduta.", "https://linhasdecuidado.saude.gov.br/portal/depressao/unidade-hospitalar-especializada/avaliacao-conduta/", "Edição web consultada em 2026-11-22", none⟩,
  ⟨"ms-safety", "Ministério da Saúde. Linha de Cuidado para Depressão no Adulto. Manejo inicial na APS.", "https://linhasdecuidado.saude.gov.br/portal/depressao/unidade-de-atencao-primaria/manejo-inicial-conduta/index.php/", "Edição web consultada em 2026-11-22", none⟩,
  ⟨"dha", "Defense Health Agency. DHA-AI 6025.04. Depression and Suicide Risk Screening in Primary Care.", "https://health.mil/-/media/Files/MHS/Policy-Files/SignedandDatedDHAAI602504DepressionSuicideRiskScreening.ashx", "25 de janeiro de 2022", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "symptom-score", kind := .formula
        statement := "Some nove respostas de 0 a 3 pela frequência nas últimas duas semanas. As faixas são 0–4, 5–9, 10–14, 15–19 e 20–27."
        sources := #[⟨"kroenke", "Tabelas 1 e 2"⟩]
        declarations := #["MedCalc.Calculators.Phq9.fields", "MedCalc.Calculators.Phq9.score", "MedCalc.Calculators.Phq9.scoreBands", "MedCalc.Calculators.Phq9.band"]
        theorems := #["MedCalc.Calculators.Phq9.score_bounded", "MedCalc.Calculators.Phq9.band_partition"]
        support := .sourceVerified
        notes := "Os itens e a escala de frequência estão na Tabela 1. A Tabela 2 lista as cinco faixas." },
      { id := "screening-cutoffs", kind := .classification
        statement := "A Linha de Cuidado do Ministério da Saúde considera positivo o rastreio a partir de 9 pontos. A referência original caracteriza o corte de 10 pontos."
        sources := #[⟨"kroenke", "Tabela 3 e resumo, resultados"⟩, ⟨"santos", "Tabela 2, linha ≥9"⟩, ⟨"ms-screening", "Primeiro parágrafo de Avaliação e conduta"⟩]
        declarations := #["MedCalc.Calculators.Phq9.brazilianScreen", "MedCalc.Calculators.Phq9.originalScreen", "MedCalc.Calculators.Phq9.calculate"]
        theorems := #["MedCalc.Calculators.Phq9.screening_cutoffs"]
        support := .sourceVerified
        notes := "A tabela de Pelotas e a linha oficial usam ≥9. O resultado apresenta as duas referências separadas da intensidade dos sintomas." },
      { id := "item-nine", kind := .recommendation
        statement := "Qualquer frequência positiva no item 9 exige avaliação imediata de segurança e risco de suicídio, independentemente do total. Risco iminente exige a via de urgência."
        sources := #[⟨"dha", "Figura 1, ramo positivo do item 9, p. 9"⟩, ⟨"ms-safety", "Avaliação do Risco de Suicídio"⟩]
        declarations := #["MedCalc.Calculators.Phq9.safetyWarning", "MedCalc.Calculators.Phq9.calculate"]
        theorems := #["MedCalc.Calculators.Phq9.positive_item_nine_is_danger",
          "MedCalc.Calculators.Phq9.positive_item_nine_is_urgent_when_incomplete",
          "MedCalc.Calculators.Phq9.positive_item_nine_is_urgent"]
        support := .sourceVerified
        notes := "O fluxo DHA avalia o item 9 antes de decidir pelo total. O Ministério da Saúde detalha avaliação clínica e encaminhamento de urgência conforme risco." },
      { id := "incomplete", kind := .implementation
        statement := "A rota /calculator/phq-9 exige os nove itens para o total e apresenta o estado de segurança mesmo durante o preenchimento."
        sources := #[]
        declarations := #["MedCalc.Calculators.Phq9.calculatorId", "MedCalc.Calculators.Phq9.evaluateJson", "MedCalc.Calculators.Phq9.calculate", "MedCalc.Calculators.Phq9.safetyWarning"]
        theorems := #["MedCalc.Calculators.Phq9.missing_item_nine_is_caution"]
        support := .projectDecision
        notes := "Ausência do item 9 só informa que o item não foi avaliado. Resposta zero também não dispensa a avaliação de sinais clínicos de risco." }]
    publicDocs := #[{
      claimIds := #["symptom-score", "screening-cutoffs", "item-nine", "incomplete"]
      method := "Questionário de frequência de sintomas depressivos, com rastreio e alerta de segurança."
      population := "Adultos, com referência ao período das últimas duas semanas."
      variant := "PHQ-9 de Kroenke et al. (2001) com rastreio do Ministério da Saúde exibido ao lado do corte original."
      inputs := #[
        ⟨"Interesse, humor, sono, energia, apetite, autoestima, concentração e atividade psicomotora", "0–3 por item", none⟩,
        ⟨"Pensamentos de morte ou autolesão (item 9)", "0–3", some "A resposta alimenta o alerta de segurança separadamente do escore."⟩,
        ⟨"Impacto funcional", "resposta opcional", some "Fica fora da soma."⟩]
      calculation := "Some as nove respostas de frequência. O escore varia de 0 a 27."
      thresholds := "0–4 mínima, 5–9 leve, 10–14 moderada, 15–19 moderadamente grave, 20–27 grave. Rastreio positivo pelo Ministério da Saúde em ≥9 e pela referência original em ≥10."
      interpretation := "Rastreio positivo sugere avaliação clínica. Qualquer frequência positiva no item 9 exige avaliação imediata de segurança e risco de suicídio. Risco iminente exige a via de urgência."
      limitations := "Os nove itens são necessários para o total. Sem resposta no item 9, a segurança ainda não foi avaliada por esse item. Resposta zero não dispensa avaliação diante de sinais clínicos."
      sources := #[
        ⟨"kroenke", .evidence "kroenke" none none, "definition", #["inputs", "calculation", "thresholds"], "relevant-content-checked", "2026-11-22", "Tabelas 1–3 conferidas na edição integral do artigo também indexado no PMC1495268."⟩,
        ⟨"santos", .evidence "santos" none none, "context", #["thresholds", "population"], "relevant-content-checked", "2026-11-22", "Tabela 2, p. 1538, distingue ≥9 de ≥10."⟩,
        ⟨"ms-screening", .evidence "ms-screening" none none, "definition", #["thresholds", "interpretation"], "relevant-content-checked", "2026-11-22", "O início da página explicita rastreio positivo a partir de 9 pontos."⟩,
        ⟨"ms-safety", .evidence "ms-safety" none none, "context", #["interpretation"], "relevant-content-checked", "2026-11-22", "Seção Avaliação do Risco de Suicídio conferida para avaliação clínica e encaminhamento conforme risco."⟩,
        ⟨"dha", .evidence "dha" none none, "definition", #["interpretation"], "relevant-content-checked", "2026-11-22", "Figura 1, p. 9. Qualquer frequência positiva no item 9 segue fluxo próprio, anterior à decisão pelo total."⟩]
      correspondence := ⟨"matched", "Preserva as faixas de intensidade originais e distingue o corte nacional, o corte original e a avaliação do item 9."⟩
      discrepancies := #[
        ⟨"Limiar de rastreio", "O resumo indexado do estudo de Pelotas traz >9. A Tabela 2 e a Linha de Cuidado usam ≥9.", #["santos", "ms-screening"], "Notação diferente na publicação e limiar operacional explícito na linha nacional.", "Adota ≥9 para o rastreio brasileiro."⟩]
    }] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "PHQ-9", category := "habits-screening-prevention"
    description := "Rastreio de sintomas depressivos em nove itens para adultos, com alerta de segurança do item 9."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := Schema.object #[] (fields.push OrdinalQuestion.functionalImpact.field)
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", .obj #[("type", .arr #[.str "integer", .str "null"]), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat 27)]),
      ("severityBand", .obj #[("type", .arr #[.str "string", .str "null"])]),
      ("brazilianScreenPositive", .obj #[("type", .arr #[.str "boolean", .str "null"])]),
      ("originalScreenPositive", .obj #[("type", .arr #[.str "boolean", .str "null"])]),
      ("itemNineStatus", Schema.stringEnum #["unanswered", "negative", "positive"])]
      (.obj #[("type", .arr #[.str "integer", .str "string"])])
    scoreBands,
    evaluate := evaluateJson }

end MedCalc.Calculators.Phq9
