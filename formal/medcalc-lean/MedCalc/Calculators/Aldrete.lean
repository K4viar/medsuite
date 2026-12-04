module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Aldrete

open MedCalc.Json
open MedCalc.Types

/--
Adult phase I Aldrete score. The motor, respiratory, circulation, and consciousness
descriptors follow the 1995 Aldrete revision. The oxygenation descriptor for zero
points follows SBA/WFSA ATOTW 539 (2025), which includes 90% despite supplemental
oxygen. Aldrete's original revised table uses strictly below 90%. The score of at
least 9 indicates that the usual phase I score criterion has been reached.
-/
inductive Rating where
  | absent | limited | adequate
  deriving DecidableEq

def Rating.points : Rating → Nat
  | .absent => 0
  | .limited => 1
  | .adequate => 2

structure Input where
  activity : Rating
  respiration : Rating
  circulation : Rating
  consciousness : Rating
  oxygenation : Rating
  deriving DecidableEq

def Input.score (input : Input) : Nat :=
  input.activity.points + input.respiration.points + input.circulation.points +
    input.consciousness.points + input.oxygenation.points

def calculatorId : String := "aldrete-e-kroulik"
def clinicalVersion : String := "1.1.0"
def maxScore : Nat := 10
def phaseOneThreshold : Nat := 9

def meetsPhaseOneThreshold (score : Nat) : Bool :=
  score ≥ phaseOneThreshold

private structure Field where
  key : String
  label : String
  option : Rating → String × String

private def activity : Field :=
  ⟨"activity", "Atividade", fun
    | .adequate => ("movesFourExtremities", "Move quatro extremidades voluntariamente ou ao comando")
    | .limited => ("movesTwoExtremities", "Move duas extremidades voluntariamente ou ao comando")
    | .absent => ("movesNoExtremities", "Não move extremidades voluntariamente ou ao comando")⟩

private def respiration : Field :=
  ⟨"respiration", "Respiração", fun
    | .adequate => ("deepBreathAndCough", "Respira profundamente e tosse livremente")
    | .limited => ("dyspneaOrLimited", "Dispneia, respiração limitada ou taquipneia")
    | .absent => ("apnea", "Apneia ou ventilação mecânica")⟩

private def circulation : Field :=
  ⟨"circulation", "Circulação", fun
    | .adequate => ("bpWithin20Percent", "PA dentro de ±20% do pré-anestésico")
    | .limited => ("bpWithin20To49Percent", "PA com variação >20% e <50% do pré-anestésico")
    | .absent => ("bpBeyond50Percent", "PA com variação ≥50% do pré-anestésico")⟩

private def consciousness : Field :=
  ⟨"consciousness", "Consciência", fun
    | .adequate => ("fullyAwake", "Completamente acordado")
    | .limited => ("arousable", "Desperta ao chamado")
    | .absent => ("notResponding", "Não responde")⟩

private def oxygenation : Field :=
  ⟨"oxygenation", "Oxigenação", fun
    | .adequate => ("saturationAbove92RoomAir", "SpO₂ >92% em ar ambiente")
    | .limited => ("needsOxygenFor90", "Precisa O₂ para SpO₂ >90%")
    | .absent => ("atOrBelow90DespiteOxygen", "SpO₂ ≤90% apesar de O₂ suplementar")⟩

private def fields : Array Field :=
  #[activity, respiration, circulation, consciousness, oxygenation]

private def ratings : Array Rating := #[.adequate, .limited, .absent]

private def Field.parse (field : Field) (json : Value) : Option Rating := do
  let key ← json.getStr? field.key
  ratings.find? (fun rating => (field.option rating).1 == key)

private def Field.breakdown (field : Field) (rating : Rating) : BreakdownItem :=
  { label := field.label
  , value := .str (field.option rating).2
  , points := some (JsonNum.ofNat rating.points) }

def parseInput (json : Value) : Option Input := do
  let .obj entries := json | none
  if entries.size != fields.size then none else do
    let activity ← activity.parse json
    let respiration ← respiration.parse json
    let circulation ← circulation.parse json
    let consciousness ← consciousness.parse json
    let oxygenation ← oxygenation.parse json
    return { activity, respiration, circulation, consciousness, oxygenation }

def interpret (score : Nat) : ClinicalInterpretation :=
  let atThreshold := meetsPhaseOneThreshold score
  { severity := if atThreshold then .none else .low
  , summary :=
      if atThreshold then
        s!"Escore {score}: atingiu o limiar usual (≥{phaseOneThreshold}) de prontidão para transferência da fase I da SRPA; não autoriza alta isoladamente."
      else
        s!"Escore {score}: abaixo do limiar usual (<{phaseOneThreshold}) de transferência da fase I da SRPA; reavalie e trate no nível de cuidado apropriado."
  , recommendationLevel := if atThreshold then .consider else .recommend
  , recommendations := #[
      "Confirme via aérea e reflexos protetores, ventilação/oxigenação, estabilidade cardiovascular, consciência, dor, náusea/vômito, temperatura e sangramento conforme o protocolo local.",
      if atThreshold then
        "Antes de transferir ou dar alta, confirme os critérios institucionais e a decisão do anestesiologista; após bloqueio neuroaxial, avalie a regressão do bloqueio (por exemplo, Bromage)."
      else
        "Reavalie os cinco domínios, corrija causas reversíveis e mantenha monitorização na SRPA ou em outro nível apropriado até decisão do anestesiologista."
    ]
  , warnings := #[
      { level := .caution
      , message := "A pontuação é apenas um componente: a transferência/alta depende de critérios clínicos, protocolo local e decisão do anestesiologista; o Aldrete não substitui PADSS para prontidão domiciliar." },
      { level := .info
      , message := "Versão modificada adulta: substitui cor por SpO₂. O item 0 usa SpO₂ ≤90% apesar de O₂, conforme a tabela SBA/WFSA 2025; pediatria requer adaptação validada e o protocolo local pode usar <90%." }
    ] }

def calculate (input : Input) : SimpleClinicalResult :=
  let score := input.score
  let atThreshold := meetsPhaseOneThreshold score
  { title := "Aldrete-Kroulik"
  , value := .num (JsonNum.ofNat score)
  , unit := some "pontos"
  , tone := if atThreshold then .info else .warning
  , interpretation := interpret score
  , breakdown := some #[
      activity.breakdown input.activity,
      respiration.breakdown input.respiration,
      circulation.breakdown input.circulation,
      consciousness.breakdown input.consciousness,
      oxygenation.breakdown input.oxygenation
    ]
  , extraFields := #[
      ("score", Value.ofNat score),
      ("maxScore", Value.ofNat maxScore),
      ("isAtOrAbovePhaseOneThreshold", .bool atThreshold)
    ] }

private theorem Rating.points_le_two (rating : Rating) : rating.points ≤ 2 := by
  cases rating <;> decide

theorem score_le_ten (input : Input) : input.score ≤ 10 := by
  have ha := input.activity.points_le_two
  have hr := input.respiration.points_le_two
  have hci := input.circulation.points_le_two
  have hco := input.consciousness.points_le_two
  have ho := input.oxygenation.points_le_two
  unfold Input.score
  omega

theorem phaseOneThreshold_iff_at_most_one_point_lost (input : Input) :
    meetsPhaseOneThreshold input.score = true ↔
      (2 - input.activity.points) + (2 - input.respiration.points) +
        (2 - input.circulation.points) + (2 - input.consciousness.points) +
        (2 - input.oxygenation.points) ≤ 1 := by
  have ha := input.activity.points_le_two
  have hr := input.respiration.points_le_two
  have hci := input.circulation.points_le_two
  have hco := input.consciousness.points_le_two
  have ho := input.oxygenation.points_le_two
  change decide (9 ≤ input.score) = true ↔ _
  apply decide_eq_true_iff.trans
  unfold Input.score
  omega

theorem parseInput_rejects_wrong_field_count (entries : Array (String × Value))
    (h : entries.size ≠ 5) : parseInput (.obj entries) = none := by
  simp [parseInput, fields, h]

theorem interpretation_considers_transfer_iff_score_at_least_nine (score : Nat) :
    (interpret score).recommendationLevel = .consider ↔ 9 ≤ score := by
  by_cases h : 9 ≤ score <;> simp [interpret, meetsPhaseOneThreshold, phaseOneThreshold, h]

private def verification : VerificationReport :=
  { status := .partiallyVerified
  , provenProperties := #[
      "score_le_ten",
      "phaseOneThreshold_iff_at_most_one_point_lost",
      "parseInput_rejects_wrong_field_count",
      "interpretation_considers_transfer_iff_score_at_least_nine"
    ]
  , unverifiedScope := #[
      "As provas tratam dos descritores selecionados. A classificação de sinais observados e o protocolo institucional requerem julgamento clínico.",
      "A interpretação textual e os critérios adicionais de transferência e alta não têm prova formal."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe os cinco domínios do Aldrete-Kroulik."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

private def Field.toSchema (field : Field) : Value :=
  .obj #[
    ("type", .str "string"),
    ("title", .str field.label),
    ("enum", .arr (ratings.map fun rating => .str (field.option rating).1))
  ]

private def inputSchema : Value :=
  .obj #[
    ("type", .str "object"),
    ("additionalProperties", .bool false),
    ("required", .arr (fields.map fun field => .str field.key)),
    ("properties", .obj (fields.map fun field => (field.key, field.toSchema)))
  ]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Aldrete JA. The post-anesthesia recovery score revisited. J Clin Anesth. 1995;7(1):89-91. https://doi.org/10.1016/0952-8180(94)00001-K"
        url := "https://doi.org/10.1016/0952-8180(94)00001-K"
        version := "1995" },
      { id := "reference-2"
        citation := "Smith S, Jones C. ATOTW 539. WFSA, 2025. Tabela 1, descritores de SpO₂ para adultos. https://resources.wfsahq.org/wp-content/uploads/Tutorial_539.pdf"
        url := "https://resources.wfsahq.org/wp-content/uploads/Tutorial_539.pdf"
        version := "ATOTW 539, 2025-01-14; DOI 10.28923/atotw.539" },
      { id := "reference-3"
        citation := "ASA Task Force. Practice Guidelines for Postanesthetic Care. Anesthesiology. 2013;118:291-307. https://doi.org/10.1097/ALN.0b013e31827773e9"
        url := "https://doi.org/10.1097/ALN.0b013e31827773e9"
        version := "2013" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Aldrete modificado soma cinco domínios com 0–2 pontos cada, máximo 10; ≥9 é o limiar de recuperação de fase I exibido pelo módulo."
        sources := #[{ sourceId := "reference-2", locator := "ATOTW 539, PDF p. 2, Tabela 1: Modified Aldrete Score" }]
        declarations := #["MedCalc.Calculators.Aldrete.Rating.points", "MedCalc.Calculators.Aldrete.Input.score", "MedCalc.Calculators.Aldrete.maxScore", "MedCalc.Calculators.Aldrete.phaseOneThreshold", "MedCalc.Calculators.Aldrete.meetsPhaseOneThreshold"]
        theorems := #["MedCalc.Calculators.Aldrete.score_le_ten", "MedCalc.Calculators.Aldrete.phaseOneThreshold_iff_at_most_one_point_lost"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Tabela e texto de alta da fase I do tutorial WFSA de 2025-01-14. O tutorial trata de pediatria, mas identifica os descritores de oxigenação da tabela como adultos; não foi usado para afirmar alta definitiva automática." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "Pontuação ≥9 permite considerar transferência da fase I; estabilidade clínica, contexto e critérios do serviço continuam necessários."
        sources := #[{ sourceId := "reference-2", locator := "WFSA Tutorial 539, Tabela 1, legenda e seção The Aldrete Score/Postanaesthetic Recovery Score" }]
        declarations := #["MedCalc.Calculators.Aldrete.interpret", "MedCalc.Calculators.Aldrete.calculate"]
        theorems := #["MedCalc.Calculators.Aldrete.interpretation_considers_transfer_iff_score_at_least_nine"]
        support := .sourceVerified
        notes := "O tutorial descreve ≥9 de 10 como aptidão para considerar saída da recuperação de fase I. A necessidade de oxigênio, analgesia, observação e cuidados específicos depende do paciente e dos critérios locais." }
    ]
    publicDocs := #[
      { method := "Aldrete-Kroulik modificado adulto para recuperação pós-anestésica fase I, cinco domínios de 0–2."
        population := "Principalmente adultos em SRPA fase I; não é PADSS nem escala pediátrica."
        variant := "Aldrete modificado 1995 com oximetria, adulto, limiar de fase I ≥9."
        calculation := "Soma os cinco domínios, máximo 10. Oxigenação: >92% em ar ambiente=2; precisa O₂ para >90%=1; ≤90% apesar de O₂=0."
        thresholds := "≥9 sinaliza apenas que o limiar usual de fase I foi atingido. Exatamente 20% de variação pressórica permanece em 2 pontos; ≥50% recebe 0."
        interpretation := "A pontuação deve ser integrada a via aérea, ventilação, hemodinâmica, dor, náusea/vômitos, temperatura, sangramento e critérios institucionais; não autoriza transferência/alta sozinha."
        limitations := "A fonte de 1995/protocolo local pode escrever <90% no item zero; o aplicativo usa ≤90% conforme a Tabela 1 do tutorial SBA/WFSA 539 de 2025. Neuroeixo e alta ambulatorial exigem critérios adicionais."
        inputs := #[
          { label := "Atividade", unit := "0–2" },
          { label := "Respiração", unit := "0–2" },
          { label := "Circulação versus PA pré-anestésica", unit := "0–2" },
          { label := "Consciência", unit := "0–2" },
          { label := "Oxigenação", unit := "0–2" }
        ]
        sources := #[
          { id := "aldrete1995"
            reference := .publicContext "Aldrete JA. The post-anesthesia recovery score revisited. J Clin Anesth. 1995;7:89–91." (some "https://pubmed.ncbi.nlm.nih.gov/7772368/")
            role := "definition"
            supports := #["method", "population", "variant"]
            checkStatus := "metadata-checked"
            checkedOn := "2026-10-01"
            checkNote := "Publicação revisada identificada; a tabela modificada com oximetria foi corroborada no protocolo EBSERH/SBA usado pelo projeto." },
          { id := "ebserhPacu2025"
            reference := .publicContext "EBSERH/CH-UFC-MEAC. Alta da Sala de Recuperação Pós-Anestésica. 2025." (some "https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-nordeste/ch-ufc/acesso-a-informacao/protocolos-e-pops/protocolos-meac/maternidade-escola-assis-chateaubriand/anestesiologia/pro-med-anest-meac-013-v1-alta-da-sala-de-recuperacao-pos-anestesica.pdf/%40%40download/file")
            role := "context"
            supports := #["inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Tabela adulta modificada e limiar ≥9 conferidos; o protocolo exige critérios adicionais e responsabilidade anestesiológica." },
          { id := "wfsa539"
            reference := .evidence "reference-2" (some "Smith S, Jones C. Anaesthesia Tutorial of the Week 539. WFSA, 14 de janeiro de 2025. Tabela 1.") none
            role := "definition"
            supports := #["calculation", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Os descritores de oxigenação para adultos na Tabela 1 incluem SpO₂ ≤90% apesar de oxigênio suplementar no item de zero pontos." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "Domínios e limiar correspondem à variante modificada; SpO₂ exatamente 90% segue a Tabela 1 do tutorial SBA/WFSA 539. Outras tabelas imprimem <90%." }
        discrepancies := #[
          { claim := "SpO₂ exatamente 90% tem categoria inequívoca em todas as tabelas."
            observed := "Runtime atribui 0 pontos (≤90% apesar de O₂); algumas tabelas escrevem <90%, deixando 90% sem classe literal."
            sources := #["aldrete1995", "ebserhPacu2025", "wfsa539"]
            nature := "Fronteira textual da variante modificada."
            humanDecision := "Atribuir zero pontos a SpO₂ ≤90% apesar de oxigênio suplementar, conforme a Tabela 1 do tutorial SBA/WFSA 539." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
  , name := "Aldrete-Kroulik"
  , category := "perioperative-anesthesia"
  , description :=
      "Aldrete modificado adulto para recuperação fase I na SRPA; cinco domínios de 0 a 2 e limiar ≥9 sem alta isolada"
  , clinicalVersion := clinicalVersion
  , verification := verification
  , references := #[
      "Aldrete JA. The post-anesthesia recovery score revisited. J Clin Anesth. 1995;7(1):89-91. https://doi.org/10.1016/0952-8180(94)00001-K",
      "Smith S, Jones C. ATOTW 539. WFSA, 2025. Tabela 1, descritores de SpO₂ para adultos. https://resources.wfsahq.org/wp-content/uploads/Tutorial_539.pdf",
      "ASA Task Force. Practice Guidelines for Postanesthetic Care. Anesthesiology. 2013;118:291-307. https://doi.org/10.1097/ALN.0b013e31827773e9"
    ]
  , inputSchemaJson := inputSchema
  , resultSchemaJson := SimpleClinicalResult.schema #[
     ("score", Schema.integer),
     ("maxScore", Schema.integer),
     ("isAtOrAbovePhaseOneThreshold", Schema.boolean)
    ]
  , scoreBands := #[
      { key := "below-threshold", label := "Abaixo do limiar usual da fase I",
        shortLabel := some "Abaixo", min := 0, max := phaseOneThreshold - 1, tone := .warning },
      { key := "meets-threshold", label := "Limiar usual da fase I atingido",
        shortLabel := some "Limiar atingido", min := phaseOneThreshold, max := maxScore, tone := .info }
    ]
  , evaluate := evaluateJson }

end MedCalc.Calculators.Aldrete
