module

public import MedCalc.Json
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Cage

open MedCalc.Json
open MedCalc.Types


def calculatorId : String := "cage"
def clinicalVersion : String := "1.2.0"
def positiveCutoff : Nat := 2

structure CageInput where
  cutDown : Bool
  annoyed : Bool
  guilty : Bool
  eyeOpener : Bool
  deriving Repr, DecidableEq

def boolPoint (b : Bool) : Nat :=
  if b then 1 else 0

def calculateScore (input : CageInput) : Nat :=
  boolPoint input.cutDown + boolPoint input.annoyed + boolPoint input.guilty + boolPoint input.eyeOpener

def isPositiveScreen (score : Nat) : Bool :=
  score >= positiveCutoff

def classifyTone (score : Nat) : Tone :=
  if isPositiveScreen score then .warning else .info

def classifySeverity (score : Nat) : Severity :=
  if isPositiveScreen score then .low else .none

def interpret (score : Nat) : ClinicalInterpretation :=
  let positive := isPositiveScreen score
  { severity := classifySeverity score
  , summary :=
      if positive then
        "CAGE positivo (≥2/4); sugere avaliação clínica e não estabelece diagnóstico."
      else
        "CAGE não positivo (0–1/4); não exclui uso não saudável de álcool nem transtorno por uso de álcool."
  , recommendationLevel := .consider
  , recommendations :=
      if positive then
        #["Avalie padrão de consumo, consequências, risco de abstinência e critérios diagnósticos com entrevista clínica estruturada; não diagnostique pelo escore isolado."]
      else
        #["Para rastreio universal, considere o AUDIT-3 recomendado pelo Ministério da Saúde ou outro instrumento validado que avalie quantidade e frequência."]
  , warnings := #[
      { level := .info
      , message := "O CAGE é um rastreio baseado em autorrelato: não quantifica consumo atual, não mede gravidade e não estima sozinho o risco de abstinência." },
      { level := .caution
      , message := "No Brasil, o corte convencional ≥2 foi validado em 68 homens com dependência e 46 sem dependência internados em hospital psiquiátrico (sensibilidade 88%, especificidade 83%); em 747 internados em enfermaria clínica, ≥1 teve melhor desempenho (sensibilidade 93,8%, especificidade 85,5%). O corte deve seguir a população e o protocolo local." }
    ]
  }

def calculate (input : CageInput) : SimpleClinicalResult :=
  let score := calculateScore input
  let positive := isPositiveScreen score
  let itemRow (label : String) (v : Bool) : BreakdownItem :=
    { label := label
    , value := .str (if v then "sim" else "não")
    , points := some (JsonNum.ofNat (boolPoint v)) }
  { title := "CAGE"
  , value := .num (JsonNum.ofNat score)
  , unit := some "pontos"
  , tone := classifyTone score
  , interpretation := interpret score
  , breakdown := some #[
      itemRow "C — reduzir o consumo" input.cutDown,
      itemRow "A — irritação com comentários" input.annoyed,
      itemRow "G — culpa" input.guilty,
      itemRow "E — beber pela manhã para se sentir melhor" input.eyeOpener
    ]
  , extraFields := #[
      ("score", Value.ofNat score),
      ("isPositiveScreen", .bool positive)
    ]
  }

def parseInput (json : Value) : Option CageInput := do
  let cutDown ← json.getBool? "cutDown"
  let annoyed ← json.getBool? "annoyed"
  let guilty ← json.getBool? "guilty"
  let eyeOpener ← json.getBool? "eyeOpener"
  return { cutDown, annoyed, guilty, eyeOpener }

def verification : VerificationReport :=
  { status := .partiallyVerified
  , provenProperties := #[
      "score_bounds_0_to_4",
      "score_zero_iff_all_false",
      "score_four_iff_all_true",
      "positive_cutoff_iff_score_ge_2",
      "strict_unit_monotonicity_per_criterion",
      "reverse_criterion_order_symmetry",
      "tone_and_severity_match_classification",
      "recommendation_level_always_consider_non_diagnostic",
      "sample_empty_string_and_null_inputs_rejected"
    ]
  , unverifiedScope := #[
      "Portuguese clinical phrasing and Brazilian guideline prose require human clinical review.",
      "Population-specific cutoff selection (≥2 vs ≥1) depends on clinical setting."
    ]
  }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none =>
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Responda todos os quatro itens CAGE como sim ou não."
  | some input =>
    okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def inputSchemaJson : Value :=
  .obj #[
    ("type", .str "object"),
    ("required", .arr #[.str "cutDown", .str "annoyed", .str "guilty", .str "eyeOpener"]),
    ("properties", .obj #[
      ("cutDown", .obj #[("type", .str "boolean"), ("description", .str "C — sentiu que deveria diminuir o consumo de bebida")]),
      ("annoyed", .obj #[("type", .str "boolean"), ("description", .str "A — irritação com comentários sobre o modo de beber")]),
      ("guilty", .obj #[("type", .str "boolean"), ("description", .str "G — culpa relacionada ao consumo de álcool")]),
      ("eyeOpener", .obj #[("type", .str "boolean"), ("description", .str "E — beber pela manhã para se sentir melhor ou superar ressaca")])
    ])
  ]

def evidence : ScientificEvidence :=
  { sources := #[
    { id := "caderneta-2026"
      citation := "Ministério da Saúde. Caderneta Brasileira da Pessoa Idosa, 1ª edição. Questionário CAGE, p. 116."
      url := "https://bvsms.saude.gov.br/bvs/publicacoes/caderneta_saude_pessoa_idosa_6ed.pdf"
      version := "1ª edição, 2026" },
      { id := "reference-1"
        citation := "Ewing JA. Detecting alcoholism: The CAGE questionnaire. JAMA. 1984;252(14):1905-1907. DOI: 10.1001/jama.1984.03350140051025."
        url := "https://doi.org/10.1001/jama.1984.03350140051025"
        version := "1984" },
      { id := "reference-2"
        citation := "Masur J, Monteiro MG. Braz J Med Biol Res. 1983;16(3):215-218. PMID: 6652293."
        url := "https://pubmed.ncbi.nlm.nih.gov/6652293/"
        version := "1983" },
      { id := "reference-3"
        citation := "Castells MA, Furlanetto LM. Rev Bras Psiquiatr. 2005;27(1):54-57. DOI: 10.1590/S1516-44462005000100012."
        url := "https://doi.org/10.1590/S1516-44462005000100012"
        version := "2005" },
      { id := "reference-4"
        citation := "Ministério da Saúde. Linha de Cuidado para Transtornos por Uso de Álcool no Adulto."
        url := "https://www.gov.br/saude/pt-br/composicao/saps/publicacoes/cadernetas-e-cartoes/caderneta-brasileira-da-pessoa-idosa/view"
        version := "Ministério da Saúde, Linha de Cuidado do adulto, consulta de 21 nov. 2026" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "CAGE soma quatro respostas booleanas: cada sim vale 1, total 0–4; ≥2 é o limiar convencional apresentado pelo módulo."
        sources := #[{ sourceId := "caderneta-2026", locator := "p. 116, quatro perguntas com respostas Sim/Não" }, { sourceId := "reference-2", locator := "Resultados, teste positivo com duas respostas" }]
        declarations := #["MedCalc.Calculators.Cage.boolPoint", "MedCalc.Calculators.Cage.calculateScore", "MedCalc.Calculators.Cage.isPositiveScreen"]
        theorems := #["MedCalc.Calculators.Cage.score_le_four", "MedCalc.Calculators.Cage.score_zero_iff", "MedCalc.Calculators.Cage.score_four_iff", "MedCalc.Calculators.Cage.positive_iff_ge_two"]
        support := .sourceVerified
        notes := "A caderneta identifica as quatro perguntas e a tradução. Masur e Monteiro comparam dois limites e documentam 88% de sensibilidade e 83% de especificidade para ≥2 na população estudada." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "Resultado positivo é triagem e solicita avaliação; ≥2 não é corte universal, pois a validação em enfermaria brasileira encontrou desempenho diferente com ≥1."
        sources := #[{ sourceId := "reference-2", locator := "Resultados com dois itens positivos em pacientes psiquiátricos" }, { sourceId := "reference-3", locator := "Results, ROC and cut-off point 0/1 in the medical ward" }]
        declarations := #["MedCalc.Calculators.Cage.interpret", "MedCalc.Calculators.Cage.calculate"]
        theorems := #["MedCalc.Calculators.Cage.interpretation_always_consider"]
        support := .sourceVerified
        notes := "Na enfermaria de Castells e Furlanetto, ≥1 atingiu sensibilidade de 93,8% e especificidade de 85,5%. O resultado apoia investigação e depende do cenário." },
      { id := "domain-1"
        kind := .domain
        statement := "Quatro respostas explícitas são necessárias; ausência, null e texto não booleano não recebem pontuação."
        sources := #[]
        declarations := #["MedCalc.Calculators.Cage.parseInput"]
        theorems := #["MedCalc.Calculators.Cage.parseInput_rejects_empty_object", "MedCalc.Calculators.Cage.parseInput_rejects_non_boolean_string", "MedCalc.Calculators.Cage.parseInput_rejects_null_item"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente." }
    ]
    publicDocs := #[
      { method := "Questionário CAGE de quatro itens em português brasileiro. Cada resposta “sim” vale 1 ponto e a soma 0–4 é apresentada como triagem, não como diagnóstico."
        population := "Uso pretendido na interface: contexto adulto. O corte convencional ≥2 foi validado em uma amostra brasileira hospitalar psiquiátrica masculina; outros cenários brasileiros produziram melhor desempenho com corte ≥1, portanto não há um limiar universal."
        variant := "CAGE clássico de quatro itens com redação brasileira atual do Ministério da Saúde e corte convencional ≥2. A ferramenta não incorpora as perguntas adicionais do questionário de 14 itens usado no estudo brasileiro de 1983."
        calculation := "Soma 1 ponto por resposta afirmativa; total inteiro de 0 a 4. Todos os quatro itens são obrigatórios."
        thresholds := "A implementação usa ≥2/4 como “CAGE positivo”. Esse corte corresponde à validação brasileira de Masur/Monteiro no contexto estudado, mas não é universal: Castells/Furlanetto encontraram melhor sensibilidade com ≥1 em enfermaria clínica geral."
        interpretation := "Resultado positivo indica necessidade de avaliação clínica do padrão de consumo e consequências; não estabelece transtorno por uso de álcool. Resultado 0–1 também não exclui uso não saudável. Para rastreio universal atual, o Ministério da Saúde orienta AUDIT-3 e o NIAAA recomenda pergunta única/AUDIT-C em vez de CAGE."
        limitations := "Não mede quantidade, frequência, consumo episódico pesado, risco de abstinência ou gravidade diagnóstica. Autorrelato e prevalência do cenário alteram desempenho. As quatro perguntas da interface coincidem com a adaptação do Ministério da Saúde para a Caderneta da Pessoa Idosa, mas isso não valida o corte em toda população adulta."
        inputs := #[
          { label := "C — sentiu que deveria reduzir o consumo", unit := "Sim/Não explícito" },
          { label := "A — ficou aborrecido com comentário sobre o modo de beber", unit := "Sim/Não explícito" },
          { label := "G — sentiu culpa/mal-estar pelo consumo", unit := "Sim/Não explícito" },
          { label := "E — bebeu pela manhã para se sentir melhor/superar ressaca", unit := "Sim/Não explícito" }
        ]
        sources := #[
          { id := "ewing1984"
            reference := .evidence "reference-1" (some "Ewing JA. Detecting alcoholism: The CAGE questionnaire. JAMA. 1984;252:1905–1907. DOI: 10.1001/jama.1984.03350140051025.") (some "https://pubmed.ncbi.nlm.nih.gov/6471323/")
            role := "definition"
            supports := #["method", "inputs", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original conferido: quatro itens Cut down, Annoyed, Guilty e Eye-opener e finalidade de apoio à identificação de problemas relacionados ao álcool." },
          { id := "masur1983"
            reference := .evidence "reference-2" (some "Masur J, Monteiro MG. Validation of the CAGE alcoholism screening test in a Brazilian psychiatric inpatient hospital setting. Braz J Med Biol Res. 1983;16:215–218. PMID: 6652293.") none
            role := "definition"
            supports := #["population", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original conferido: versão portuguesa, 68 homens com dependência e 46 sem dependência em hospital psiquiátrico; corte ≥2 teve sensibilidade 88% e especificidade 83%." },
          { id := "castells2005"
            reference := .evidence "reference-3" (some "Castells MA, Furlanetto LM. Validity of the CAGE questionnaire for screening alcohol-dependent inpatients on hospital wards. Rev Bras Psiquiatr. 2005;27:54–57. DOI: 10.1590/S1516-44462005000100012.") (some "https://pubmed.ncbi.nlm.nih.gov/15867984/")
            role := "limitation"
            supports := #["population", "thresholds", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original conferido: 747 internados em enfermaria clínica; nesse contexto, ≥1 resposta positiva maximizou sensibilidade (93,8%) com especificidade 85,5%." },
          { id := "brazilOlderAdultCage2026"
            reference := .evidence "caderneta-2026" (some "Ministério da Saúde. Caderneta Brasileira da Pessoa Idosa. 2026, p. 116.") none
            role := "context"
            supports := #["inputs", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Página 116 conferida: as quatro perguntas em português coincidem com o texto da interface e são identificadas como adaptação/tradução do CAGE de Ewing." },
          { id := "brazilAlcoholCare"
            reference := .publicContext "Ministério da Saúde. Linha de Cuidado para Transtornos por Uso de Álcool no Adulto: Vigilância em saúde." (some "https://linhasdecuidado.saude.gov.br/portal/transtornos-por-uso-de-alcool-no-adulto/atencao-psicossocial-especializada/vigilancia-saude/")
            role := "context"
            supports := #["population", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Página atual conferida: reconhece CAGE e AUDIT, mas afirma que AUDIT funciona melhor para rastreamento e orienta AUDIT-3 reduzido." },
          { id := "niaaaAlcoholScreening"
            reference := .publicContext "NIAAA. How to Apply the Core Resource on Alcohol in Clinical Practice." (some "https://www.niaaa.nih.gov/health-professionals-communities/core-resource-on-alcohol/how-apply-core-resource-alcohol-clinical-practice")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Fluxo atual conferido: recomenda pergunta única NIAAA ou AUDIT-C para rastrear consumo pesado e orienta não usar CAGE como rastreio universal por não identificar todo o espectro passível de intervenção breve." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Itens, pontuação e corte convencional correspondem às fontes selecionadas, mas o corte varia por população e CAGE não é hoje o instrumento preferido para rastreio universal. A implementação é tecnicamente fiel à variante declarada, sem validação universal." }
        discrepancies := #[
          { claim := "≥2 é o melhor ponto de corte brasileiro em qualquer cenário."
            observed := "O runtime fixa ≥2; em 747 internados clínicos, ≥1 apresentou a maior sensibilidade com especificidade 85,5%."
            sources := #["masur1983", "castells2005"]
            nature := "Dependência do limiar em relação à população e objetivo do rastreio."
            humanDecision := "Confirmar o protocolo/local de uso antes de interpretar o flag positivo como regra universal; não trocar o corte silenciosamente." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
  , name := "CAGE"
  , category := "habits-screening-prevention"
  , description := "Triagem breve de consequências relacionadas ao uso de álcool em adultos"
  , clinicalVersion := clinicalVersion
  , verification := verification
  , references := #[
      "Ministério da Saúde. Caderneta Brasileira da Pessoa Idosa, 1ª edição. Questionário CAGE, p. 116.",
      "Ewing JA. Detecting alcoholism: The CAGE questionnaire. JAMA. 1984;252(14):1905-1907. DOI: 10.1001/jama.1984.03350140051025.",
      "Masur J, Monteiro MG. Braz J Med Biol Res. 1983;16(3):215-218. PMID: 6652293.",
      "Castells MA, Furlanetto LM. Rev Bras Psiquiatr. 2005;27(1):54-57. DOI: 10.1590/S1516-44462005000100012.",
      "Ministério da Saúde. Linha de Cuidado para Transtornos por Uso de Álcool no Adulto."
    ]
  , inputSchemaJson := inputSchemaJson
  , resultSchemaJson := SimpleClinicalResult.schema #[
     ("score", Schema.integer),
     ("isPositiveScreen", Schema.boolean)
    ]
  , scoreBands := #[
      { key := "not-positive", label := "Rastreio não positivo",
        shortLabel := some "Não positivo", min := 0, max := positiveCutoff - 1, tone := .info },
      { key := "positive", label := "Rastreio positivo",
        shortLabel := some "Positivo", min := positiveCutoff, max := 4, tone := .warning }
    ]
  , evaluate := evaluateJson
  }


theorem score_le_four (input : CageInput) : calculateScore input ≤ 4 := by
  cases input with
  | mk c a g e => cases c <;> cases a <;> cases g <;> cases e <;> decide

theorem score_zero_iff (input : CageInput) :
    calculateScore input = 0 ↔
      input.cutDown = false ∧ input.annoyed = false ∧ input.guilty = false ∧ input.eyeOpener = false := by
  cases input with
  | mk c a g e => cases c <;> cases a <;> cases g <;> cases e <;> decide

theorem score_four_iff (input : CageInput) :
    calculateScore input = 4 ↔
      input.cutDown = true ∧ input.annoyed = true ∧ input.guilty = true ∧ input.eyeOpener = true := by
  cases input with
  | mk c a g e => cases c <;> cases a <;> cases g <;> cases e <;> decide

theorem positive_iff_ge_two (score : Nat) : isPositiveScreen score = true ↔ score ≥ 2 := by
  simp [isPositiveScreen, positiveCutoff]

theorem monotone_cutDown (a g e : Bool) :
    calculateScore ⟨true, a, g, e⟩ = calculateScore ⟨false, a, g, e⟩ + 1 := by
  cases a <;> cases g <;> cases e <;> decide

theorem monotone_annoyed (c g e : Bool) :
    calculateScore ⟨c, true, g, e⟩ = calculateScore ⟨c, false, g, e⟩ + 1 := by
  cases c <;> cases g <;> cases e <;> decide

theorem monotone_guilty (c a e : Bool) :
    calculateScore ⟨c, a, true, e⟩ = calculateScore ⟨c, a, false, e⟩ + 1 := by
  cases c <;> cases a <;> cases e <;> decide

theorem monotone_eyeOpener (c a g : Bool) :
    calculateScore ⟨c, a, g, true⟩ = calculateScore ⟨c, a, g, false⟩ + 1 := by
  cases c <;> cases a <;> cases g <;> decide

theorem score_symmetric_swap (c a g e : Bool) :
    calculateScore ⟨c, a, g, e⟩ = calculateScore ⟨e, g, a, c⟩ := by
  cases c <;> cases a <;> cases g <;> cases e <;> decide

theorem tone_iff_positive (score : Nat) :
    (classifyTone score = .warning ↔ isPositiveScreen score = true) ∧
    (classifyTone score = .info ↔ isPositiveScreen score = false) := by
  unfold classifyTone
  cases isPositiveScreen score <;> simp

theorem severity_iff_positive (score : Nat) :
    (classifySeverity score = .low ↔ isPositiveScreen score = true) ∧
    (classifySeverity score = .none ↔ isPositiveScreen score = false) := by
  unfold classifySeverity
  cases isPositiveScreen score <;> simp

theorem interpretation_always_consider (score : Nat) :
    (interpret score).recommendationLevel = .consider := by
  rfl

theorem parseInput_rejects_empty_object : parseInput (.obj #[]) = none := by
  decide

theorem parseInput_rejects_non_boolean_string :
    parseInput (.obj #[("cutDown", .str "yes"), ("annoyed", .bool false), ("guilty", .bool false), ("eyeOpener", .bool false)]) = none := by
  decide

theorem parseInput_rejects_null_item :
    parseInput (.obj #[("cutDown", .null), ("annoyed", .bool false), ("guilty", .bool false), ("eyeOpener", .bool false)]) = none := by
  decide

end MedCalc.Calculators.Cage
