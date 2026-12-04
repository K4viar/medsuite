module

public import MedCalc.OrdinalQuestion

@[expose] public section

namespace MedCalc.Calculators.Gad7

open MedCalc.Json MedCalc.Types

def calculatorId := "gad-7"
def clinicalVersion := "1.0.0"

def anxiety := OrdinalQuestion.twoWeekFrequency "anxiety"
  "Sentir-se nervoso, ansioso ou muito tenso"
def controlWorry := OrdinalQuestion.twoWeekFrequency "controlWorry"
  "Dificuldade para parar ou controlar a preocupação"
def excessiveWorry := OrdinalQuestion.twoWeekFrequency "excessiveWorry"
  "Preocupar-se demais com assuntos diferentes"
def relaxation := OrdinalQuestion.twoWeekFrequency "relaxation"
  "Dificuldade para relaxar"
def restlessness := OrdinalQuestion.twoWeekFrequency "restlessness"
  "Inquietação a ponto de ser difícil ficar parado"
def irritability := OrdinalQuestion.twoWeekFrequency "irritability"
  "Ficar facilmente aborrecido ou irritado"
def fear := OrdinalQuestion.twoWeekFrequency "fear"
  "Sentir medo de que algo terrível aconteça"

def fields : Array (String × Value) := #[
  anxiety.field, controlWorry.field, excessiveWorry.field, relaxation.field, restlessness.field, irritability.field, fear.field]

structure Input where
  anxiety : Fin anxiety.options.size
  controlWorry : Fin controlWorry.options.size
  excessiveWorry : Fin excessiveWorry.options.size
  relaxation : Fin relaxation.options.size
  restlessness : Fin restlessness.options.size
  irritability : Fin irritability.options.size
  fear : Fin fear.options.size
  functionalImpact : Option (Fin OrdinalQuestion.functionalImpact.options.size)

def parseInput (json : Value) : Option Input := do
  return ⟨← anxiety.read json, ← controlWorry.read json, ← excessiveWorry.read json, ← relaxation.read json, ← restlessness.read json, ← irritability.read json, ← fear.read json, ← OrdinalQuestion.functionalImpact.readOptional json⟩

def score (input : Input) : Nat :=
  anxiety.points input.anxiety + controlWorry.points input.controlWorry + excessiveWorry.points input.excessiveWorry +
    relaxation.points input.relaxation + restlessness.points input.restlessness + irritability.points input.irritability +
    fear.points input.fear

theorem score_bounded (input : Input) : score input ≤ 21 := by
  have h0 : input.anxiety.val < 4 := input.anxiety.isLt
  have h1 : input.controlWorry.val < 4 := input.controlWorry.isLt
  have h2 : input.excessiveWorry.val < 4 := input.excessiveWorry.isLt
  have h3 : input.relaxation.val < 4 := input.relaxation.isLt
  have h4 : input.restlessness.val < 4 := input.restlessness.isLt
  have h5 : input.irritability.val < 4 := input.irritability.isLt
  have h6 : input.fear.val < 4 := input.fear.isLt
  simp only [score, OrdinalQuestion.points, anxiety, controlWorry, excessiveWorry, relaxation, restlessness, irritability, fear, Nat.zero_add, Nat.one_mul, OrdinalQuestion.twoWeekFrequency]
  omega

def scoreBands : Array ScoreBand := #[
  ⟨"minimal", "Mínima", 0, 4, .success, none⟩,
  ⟨"mild", "Leve", 5, 9, .info, none⟩,
  ⟨"moderate", "Moderada", 10, 14, .warning, none⟩,
  ⟨"severe", "Grave", 15, 21, .danger, none⟩]

def band (score : Nat) : ScoreBand :=
  (scoreBands.findRev? (fun entry => score ≥ entry.min)).getD scoreBands[0]

theorem band_partition : ∀ offset : Fin 22,
    let n := offset.val
    ((band n).key = "minimal" ↔ 0 ≤ n ∧ n ≤ 4) ∧
    ((band n).key = "mild" ↔ 5 ≤ n ∧ n ≤ 9) ∧
    ((band n).key = "moderate" ↔ 10 ≤ n ∧ n ≤ 14) ∧
    ((band n).key = "severe" ↔ 15 ≤ n ∧ n ≤ 21) := by
  simp only [band, scoreBands, Array.findRev?_eq_find?_reverse, ← Array.find?_toList, Array.toList_reverse]
  decide

def furtherEvaluation (total : Nat) : Bool := total ≥ 10

theorem evaluation_cutoff (n : Nat) : furtherEvaluation n = true ↔ 10 ≤ n := by
  simp [furtherEvaluation]

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let category := band total
  let evaluateFurther := furtherEvaluation total
  { title := "GAD-7"
    value := .num (JsonNum.ofNat total)
    unit := some "/ 21 pontos"
    tone := category.tone
    metrics := input.functionalImpact.map fun answer =>
      #[⟨"Impacto funcional", .str OrdinalQuestion.functionalImpact.options[answer], none⟩]
    interpretation := {
      severity := match category.key with
        | "severe" => .high
        | "moderate" => .moderate
        | "mild" => .low
        | _ => .none
      summary := "Intensidade dos sintomas de ansiedade nas últimas duas semanas: " ++ category.label.toLower ++ "."
      recommendationLevel := if evaluateFurther then .consider else .none
      recommendations := if evaluateFurther then #["O escore atingiu o limiar de 10 pontos. Faça avaliação diagnóstica adicional considerando duração, prejuízo funcional e causas concorrentes."] else #[]
      warnings := #[⟨.info, "O GAD-7 mede a frequência dos sintomas. O diagnóstico requer avaliação clínica."⟩] }
    extraFields := #[
      ("score", Value.ofNat total), ("severityBand", .str category.key),
      ("suggestsFurtherEvaluation", .bool evaluateFurther)] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["score-bounded", "symptom-band-partition", "evaluation-cutoff"],
    #["A pontuação não estabelece diagnóstico."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Responda aos sete itens com valores inteiros de 0 a 3. O impacto funcional é opcional."

def references : Array EvidenceSource := #[
  ⟨"spitzer", "Spitzer RL et al. Arch Intern Med. 2006;166(10):1092–1097.", "https://jamanetwork.com/journals/jamainternalmedicine/fullarticle/410326", "2006", none⟩,
  ⟨"moreno", "Moreno AL et al. Temas Psicol. 2016;24(1):367–376.", "https://pepsic.scielo.org/scielo.php?lng=pt&pid=S1413-389X2016000100019&script=sci_arttext", "2016", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "score", kind := .formula
        statement := "Sete itens de frequência nas últimas duas semanas, de 0 a 3 cada, produzem um total de 0 a 21."
        sources := #[⟨"spitzer", "Figura 1, itens e instruções de pontuação"⟩]
        declarations := #["MedCalc.Calculators.Gad7.fields", "MedCalc.Calculators.Gad7.score"]
        theorems := #["MedCalc.Calculators.Gad7.score_bounded"]
        support := .sourceVerified
        notes := "A figura fornece as quatro respostas por item e a pergunta adicional de impacto, fora da soma." },
      { id := "severity", kind := .classification
        statement := "As faixas de sintomas são 0–4 mínima, 5–9 leve, 10–14 moderada e 15–21 grave. A partir de 10, considere avaliação diagnóstica adicional."
        sources := #[⟨"spitzer", "Tabela 2 e seção Comment"⟩]
        declarations := #["MedCalc.Calculators.Gad7.scoreBands", "MedCalc.Calculators.Gad7.band", "MedCalc.Calculators.Gad7.furtherEvaluation", "MedCalc.Calculators.Gad7.calculate"]
        theorems := #["MedCalc.Calculators.Gad7.band_partition", "MedCalc.Calculators.Gad7.evaluation_cutoff"]
        support := .sourceVerified
        notes := "O estudo descreve limiares de gravidade em 5, 10 e 15 e compara o corte de 10 com a entrevista diagnóstica em APS." },
      { id := "brazilian-limit", kind := .domain
        statement := "A evidência brasileira examinada sustenta estrutura e confiabilidade. Um limiar diagnóstico nacional distinto permanece sem confirmação."
        sources := #[⟨"moreno", "Resultados e discussão, ajuste fatorial e confiabilidade"⟩]
        declarations := #["MedCalc.Calculators.Gad7.furtherEvaluation"]
        support := .unverified
        notes := "O estudo de Moreno et al. não estabelece um novo limiar diagnóstico nacional." },
      { id := "input-policy", kind := .implementation
        statement := "A rota independente /calculator/gad-7 exige os sete itens para calcular. Impacto funcional é opcional."
        sources := #[]
        declarations := #["MedCalc.Calculators.Gad7.calculatorId", "MedCalc.Calculators.Gad7.parseInput"]
        support := .projectDecision
        notes := "Registro do formulário e tratamento de respostas ausentes no MedCalc." }]
    publicDocs := #[{
      claimIds := #["score", "severity", "brazilian-limit", "input-policy"]
      method := "Questionário de frequência de sintomas de ansiedade."
      population := "Adultos, com referência de validação na atenção primária."
      variant := "GAD-7 de Spitzer et al. (2006)."
      inputs := #[
        ⟨"Nervosismo, controle da preocupação, preocupação excessiva, relaxamento, inquietação, irritabilidade e medo", "0–3 por item", some "Frequência nas últimas duas semanas."⟩,
        ⟨"Impacto funcional", "resposta opcional", some "Fica fora da soma."⟩]
      calculation := "Some os sete itens. O total varia de 0 a 21."
      thresholds := "0–4 mínima, 5–9 leve, 10–14 moderada, 15–21 grave. A partir de 10, investigue o diagnóstico."
      interpretation := "Considere duração, prejuízo funcional e diagnósticos concorrentes na avaliação clínica."
      limitations := "Um item de frequência ausente impede o cálculo. A validação brasileira citada avalia estrutura e confiabilidade."
      sources := #[
        ⟨"spitzer", .evidence "spitzer" none none, "definition", #["inputs", "calculation", "thresholds", "interpretation"], "relevant-content-checked", "2026-11-22", "Figura 1, Tabela 2 e seção Comment conferidas. DOI 10.1001/archinte.166.10.1092."⟩,
        ⟨"moreno", .evidence "moreno" none none, "context", #["population", "limitations"], "relevant-content-checked", "2026-11-22", "Resultados e discussão conferidos quanto à estrutura unidimensional e à confiabilidade."⟩]
      correspondence := ⟨"matched", "Preserva os sete domínios, as quatro opções de frequência e os limiares descritos no artigo de 2006."⟩
    }] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "GAD-7", category := "habits-screening-prevention"
    description := "Rastreio de sintomas de ansiedade em sete itens para adultos."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := Schema.object fields #[OrdinalQuestion.functionalImpact.field]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.boundedNat 0 21),
      ("severityBand", Schema.stringEnum (scoreBands.map (·.key))), ("suggestsFurtherEvaluation", Schema.boolean)] Schema.integer
    scoreBands,
    evaluate := evaluateJson }

end MedCalc.Calculators.Gad7
