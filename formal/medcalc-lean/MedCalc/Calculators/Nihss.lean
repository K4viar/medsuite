module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Nihss

open MedCalc.Json MedCalc.Types

attribute [local simp] okEnvelope_getBool_ok errorEnvelope_getBool_ok

def calculatorId := "nihss"
def clinicalVersion := "1.1.0"

structure ItemSpec where
  key : String
  label : String
  maximum : Nat
  permitsUntestable : Bool := false

def items : List ItemSpec := [
  ⟨"item1a", "1a. Nível de Consciência", 3, false⟩,
  ⟨"item1b", "1b. Perguntas", 2, false⟩,
  ⟨"item1c", "1c. Comandos", 2, false⟩,
  ⟨"item2", "2. Melhor olhar conjugado", 2, false⟩,
  ⟨"item3", "3. Campos visuais", 3, false⟩,
  ⟨"item4", "4. Paralisia facial", 3, false⟩,
  ⟨"item5a", "5a. Braço esquerdo", 4, true⟩,
  ⟨"item5b", "5b. Braço direito", 4, true⟩,
  ⟨"item6a", "6a. Perna esquerda", 4, true⟩,
  ⟨"item6b", "6b. Perna direita", 4, true⟩,
  ⟨"item7", "7. Ataxia", 2, true⟩,
  ⟨"item8", "8. Sensibilidade", 2, false⟩,
  ⟨"item9", "9. Melhor linguagem", 3, false⟩,
  ⟨"item10", "10. Disartria", 2, true⟩,
  ⟨"item11", "11. Extinção / desatenção", 2, false⟩
]

def scaleMaximum : Nat := (items.map ItemSpec.maximum).sum

inductive ScoreChoice (item : ItemSpec) where
  | numeric (score : Fin (item.maximum + 1))
  | untestable (allowed : item.permitsUntestable = true)

def parseItem (input : Value) (item : ItemSpec) : Option (ScoreChoice item) := do
  if input.getStr? item.key = some "UNTESTABLE" then
    if allowed : item.permitsUntestable = true then return .untestable allowed else none
  else
    let integer ← input.getInt? item.key
    if inRange : 0 ≤ integer ∧ integer ≤ (item.maximum : Int) then
      return .numeric ⟨integer.toNat, by omega⟩
    else none

private theorem untestable_has_no_integer (input : Value) (key : String)
    (h : input.getStr? key = some "UNTESTABLE") : input.getInt? key = none := by
  cases field : input.getField? key with
  | none => simp [Value.getStr?, field] at h
  | some value => cases value <;> simp_all [Value.getStr?, Value.getInt?]

theorem parseItem_iff_numeric_or_permitted_untestable (input : Value) (item : ItemSpec) :
    (parseItem input item).isSome = true ↔
      (∃ score : Int, input.getInt? item.key = some score ∧ 0 ≤ score ∧ score ≤ item.maximum) ∨
      (input.getStr? item.key = some "UNTESTABLE" ∧ item.permitsUntestable = true) := by
  by_cases untestable : input.getStr? item.key = some "UNTESTABLE"
  · have noInteger := untestable_has_no_integer input item.key untestable
    cases allowed : item.permitsUntestable <;> simp [parseItem, untestable, noInteger, allowed]
  · cases numeric : input.getInt? item.key with
    | none => simp [parseItem, untestable, numeric]
    | some number =>
      by_cases valid : 0 ≤ number ∧ number ≤ (item.maximum : Int) <;>
        simp [parseItem, untestable, numeric, valid]

structure ScoredItems (specs : List ItemSpec) where
  total : Nat
  bounded : total ≤ (specs.map ItemSpec.maximum).sum
  untestableItems : List String

def collectItems (input : Value) : (selected : List ItemSpec) → Option (ScoredItems selected)
  | [] => some ⟨0, Nat.le_refl 0, []⟩
  | item :: rest => do
    let choice ← parseItem input item
    let accumulated ← collectItems input rest
    match choice with
    | .untestable _ =>
      return ⟨accumulated.total, by
        simpa using Nat.le_trans accumulated.bounded (Nat.le_add_left _ item.maximum),
        item.label :: accumulated.untestableItems⟩
    | .numeric score =>
      return ⟨score.val + accumulated.total, Nat.add_le_add (by omega) accumulated.bounded,
        accumulated.untestableItems⟩

theorem collectItems_sound_complete (input : Value) (specs : List ItemSpec) :
    (collectItems input specs).isSome = true ↔
      ∀ item ∈ specs, (parseItem input item).isSome = true := by
  induction specs with
  | nil => simp [collectItems]
  | cons item rest ih =>
    cases choice : parseItem input item with
    | none => simp [collectItems, choice]
    | some response =>
      cases remaining : collectItems input rest with
      | none => simp_all [collectItems]
      | some scores => cases response <;> simp_all [collectItems]

theorem collected_items_preserve_numeric_sum_and_untestable_order
    (input : Value) (specs : List ItemSpec) (scores : ScoredItems specs)
    (accepted : collectItems input specs = some scores) :
    scores.total = (specs.map fun item => ((input.getInt? item.key).map Int.toNat).getD 0).sum ∧
      scores.untestableItems =
        (specs.filter fun item => input.getStr? item.key == some "UNTESTABLE").map ItemSpec.label := by
  induction specs with
  | nil =>
    simp [collectItems] at accepted
    subst scores
    exact ⟨rfl, rfl⟩
  | cons item rest ih =>
    cases remaining : collectItems input rest with
    | none =>
      cases h : parseItem input item <;> simp [collectItems, h, remaining] at accepted
    | some accumulated =>
      have ⟨sum, labels⟩ := ih accumulated remaining
      by_cases untestable : input.getStr? item.key = some "UNTESTABLE"
      · cases allowed : item.permitsUntestable <;> simp [collectItems, parseItem, untestable, allowed, remaining] at accepted
        subst scores
        simp [untestable, untestable_has_no_integer input item.key untestable, sum, labels]
      · cases numeric : input.getInt? item.key with
        | none => simp [collectItems, parseItem, untestable, numeric] at accepted
        | some number =>
          by_cases valid : 0 ≤ number ∧ number ≤ (item.maximum : Int) <;>
            simp [collectItems, parseItem, untestable, numeric, valid, remaining] at accepted
          subst scores
          simp [untestable, numeric, sum, labels]

private def isJustificationSpace (c : Char) : Bool :=
  let n := c.toNat
  (0x9 ≤ n && n ≤ 0xD) || (0x2000 ≤ n && n ≤ 0x200A) ||
    [0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF].contains n

private def readJustification (input : Value) : Option Bool :=
  match input.getField? "untestableJustification" with
  | none => some false
  | some (.str text) => if text.toList.any (fun c => !isJustificationSpace c) then some true else none
  | _ => none

inductive Assessment where
  | complete (score : Fin (scaleMaximum + 1))
  | incomplete (untestableItems : List String)

def finalize (scores : ScoredItems items) (hasJustification : Bool) : Option Assessment :=
  if scores.untestableItems.isEmpty then
    some (.complete ⟨scores.total, Nat.lt_succ_of_le scores.bounded⟩)
  else if hasJustification then some (.incomplete scores.untestableItems)
  else none

def comaItemsConsistent (input : Value) : Bool :=
  input.getInt? "item1a" != some 3 ||
    (input.getInt? "item1b" == some 2 && input.getInt? "item1c" == some 2 &&
     (input.getInt? "item7" == some 0 || input.getStr? "item7" == some "UNTESTABLE") &&
     input.getInt? "item8" == some 2 && input.getInt? "item9" == some 3)

theorem coma_requires_documented_item_scores (input : Value) (coma : input.getInt? "item1a" = some 3) :
    comaItemsConsistent input = true ↔
      input.getInt? "item1b" = some 2 ∧ input.getInt? "item1c" = some 2 ∧
      (input.getInt? "item7" = some 0 ∨ input.getStr? "item7" = some "UNTESTABLE") ∧
      input.getInt? "item8" = some 2 ∧ input.getInt? "item9" = some 3 := by
  simp [comaItemsConsistent, coma, and_assoc]

private def parseAssessment (input : Value) : Option Assessment := do
  let hasJustification ← readJustification input
  let scores ← collectItems input items
  finalize scores hasJustification

inductive Band where
  | none | mild | moderate | severe | verySevere
  deriving DecidableEq

def Band.scale : Band → ScoreBand
  | .none => {key := "none", label := "NIHSS 0", min := 0, max := 0, tone := .info}
  | .mild => {key := "mild", label := "Leve", min := 1, max := 4, tone := .info}
  | .moderate => {key := "moderate", label := "Moderado", min := 5, max := 14, tone := .warning}
  | .severe => {key := "severe", label := "Grave", min := 15, max := 24, tone := .danger}
  | .verySevere => {
    key := "very-severe", label := "Muito grave", shortLabel := some "M. grave", min := 25, max := scaleMaximum,
    tone := .rose}

def Band.longLabel : Band → String
  | .none => "Nenhum déficit capturado pelo NIHSS"
  | .mild => "AVC leve"
  | .moderate => "AVC moderado"
  | .severe => "AVC grave"
  | .verySevere => "AVC muito grave"

def Band.severity : Band → Severity
  | .none => .none
  | .mild => .low
  | .moderate => .moderate
  | .severe | .verySevere => .high

def classify (score : Nat) : Band :=
  if score ≤ Band.none.scale.max then .none
  else if score ≤ Band.mild.scale.max then .mild
  else if score ≤ Band.moderate.scale.max then .moderate
  else if score ≤ Band.severe.scale.max then .severe
  else .verySevere

private def bands : Array Band := #[.none, .mild, .moderate, .severe, .verySevere]

def hasPcdtReminder (score : Nat) : Bool := score ≥ 6
def hasVerySevereReminder (score : Nat) : Bool := score > 25

private def guidance (score : Nat) : Array String :=
  #["Avalie imediatamente se há déficit incapacitante e elegibilidade para reperfusão, independentemente da pontuação NIHSS."] ++
  (if hasPcdtReminder score then #[
    "No PCDT brasileiro, NIHSS ≥ 6 integra os critérios das vias de trombectomia; confirme também janela, oclusão, funcionalidade prévia, imagem e demais requisitos do protocolo."] else #[]) ++
  (if hasVerySevereReminder score then #[
    "Escore > 25 representa déficit muito grave nesta classificação descritiva; não use o total isoladamente para limitar reperfusão ou outros tratamentos."] else #[])

private def commonWarning : ClinicalWarning := {
  level := .caution
  message := "O NIHSS isoladamente não define trombólise, trombectomia ou outra conduta."
}

def Assessment.totalScore : Assessment → Option Nat
  | .complete score => some score.val
  | .incomplete _ => none

def Assessment.severityBand : Assessment → Option Band
  | .complete score => some (classify score.val)
  | .incomplete _ => none

def Assessment.guidanceNotes : Assessment → Array String
  | .complete score => guidance score.val
  | .incomplete _ => #[]

private def Assessment.interpretation : Assessment → ClinicalInterpretation
  | .complete score =>
    let band := classify score.val
    { severity := band.severity
      summary := s!"{band.longLabel} (NIHSS {score.val})."
      recommendationLevel := .urgent
      recommendations := guidance score.val
      warnings := #[commonWarning] }
  | .incomplete untestableItems =>
    { severity := .moderate
      summary := s!"NIHSS incompleto: {untestableItems.length} item(ns) não testável(is); total e classificação não emitidos."
      recommendationLevel := .notApplicable
      recommendations := #[
        "Documente a justificativa de cada item não testável e descreva os déficits observados sem imputar zero.",
        "Avalie imediatamente déficit incapacitante, janela e elegibilidade para reperfusão independentemente do NIHSS."]
      warnings := #[commonWarning,
        {level := .caution, message :=
          "Itens não testáveis impedem a emissão de total, faixa de gravidade e recomendação baseada no escore."}] }

private def Assessment.toJson (assessment : Assessment) : Value :=
  let band := assessment.severityBand
  let (untestableItems, completeness) := match assessment with
    | .complete _ => (#[], "complete")
    | .incomplete labels => (labels.toArray, "partial-with-untestable-items")
  .obj #[
    ("totalScore", (assessment.totalScore.map Value.ofNat).getD .null),
    ("severity", .str ((band.map Band.longLabel).getD "Escore incompleto")),
    ("severityBand", (band.map fun b => Value.str b.scale.key).getD .null),
    ("untestableItems", .arr (untestableItems.map Value.str)),
    ("guidanceNotes", .arr (assessment.guidanceNotes.map Value.str)),
    ("scoreCompleteness", .str completeness),
    ("interpretation", assessment.interpretation.toJson)]

theorem official_scale_maximum : scaleMaximum = 42 := by decide

theorem official_untestable_items_only :
    (items.filter ItemSpec.permitsUntestable).map ItemSpec.key =
      ["item5a", "item5b", "item6a", "item6b", "item7", "item10"] := by decide

theorem untestable_requires_official_item (input : Value) (item : ItemSpec)
    (un : input.getStr? item.key = some "UNTESTABLE") (disallowed : item.permitsUntestable = false) :
    parseItem input item = none := by
  simp [parseItem, un, disallowed]

theorem untestable_without_justification_is_rejected (scores : ScoredItems items)
    (nonempty : scores.untestableItems.isEmpty = false) : finalize scores false = none := by
  simp [finalize, nonempty]

theorem partial_assessment_has_no_numerical_interpretation (untestable : List String) :
    (Assessment.incomplete untestable).totalScore = none ∧
    (Assessment.incomplete untestable).severityBand = none ∧
    (Assessment.incomplete untestable).guidanceNotes = #[] := by
  simp [Assessment.totalScore, Assessment.severityBand, Assessment.guidanceNotes]

theorem complete_score_at_most_42 (score : Fin (scaleMaximum + 1)) :
    score.val ≤ 42 := by
  have h : score.val < scaleMaximum + 1 := score.isLt
  simp only [official_scale_maximum] at h
  omega

theorem zero_has_its_own_band (score : Nat) : classify score = .none ↔ score = 0 := by
  by_cases z : score = 0 <;> by_cases a : score ≤ 4 <;> by_cases b : score ≤ 14 <;> by_cases c : score ≤ 24 <;>
    simp [classify, Band.scale, z, a, b, c]

theorem very_severe_at_25 (score : Nat) : classify score = .verySevere ↔ 25 ≤ score := by
  by_cases z : score = 0 <;> by_cases a : score ≤ 4 <;> by_cases b : score ≤ 14 <;> by_cases c : score ≤ 24 <;>
    simp [classify, Band.scale, z, a, b, c] <;> omega

theorem pcdt_reminder_at_6 (score : Nat) : hasPcdtReminder score = true ↔ 6 ≤ score := by
  simp [hasPcdtReminder]

theorem extra_very_severe_reminder_strictly_above_25 (score : Nat) :
    hasVerySevereReminder score = true ↔ 25 < score := by simp [hasVerySevereReminder]

private theorem encoded_complete_result_matches_score_and_guidance (score : Fin (scaleMaximum + 1)) :
    let result := (Assessment.complete score).toJson
    result.getField? "totalScore" = some (Value.ofNat score.val) ∧
    result.getStr? "severityBand" = some
      (if score.val = 0 then "none" else if score.val ≤ 4 then "mild" else
        if score.val ≤ 14 then "moderate" else if score.val ≤ 24 then "severe" else "very-severe") ∧
    result.getField? "guidanceNotes" = some (.arr (((Assessment.complete score).guidanceNotes).map Value.str)) ∧
    ((Assessment.complete score).guidanceNotes).size = 1 + (if 6 ≤ score.val then 1 else 0) + (if 25 < score.val then 1 else 0) := by
  dsimp only
  refine ⟨rfl, ?_, rfl, ?_⟩
  · change some (classify score.val).scale.key = _
    by_cases z : score.val = 0 <;> by_cases mild : score.val ≤ 4 <;>
      by_cases moderate : score.val ≤ 14 <;> by_cases severe : score.val ≤ 24 <;>
      simp [classify, Band.scale, z, mild, moderate, severe]
  · by_cases pcdt : 6 ≤ score.val <;> by_cases severe : 25 < score.val <;>
      simp [Assessment.guidanceNotes, guidance, hasPcdtReminder, hasVerySevereReminder, pcdt, severe]

private theorem encoded_partial_result_omits_score_and_reminders (labels : List String) :
    let result := (Assessment.incomplete labels).toJson
    result.getField? "totalScore" = some .null ∧
    result.getField? "severityBand" = some .null ∧
    result.getField? "untestableItems" = some (.arr (labels.toArray.map Value.str)) ∧
    result.getField? "guidanceNotes" = some (.arr #[]) := by
  refine ⟨rfl, rfl, rfl, ?_⟩
  change some (Value.arr ((#[] : Array String).map Value.str)) = _
  simp

def verification : VerificationReport := {
  status := .domainVerified
  provenProperties := #[
    "nihss_complete_score_is_bounded_by_official_item_maximum_42",
    "untestable_limited_to_six_official_items",
    "coma_item_consistency", "an_untestable_item_requires_documented_justification",
    "a_partial_assessment_has_no_score_no_band_and_no_score_based_guidance",
    "zero_has_a_distinct_band",
    "descriptive_very_severe_band_from_25",
    "pcdt_reminder_at_6_and_extra_descriptive_reminder_strictly_above_25",
    "published_complete_and_partial_results_match_the_documented_input_domain"
  ]
  unverifiedScope := #[
    "The caller supplies the scores from an examination performed according to the NINDS instructions. The engine checks permitted scores and UN eligibility by item and requires documentation, and the specified coma anchors. The examiner determines the cause of an untestable item and performs each task.",
    "The severity bands are descriptive. The proofs do not verify source transcription, cohort applicability, timing, imaging, or eligibility for reperfusion."
  ]
}

private def ItemSpec.schema (spec : ItemSpec) : Value :=
  let numeric := .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat spec.maximum)]
  if spec.permitsUntestable then .obj #[("anyOf", .arr #[numeric, .obj #[("const", .str "UNTESTABLE")]])]
  else numeric

def inputSchema : Value :=
  let constant (value : Nat) := Value.obj #[("const", Value.ofNat value)]
  let numericFields := items.toArray.map fun item => (item.key, item.schema)
  let notes := .obj #[("type", .str "string"), ("pattern", .str "\\S")]
  let anyUntestable := (items.filter ItemSpec.permitsUntestable).toArray.map fun item =>
    Schema.object #[(item.key, .obj #[("const", .str "UNTESTABLE")])]
  .obj #[
    ("type", .str "object"), ("required", .arr (numericFields.map fun (key, _) => .str key)),
    ("properties", .obj (numericFields.push ("untestableJustification", notes))),
    ("allOf", .arr #[.obj #[
      ("if", Schema.object #[("item1a", constant 3)]),
      ("then", Schema.object #[("item1b", constant 2), ("item1c", constant 2),
        ("item7", .obj #[("enum", .arr #[Value.ofNat 0, .str "UNTESTABLE"])]),
        ("item8", constant 2), ("item9", constant 3)])]]),
    ("if", .obj #[("anyOf", .arr anyUntestable)]),
    ("then", .obj #[("required", .arr #[.str "untestableJustification"])])]

def resultSchema : Value :=
  let nullable (schema : Value) := Value.obj #[("anyOf", .arr #[schema, Schema.primitive "null"])]
  let total := .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat scaleMaximum)]
  Schema.object #[
    ("totalScore", nullable total),
    ("severity", Schema.string),
    ("severityBand", nullable (Schema.stringEnum (bands.map fun band => band.scale.key))),
    ("untestableItems", Schema.array Schema.string),
    ("guidanceNotes", Schema.array Schema.string),
    ("scoreCompleteness", Schema.stringEnum #["complete", "partial-with-untestable-items"]),
    ("interpretation", ClinicalInterpretation.schema)]

def evaluateJson (input : Value) : Value :=
  if !comaItemsConsistent input then
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Coma (1a = 3): confira perguntas e comandos (1b = 2, 1c = 2), ataxia (7 = 0 ou NT justificado por amputação/fusão), sensibilidade (8 = 2) e linguagem (9 = 3)."
  else match parseAssessment input with
  | some assessment => okEnvelope calculatorId clinicalVersion verification assessment.toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Entrada inválida para NIHSS."

private theorem evaluate_success_iff_documented_assessment (input : Value) :
    (evaluateJson input).getBool? "ok" = some true ↔
      comaItemsConsistent input = true ∧
      ∃ scores : ScoredItems items, collectItems input items = some scores ∧
        match input.getField? "untestableJustification" with
        | none => scores.untestableItems.isEmpty = true
        | some (.str text) => text.toList.any (fun c => !isJustificationSpace c) = true
        | _ => False := by
  cases coma : comaItemsConsistent input
  · simp [evaluateJson, coma]
  · cases collected : collectItems input items with
    | none =>
      cases notes : readJustification input <;> simp [evaluateJson, coma, parseAssessment, collected, notes]
    | some scores =>
      cases field : input.getField? "untestableJustification" with
      | none =>
        by_cases empty : scores.untestableItems = [] <;>
          simp [evaluateJson, coma, parseAssessment, collected, readJustification, field, finalize, empty]
      | some value =>
        cases value <;> simp [evaluateJson, coma, parseAssessment, collected, readJustification, field]
        rename_i contents
        by_cases valid : ∃ c ∈ contents.toList, isJustificationSpace c = false <;>
          by_cases empty : scores.untestableItems = [] <;>
          simp [valid, empty, finalize, Option.bind_some, Option.bind_none] <;> grind

def evidence : ScientificEvidence := {
  sources := #[
    { id := "ninds"
      citation := "https://www.ninds.nih.gov/sites/default/files/2025-03/KnowStroke_NIHStrokeScale_March2025_508c.pdf"
      url := "https://www.ninds.nih.gov/sites/default/files/2025-03/KnowStroke_NIHStrokeScale_March2025_508c.pdf"
      version := "NINDS, NIH Stroke Scale, março de 2025."
      artifact := none },
    { id := "lyden"
      citation := "https://doi.org/10.1161/01.STR.25.11.2220"
      url := "https://doi.org/10.1161/01.STR.25.11.2220"
      version := "Lyden et al., Stroke 25 (1994), pp. 2220–2226; treinamento e confiabilidade." },
    { id := "pcdt"
      citation := "https://www.gov.br/conitec/pt-br/midias/protocolos/resumidos/pcdt-resumido-avc.pdf"
      url := "https://www.gov.br/conitec/pt-br/midias/protocolos/resumidos/pcdt-resumido-avc.pdf"
      version := "PCDT resumido, AVC isquêmico agudo; Portaria Conjunta 29, de 12 de dezembro de 2023." },
    { id := "aha"
      citation := "https://professional.heart.org/en/science-news/2026-guideline-for-the-early-management-of-patients-with-acute-ischemic-stroke/top-things-to-know"
      url := "https://professional.heart.org/en/science-news/2026-guideline-for-the-early-management-of-patients-with-acute-ischemic-stroke/top-things-to-know"
      version := "AHA/ASA, 2026 Guideline for the Early Management of Patients With AIS." },
    { id := "ms"
      citation := "https://bvsms.saude.gov.br/bvs/publicacoes/linha_cuidado_acidente_vascular_cerebral_adulto.pdf"
      url := "https://bvsms.saude.gov.br/bvs/publicacoes/linha_cuidado_acidente_vascular_cerebral_adulto.pdf"
      version := "Ministério da Saúde, Linha de Cuidado do AVC no Adulto, Brasília, 2020." },
    { id := "faixas"
      citation := "https://doi.org/10.3389/fneur.2025.1631275"
      url := "https://doi.org/10.3389/fneur.2025.1631275"
      version := "Measuring severe stroke: a scoping review of RCTs. Front Neurol, 2025." }
  ]
  claims := #[
    { id := "itens"
      kind := .formula
      statement := "A NIHSS soma quinze pontuações numéricas, com máximo teórico de 42 na soma dos limites. Os itens 5a/b, 6a/b, 7 e 10 aceitam não testável com motivo documentado."
      sources := #[{ sourceId := "ninds", locator := "Itens 1a–11, pp. 2–9, colunas Scale Definition e instruções UN nos itens 5, 6, 7 e 10" }, { sourceId := "pcdt", locator := "Critérios de inclusão, escala de 0 a 42 na apresentação" }]
      declarations := #["MedCalc.Calculators.Nihss.items", "MedCalc.Calculators.Nihss.scaleMaximum", "MedCalc.Calculators.Nihss.parseItem", "MedCalc.Calculators.Nihss.collectItems"]
      theorems := #[
        "MedCalc.Calculators.Nihss.official_scale_maximum",
        "MedCalc.Calculators.Nihss.official_untestable_items_only",
        "MedCalc.Calculators.Nihss.complete_score_at_most_42",
        "MedCalc.Calculators.Nihss.parseItem_iff_numeric_or_permitted_untestable",
        "MedCalc.Calculators.Nihss.untestable_has_no_integer",
        "MedCalc.Calculators.Nihss.collectItems_sound_complete",
        "MedCalc.Calculators.Nihss.collected_items_preserve_numeric_sum_and_untestable_order"
      ]
      support := .sourceVerified
      notes := "Os quinze limites e os seis campos UN foram confrontados com a versão oficial do NINDS. Para membros, a artrodese relevante é a do ombro ou quadril, respectivamente." },
    { id := "coma"
      kind := .domain
      statement := "Com 1a = 3, as perguntas e comandos não são executados, a ataxia recebe zero em quem não compreende o teste (ou NT por limitação anatômica), a sensibilidade recebe 2 e a linguagem recebe 3."
      sources := #[{ sourceId := "ninds", locator := "Itens 1a–c e 7–9, especialmente a descrição de ausência de ataxia no paciente incapaz de compreender e as instruções explícitas para coma nos itens 8 e 9" }]
      declarations := #["MedCalc.Calculators.Nihss.comaItemsConsistent", "MedCalc.Calculators.Nihss.evaluateJson"]
      theorems := #["MedCalc.Calculators.Nihss.coma_requires_documented_item_scores"]
      support := .sourceVerified
      notes := "O aplicativo exige registros compatíveis com as âncoras de exame. A fonte determina 8=2 e 9=3 expressamente. Os itens 1b, 1c e 7 seguem as respectivas instruções para ausência de compreensão/resposta." },
    { id := "incompleto"
      kind := .domain
      statement := "O aplicativo conserva o registro de NT e retém o total e as faixas quando qualquer item tem NT."
      sources := #[{ sourceId := "ninds", locator := "Instruções para registro de UN nos itens 5, 6, 7 e 10" }]
      declarations := #["MedCalc.Calculators.Nihss.finalize", "MedCalc.Calculators.Nihss.Assessment.totalScore", "MedCalc.Calculators.Nihss.Assessment.severityBand"]
      theorems := #[
        "MedCalc.Calculators.Nihss.untestable_without_justification_is_rejected",
        "MedCalc.Calculators.Nihss.partial_assessment_has_no_numerical_interpretation",
        "MedCalc.Calculators.Nihss.evaluate_success_iff_documented_assessment",
        "MedCalc.Calculators.Nihss.encoded_partial_result_omits_score_and_reminders"
      ]
      support := .projectDecision
      notes := "O manual pede registrar UN e explicar a razão. A supressão do total incompleto é a política do aplicativo; nenhum item é imputado como zero." },
    { id := "gravidade"
      kind := .classification
      statement := "Os intervalos descritivos são zero, 1–4, 5–14, 15–24 e ≥25."
      sources := #[{ sourceId := "faixas", locator := "Introdução, parágrafo que descreve as faixas usuais; Resultados, heterogeneidade dos limiares" }]
      declarations := #["MedCalc.Calculators.Nihss.classify", "MedCalc.Calculators.Nihss.Band.scale"]
      theorems := #[
        "MedCalc.Calculators.Nihss.zero_has_its_own_band",
        "MedCalc.Calculators.Nihss.very_severe_at_25",
        "MedCalc.Calculators.Nihss.encoded_complete_result_matches_score_and_guidance",
        "MedCalc.Calculators.Nihss.extra_very_severe_reminder_strictly_above_25"
      ]
      support := .sourceVerified
      notes := "Estas são faixas usadas em pesquisa. A revisão registra variação dos limites entre estudos. O escore zero descreve o exame e não exclui AVC." },
    { id := "reperfusao"
      kind := .recommendation
      statement := "No PCDT brasileiro, NIHSS ≥6 é um dos critérios de trombectomia. Déficit incapacitante exige avaliação para reperfusão independentemente da pontuação."
      sources := #[{ sourceId := "pcdt", locator := "p. 2, critérios de inclusão da trombectomia até 8 h e entre 8 e 24 h" }, { sourceId := "aha", locator := "Top Things to Know, recomendação de trombólise até 4,5 h em pacientes elegíveis com déficit incapacitante" }]
      declarations := #["MedCalc.Calculators.Nihss.hasPcdtReminder", "MedCalc.Calculators.Nihss.Assessment.guidanceNotes"]
      theorems := #["MedCalc.Calculators.Nihss.pcdt_reminder_at_6"]
      support := .sourceVerified
      notes := "Conferidos o limite inclusivo de seis e o conjunto de critérios associado. A decisão de tratamento considera tempo, imagem e demais critérios de elegibilidade." },
    { id := "estimulos"
      kind := .domain
      statement := "O modo paciente usa as figuras de descrição e nomeação do NINDS e as frases portuguesas do cartão do Ministério da Saúde."
      sources := #[{ sourceId := "ninds", locator := "Figuras para descrição da cena e nomeação, pp. 10–11" }, { sourceId := "ms", locator := "Anexo B, figura 4, p. 42, cartão de leitura em português" }]
      declarations := #["MedCalc.Calculators.Nihss.items"]
      theorems := #[]
      support := .sourceVerified
      notes := "Foi conferido o conteúdo dos estímulos. Não foi identificada uma validação específica dessa combinação de edição gráfica norte-americana e cartão de leitura brasileiro." }
  ]
  publicDocs := #[
    { method := "Soma dos itens observados do exame neurológico NIHSS."
      population := "Avaliação de déficit no contexto de AVC por examinador treinado."
      variant := "Itens NINDS março 2025, com política conservadora para exame parcial e bandas locais declaradas."
      calculation := "Soma numérica somente com exame completo; UN em item permitido suprime total/faixa/recomendação por escore. Braços são observados por 10 s e pernas por 5 s. Com 1a = 3, exigem-se 1b/1c = 2, 7 = 0 (ou NT anatômico justificado), 8 = 2 e 9 = 3."
      thresholds := "Runtime descreve 0, 1–4, 5–14, 15–24 e >24; são bandas de exibição, não regras de elegibilidade. O PDF NINDS define os itens, não valida essas bandas locais."
      interpretation := "NIHSS 0 não exclui AVC; déficit incapacitante pode ocorrer com total baixo. Reperfusão exige via completa."
      limitations := "UN nunca equivale a zero. Sensibilidade varia conforme território/déficit. O cartão português segue o anexo B do Ministério da Saúde; as duas figuras seguem o NINDS. A combinação específica não dispõe de validação brasileira identificada."
      inputs := #[
        { label := "Itens 1 a/1 b/1 c/2/3/4/5 a/5 b/6 a/6 b/7/8/9/10/11", unit := "pontos permitidos por item" },
        { label := "UN permitido", unit := "justificativa clínica obrigatória" }
      ]
      sources := #[
        { id := "ninds2025"
          reference := .evidence "ninds" (some "NINDS. NIH Stroke Scale. Março 2025.") none
          role := "definition"
          supports := #["method", "inputs", "calculation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conteúdo do PDF oficial indexado e cópia preservada conferidos: itens 1a–11, limites, UN, condições de coma e figuras das páginas 10–11." },
        { id := "ms-cartao"
          reference := .evidence "ms" (some "Ministério da Saúde. Linha de Cuidado do AVC no Adulto, 2020, anexo B, figura 4, p. 42.") none
          role := "definition"
          supports := #["inputs", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidas as cinco frases em português do cartão de leitura do item 9." },
        { id := "nihss-faixas"
          reference := .evidence "faixas" (some "Measuring severe stroke: a scoping review of RCTs. Front Neurol, 2025, Introdução e Resultados.") none
          role := "definition"
          supports := #["thresholds"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Faixas 1–4, 5–14, 15–24 e ≥25, com heterogeneidade documentada nos estudos." },
        { id := "aha2026"
          reference := .evidence "aha" (some "AHA/ASA. Acute Ischemic Stroke Guideline, 2026.") none
          role := "definition"
          supports := #["interpretation"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Déficit incapacitante e critérios de reperfusão independem de um NIHSS mínimo universal." }
      ]
      correspondence :=
        { status := "partial"
          summary := "Itens, máximos, justificativas, coma e cartão de leitura foram conferidos nas fontes correspondentes. As faixas descritivas aparecem em estudos com critérios heterogêneos." } }
  ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "NIHSS — Escala de AVC do NIH"
  category := "neurology-stroke-coma"
  description := "Escala padronizada para avaliação da gravidade do AVC isquêmico agudo"
  clinicalVersion, verification
  references := #[
    "https://www.ninds.nih.gov/sites/default/files/2025-03/KnowStroke_NIHStrokeScale_March2025_508c.pdf",
    "https://doi.org/10.1161/01.STR.25.11.2220",
    "https://www.gov.br/conitec/pt-br/midias/protocolos/resumidos/pcdt-resumido-avc.pdf",
    "https://professional.heart.org/en/science-news/2026-guideline-for-the-early-management-of-patients-with-acute-ischemic-stroke/top-things-to-know",
    "https://bvsms.saude.gov.br/bvs/publicacoes/linha_cuidado_acidente_vascular_cerebral_adulto.pdf",
    "https://doi.org/10.3389/fneur.2025.1631275"
  ]
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  scoreBands := bands.map Band.scale
  evaluate := evaluateJson
}

end MedCalc.Calculators.Nihss
