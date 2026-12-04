module

public import MedCalc.OrdinalQuestion

@[expose] public section

namespace MedCalc.Calculators.KatzAdl

open MedCalc.Json MedCalc.Types

def calculatorId := "katz-adl"
def clinicalVersion := "1.0.0"

def bathing : OrdinalQuestion :=
  { key := "bathing", label := "Banho"
    options := #[
      "Dependente. Precisa de ajuda em mais de uma parte do corpo, para entrar ou sair do banho ou para todo o banho",
      "Independente. Toma banho sozinho ou recebe ajuda em apenas uma parte do corpo"] }

def dressing : OrdinalQuestion :=
  { key := "dressing", label := "Vestir-se"
    options := #[
      "Dependente. Precisa de ajuda para se vestir ou precisa ser vestido",
      "Independente. Pega, veste e fecha as roupas sem ajuda. Pode receber ajuda para amarrar os sapatos"] }

def toileting : OrdinalQuestion :=
  { key := "toileting", label := "Uso do banheiro"
    options := #[
      "Dependente. Precisa de ajuda para transferir-se ou fazer a higiene, ou usa comadre ou cadeira sanitária",
      "Independente. Vai ao vaso, senta e levanta, arruma as roupas e faz a higiene sem ajuda"] }

def transferring : OrdinalQuestion :=
  { key := "transferring", label := "Transferência"
    options := #[
      "Dependente. Precisa da ajuda de outra pessoa para se transferir ou é transferido por terceiros",
      "Independente. Entra e sai da cama ou cadeira sem ajuda de outra pessoa. Pode usar dispositivo mecânico"] }

def continence : OrdinalQuestion :=
  { key := "continence", label := "Continência"
    options := #[
      "Dependente. Incontinência urinária ou fecal, parcial ou total",
      "Independente. Tem controle completo da urina e das fezes"] }

def feeding : OrdinalQuestion :=
  { key := "feeding", label := "Alimentação"
    options := #[
      "Dependente. Precisa de ajuda para se alimentar ou recebe nutrição parenteral",
      "Independente. Leva a comida do prato à boca sem ajuda. Outra pessoa pode preparar a refeição"] }

def fields : Array (String × Value) := #[
  bathing.field, dressing.field, toileting.field, transferring.field, continence.field, feeding.field]

structure Input where
  bathing : Fin bathing.options.size
  dressing : Fin dressing.options.size
  toileting : Fin toileting.options.size
  transferring : Fin transferring.options.size
  continence : Fin continence.options.size
  feeding : Fin feeding.options.size

def parseInput (json : Value) : Option Input := do
  return ⟨← bathing.read json, ← dressing.read json, ← toileting.read json, ← transferring.read json, ← continence.read json, ← feeding.read json⟩

def score (input : Input) : Nat :=
  bathing.points input.bathing + dressing.points input.dressing + toileting.points input.toileting +
    transferring.points input.transferring + continence.points input.continence + feeding.points input.feeding

theorem score_bounded (input : Input) : score input ≤ 6 := by
  have h0 : input.bathing.val < 2 := input.bathing.isLt
  have h1 : input.dressing.val < 2 := input.dressing.isLt
  have h2 : input.toileting.val < 2 := input.toileting.isLt
  have h3 : input.transferring.val < 2 := input.transferring.isLt
  have h4 : input.continence.val < 2 := input.continence.isLt
  have h5 : input.feeding.val < 2 := input.feeding.isLt
  simp only [score, OrdinalQuestion.points, bathing, dressing, toileting, transferring, continence, feeding, Nat.zero_add, Nat.one_mul]
  omega

def scoreBands : Array ScoreBand := #[
  ⟨"severe", "Comprometimento grave", 0, 2, .danger, some "Grave"⟩,
  ⟨"three", "3 atividades independentes", 3, 3, .neutral, some "3 independentes"⟩,
  ⟨"moderate", "Comprometimento moderado", 4, 4, .warning, some "Moderado"⟩,
  ⟨"five", "5 atividades independentes", 5, 5, .neutral, some "5 independentes"⟩,
  ⟨"full-function", "Função plena", 6, 6, .success, none⟩]

def band (score : Nat) : ScoreBand :=
  (scoreBands.findRev? (fun entry => score ≥ entry.min)).getD scoreBands[0]

theorem band_partition : ∀ offset : Fin 7,
    let n := offset.val
    ((band n).key = "severe" ↔ 0 ≤ n ∧ n ≤ 2) ∧
    ((band n).key = "three" ↔ 3 ≤ n ∧ n ≤ 3) ∧
    ((band n).key = "moderate" ↔ 4 ≤ n ∧ n ≤ 4) ∧
    ((band n).key = "five" ↔ 5 ≤ n ∧ n ≤ 5) ∧
    ((band n).key = "full-function" ↔ 6 ≤ n ∧ n ≤ 6) := by
  simp only [band, scoreBands, Array.findRev?_eq_find?_reverse, ← Array.find?_toList, Array.toList_reverse]
  decide

def directionWarning : ClinicalWarning :=
  ⟨.caution, "Nesta versão HIGN, o total conta atividades independentes. A Linha de Cuidado de Demência do Ministério da Saúde conta dependências, com 0 para independência em todas as atividades e 6 para dependência em todas."⟩

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let dependent := 6 - total
  let category := band total
  { title := "Escala de Katz"
    value := .num (JsonNum.ofNat total)
    unit := some "/ 6 pontos"
    tone := category.tone
    metrics := some #[
      ⟨"Atividades independentes", .num (JsonNum.ofNat total), none⟩,
      ⟨"Atividades dependentes", .num (JsonNum.ofNat dependent), none⟩]
    interpretation := {
      severity := match category.key with
        | "severe" => .high
        | "moderate" => .moderate
        | _ => .none
      summary := if category.key == "three" || category.key == "five" then
        s!"{total} de 6 atividades realizadas com independência."
        else category.label ++ " pela interpretação HIGN."
      recommendationLevel := .notApplicable
      recommendations := #[]
      warnings := #[directionWarning] }
    breakdown := some #[
      bathing.breakdown input.bathing, dressing.breakdown input.dressing,
      toileting.breakdown input.toileting, transferring.breakdown input.transferring,
      continence.breakdown input.continence, feeding.breakdown input.feeding]
    extraFields := #[("score", Value.ofNat total), ("dependentCount", Value.ofNat dependent),
      ("functionalBand", if category.tone == .neutral then .null else .str category.key)] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["independent-activity-count-bounded", "hign-interpretation-partition"],
    #["A classificação depende da observação do desempenho habitual."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Informe se cada uma das seis atividades é independente ou dependente."

def references : Array EvidenceSource := #[
  ⟨"katz", "Katz S et al. JAMA. 1963;185(12):914–919.", "https://jamanetwork.com/journals/jama/article-abstract/666768", "1963", none⟩,
  ⟨"hign-form", "Hartford Institute for Geriatric Nursing. Katz Index of Independence in Activities of Daily Living. Formulário.", "https://hign.org/sites/default/files/2020-06/Try_This_General_Assessment_2.pdf", "Revisão de 2019, n.º 2", none⟩,
  ⟨"hign", "Hartford Institute for Geriatric Nursing. Katz Index of Independence in Activities of Daily Living. Interpretação.", "https://hign.org/consultgeri/try-this-series/katz-index-independence-activities-daily-living-adl", "Try This n.º 2, revisão de 2019", none⟩,
  ⟨"ms", "Ministério da Saúde. Linha de Cuidado de Demência. Diagnóstico precoce.", "https://linhasdecuidado.saude.gov.br/portal/demencia/atencao-especializada/diagnostico-precoce/", "Edição web consultada em 2026-11-22", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "hign-sum", kind := .formula
        statement := "A versão numérica HIGN atribui 1 à independência e 0 à dependência em cada uma das seis atividades."
        sources := #[⟨"hign-form", "Formulário, p. 2, Activities, Independence e Dependence"⟩]
        declarations := #["MedCalc.Calculators.KatzAdl.fields", "MedCalc.Calculators.KatzAdl.score"]
        theorems := #["MedCalc.Calculators.KatzAdl.score_bounded"]
        support := .sourceVerified
        notes := "Os critérios específicos e as ajudas permitidas foram comparados com as seis linhas do formulário." },
      { id := "hign-interpretation", kind := .classification
        statement := "O HIGN descreve 6 como função plena, 4 como comprometimento moderado e 2 ou menos como comprometimento grave."
        sources := #[⟨"hign", "BEST TOOL"⟩]
        declarations := #["MedCalc.Calculators.KatzAdl.scoreBands", "MedCalc.Calculators.KatzAdl.band", "MedCalc.Calculators.KatzAdl.calculate"]
        theorems := #["MedCalc.Calculators.KatzAdl.band_partition"]
        support := .sourceVerified
        notes := "A fonte explicita os três níveis, sem descritor adicional para 3 e 5." },
      { id := "direction", kind := .classification
        statement := "O total HIGN aumenta com a independência. A Linha de Cuidado de Demência do Ministério da Saúde conta dependências, com 0 para independência plena e 6 para dependência em todas."
        sources := #[⟨"hign-form", "Formulário, p. 2, Total Points"⟩, ⟨"ms", "Escala de Katz, Interpretação da escala"⟩]
        declarations := #["MedCalc.Calculators.KatzAdl.directionWarning", "MedCalc.Calculators.KatzAdl.calculate"]
        support := .sourceVerified
        notes := "A direção das duas contagens e seus extremos foram conferidos diretamente." },
      { id := "neutral-and-route", kind := .implementation
        statement := "O modo katz-adl da suíte functional-performance-status exige as seis respostas. Mostra 3 e 5 como contagens sem rótulo clínico de comprometimento."
        sources := #[]
        declarations := #["MedCalc.Calculators.KatzAdl.calculatorId", "MedCalc.Calculators.KatzAdl.parseInput", "MedCalc.Calculators.KatzAdl.scoreBands", "MedCalc.Calculators.KatzAdl.calculate"]
        theorems := #["MedCalc.Calculators.KatzAdl.band_partition"]
        support := .projectDecision
        notes := "A interface identifica a variante HIGN e não extrapola o rótulo para os totais intermediários." }]
    publicDocs := #[{
      toolId := some calculatorId
      claimIds := #["hign-sum", "hign-interpretation", "direction", "neutral-and-route"]
      method := "Contagem de atividades básicas executadas com independência."
      population := "Pessoas idosas em âmbito comunitário ou em serviços de saúde."
      variant := "Versão numérica de independência HIGN de 0 a 6."
      inputs := #[
        ⟨"Banho, vestuário, uso do banheiro e transferência", "0 ou 1 por item", some "Registre o desempenho habitual e as ajudas permitidas pelo formulário."⟩,
        ⟨"Continência e alimentação", "0 ou 1 por item", some "Continência exige controle fecal e urinário. O preparo da refeição por outra pessoa é permitido."⟩]
      calculation := "Some 1 por atividade independente e 0 por atividade dependente."
      thresholds := "6: função plena. 4: comprometimento moderado. 0–2: comprometimento grave. 3 e 5: contagem de atividades independentes e dependentes."
      interpretation := "Escore maior indica mais independência no HIGN. A variante da Linha de Cuidado de Demência do Ministério da Saúde aumenta conforme as dependências."
      limitations := "A classificação exige seis respostas explícitas. Ajuda pessoal e dispositivos são avaliados conforme os critérios de cada item."
      sources := #[
        ⟨"katz", .evidence "katz" none none, "context", #["method"], "metadata-checked", "2026-11-22", "Publicação histórica localizada. A versão numérica adotada é a do HIGN."⟩,
        ⟨"hign-form", .evidence "hign-form" none none, "definition", #["inputs", "calculation"], "relevant-content-checked", "2026-11-22", "Página 2 conferida quanto aos critérios de independência das seis atividades."⟩,
        ⟨"hign", .evidence "hign" none none, "definition", #["thresholds", "interpretation"], "relevant-content-checked", "2026-11-22", "A seção BEST TOOL caracteriza expressamente 6, 4 e 2 ou menos."⟩,
        ⟨"ms", .evidence "ms" none none, "context", #["variant", "limitations"], "relevant-content-checked", "2026-11-22", "A seção Escala de Katz conta dependências e explicita os sete níveis de 0 a 6."⟩]
      correspondence := ⟨"matched", "Usa as âncoras de independência e os descritores explicitados pelo HIGN."⟩
      discrepancies := #[
        ⟨"Sentido do escore", "O HIGN conta independências. A Linha de Cuidado de Demência conta dependências.", #["hign-form", "ms"], "Variantes com direção oposta.", "Identifica o HIGN e exibe uma nota sobre a variante brasileira."⟩]
    }] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "Escala de Katz", category := "functional-palliative"
    description := "Avalia independência em seis atividades básicas pela versão numérica HIGN."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := Schema.object fields
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.boundedNat 0 6),
      ("dependentCount", Schema.boundedNat 0 6),
      ("functionalBand", .obj #[("enum", .arr #[.str "severe", .str "moderate", .str "full-function", .null])])] Schema.integer
    scoreBands,
    evaluate := evaluateJson }

end MedCalc.Calculators.KatzAdl
