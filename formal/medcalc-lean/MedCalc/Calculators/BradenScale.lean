module

public import MedCalc.OrdinalQuestion

@[expose] public section

namespace MedCalc.Calculators.BradenScale

open MedCalc.Json MedCalc.Types

def calculatorId := "braden-scale"
def clinicalVersion := "1.0.0"

def sensoryPerception : OrdinalQuestion :=
  { key := "sensoryPerception", label := "Percepção sensorial"
    options := #[
      "Totalmente limitada. Não reage à dor por sedação ou consciência reduzida, ou não sente dor na maior parte do corpo",
      "Muito limitada. Reage somente à dor e sinaliza desconforto por gemidos ou agitação, ou tem perda sensorial em mais de metade do corpo",
      "Ligeiramente limitada. Responde à fala, mas nem sempre comunica desconforto ou necessidade de mudar de posição, ou tem perda sensorial em uma ou duas extremidades",
      "Preservada. Responde à fala e consegue sentir e comunicar dor ou desconforto"]
    minimum := 1 }

def moisture : OrdinalQuestion :=
  { key := "moisture", label := "Umidade"
    options := #[
      "Constantemente úmida. Há umidade a cada movimentação ou mudança de posição",
      "Frequentemente úmida. A roupa de cama precisa ser trocada pelo menos uma vez por turno",
      "Ocasionalmente úmida. Precisa de uma troca extra de roupa de cama por dia",
      "Raramente úmida. A pele costuma estar seca, com trocas de rotina"]
    minimum := 1 }

def activity : OrdinalQuestion :=
  { key := "activity", label := "Atividade"
    options := #[
      "Acamado. Permanece no leito",
      "Restrito à cadeira. Tem marcha ausente ou muito limitada. Não sustenta o peso ou precisa de ajuda para ir à cadeira",
      "Deambula ocasionalmente. Percorre distâncias curtas, com ou sem ajuda, e passa a maior parte do turno no leito ou na cadeira",
      "Deambula frequentemente. Sai do quarto pelo menos duas vezes por dia e caminha no quarto pelo menos a cada duas horas enquanto acordado"]
    minimum := 1 }

def mobility : OrdinalQuestion :=
  { key := "mobility", label := "Mobilidade"
    options := #[
      "Completamente imóvel. Não faz sequer pequenos ajustes de posição sem ajuda",
      "Muito limitada. Faz pequenos ajustes ocasionais, com incapacidade de fazer mudanças frequentes ou significativas sozinho",
      "Ligeiramente limitada. Faz pequenos ajustes frequentes sem ajuda",
      "Preservada. Faz mudanças amplas e frequentes de posição sem ajuda"]
    minimum := 1 }

def nutrition : OrdinalQuestion :=
  { key := "nutrition", label := "Nutrição"
    options := #[
      "Muito pobre. Raramente come mais de um terço da refeição, ingere até duas porções proteicas por dia e pouco líquido, ou está em jejum, dieta líquida clara ou hidratação venosa por mais de cinco dias",
      "Provavelmente inadequada. Em geral ingere cerca de metade das refeições e três porções proteicas ao dia, ou recebe dieta líquida ou enteral insuficiente",
      "Adequada. Em geral ingere mais de metade das refeições e quatro porções proteicas ao dia, ou recebe suporte enteral ou parenteral que cobre a maior parte das necessidades",
      "Excelente. Ingere a maior parte de todas as refeições, come quatro ou mais porções proteicas por dia e pode comer entre refeições, sem necessidade de suplemento"]
    minimum := 1 }

def frictionShear : OrdinalQuestion :=
  { key := "frictionShear", label := "Fricção e cisalhamento"
    options := #[
      "Problema presente. Precisa de ajuda moderada ou máxima, arrasta-se nas transferências ou escorrega frequentemente. Espasticidade, contraturas ou agitação podem agravar o atrito",
      "Problema potencial. Move-se pouco ou com ajuda mínima. Pode roçar nas superfícies e ocasionalmente escorrega",
      "Sem problema aparente. Tem força para se erguer durante a movimentação e mantém boa posição no leito ou na cadeira"]
    minimum := 1 }

def fields : Array (String × Value) := #[
  sensoryPerception.field, moisture.field, activity.field, mobility.field, nutrition.field, frictionShear.field]

structure Input where
  sensoryPerception : Fin sensoryPerception.options.size
  moisture : Fin moisture.options.size
  activity : Fin activity.options.size
  mobility : Fin mobility.options.size
  nutrition : Fin nutrition.options.size
  frictionShear : Fin frictionShear.options.size

def parseInput (json : Value) : Option Input := do
  return ⟨← sensoryPerception.read json, ← moisture.read json, ← activity.read json, ← mobility.read json, ← nutrition.read json, ← frictionShear.read json⟩

def score (input : Input) : Nat :=
  sensoryPerception.points input.sensoryPerception + moisture.points input.moisture + activity.points input.activity +
    mobility.points input.mobility + nutrition.points input.nutrition + frictionShear.points input.frictionShear

theorem score_domain (input : Input) : 6 ≤ score input ∧ score input ≤ 23 := by
  have h0 : input.sensoryPerception.val < 4 := input.sensoryPerception.isLt
  have h1 : input.moisture.val < 4 := input.moisture.isLt
  have h2 : input.activity.val < 4 := input.activity.isLt
  have h3 : input.mobility.val < 4 := input.mobility.isLt
  have h4 : input.nutrition.val < 4 := input.nutrition.isLt
  have h5 : input.frictionShear.val < 3 := input.frictionShear.isLt
  simp only [score, OrdinalQuestion.points, sensoryPerception, moisture, activity, mobility, nutrition, frictionShear, Nat.one_mul]
  omega

def scoreBands : Array ScoreBand := #[
  ⟨"very-high", "Risco muito elevado", 6, 9, .danger, some "Muito elevado"⟩,
  ⟨"high", "Risco elevado", 10, 12, .rose, some "Elevado"⟩,
  ⟨"moderate", "Risco moderado", 13, 14, .warning, some "Moderado"⟩,
  ⟨"low", "Risco baixo", 15, 18, .info, some "Baixo"⟩,
  ⟨"no-risk-identified", "Sem risco identificado pela escala", 19, 23, .success, some "Sem risco identificado"⟩]

def band (score : Nat) : ScoreBand :=
  (scoreBands.findRev? (fun entry => score ≥ entry.min)).getD scoreBands[0]

theorem band_partition : ∀ offset : Fin 18,
    let n := 6 + offset.val
    ((band n).key = "very-high" ↔ 6 ≤ n ∧ n ≤ 9) ∧
    ((band n).key = "high" ↔ 10 ≤ n ∧ n ≤ 12) ∧
    ((band n).key = "moderate" ↔ 13 ≤ n ∧ n ≤ 14) ∧
    ((band n).key = "low" ↔ 15 ≤ n ∧ n ≤ 18) ∧
    ((band n).key = "no-risk-identified" ↔ 19 ≤ n ∧ n ≤ 23) := by
  simp only [band, scoreBands, Array.findRev?_eq_find?_reverse, ← Array.find?_toList, Array.toList_reverse]
  decide

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let category := band total
  { title := "Escala de Braden"
    value := .num (JsonNum.ofNat total)
    unit := some "/ 23 pontos"
    tone := category.tone
    interpretation := {
      severity := match category.key with
        | "very-high" | "high" => .high
        | "moderate" => .moderate
        | "low" => .low
        | _ => .none
      summary := category.label ++ "."
      recommendationLevel := .consider
      recommendations := #["Inspecione a pele, considere os domínios e os fatores clínicos e reavalie conforme a evolução."]
      warnings := #[⟨.info, "Menor pontuação indica maior risco. O ensaio inicial de Bergstrom identificou risco em ≤16 na amostra estudada. O HC-UFMG inclui 17–18 como baixo risco em idosos e usa 15–18 como faixa contínua no Anexo 01."⟩] }
    breakdown := some #[
      sensoryPerception.breakdown input.sensoryPerception, moisture.breakdown input.moisture,
      activity.breakdown input.activity, mobility.breakdown input.mobility,
      nutrition.breakdown input.nutrition, frictionShear.breakdown input.frictionShear]
    extraFields := #[("score", Value.ofNat total), ("riskBand", .str category.key)] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["score-6-to-23", "pressure-injury-risk-band-partition"],
    #["A escala complementa a avaliação clínica e a inspeção de pele."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Selecione uma opção válida para cada uma das seis subescalas de Braden."

def references : Array EvidenceSource := #[
  ⟨"bergstrom", "Bergstrom N et al. Nurs Res. 1987;36(4):205–210.", "https://pubmed.ncbi.nlm.nih.gov/3299278/", "1987", none⟩,
  ⟨"trial", "Bergstrom N, Demuth PJ, Braden BJ. Nurs Clin North Am. 1987;22(2):417–428.", "https://pubmed.ncbi.nlm.nih.gov/3554150/", "1987", none⟩,
  ⟨"hc-ufmg", "HC-UFMG/Ebserh. PRT.DIVE.007. Prevenção de Lesões por Pressão.", "https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-sudeste/hc-ufmg/saude/protocolos-assistenciais-hc-ufmg-ebserh/PRT_DIVE_007_Prevencao_lesoes_pressao_V05.pdf", "Versão 05, maio de 2025", none⟩,
  ⟨"anvisa", "Anvisa. Nota Técnica GVIMS/GGTES nº 05/2023. Prevenção de Lesão por Pressão.", "https://www.gov.br/anvisa/pt-br/centraisdeconteudo/publicacoes/servicosdesaude/notas-tecnicas/notas-tecnicas-vigentes/nota-tecnica-gvims-ggtes-anvisa-no-05-2023-praticas-de-seguranca-do-paciente-em-servicos-de-saude-prevencao-de-lesao-por-pressao/", "Atualização de agosto de 2023", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "six-subscales", kind := .formula
        statement := "Some percepção sensorial, umidade, atividade, mobilidade e nutrição de 1 a 4 e fricção/cisalhamento de 1 a 3. O total varia de 6 a 23."
        sources := #[⟨"bergstrom", "Resumo, seis subescalas"⟩, ⟨"hc-ufmg", "Anexo 03, p. 45, descritores e valores por subescala"⟩]
        declarations := #["MedCalc.Calculators.BradenScale.fields", "MedCalc.Calculators.BradenScale.score", "MedCalc.Calculators.BradenScale.calculate"]
        theorems := #["MedCalc.Calculators.BradenScale.score_domain"]
        support := .sourceVerified
        notes := "Os domínios correspondem à publicação original. Os descritores em português resumem as opções clínicas do Anexo 03." },
      { id := "risk-bands", kind := .classification
        statement := "A rota /calculator/braden-scale usa risco muito elevado em 6–9, elevado em 10–12, moderado em 13–14, baixo em 15–18 e sem risco identificado pela escala em 19–23."
        sources := #[⟨"hc-ufmg", "Quadro 3 e Anexos 01 e 03"⟩]
        declarations := #["MedCalc.Calculators.BradenScale.calculatorId", "MedCalc.Calculators.BradenScale.parseInput", "MedCalc.Calculators.BradenScale.scoreBands", "MedCalc.Calculators.BradenScale.band"]
        theorems := #["MedCalc.Calculators.BradenScale.band_partition"]
        support := .projectDecision
        notes := "A apresentação contínua de 15 a 18 segue o Anexo 01. O Quadro 3 discrimina o contexto de idade e fornece 19 a 23." },
      { id := "context", kind := .recommendation
        statement := "A pontuação menor indica risco maior. O ensaio inicial encontrou limiar ≤16 na amostra. Use o escore com avaliação clínica, inspeção da pele e reavaliação."
        sources := #[⟨"trial", "Resumo, limiar crítico e amostra de UTI"⟩, ⟨"hc-ufmg", "Quadro 3, adultos 15–16 e idosos 17–18"⟩, ⟨"anvisa", "Nota Técnica 05/2023, avaliação e reavaliação de risco e da pele"⟩]
        declarations := #["MedCalc.Calculators.BradenScale.calculate"]
        support := .sourceVerified
        notes := "A recomendação clínica incorpora as orientações da Anvisa. O limiar do ensaio é informado como contexto de sua população." }]
    publicDocs := #[{
      claimIds := #["six-subscales", "risk-bands", "context"]
      method := "Identificação de risco de lesão por pressão em seis domínios clínicos."
      population := "Adultos em avaliação clínica de risco de lesão por pressão."
      variant := "Escala de Braden para adultos, com apresentação de faixas do protocolo HC-UFMG/Ebserh."
      inputs := #[
        ⟨"Percepção sensorial, umidade, atividade, mobilidade e nutrição", "1–4 por subescala", none⟩,
        ⟨"Fricção e cisalhamento", "1–3", some "Descreve o atrito e a capacidade de manter a posição durante o movimento."⟩]
      calculation := "Some as seis subescalas. O total vai de 6 a 23 e diminui com o aumento do risco."
      thresholds := "6–9 muito elevado, 10–12 elevado, 13–14 moderado, 15–18 baixo e 19–23 sem risco identificado pela escala."
      interpretation := "Inspecione a pele, observe cada domínio e integre o resultado à avaliação clínica. O ensaio inicial encontrou um corte de ≤16. O Quadro 3 do HC-UFMG inclui 17–18 como baixo risco em idosos."
      limitations := "Exige todas as subescalas. A categoria de risco depende do contexto clínico e precisa de reavaliação. Braden Q e Braden II são instrumentos distintos."
      sources := #[
        ⟨"bergstrom", .evidence "bergstrom" none none, "definition", #["method", "inputs"], "abstract-checked", "2026-11-22", "O resumo identifica os seis domínios e o uso do escore para avaliação de risco."⟩,
        ⟨"trial", .evidence "trial" none none, "context", #["thresholds", "limitations"], "abstract-checked", "2026-11-22", "O resumo identifica ≤16 como corte na população de UTI estudada."⟩,
        ⟨"hc-ufmg", .evidence "hc-ufmg" none none, "definition", #["inputs", "calculation", "thresholds"], "relevant-content-checked", "2026-11-22", "Conferidos o Quadro 3, o Anexo 01 (p. 43) e o Anexo 03 (p. 45)."⟩,
        ⟨"anvisa", .evidence "anvisa" none none, "context", #["interpretation", "limitations"], "relevant-content-checked", "2026-11-22", "A nota vinculada orienta avaliação de risco, exame da pele e reavaliação clínica."⟩]
      correspondence := ⟨"matched", "Os domínios e os pesos seguem o Anexo 03. A faixa contínua de 15 a 18 segue o Anexo 01."⟩
    }] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "Escala de Braden", category := "functional-palliative"
    description := "Estratifica o risco de lesão por pressão em adultos pelas seis subescalas de Braden."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := Schema.object fields
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.boundedNat 6 23),
      ("riskBand", Schema.stringEnum (scoreBands.map (·.key)))] Schema.integer
    scoreBands,
    evaluate := evaluateJson }

end MedCalc.Calculators.BradenScale
