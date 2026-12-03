module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.GlasgowComa

open MedCalc.Json MedCalc.Types

def calculatorId := "gcs"
def clinicalVersion := "1.1.0"

inductive Component (maximum : Nat) (allowsIntubation : Bool) where
  | tested (score : Nat) (bounds : 1 ≤ score ∧ score ≤ maximum)
  | notTestable
  | intubated (allowed : allowsIntubation = true)

def Component.score : Component maximum allowsIntubation → Option Nat
  | .tested score _ => some score
  | .notTestable | .intubated _ => none

def Component.notation (component : Component maximum allowsIntubation) (initial : String) : String :=
  match component with
  | .tested score _ => s!"{initial}{score}"
  | .notTestable => initial ++ "NT"
  | .intubated _ => initial ++ "NT (intubado)"

def Component.breakdown (component : Component maximum allowsIntubation) (label : String) : BreakdownItem :=
  match component with
  | .tested score _ =>
    let points := JsonNum.ofNat score
    { label, value := .num points, points := some points }
  | .notTestable => { label, value := .str "NT" }
  | .intubated _ => { label, value := .str "NT — intubado" }

def nullableNat (n : Option Nat) : Value :=
  (n.map Value.ofNat).getD .null

private def Component.toJson (component : Component maximum allowsIntubation) (initial : String)
    (describe : Nat → String) : Value :=
  let label := match component with
    | .tested score _ => describe score
    | .notTestable => "Não testável"
    | .intubated _ => "Não testável (intubado)"
  .obj #[
    ("score", nullableNat component.score), ("label", .str label),
    ("testable", .bool component.score.isSome), ("notation", .str (component.notation initial))
  ]

private def parseComponent (input : Value) (key : String) (maximum : Nat) (allowsIntubation : Bool) :
    Option (Component maximum allowsIntubation) :=
  match input.getField? key with
  | some (.str "not-testable") => some .notTestable
  | some (.str "intubated") =>
    if h : allowsIntubation = true then some (.intubated h) else none
  | some (.num n) => do
    let raw ← n.toInt?
    let score := raw.toNat
    if bounds : 1 ≤ score ∧ score ≤ maximum then some (.tested score bounds) else none
  | _ => none

structure Components where
  eye : Component 4 false
  verbal : Component 5 true
  motor : Component 6 false

def parseComponents (input : Value) : Option Components := do
  let eye ← parseComponent input "eye" 4 false
  let verbal ← parseComponent input "verbal" 5 true
  let motor ← parseComponent input "motor" 6 false
  return { eye, verbal, motor }

def Components.total (input : Components) : Option Nat := do
  let eye ← input.eye.score
  let verbal ← input.verbal.score
  let motor ← input.motor.score
  return eye + verbal + motor

def Components.notation (input : Components) : String :=
  s!"{input.eye.notation "E"} {input.verbal.notation "V"} {input.motor.notation "M"}"

def formatTotal (total : Option Nat) (components : String) : String :=
  match total with
  | none => components
  | some score => s!"GCS {score}: {components}"

inductive TbiBand where
  | severe | moderate | mild
  deriving DecidableEq

def TbiBand.reference : TbiBand → ScoreBand
  | .severe => { key := "severe", label := "TCE grave", min := 3, max := 8, tone := .danger }
  | .moderate => { key := "moderate", label := "TCE moderado", min := 9, max := 12, tone := .warning }
  | .mild => { key := "mild", label := "TCE leve", min := 13, max := 15, tone := .success }

def TbiBand.rangeLabel (band : TbiBand) : String :=
  s!"{band.reference.min}–{band.reference.max}"

def tbiBand (total : Nat) : TbiBand :=
  if total ≤ TbiBand.severe.reference.max then .severe
  else if total ≤ TbiBand.moderate.reference.max then .moderate
  else .mild

private def tbiWarnings : Array ClinicalWarning := #[
  { level := .info
    message := "Registre sempre E/V/M e fatores de interferência; o total isolado perde informação clínica." },
  { level := .info
    message := s!"As faixas {TbiBand.mild.rangeLabel}, {TbiBand.moderate.rangeLabel} e {TbiBand.severe.rangeLabel} classificam a gravidade do TCE; não identificam a causa do rebaixamento nem determinam conduta isoladamente." }
]

def interpret : Option Nat → ClinicalInterpretation
  | none =>
    { severity := .none
      summary := "Escore total não calculado (há componente NT)."
      recommendationLevel := .notApplicable
      recommendations := #[
        "Comunique os componentes testáveis e o motivo de NT; não estime nem substitua o componente ausente por 1."
      ]
      warnings := #[{
        level := .caution
        message := "A orientação oficial do GCS é não informar total quando qualquer componente for não testável, inclusive por intubação, sedação, paralisia ou trauma local."
      }] }
  | some total =>
    let band := tbiBand total
    let (label, severity, recommendationLevel, recommendation) :
        String × Severity × RecommendationLevel × String :=
      match band with
      | .severe =>
        ("grave", .high, .urgent,
          "Em TCE, esta faixa requer resposta urgente conforme o protocolo local; integre componentes, tendência, pupilas, via aérea e fatores confundidores.")
      | .moderate =>
        ("moderada", .moderate, .consider,
          "Reavalie seriado e integre ao mecanismo, exame neurológico, pupilas e protocolo de TCE.")
      | .mild =>
        ("leve", .low, .none,
          "Mantenha documentação seriada. GCS 15 não exclui déficit focal ou TCE; GCS abaixo do basal exige contextualização.")
    { severity
      summary := s!"{total}/{TbiBand.mild.reference.max}: em TCE, faixa {label} ({band.rangeLabel})."
      recommendationLevel
      recommendations := #[recommendation]
      warnings := tbiWarnings }

def calculate (input : Components) : Value :=
  let total := input.total
  let eye := input.eye.toJson "E" fun
    | 4 => "Espontânea"
    | 3 => "Ao som"
    | 2 => "À pressão"
    | _ => "Ausente"
  let verbal := input.verbal.toJson "V" fun
    | 5 => "Orientado"
    | 4 => "Confuso"
    | 3 => "Palavras inapropriadas"
    | 2 => "Sons incompreensíveis"
    | _ => "Ausente"
  let motor := input.motor.toJson "M" fun
    | 6 => "Obedece comandos"
    | 5 => "Localiza a pressão"
    | 4 => "Flexão normal à pressão"
    | 3 => "Flexão anormal"
    | 2 => "Extensão anormal"
    | _ => "Ausente"
  .obj #[
    ("totalScore", nullableNat total),
    ("isComplete", .bool total.isSome),
    ("components", .obj #[("eye", eye), ("verbal", verbal), ("motor", motor)]),
    ("notation", .str (formatTotal total input.notation)),
    ("interpretation", (interpret total).toJson)
  ]

theorem score_bounds (component : Component maximum allowsIntubation) (score : Nat)
    (observed : component.score = some score) : 1 ≤ score ∧ score ≤ maximum := by
  cases component with
  | tested n bounds =>
    have eq : n = score := Option.some.inj observed
    simpa [eq] using bounds
  | notTestable | intubated _ => contradiction

theorem total_is_sum_of_tested_components (input : Components) (e v m : Nat)
    (eye : input.eye.score = some e) (verbal : input.verbal.score = some v)
    (motor : input.motor.score = some m) : input.total = some (e + v + m) := by
  simp [Components.total, eye, verbal, motor]

theorem no_total_iff_any_component_untestable (input : Components) :
    input.total = none ↔
      input.eye.score = none ∨ input.verbal.score = none ∨ input.motor.score = none := by
  cases eye : input.eye.score <;> cases verbal : input.verbal.score <;> cases motor : input.motor.score <;>
    simp [Components.total, eye, verbal, motor]

theorem intubation_precludes_total (eye : Component 4 false) (motor : Component 6 false) :
    Components.total ⟨eye, .intubated rfl, motor⟩ = none := by
  exact (no_total_iff_any_component_untestable _).2 (Or.inr (Or.inl rfl))

theorem total_bounds (input : Components) (score : Nat) (tested : input.total = some score) :
    3 ≤ score ∧ score ≤ 15 := by
  cases eye : input.eye.score with
  | none => simp [Components.total, eye] at tested
  | some e =>
    cases verbal : input.verbal.score with
    | none => simp [Components.total, eye, verbal] at tested
    | some v =>
      cases motor : input.motor.score with
      | none => simp [Components.total, eye, verbal, motor] at tested
      | some m =>
        have eBounds := score_bounds _ _ eye
        have vBounds := score_bounds _ _ verbal
        have mBounds := score_bounds _ _ motor
        simp [Components.total, eye, verbal, motor] at tested
        omega

theorem severe_iff_nice_head_injury_band (score : Nat) (minimum : 3 ≤ score) :
    tbiBand score = .severe ↔ 3 ≤ score ∧ score ≤ 8 := by
  by_cases severe : score ≤ 8 <;> by_cases moderate : score ≤ 12 <;>
    simp [tbiBand, TbiBand.reference, minimum, severe, moderate]

theorem moderate_iff_nice_head_injury_band (score : Nat) :
    tbiBand score = .moderate ↔ 9 ≤ score ∧ score ≤ 12 := by
  by_cases severe : score ≤ 8 <;> by_cases moderate : score ≤ 12 <;>
    simp [tbiBand, TbiBand.reference, severe, moderate] <;> omega

theorem mild_iff_nice_head_injury_band (score : Nat) (maximum : score ≤ 15) :
    tbiBand score = .mild ↔ 13 ≤ score ∧ score ≤ 15 := by
  by_cases severe : score ≤ 8 <;> by_cases moderate : score ≤ 12 <;>
    simp [tbiBand, TbiBand.reference, maximum, severe, moderate] <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "testable_components_respect_source_bounds",
      "total_is_sum_of_three_testable_components",
      "total_absent_if_and_only_if_any_component_is_not_testable",
      "intubation_precludes_total",
      "total_in_three_to_fifteen",
      "nice_tbi_bands_severe_3_to_8_moderate_9_to_12_mild_13_to_15"
    ]
    unverifiedScope := #[
      "The testable components follow the modern structured Glasgow assessment aid. The clinician selects observations and identifies interfering factors.",
      "TBI bands apply to head injury. The interpretation wording, translations and action in context are outside the formal proofs."
    ] }

def evaluateJson (value : Value) : Value :=
  match parseComponents value with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Entrada inválida para Escala de Coma de Glasgow."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input)

def integerRange (minimum maximum : Nat) (nullable : Bool := false) : Value :=
  let type := if nullable then .arr #[.str "integer", .str "null"] else .str "integer"
  .obj #[("type", type), ("minimum", Value.ofNat minimum), ("maximum", Value.ofNat maximum)]

def componentInputSchema (minimum maximum : Nat) (allowsIntubation : Bool := false) : Value :=
  let codes := if allowsIntubation then #["not-testable", "intubated"] else #["not-testable"]
  .obj #[("oneOf", .arr #[integerRange minimum maximum, Schema.stringEnum codes])]

def componentInputFields : Array (String × Value) :=
  #[("eye", componentInputSchema 1 4), ("verbal", componentInputSchema 1 5 true),
    ("motor", componentInputSchema 1 6)]

private def componentResultSchema (maximum : Nat) : Value :=
  Schema.object #[
    ("score", integerRange 1 maximum true), ("label", Schema.string),
    ("testable", Schema.boolean), ("notation", Schema.string)
  ]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Teasdale G, Jennett B. Lancet. 1974;2(7872):81-84. https://pubmed.ncbi.nlm.nih.gov/4136544/"
      url := "https://pubmed.ncbi.nlm.nih.gov/4136544/"
      version := "Ano(s) explicitado(s) na referência: 1974" },
    { id := "reference-2"
      citation := "University of Glasgow. Glasgow Structured Approach to Assessment of the GCS. https://www.glasgowcomascale.org/downloads/GCS-Assessment-Aid-English.pdf"
      url := "https://www.glasgowcomascale.org/downloads/GCS-Assessment-Aid-English.pdf"
      version := "University of Glasgow, GCS Assessment Aid, versão inglesa consultada em 21/11/2026" },
    { id := "reference-3"
      citation := "University of Glasgow. Glasgow Coma Scale FAQ, factors interfering with assessment. https://www.glasgowcomascale.org/faq/"
      url := "https://www.glasgowcomascale.org/faq/"
      version := "Página oficial sem data de edição declarada; consultada em 2026-11-21" },
    { id := "reference-4"
      citation := "NICE. Head injury: assessment and early management (NG232), Terms used in this guideline. https://www.nice.org.uk/guidance/ng232/chapter/recommendations#terms-used-in-this-guideline"
      url := "https://www.nice.org.uk/guidance/ng232/chapter/recommendations#terms-used-in-this-guideline"
      version := "NICE NG232, 18 de maio de 2023, edição PDF consultada em 21/11/2026" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Glasgow soma respostas ocular, verbal e motora apenas quando todas são testáveis; total completo varia de 3 a 15 e cada componente permanece identificável."
      sources := #[{ sourceId := "reference-2", locator := "GCS Assessment Aid, p. 1, tabelas Eye opening, Verbal response e Best motor response" }, { sourceId := "reference-4", locator := "Terms used in this guideline, Glasgow Coma Scale (PDF pp. 41–42), soma de 3 a 15" }]
      declarations := #["MedCalc.Calculators.GlasgowComa.Component.score", "MedCalc.Calculators.GlasgowComa.Components.total", "MedCalc.Calculators.GlasgowComa.Components.notation"]
      theorems := #["MedCalc.Calculators.GlasgowComa.score_bounds", "MedCalc.Calculators.GlasgowComa.total_is_sum_of_tested_components", "MedCalc.Calculators.GlasgowComa.total_bounds"]
      support := .sourceVerified
      notes := "Confrontadas as três respostas e seus máximos (E4, V5, M6) com a ficha oficial. O NICE explicita a soma com os três componentes avaliados." },
    { id := "domain-2"
      kind := .domain
      statement := "Intubação ou traqueostomia pode tornar a resposta verbal não testável; o componente deve ser registrado como NT, preservando a avaliação dos demais."
      sources := #[{ sourceId := "reference-3", locator := "FAQ 1, fatores que interferem na comunicação e no exame" }]
      declarations := #["MedCalc.Calculators.GlasgowComa.Component.notation", "MedCalc.Calculators.GlasgowComa.parseComponents", "MedCalc.Calculators.GlasgowComa.Components.total"]
      theorems := #["MedCalc.Calculators.GlasgowComa.no_total_iff_any_component_untestable", "MedCalc.Calculators.GlasgowComa.intubation_precludes_total"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferida a orientação da University of Glasgow sobre interferência e NT. Não é uma validação de todos os descritores traduzidos do app." },
    { id := "classification-3"
      kind := .classification
      statement := "As bandas 3–8, 9–12 e 13–15 são usadas no contexto de traumatismo craniano; não são categorias universais para todas as causas de alteração de consciência."
      sources := #[{ sourceId := "reference-4", locator := "Terms used in this guideline, Head injury, PDF p. 42, três faixas do GCS em TCE" }]
      declarations := #["MedCalc.Calculators.GlasgowComa.tbiBand", "MedCalc.Calculators.GlasgowComa.interpret"]
      theorems := #["MedCalc.Calculators.GlasgowComa.severe_iff_nice_head_injury_band", "MedCalc.Calculators.GlasgowComa.moderate_iff_nice_head_injury_band", "MedCalc.Calculators.GlasgowComa.mild_iff_nice_head_injury_band"]
      support := .sourceVerified
      notes := "O texto oficial especifica TCE leve em 13–15, moderado em 9–12 e grave em 8 ou menos. O aplicativo limita essa leitura ao TCE." }
  ]
  publicDocs := #[
    { toolId := some "gcs"
      method := "Registro estruturado de abertura ocular, resposta verbal e motora."
      population := "Avaliação de consciência com descritores adultos; usar modo pediátrico específico em menores de 5 anos."
      variant := "GCS estruturada adulta, três componentes; sem componente pupilar."
      calculation := "Total E+V+M somente se todos testáveis; 3–15. Preserva notação de cada componente."
      thresholds := "No contexto de TCE: 13–15 leve, 9–12 moderado, 3–8 grave. Não são faixas universais de coma."
      interpretation := "Descrever tendência seriada e componentes além do total; número isolado não determina via aérea ou prognóstico."
      limitations := "Intubação é VNT, não V1. Sedação, paralisia, trauma ocular, linguagem e déficit basal interferem. Não há imputação de componente NT."
      inputs := #[
        { label := "Olhos", unit := "1–4 ou NT" },
        { label := "Verbal", unit := "1–5 ou NT/intubado" },
        { label := "Motor", unit := "1–6 ou NT" }
      ]
      sources := #[
        { id := "glasgow-official"
          reference := .evidence "reference-3" (some "University of Glasgow. Glasgow Coma Scale: FAQ e abordagem estruturada.") none
          role := "definition"
          supports := #["method", "population", "inputs", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Orientação oficial conferida: comunicar E/V/M, registrar NT em intubação/interferência e não informar total com componente NT." },
        { id := "nice-ng232"
          reference := .publicContext "NICE. Head injury: assessment and early management. NG232. 2023." (some "https://www.nice.org.uk/guidance/ng232/chapter/recommendations")
          role := "definition"
          supports := #["thresholds", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Texto oficial indexado conferido para comunicação de componentes e faixas TCE 13–15/9–12/≤8." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Regras NT/comunicação e faixas TCE correspondem às fontes oficiais consultadas." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escala de Coma de Glasgow"
    category := "neurology-stroke-coma"
    description := "GCS adulto com E/V/M explícitos, componentes NT e total apenas quando todo o exame é testável"
    clinicalVersion := clinicalVersion
    verification
    references := #[
      "Teasdale G, Jennett B. Lancet. 1974;2(7872):81-84. https://pubmed.ncbi.nlm.nih.gov/4136544/",
      "University of Glasgow. Glasgow Structured Approach to Assessment of the GCS. https://www.glasgowcomascale.org/downloads/GCS-Assessment-Aid-English.pdf",
      "University of Glasgow. Glasgow Coma Scale FAQ, factors interfering with assessment. https://www.glasgowcomascale.org/faq/",
      "NICE. Head injury: assessment and early management (NG232), Terms used in this guideline. https://www.nice.org.uk/guidance/ng232/chapter/recommendations#terms-used-in-this-guideline"
    ]
    inputSchemaJson := Schema.object componentInputFields
    resultSchemaJson := Schema.object #[
      ("totalScore", integerRange TbiBand.severe.reference.min TbiBand.mild.reference.max true),
      ("isComplete", Schema.boolean),
      ("components", Schema.object #[
        ("eye", componentResultSchema 4), ("verbal", componentResultSchema 5), ("motor", componentResultSchema 6)
      ]),
      ("notation", Schema.string), ("interpretation", ClinicalInterpretation.schema)
    ]
    scoreBands := #[(TbiBand.severe.reference), TbiBand.moderate.reference, TbiBand.mild.reference]
    evaluate := evaluateJson }

end MedCalc.Calculators.GlasgowComa
