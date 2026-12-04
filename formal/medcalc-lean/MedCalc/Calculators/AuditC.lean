module

public import MedCalc.OrdinalQuestion

@[expose] public section

namespace MedCalc.Calculators.AuditC

open MedCalc.Json MedCalc.Types

def calculatorId := "audit-c"
def clinicalVersion := "1.0.0"

def frequency : OrdinalQuestion :=
  { key := "frequency", label := "Com que frequência consome bebida alcoólica?"
    options := #[
      "Nunca",
      "Uma vez por mês ou menos",
      "Duas a quatro vezes por mês",
      "Duas a três vezes por semana",
      "Quatro ou mais vezes por semana"]
    description := some "Uma dose padrão deste formulário equivale a 10 g de álcool puro. Selecione Nunca quando não houve consumo no período." }

def quantity : OrdinalQuestion :=
  { key := "quantity", label := "Quantas doses costuma beber em um dia em que consome álcool?"
    options := #[
      "Uma ou duas",
      "Três ou quatro",
      "Cinco ou seis",
      "Sete a nove",
      "Dez ou mais"] }

def heavyDrinking : OrdinalQuestion :=
  { key := "heavyDrinking", label := "Com que frequência bebe seis doses ou mais na mesma ocasião?"
    options := #[
      "Nunca",
      "Menos de uma vez por mês",
      "Uma vez por mês",
      "Uma vez por semana",
      "Diariamente ou quase diariamente"] }

def fields : Array (String × Value) := #[
  frequency.field, quantity.field, heavyDrinking.field]

inductive SexReference where
  | male | female

def SexReference.read (json : Value) (key : String) : Option SexReference :=
  match json.getStr? key with
  | some "male" => some .male
  | some "female" => some .female
  | _ => none

def SexReference.cutoff : SexReference → Nat
  | .male => 4
  | .female => 3

structure Input where
  frequency : Fin frequency.options.size
  quantity : Fin quantity.options.size
  heavyDrinking : Fin heavyDrinking.options.size
  sex : Option SexReference

def parseInput (json : Value) : Option Input := do
  let frequencyAnswer ← frequency.read json
  let sex ← json.readOptional "sex" SexReference.read
  if frequencyAnswer.val == 0 then
    let quantityAnswer ← quantity.readOptional json
    let heavyAnswer ← heavyDrinking.readOptional json
    if quantityAnswer.any (fun answer => answer.val != 0) || heavyAnswer.any (fun answer => answer.val != 0) then none
    else some ⟨frequencyAnswer, ⟨0, by decide⟩, ⟨0, by decide⟩, sex⟩
  else
    return ⟨frequencyAnswer, ← quantity.read json, ← heavyDrinking.read json, sex⟩

def score (input : Input) : Nat :=
  frequency.points input.frequency + quantity.points input.quantity + heavyDrinking.points input.heavyDrinking

theorem score_bounded (input : Input) : score input ≤ 12 := by
  have h1 : input.frequency.val < 5 := input.frequency.isLt
  have h2 : input.quantity.val < 5 := input.quantity.isLt
  have h3 : input.heavyDrinking.val < 5 := input.heavyDrinking.isLt
  simp only [score, OrdinalQuestion.points, frequency, quantity, heavyDrinking, Nat.zero_add, Nat.one_mul]
  omega

def isPositive (total : Nat) (sex : SexReference) : Bool := total ≥ sex.cutoff

theorem sex_specific_cutoffs (n : Nat) :
    (isPositive n .male = true ↔ 4 ≤ n) ∧ (isPositive n .female = true ↔ 3 ≤ n) := by
  simp [isPositive, SexReference.cutoff]

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let cutoff := input.sex.map SexReference.cutoff
  let positive := input.sex.map (isPositive total)
  { title := "AUDIT-C"
    value := .num (JsonNum.ofNat total)
    unit := some "/ 12 pontos"
    tone := if positive == some true then .warning else if positive == some false then .success else .neutral
    interpretation := {
      severity := .none
      summary := match cutoff, positive with
        | some n, some true => s!"Rastreio positivo pelo limiar de {n} pontos."
        | some n, some false => s!"Escore abaixo do limiar de {n} pontos."
        | _, _ => "Escore de consumo calculado. Sem categoria de referência por sexo, o rastreio fica sem classificação."
      recommendationLevel := if positive == some true then .consider else .none
      recommendations := if positive == some true then #["Avalie o padrão de consumo, as consequências e o contexto clínico."] else #[]
      warnings := #[⟨.info, "O AUDIT-C tem três itens. A Linha de Cuidado de APS do Ministério da Saúde usa o AUDIT completo de dez itens, com interpretação própria."⟩] }
    breakdown := some (#[frequency.breakdown input.frequency] ++
      if input.frequency.val == 0 then #[] else #[quantity.breakdown input.quantity, heavyDrinking.breakdown input.heavyDrinking])
    extraFields := #[("score", Value.ofNat total), ("screeningCutoff", (cutoff.map Value.ofNat).getD .null),
      ("screenPositive", (positive.map Value.bool).getD .null)] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["score-bounded", "sex-specific-cutoffs"],
    #["Os limiares são da validação em atenção primária de Bradley et al. A categoria ausente deixa o rastreio sem classificação."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Informe a frequência de consumo. Se houver consumo, informe quantidade e frequência de seis doses ou mais. Revise respostas incompatíveis com a opção Nunca."

def references : Array EvidenceSource := #[
  ⟨"bush", "Bush K et al. Arch Intern Med. 1998;158(16):1789–1795.", "https://pubmed.ncbi.nlm.nih.gov/9738608/", "1998", none⟩,
  ⟨"bradley", "Bradley KA et al. Alcohol Clin Exp Res. 2007;31(7):1208–1217.", "https://pubmed.ncbi.nlm.nih.gov/17451397/?dopt=Abstract", "2007", none⟩,
  ⟨"who", "OMS. AUDIT: Guidelines for Use in Primary Care. 2ª ed. 2001.", "https://apps.who.int/iris/bitstream/10665/67205/1/WHO_MSD_MSB_01.6a.pdf", "2ª edição, 2001", none⟩,
  ⟨"ms", "Ministério da Saúde. Transtornos por uso de álcool no adulto. Planejamento terapêutico na APS.", "https://linhasdecuidado.saude.gov.br/portal/transtornos-por-uso-de-alcool-no-adulto/unidade-de-atencao-primaria/planejamento-terapeutico/", "Edição web consultada em 2026-11-22", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "three-items", kind := .formula
        statement := "Some os pontos das três primeiras perguntas do AUDIT sobre os últimos 12 meses. Cada item vale 0–4 e a dose de referência contém 10 g de álcool puro."
        sources := #[⟨"bush", "Resumo, Métodos e Resultados"⟩, ⟨"who", "Box 4, itens 1–3, e Apêndice C"⟩]
        declarations := #["MedCalc.Calculators.AuditC.fields", "MedCalc.Calculators.AuditC.score"]
        theorems := #["MedCalc.Calculators.AuditC.score_bounded"]
        support := .sourceVerified
        notes := "O artigo avalia a versão curta. O manual explicita as opções originais e o conteúdo de álcool da dose." },
      { id := "sex-thresholds", kind := .classification
        statement := "Na validação de Bradley et al. em APS, o rastreio é positivo a partir de 4 em homens e 3 em mulheres."
        sources := #[⟨"bradley", "Resumo, Resultados e Conclusões"⟩]
        declarations := #["MedCalc.Calculators.AuditC.SexReference.cutoff", "MedCalc.Calculators.AuditC.isPositive", "MedCalc.Calculators.AuditC.calculate"]
        theorems := #["MedCalc.Calculators.AuditC.sex_specific_cutoffs"]
        support := .sourceVerified
        notes := "O resumo discrimina os limiares, as sensibilidades e as especificidades por sexo." },
      { id := "skip-policy", kind := .implementation
        statement := "Na rota /calculator/audit-c, Nunca no primeiro item aplica o salto dos itens de consumo. Sem sexo de referência, exiba apenas o escore."
        sources := #[⟨"who", "Box 4 e Skip-outs"⟩]
        declarations := #["MedCalc.Calculators.AuditC.calculatorId", "MedCalc.Calculators.AuditC.parseInput", "MedCalc.Calculators.AuditC.calculate"]
        support := .projectDecision
        notes := "O sistema aceita a omissão de itens inaplicáveis após Nunca. Respostas positivas incompatíveis exigem correção. Em quem relata consumo, os três itens são obrigatórios." },
      { id := "national-adoption", kind := .domain
        statement := "A Linha de Cuidado brasileira consultada apresenta o AUDIT de dez itens. A adoção nacional dos limiares 4/3 para o AUDIT-C permanece sem confirmação."
        sources := #[⟨"ms", "Avaliação do consumo do álcool, instrumento AUDIT"⟩]
        declarations := #["MedCalc.Calculators.AuditC.SexReference.cutoff", "MedCalc.Calculators.AuditC.calculate"]
        support := .unverified
        notes := "Os pontos de corte do AUDIT completo têm escopo diferente." }]
    publicDocs := #[{
      claimIds := #["three-items", "sex-thresholds", "skip-policy", "national-adoption"]
      method := "Rastreio breve baseado em frequência, quantidade típica e episódios de consumo de seis doses ou mais."
      population := "Adultos com referência aos últimos 12 meses."
      variant := "Três itens do AUDIT, dose padrão da OMS de 10 g e limiares por sexo de Bradley et al."
      inputs := #[
        ⟨"Frequência de consumo", "0–4", some "Nunca permite pular as perguntas de quantidade e consumo de seis doses."⟩,
        ⟨"Doses em dia de consumo e frequência de seis ou mais na mesma ocasião", "0–4 por item", some "Cada dose equivale a 10 g de álcool puro."⟩,
        ⟨"Sexo de referência", "masculino ou feminino", some "Opcional. A ausência mantém o escore sem classificação."⟩]
      calculation := "Some os três itens. O escore varia de 0 a 12. Nunca no primeiro item torna os outros dois inaplicáveis e mantém a soma em zero."
      thresholds := "Homens: 0–3 abaixo do limiar e 4–12 positivo. Mulheres: 0–2 abaixo do limiar e 3–12 positivo."
      interpretation := "Rastreio positivo sugere avaliar o padrão de consumo e as consequências no contexto clínico."
      limitations := "O AUDIT completo, citado na Linha de Cuidado de APS, usa dez perguntas e tem interpretação própria."
      sources := #[
        ⟨"bush", .evidence "bush" none none, "definition", #["method", "population"], "abstract-checked", "2026-11-22", "Resumo conferido quanto ao rastreio breve e à amostra predominantemente masculina."⟩,
        ⟨"bradley", .evidence "bradley" none none, "definition", #["thresholds", "interpretation"], "abstract-checked", "2026-11-22", "Os resultados do resumo informam ≥4 em homens e ≥3 em mulheres."⟩,
        ⟨"who", .evidence "who" none none, "definition", #["inputs", "calculation"], "relevant-content-checked", "2026-11-22", "Box 4, instruções de salto e Apêndice C conferidos para as três perguntas e a dose de 10 g."⟩,
        ⟨"ms", .evidence "ms" none none, "context", #["limitations", "variant"], "relevant-content-checked", "2026-11-22", "A seção Avaliação do consumo do álcool apresenta o AUDIT completo."⟩]
      correspondence := ⟨"matched", "Preserva as três perguntas e explicita a dose, o salto e a referência para os limiares."⟩
    }] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "AUDIT-C", category := "habits-screening-prevention"
    description := "Rastreio do padrão de consumo de álcool em três perguntas para adultos."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson :=
      let fields := Schema.object #[frequency.field] #[quantity.field, heavyDrinking.field,
        ("sex", .obj #[("type", .str "string"), ("title", .str "Sexo de referência para o limiar (opcional)"),
          ("oneOf", .arr #[.obj #[("const", .str "male"), ("title", .str "Masculino")],
            .obj #[("const", .str "female"), ("title", .str "Feminino")]])])]
      match fields with
      | .obj entries => .obj (entries ++ #[("if", Schema.object #[("frequency", .obj #[("const", Value.ofNat 0)])]),
        ("then", Schema.object #[] #[("quantity", .obj #[("const", Value.ofNat 0)]),
          ("heavyDrinking", .obj #[("const", Value.ofNat 0)])]),
        ("else", Schema.object #[quantity.field, heavyDrinking.field])])
      | _ => fields
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.boundedNat 0 12),
      ("screeningCutoff", .obj #[("enum", .arr #[Value.ofNat 3, Value.ofNat 4, .null])]),
      ("screenPositive", .obj #[("type", .arr #[.str "boolean", .str "null"])])] Schema.integer
    evaluate := evaluateJson }

end MedCalc.Calculators.AuditC
