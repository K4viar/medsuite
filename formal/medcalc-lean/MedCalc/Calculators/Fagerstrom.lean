module

public import MedCalc.Json
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Fagerstrom

open MedCalc.Json
open MedCalc.Types

def calculatorId : String := "teste-de-fagerstrom"
def clinicalVersion : String := "1.2.0"

inductive FirstCigaretteTime where
  | within5 | sixToThirty | thirtyOneToSixty | afterSixty
  deriving DecidableEq

inductive CigarettesPerDay where
  | tenOrLess | elevenToTwenty | twentyOneToThirty | thirtyOneOrMore
  deriving DecidableEq

structure FagerstromInput where
  timeToFirstCigarette : FirstCigaretteTime
  hardToRefrain : Bool
  firstMorningHardestToGiveUp : Bool
  cigarettesPerDay : CigarettesPerDay
  smokesMoreMorning : Bool
  smokesWhenIll : Bool
  deriving DecidableEq

private structure ScoredAnswer where
  label : String
  points : Nat

private def scoreTime : FirstCigaretteTime → ScoredAnswer
  | .within5 => ⟨"Até 5 minutos", 3⟩
  | .sixToThirty => ⟨"6-30 minutos", 2⟩
  | .thirtyOneToSixty => ⟨"31-60 minutos", 1⟩
  | .afterSixty => ⟨"Após 60 minutos", 0⟩

private def scoreCigarettes : CigarettesPerDay → ScoredAnswer
  | .tenOrLess => ⟨"10 ou menos", 0⟩
  | .elevenToTwenty => ⟨"11-20", 1⟩
  | .twentyOneToThirty => ⟨"21-30", 2⟩
  | .thirtyOneOrMore => ⟨"31 ou mais", 3⟩

private def scoreYesNo : Bool → ScoredAnswer
  | true => ⟨"Sim", 1⟩
  | false => ⟨"Não", 0⟩

private def scoreHardest : Bool → ScoredAnswer
  | true => ⟨"O primeiro da manhã", 1⟩
  | false => ⟨"Outros", 0⟩

private def scoredAnswers (input : FagerstromInput) : List (String × ScoredAnswer) :=
  [ ("Após acordar, tempo até o primeiro cigarro", scoreTime input.timeToFirstCigarette)
  , ("Dificuldade para não fumar em locais proibidos", scoreYesNo input.hardToRefrain)
  , ("Qual o cigarro do dia que traz mais satisfação?", scoreHardest input.firstMorningHardestToGiveUp)
  , ("Cigarros por dia", scoreCigarettes input.cigarettesPerDay)
  , ("Fuma mais frequentemente pela manhã", scoreYesNo input.smokesMoreMorning)
  , ("Fuma mesmo doente quando precisa ficar na cama a maior parte do tempo?", scoreYesNo input.smokesWhenIll)
  ]

def calculateScore (input : FagerstromInput) : Nat :=
  ((scoredAnswers input).map (fun (_, answer) => answer.points)).sum

inductive DependenceLevel where
  | veryLow | low | medium | high | veryHigh
  deriving DecidableEq

def DependenceLevel.label : DependenceLevel → String
  | .veryLow => "muito baixa"
  | .low => "baixa"
  | .medium => "média"
  | .high => "elevada"
  | .veryHigh => "muito elevada"

def classifyDependence (score : Nat) : DependenceLevel :=
  if score ≤ 2 then .veryLow
  else if score ≤ 4 then .low
  else if score = 5 then .medium
  else if score ≤ 7 then .high
  else .veryHigh

def withdrawalTone (score : Nat) : Tone :=
  if 6 < score then .warning else .info

def interpret (score : Nat) (level : DependenceLevel) : ClinicalInterpretation :=
  { severity := .none
  , summary := s!"Fagerström {score}/10: faixa {level.label} no escore de dependência à nicotina."
  , recommendationLevel := .notApplicable
  , recommendations := #[
      "Integre o escore à avaliação clínica (padrão de uso atual, motivação, tentativas anteriores, abstinência e contraindicações); ele não estabelece diagnóstico nem seleciona farmacoterapia ou dose isoladamente."
    ]
  , warnings := #[
      { level := .info
      , message := "O FTND é um rastreio ordinal de dependência relacionada ao cigarro. Não mede motivação para parar, risco cardiovascular, gravidade de abstinência individual ou dependência de outros produtos." },
      { level := .caution
      , message := "No PCDT brasileiro, escore acima de 6 pode sinalizar sintomas desconfortáveis de abstinência, mas não confirma dependência por si só. O protocolo também descreve padrões não capturados, como uso ocasional/irregular, predominante à noite ou interrupção do sono para fumar." },
      { level := .caution
      , message := "O FTND foi desenvolvido para fumantes adultos de cigarros. Não substitua avaliação específica em adolescentes, ex-fumantes, uso de cigarros eletrônicos, tabaco sem combustão, charutos ou outros produtos; a versão modificada para adolescentes (mFTQ) é um instrumento diferente." }
    ]
  }

def calculate (input : FagerstromInput) : SimpleClinicalResult :=
  let score := calculateScore input
  let level := classifyDependence score
  let breakdown := (scoredAnswers input).map fun (label, answer) =>
    { label
    , value := .str answer.label
    , points := some (JsonNum.ofNat answer.points) : BreakdownItem }
  { title := "Fagerström"
  , value := .num (JsonNum.ofNat score)
  , unit := some "pontos"
  , tone := withdrawalTone score
  , interpretation := interpret score level
  , breakdown := some breakdown.toArray
  , extraFields := #[("score", Value.ofNat score), ("dependenceLevel", .str level.label)]
  }

private def timeOptions : Array (String × FirstCigaretteTime) :=
  #[("within5", .within5), ("sixToThirty", .sixToThirty), ("thirtyOneToSixty", .thirtyOneToSixty),
    ("afterSixty", .afterSixty)]

private def cigarettesOptions : Array (String × CigarettesPerDay) :=
  #[("tenOrLess", .tenOrLess), ("elevenToTwenty", .elevenToTwenty), ("twentyOneToThirty", .twentyOneToThirty),
    ("thirtyOneOrMore", .thirtyOneOrMore)]

private def yesNoOptions : Array (String × Bool) := #[("yes", true), ("no", false)]
private def hardestOptions : Array (String × Bool) := #[("firstMorning", true), ("other", false)]

private def readAnswer (json : Value) (key : String) (choices : Array (String × α)) : Option α := do
  let value ← json.getStr? key
  let (_, answer) ← choices.find? (fun (id, _) => id == value)
  return answer

def parseInput (json : Value) : Option FagerstromInput := do
  let timeToFirstCigarette ← readAnswer json "timeToFirstCigarette" timeOptions
  let hardToRefrain ← readAnswer json "hardToRefrain" yesNoOptions
  let firstMorningHardestToGiveUp ← readAnswer json "hardestToGiveUp" hardestOptions
  let cigarettesPerDay ← readAnswer json "cigarettesPerDay" cigarettesOptions
  let smokesMoreMorning ← readAnswer json "smokesMoreMorning" yesNoOptions
  let smokesWhenIll ← readAnswer json "smokesWhenIll" yesNoOptions
  return { timeToFirstCigarette := timeToFirstCigarette
         , hardToRefrain := hardToRefrain
         , firstMorningHardestToGiveUp := firstMorningHardestToGiveUp
         , cigarettesPerDay := cigarettesPerDay
         , smokesMoreMorning := smokesMoreMorning
         , smokesWhenIll := smokesWhenIll }

private def choiceSchema (description : String) (choices : Array (String × α)) : Value :=
  .obj #[("type", .str "string"), ("description", .str description),
    ("enum", .arr (choices.map (fun (id, _) => .str id)))]

def inputSchemaJson : Value :=
  let properties := #[
    ("timeToFirstCigarette", choiceSchema "Tempo para fumar o primeiro cigarro após acordar" timeOptions),
    ("hardToRefrain", choiceSchema "Dificuldade para não fumar em locais proibidos" yesNoOptions),
    ("hardestToGiveUp", choiceSchema "Cigarro do dia que traz mais satisfação" hardestOptions),
    ("cigarettesPerDay", choiceSchema "Cigarros por dia" cigarettesOptions),
    ("smokesMoreMorning", choiceSchema "Maior frequência de uso pela manhã" yesNoOptions),
    ("smokesWhenIll", choiceSchema "Uso durante doença que exige ficar na cama" yesNoOptions)
  ]
  .obj #[("type", .str "object"), ("properties", .obj properties),
    ("required", .arr (properties.map (fun (key, _) => .str key)))]

def verification : VerificationReport :=
  { status := .partiallyVerified
  , provenProperties := #[
      "score_at_most_10",
      "maximum_requires_all_highest_weight_answers",
      "pcdt_dependence_bands_on_0_to_10",
      "withdrawal_warning_tone_iff_score_above_6"
    ]
  , unverifiedScope := #[
      "The clinical applicability and wording of the Portuguese questionnaire and interpretation require human review.",
      "JSON encoding, decoding and runtime parity are outside the proofs."
    ]
  }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe todos os seis itens do teste de Fagerström."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
    { id := "form-nida"
      citation := "NIDA Clinical Trials Network. Fagerström Test for Nicotine Dependence. Instrument form, 2014."
      url := "https://cde.nida.nih.gov/system/files/FagerstromTest_2014Mar24.pdf"
      version := "Formulário de 24 mar. 2014" },
      { id := "reference-1"
        citation := "Heatherton TF, et al. Br J Addict. 1991;86(9):1119-1127. Table 3. DOI: 10.1111/j.1360-0443.1991.tb01879.x."
        url := "https://doi.org/10.1111/j.1360-0443.1991.tb01879.x"
        version := "1991" },
      { id := "reference-2"
        citation := "Ministério da Saúde. PCDT do Tabagismo, Quadro 1. https://www.gov.br/saude/pt-br/assuntos/pcdt/t/tabagismo/view"
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/t/tabagismo/view"
        version := "Portaria Conjunta SAES/SCTIE nº 10, de 16 de abril de 2020, Quadro 1" },
      { id := "reference-3"
        citation := "INCA. Teste de Fagerström. https://www.gov.br/inca/pt-br/assuntos/gestor-e-profissional-de-saude/programa-nacional-de-controle-do-tabagismo/teste-de-fargestrom"
        url := "https://www.gov.br/inca/pt-br/assuntos/gestor-e-profissional-de-saude/programa-nacional-de-controle-do-tabagismo/teste-de-fargestrom"
        version := "INCA, publicado em 2022-08-24; atualizado em 2026-04-13" },
      { id := "reference-4"
        citation := "NIDA Data Share. Fagerstrom Test for Nicotine Dependence (FTND). https://datashare.nida.nih.gov/instrument/fagerstrom-test-for-nicotine-dependence"
        url := "https://datashare.nida.nih.gov/instrument/fagerstrom-test-for-nicotine-dependence"
        version := "NIDA Data Share, registro FTND consultado em 21 nov. 2026" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "FTND soma seis itens, total 0–10; tempo até primeiro cigarro e quantidade diária valem 0–3, demais itens 0–1."
        sources := #[{ sourceId := "form-nida", locator := "Formulário, itens 1–6, inclusive 10 ou menos e 31 ou mais cigarros" }, { sourceId := "reference-3", locator := "Teste de Fagerström, seis itens e graduação" }]
        declarations := #["MedCalc.Calculators.Fagerstrom.calculateScore"]
        theorems := #["MedCalc.Calculators.Fagerstrom.score_le_ten", "MedCalc.Calculators.Fagerstrom.score_ten_iff"]
        support := .sourceVerified
        notes := "Comparados os seis itens e as pontuações. Os números exatos 10 e 31 seguem o formulário NIDA. A redação brasileira da página INCA omite esses dois limites." },
      { id := "classification-1"
        kind := .classification
        statement := "Faixas de dependência: 0–2 muito baixa, 3–4 baixa, 5 média, 6–7 elevada e 8–10 muito elevada."
        sources := #[{ sourceId := "reference-3", locator := "Resultado: avaliação da soma dos pontos" }]
        declarations := #["MedCalc.Calculators.Fagerstrom.classifyDependence", "MedCalc.Calculators.Fagerstrom.DependenceLevel.label"]
        theorems := #["MedCalc.Calculators.Fagerstrom.classify_pcdt_bands"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Faixas conferidas na página oficial INCA, atualizada em 2026-04-13. A conferência é da classificação, não de todas as fronteiras dos itens." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "O alerta de provável abstinência começa acima de 6; FTND mede dependência à nicotina e não escolhe fármaco ou tratamento por si só."
        sources := #[{ sourceId := "reference-2", locator := "PCDT do Tabagismo, diagnóstico, parágrafo após o Quadro 1 e antes da avaliação do estágio de motivação" }]
        declarations := #["MedCalc.Calculators.Fagerstrom.withdrawalTone", "MedCalc.Calculators.Fagerstrom.interpret"]
        theorems := #["MedCalc.Calculators.Fagerstrom.withdrawal_tone_iff_above_six"]
        support := .sourceVerified
        notes := "O PCDT descreve provável desconforto na cessação para resultado acima de seis. É um indicador clínico complementar." }
    ]
    publicDocs := #[
      { method := "Fagerström Test for Nicotine Dependence (FTND) de seis itens, soma 0–10, apresentado como medida ordinal de dependência relacionada ao cigarro e apoio à avaliação de cessação."
        population := "Fumantes adultos de cigarros. A implementação não afirma validação para adolescentes, ex-fumantes, cigarros eletrônicos, tabaco aquecido/sem combustão, charutos ou outros produtos; NIDA descreve mFTQ como instrumento separado para adolescentes."
        variant := "Seis itens FTND de Heatherton, redação brasileira INCA e faixas descritivas INCA/PCDT; categorias de cigarros/dia são ≤10, 11–20, 21–30 e ≥31 para preservar a escala original, mesmo com a redação divergente da página INCA atual."
        calculation := "Pesos: tempo até primeiro cigarro 3/2/1/0; dificuldade em local proibido 1/0; primeiro cigarro da manhã 1/0; cigarros/dia 0/1/2/3; maior frequência pela manhã 1/0; fumar quando doente 1/0. Soma 0–10."
        thresholds := "Faixas exibidas: 0–2 muito baixa; 3–4 baixa; 5 média; 6–7 elevada; 8–10 muito elevada. O tom visual muda apenas acima de 6, mas severity clínica permanece “none”. A implementação preserva endpoints originais inclusivos de cigarros/dia: 10 ou menos e 31 ou mais."
        interpretation := "O escore deve ser integrado a padrão de uso, motivação, abstinência, tentativas anteriores, contraindicações e preferências. Não estabelece diagnóstico nem escolhe farmacoterapia/dose isoladamente."
        limitations := "Autorrelato e contexto modificam o escore; FTND não mede motivação, risco cardiovascular ou dependência de produtos não-cigarrro. A página INCA 2026 imprime literalmente “menos de 10” e “mais de 31”, deixando 10 e 31 sem categoria; o runtime não reproduz essa lacuna e usa a tabela FTND inclusiva corroborada pelo formulário NIDA."
        inputs := #[
          { label := "Tempo até o primeiro cigarro após acordar", unit := "≤5; 6–30; 31–60; >60 min" },
          { label := "Dificuldade de não fumar onde é proibido", unit := "Sim/Não" },
          { label := "Cigarro mais difícil/satisfatório de abandonar", unit := "primeiro da manhã/outro" },
          { label := "Cigarros por dia", unit := "≤10; 11–20; 21–30; ≥31" },
          { label := "Fuma mais frequentemente pela manhã", unit := "Sim/Não" },
          { label := "Fuma mesmo doente/acamada a maior parte do dia", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "heatherton1991"
            reference := .evidence "reference-1" (some "Heatherton TF, Kozlowski LT, Frecker RC, Fagerström KO. The Fagerström Test for Nicotine Dependence: a revision of the Fagerström Tolerance Questionnaire. Br J Addict. 1991;86:1119–1127. DOI: 10.1111/j.1360-0443.1991.tb01879.x.") (some "https://pubmed.ncbi.nlm.nih.gov/1932883/")
            role := "definition"
            supports := #["method", "population", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Publicação original e propósito de revisão do FTQ conferidos no resumo; a tabela de seis itens/pesos foi corroborada no formulário NIDA que referencia Heatherton 1991." },
          { id := "nidaFtnd"
            reference := .evidence "form-nida" (some "NIDA Clinical Trials Network. Fagerstrom Test for Nicotine Dependence.") none
            role := "definition"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Formulário de seis itens conferido, incluindo os endpoints inclusivos “10 or less” e “31 or more”; a referência do próprio formulário aponta para Heatherton 1991." },
          { id := "incaFtnd2026"
            reference := .evidence "reference-3" (some "INCA. Teste de Fargeström. Atualizado em 13 de abril de 2026.") none
            role := "context"
            supports := #["inputs", "calculation", "thresholds", "interpretation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Página oficial conferida: seis itens, pontos, faixas 0–2/3–4/5/6–7/8–10 e redação brasileira. A página imprime os extremos de cigarros/dia como “menos de 10” e “mais de 31”, deixando literalmente 10 e 31 fora das categorias." },
          { id := "nidaFtndContext"
            reference := .evidence "reference-4" (some "NIDA Data Share. Fagerstrom Test for Nicotine Dependence.") none
            role := "context"
            supports := #["population", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Descrição oficial conferida: FTND é medida ordinal de dependência relacionada ao cigarro com seis itens; mFTQ é adaptação separada para adolescentes." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "A estrutura, pesos e faixas correspondem ao FTND e à página INCA, mas há divergência literal nos endpoints de cigarros/dia: a implementação adota ≤10/≥31 da escala original/NIDA, enquanto a página INCA 2026 escreve <10/>31." }
        discrepancies := #[
          { claim := "As categorias atuais do INCA e da escala FTND original têm exatamente os mesmos endpoints textuais."
            observed := "Runtime/NIDA: “10 ou menos” e “31 ou mais”. Página INCA 2026: “menos de 10” e “mais de 31”, o que deixaria 10 e 31 sem categoria literal."
            sources := #["nidaFtnd", "incaFtnd2026"]
            nature := "Divergência de redação/endpoint na fonte brasileira atual; a implementação preserva a escala original completa."
            humanDecision := "Confirmar editorialmente a referência brasileira desejada; não introduzir lacunas de 10/31 apenas para copiar a redação atual do site." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
  , name := "Teste de Fagerström"
  , category := "habits-screening-prevention"
  , description := "Triagem de dependência à nicotina em fumantes adultos de cigarros (Fagerström, 0–10 pontos)"
  , clinicalVersion := clinicalVersion
  , verification := verification
  , references := #[
      "NIDA Clinical Trials Network. Fagerström Test for Nicotine Dependence. Instrument form, 2014.",
      "Heatherton TF, et al. Br J Addict. 1991;86(9):1119-1127. Table 3. DOI: 10.1111/j.1360-0443.1991.tb01879.x.",
      "Ministério da Saúde. PCDT do Tabagismo, Quadro 1. https://www.gov.br/saude/pt-br/assuntos/pcdt/t/tabagismo/view",
      "INCA. Teste de Fagerström. https://www.gov.br/inca/pt-br/assuntos/gestor-e-profissional-de-saude/programa-nacional-de-controle-do-tabagismo/teste-de-fargestrom",
      "NIDA Data Share. Fagerstrom Test for Nicotine Dependence (FTND). https://datashare.nida.nih.gov/instrument/fagerstrom-test-for-nicotine-dependence"
    ]
  , inputSchemaJson := inputSchemaJson
  , resultSchemaJson := SimpleClinicalResult.schema #[
     ("score", Schema.integer),
     ("dependenceLevel", Schema.stringEnum ((#[DependenceLevel.veryLow, .low, .medium, .high, .veryHigh]).map DependenceLevel.label))
    ]
  , scoreBands := #[
      { key := "very-low", label := DependenceLevel.veryLow.label,
        shortLabel := some "Muito baixa", min := 0, max := 2, tone := .neutral },
      { key := "low", label := DependenceLevel.low.label,
        shortLabel := some "Baixa", min := 3, max := 4, tone := .neutral },
      { key := "medium", label := DependenceLevel.medium.label,
        shortLabel := some "Média", min := 5, max := 5, tone := .neutral },
      { key := "high", label := DependenceLevel.high.label,
        shortLabel := some "Elevada", min := 6, max := 7, tone := .neutral },
      { key := "very-high", label := DependenceLevel.veryHigh.label,
        shortLabel := some "Muito elevada", min := 8, max := 10, tone := .neutral }
    ]
  , evaluate := evaluateJson
  }

theorem score_le_ten (input : FagerstromInput) : calculateScore input ≤ 10 := by
  have hTime : (scoreTime input.timeToFirstCigarette).points ≤ 3 := by
    cases input.timeToFirstCigarette <;> decide
  have hRefrain : (scoreYesNo input.hardToRefrain).points ≤ 1 := by
    cases input.hardToRefrain <;> decide
  have hHardest : (scoreHardest input.firstMorningHardestToGiveUp).points ≤ 1 := by
    cases input.firstMorningHardestToGiveUp <;> decide
  have hCigarettes : (scoreCigarettes input.cigarettesPerDay).points ≤ 3 := by
    cases input.cigarettesPerDay <;> decide
  have hMorning : (scoreYesNo input.smokesMoreMorning).points ≤ 1 := by
    cases input.smokesMoreMorning <;> decide
  have hIll : (scoreYesNo input.smokesWhenIll).points ≤ 1 := by
    cases input.smokesWhenIll <;> decide
  simp [calculateScore, scoredAnswers]
  omega

theorem score_ten_iff (input : FagerstromInput) :
    calculateScore input = 10 ↔
      input.timeToFirstCigarette = .within5 ∧ input.hardToRefrain = true ∧
      input.firstMorningHardestToGiveUp = true ∧ input.cigarettesPerDay = .thirtyOneOrMore ∧
      input.smokesMoreMorning = true ∧ input.smokesWhenIll = true := by
  cases input with
  | mk time refrain hardest cigarettes morning ill =>
    cases time <;> cases refrain <;> cases hardest <;> cases cigarettes <;>
      cases morning <;> cases ill <;> decide

theorem classify_pcdt_bands (score : Nat) (h : score ≤ 10) :
    (classifyDependence score = .veryLow ↔ score ≤ 2) ∧
    (classifyDependence score = .low ↔ 3 ≤ score ∧ score ≤ 4) ∧
    (classifyDependence score = .medium ↔ score = 5) ∧
    (classifyDependence score = .high ↔ 6 ≤ score ∧ score ≤ 7) ∧
    (classifyDependence score = .veryHigh ↔ 8 ≤ score ∧ score ≤ 10) := by
  unfold classifyDependence
  split <;> (try split) <;> (try split) <;> (try split) <;> simp_all <;> omega

theorem withdrawal_tone_iff_above_six (score : Nat) :
    withdrawalTone score = .warning ↔ 6 < score := by
  unfold withdrawalTone
  split <;> simp_all

end MedCalc.Calculators.Fagerstrom
