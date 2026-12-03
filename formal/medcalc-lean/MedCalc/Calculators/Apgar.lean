module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Apgar

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "apgar-score"
def clinicalVersion := "1.1.0"

def assessmentMinutes : Array Int := #[1, 5, 10, 15, 20]

structure Components where
  appearance : Fin 3
  pulse : Fin 3
  grimace : Fin 3
  activity : Fin 3
  respiration : Fin 3

structure Input where
  timeMinute : Int
  components : Components

private def readComponent (input : Value) (key : String) : Option (Fin 3) := do
  let points ← input.getInt? key
  if valid : 0 ≤ points ∧ points.toNat < 3
  then some ⟨points.toNat, valid.2⟩ else none

def parseInput (json : Value) : Option Input := do
  let timeMinute ← json.getInt? "timeMinute"
  if !assessmentMinutes.contains timeMinute then none else
    let appearance ← readComponent json "appearance"
    let pulse ← readComponent json "pulse"
    let grimace ← readComponent json "grimace"
    let activity ← readComponent json "activity"
    let respiration ← readComponent json "respiration"
    return ⟨timeMinute, ⟨appearance, pulse, grimace, activity, respiration⟩⟩

def Components.score (c : Components) : Nat :=
  c.appearance.val + c.pulse.val + c.grimace.val + c.activity.val + c.respiration.val

def Components.toJson (c : Components) : Value :=
  .obj #[
    ("appearance", Value.ofNat c.appearance.val), ("pulse", Value.ofNat c.pulse.val),
    ("grimace", Value.ofNat c.grimace.val), ("activity", Value.ofNat c.activity.val),
    ("respiration", Value.ofNat c.respiration.val)
  ]

def lowBand : ScoreBand := ⟨"low", "Baixo", 0, 3, .danger, none⟩
def moderateBand : ScoreBand := ⟨"moderate", "Moderado", 4, 6, .warning, none⟩
def reassuringBand : ScoreBand := ⟨"reassuring", "Tranquilizador", 7, 10, .success, some "Tranquil."⟩

def classification (points : Nat) : ScoreBand × String × Severity :=
  if points ≤ lowBand.max then (lowBand, "baixo", .high)
  else if points ≤ moderateBand.max then (moderateBand, "moderadamente alterado", .moderate)
  else (reassuringBand, "tranquilizador", .none)

private def safetyMessages : Array ClinicalWarning := #[
  { level := .info
    message := "O Apgar é uma descrição clínica seriada da transição neonatal, não um diagnóstico isolado." },
  { level := .caution
    message := "Não use o escore para iniciar, escolher, manter ou interromper reanimação neonatal; as decisões imediatas dependem principalmente de respiração, frequência cardíaca e tônus, conforme protocolo local." },
  { level := .caution
    message := "Um Apgar atribuído durante a reanimação não equivale ao de um recém-nascido que respira espontaneamente; registre as intervenções concomitantes." },
  { level := .info
    message := "O escore isolado não diagnostica asfixia nem prediz mortalidade ou desfecho neurológico individual." },
  { level := .info
    message := "Registre o Apgar no 1º e 5º minutos para todos os recém-nascidos; se o escore no 5º minuto for <7, repita a cada 5 minutos até 20 minutos." },
  { level := .info
    message := "As faixas 0–3, 4–6 e 7–10 no 5º minuto são referências para recém-nascidos a termo e pré-termo tardios; idade gestacional, prematuridade, malformações, medicações e variabilidade entre avaliadores podem alterar os componentes." }
]

def scopeForMinute (timeMinute : Int) : String :=
  if timeMinute == 5 then "referência clínica no 5º minuto" else "faixa descritiva; não prognóstica"

def interpret (input : Input) : ClinicalInterpretation :=
  let (band, label, severity) := classification input.components.score
  let range := s!"{band.min}–{band.max}"
  let minute := s!"{input.timeMinute}º minuto"
  let guidance := if severity == .none then
    "integre o achado à avaliação clínica e ao contexto neonatal."
  else
    "documente e reavalie conforme os tempos recomendados, integrando os sinais clínicos."
  { severity
    summary := s!"{minute}: {range} — {label} ({scopeForMinute input.timeMinute})"
    recommendationLevel := .notApplicable
    recommendations := #[
      s!"Escore {range} ({label}) na avaliação do {minute}; {guidance} O valor isolado não orienta reanimação nem prediz desfecho individual."
    ]
    warnings := safetyMessages }

def calculate (input : Input) : Value :=
  .obj #[
    ("totalScore", Value.ofNat input.components.score),
    ("timeMinute", Value.ofInt input.timeMinute),
    ("components", input.components.toJson),
    ("interpretation", (interpret input).toJson)
  ]

theorem score_at_most_ten (c : Components) : c.score ≤ 10 := by
  rcases c with ⟨a, p, g, t, r⟩
  have ah := a.isLt
  have ph := p.isLt
  have gh := g.isLt
  have th := t.isLt
  have rh := r.isLt
  unfold Components.score
  dsimp
  omega

theorem standard_five_minute_bands : ∀ score : Fin 11,
    ((classification score.val).2.2 = .high ↔ score.val ≤ 3) ∧
    ((classification score.val).2.2 = .moderate ↔ 4 ≤ score.val ∧ score.val ≤ 6) ∧
    ((classification score.val).2.2 = .none ↔ 7 ≤ score.val ∧ score.val ≤ 10) := by decide

theorem published_minutes : assessmentMinutes.toList = [1, 5, 10, 15, 20] := by decide

theorem clinical_reference_only_at_five (minute : Int) :
    scopeForMinute minute = "referência clínica no 5º minuto" ↔ minute = 5 := by
  by_cases five : minute = 5 <;> simp [scopeForMinute, five]

theorem no_resuscitation_decision (input : Input) :
    (interpret input).recommendationLevel = .notApplicable := by
  cases classification input.components.score
  case mk band detail =>
    cases detail
    rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "five_components_score_at_most_ten", "aap_acog_five_minute_bands",
      "assessment_minute_options", "clinical_reference_only_at_five_minutes", "no_score_based_resuscitation"
    ]
    unverifiedScope := #[
      "The clinician chooses each observed component. Measurement validity and communication of findings are outside the proofs.",
      "The five-minute bands apply to term and late-preterm infants. At other minutes they are descriptive. Serial timing still depends on the separately assessed five-minute score."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Invalid input"
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data)

private def componentSchema := (NumberRange.fromNats 0 2).schema true
private def minuteSchema : Value :=
  .obj #[("type", .str "integer"), ("enum", .arr (assessmentMinutes.map Value.ofInt))]
private def componentProperties : Array (String × Value) :=
  #["appearance", "pulse", "grimace", "activity", "respiration"].map (fun key => (key, componentSchema))

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Apgar V. Curr Res Anesth Analg. 1953;32(4):260-267."
        url := "https://pubmed.ncbi.nlm.nih.gov/13083014/"
        version := "Apgar 1953;32(4):260–267" },
      { id := "reference-2"
        citation := "AAP/ACOG Committee Opinion 644. The Apgar Score. DOI: 10.1097/AOG.0000000000001108."
        url := "https://www.acog.org/clinical/clinical-guidance/committee-opinion/articles/2015/10/the-apgar-score"
        version := "ACOG/AAP Committee Opinion 644, outubro de 2015" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Apgar soma cinco componentes de 0–2 pontos; registra 1 e 5 minutos e, quando indicado, repetições a cada 5 até 20 minutos."
        sources := #[{ sourceId := "reference-2", locator := "The Apgar Score, descrição do instrumento e Apgar Score and Resuscitation" }]
        declarations := #["MedCalc.Calculators.Apgar.Components.score", "MedCalc.Calculators.Apgar.assessmentMinutes"]
        theorems := #["MedCalc.Calculators.Apgar.score_at_most_ten", "MedCalc.Calculators.Apgar.published_minutes"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Texto oficial ACOG/AAP 2015 recuperado por busca: cinco componentes, momentos e repetição. Não valida uma decisão de reanimação baseada no escore." },
      { id := "classification-1"
        kind := .classification
        statement := "Aos 5 minutos, 7–10 é tranquilizador, 4–6 moderadamente anormal e 0–3 baixo em recém-nascidos de termo ou prematuros tardios; Apgar não inicia nem seleciona reanimação."
        sources := #[{ sourceId := "reference-2", locator := "The Apgar Score, interpretação aos cinco minutos e limitações" }]
        declarations := #["MedCalc.Calculators.Apgar.classification", "MedCalc.Calculators.Apgar.scopeForMinute", "MedCalc.Calculators.Apgar.interpret"]
        theorems := #["MedCalc.Calculators.Apgar.standard_five_minute_bands", "MedCalc.Calculators.Apgar.clinical_reference_only_at_five", "MedCalc.Calculators.Apgar.no_resuscitation_decision"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferidas faixas e ressalva sobre reanimação na declaração ACOG/AAP. Outros tempos permanecem registros sem extrapolar a classificação de cinco minutos." }
    ]
    publicDocs := #[
      { method := "Descrição padronizada da condição do RN por cinco sinais clínicos."
        population := "Recém-nascido; a interpretação no 5º minuto é particularmente contextualizada a termo/pré-termo tardio."
        variant := "Apgar de cinco componentes, avaliação isolada no minuto escolhido."
        calculation := "Soma dos cinco componentes,0–10; não infere minuto nem componentes ausentes."
        thresholds := "Runtime:0–3,4–6,7–10. Aos 5 min<7 indica documentação seriada de 5 em 5 min até 20; esta calculadora não conhece escores anteriores."
        interpretation := "Não determina início ou interrupção de reanimação e não diagnostica asfixia."
        limitations := "Prematuridade, medicamentos, malformações e reanimação interferem. Escore durante intervenção não equivale ao obtido em respiração espontânea. Não prevê desfecho individual."
        inputs := #[
          { label := "Cor, pulso, reflexo, tônus, respiração", unit := "0/1/2 por componente" },
          { label := "Momento", unit := "1/5/10/15/20 minutos" }
        ]
        sources := #[
          { id := "apgar-aap"
            reference := .publicContext "AAP/ACOG. The Apgar Score. Pediatrics. 2015;136:819–822. DOI: 10.1542/peds.2015-2651." (some "https://publications.aap.org/pediatrics/article/136/4/819/73821/The-Apgar-Score")
            role := "definition"
            supports := #["method", "population", "limitations", "variant"]
            checkStatus := "metadata-checked"
            checkedOn := "2026-10-02"
            checkNote := "Referência primária localizada; site ACOG retornou 402 e página AAP não foi recuperada integralmente. As regras detalhadas aqui descrevem o código, não uma nova validação do documento." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Estrutura do runtime documentada; fonte integral não recuperada nesta rodada." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore de Apgar"
    category := "neonatal-pediatrics"
    description := "Avaliação descritiva da transição neonatal e dos cinco componentes do Apgar"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Apgar V. Curr Res Anesth Analg. 1953;32(4):260-267.",
      "AAP/ACOG Committee Opinion 644. The Apgar Score. DOI: 10.1097/AOG.0000000000001108."
    ]
    inputSchemaJson := Schema.object (#[("timeMinute", minuteSchema)] ++ componentProperties)
    resultSchemaJson := Schema.object #[
      ("totalScore", (NumberRange.fromNats 0 reassuringBand.max).schema true),
      ("timeMinute", minuteSchema), ("components", Schema.object componentProperties),
      ("interpretation", ClinicalInterpretation.schema)
    ]
    scoreBands := #[lowBand, moderateBand, reassuringBand]
    evaluate := evaluateJson }

end MedCalc.Calculators.Apgar
