module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.GoldAbe

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "gold-abe"
def clinicalVersion := "1.0.0"

inductive Edition where
  | gold2026 | pcdt2025
  deriving DecidableEq

def Edition.key : Edition → String
  | .gold2026 => "gold-2026"
  | .pcdt2025 => "pcdt-2025"

def Edition.label : Edition → String
  | .gold2026 => "GOLD 2026"
  | .pcdt2025 => "PCDT Brasil 2025"

def Edition.moderateLimit : Edition → Nat
  | .gold2026 => 1
  | .pcdt2025 => 2

inductive SymptomScale where
  | mmrc | cat
  deriving DecidableEq

def SymptomScale.key : SymptomScale → String
  | .mmrc => "mmrc"
  | .cat => "cat"

inductive Group where
  | a | b | e
  deriving DecidableEq

def Group.label : Group → String
  | .a => "A"
  | .b => "B"
  | .e => "E"

structure Input where
  edition : Edition
  ratio : ExactRat
  fev1 : Option ExactRat
  moderate : Nat
  severe : Nat
  scale : Option SymptomScale
  mmrc : Option Nat
  cat : Option Nat

private def readChoice (choices : List (String × α)) (json : Value) (key : String) : Option α := do
  let raw ← json.getStr? key
  let pair ← choices.find? (·.1 == raw)
  return pair.2

private def readBounded (maximum : Nat) (json : Value) (key : String) : Option Nat := do
  let score ← json.getNat? key
  if score ≤ maximum then some score else none

def parseInput (json : Value) : Option Input := do
  let edition ← json.readOptional "edition" (readChoice [("gold-2026", .gold2026), ("pcdt-2025", .pcdt2025)])
  let ratio ← readNonnegative json "fev1FvcRatio"
  if !ratio.le (.ofNat 1) then none else
    return ⟨edition.getD .gold2026, ratio, ← json.readOptional "fev1PercentPredicted" readPositive,
      ← json.getNat? "moderateExacerbations", ← json.getNat? "severeExacerbations",
      ← json.readOptional "symptomScale" (readChoice [("mmrc", .mmrc), ("cat", .cat)]),
      ← json.readOptional "mmrc" (readBounded 4), ← json.readOptional "cat" (readBounded 40)⟩

def obstructed (ratio : ExactRat) : Bool := ratio.lt ⟨7, 10, by decide⟩

def hasExacerbationRisk (edition : Edition) (moderate severe : Nat) : Bool :=
  decide (edition.moderateLimit ≤ moderate ∨ 1 ≤ severe)

def symptomBurden (scale : SymptomScale) (score : Nat) : Bool :=
  match scale with
  | .mmrc => decide (2 ≤ score)
  | .cat => decide (10 ≤ score)

def selectedScale (input : Input) : Option SymptomScale :=
  input.scale.orElse fun _ =>
    match input.mmrc, input.cat with
    | some _, none => some .mmrc
    | none, some _ => some .cat
    | _, _ => none

def symptomResult (input : Input) : Option Bool := do
  let scale ← selectedScale input
  let score ← match scale with
    | .mmrc => input.mmrc
    | .cat => input.cat
  return symptomBurden scale score

def classify (input : Input) : Option Group :=
  if !obstructed input.ratio then none
  else if hasExacerbationRisk input.edition input.moderate input.severe then some .e
  else (symptomResult input).map fun high => if high then .b else .a

def spirometricGrade (fev1 : ExactRat) : Nat :=
  if fev1.ge (.ofNat 80) then 1
  else if fev1.ge (.ofNat 50) then 2
  else if fev1.ge (.ofNat 30) then 3
  else 4

theorem obstruction_cutoff (ratio : ExactRat) :
    obstructed ratio = true ↔ ratio.ltProp ⟨7, 10, by decide⟩ :=
  ExactRat.lt_iff_ltProp _ _

theorem group_e_gold_2026 (moderate severe : Nat) :
    hasExacerbationRisk .gold2026 moderate severe = true ↔ 1 ≤ moderate + severe := by
  change decide (1 ≤ moderate ∨ 1 ≤ severe) = true ↔ _
  constructor
  · intro h
    have h' : 1 ≤ moderate ∨ 1 ≤ severe := of_decide_eq_true h
    omega
  · intro h
    exact decide_eq_true (show 1 ≤ moderate ∨ 1 ≤ severe by omega)

theorem group_e_pcdt_2025 (moderate severe : Nat) :
    hasExacerbationRisk .pcdt2025 moderate severe = true ↔ 2 ≤ moderate ∨ 1 ≤ severe := by
  change decide (2 ≤ moderate ∨ 1 ≤ severe) = true ↔ _
  exact ⟨of_decide_eq_true, decide_eq_true⟩

theorem obstructed_required (input : Input) (h : obstructed input.ratio = false) :
    classify input = none := by simp [classify, h]

theorem exacerbations_take_precedence (input : Input)
    (h : obstructed input.ratio = true)
    (risk : hasExacerbationRisk input.edition input.moderate input.severe = true) :
    classify input = some .e := by simp [classify, h, risk]

theorem spirometric_grade_range (fev1 : ExactRat) :
    1 ≤ spirometricGrade fev1 ∧ spirometricGrade fev1 ≤ 4 := by
  unfold spirometricGrade
  split <;> try decide
  split <;> try decide
  split <;> decide

def calculate (input : Input) : SimpleClinicalResult :=
  let group := classify input
  let hasObstruction := obstructed input.ratio
  let grade := if hasObstruction then input.fev1.map spirometricGrade else none
  let scaleUsed := if group = some .a ∨ group = some .b then selectedScale input else none
  let disagreement := match input.mmrc, input.cat with
    | some mmrc, some cat => symptomBurden .mmrc mmrc != symptomBurden .cat cat
    | _, _ => false
  let summary := match group with
    | some .a => "Poucos sintomas na escala aplicada e histórico abaixo do limiar do grupo E."
    | some .b => "Sintomas aumentados na escala aplicada e histórico abaixo do limiar do grupo E."
    | some .e => "O histórico de exacerbações atingiu o limiar do grupo E na edição selecionada."
    | none => if hasObstruction then
        "Informe o escore da escala de sintomas escolhida. Se registrou os dois escores, indique qual determina o grupo."
      else "VEF₁/CVF pós-broncodilatador ≥0,70 não atende ao critério de obstrução desta classificação."
  { title := "DPOC · Classificação ABE"
    value := .str (group.map (fun g => "Grupo " ++ g.label) |>.getD (if hasObstruction then "Dados incompletos" else "Não aplicável"))
    tone := match group with
      | some .a => .info
      | some .b | some .e => .warning
      | none => .neutral
    metrics := some (#[
      ⟨"Edição", .str input.edition.label, none⟩,
      ⟨"Grau espirométrico", .str (grade.map (fun n => s!"GOLD {n}") |>.getD "Indisponível"), none⟩
    ] ++ (scaleUsed.map (fun s => #[⟨"Escala aplicada", .str (if s = .mmrc then "mMRC" else "CAT/CAAT"), none⟩]) |>.getD #[]))
    interpretation :=
      { severity := .none, summary, recommendationLevel := .notApplicable
        recommendations := #["Use o grupo ABE na avaliação inicial da DPOC e interprete o grau espirométrico separadamente."]
        warnings := #[⟨.info, "O GOLD 2026 inclui no grupo E uma exacerbação moderada no último ano. O PCDT Brasil 2025 usa duas ou mais. Uma hospitalização qualifica para E em ambas as edições."⟩]
          ++ (if disagreement then #[⟨.caution, "mMRC e CAT/CAAT discordam quanto ao limiar de sintomas."⟩] else #[])
          ++ (if input.ratio.ge ⟨6, 10, by decide⟩ && input.ratio.le ⟨8, 10, by decide⟩ then
            #[⟨.info, "O GOLD orienta confirmar a obstrução em outra ocasião quando VEF₁/CVF pós-broncodilatador está entre 0,60 e 0,80 em uma única espirometria."⟩] else #[]) }
    extraFields := #[
      ("edition", .str input.edition.key), ("meetsObstructionCriterion", .bool hasObstruction),
      ("group", (group.map fun g => Value.str g.label).getD .null),
      ("spirometricGrade", (grade.map Value.ofNat).getD .null),
      ("symptomScaleUsed", (scaleUsed.map fun s => Value.str s.key).getD .null),
      ("symptomScalesDisagree", .bool disagreement)] }

def references : Array EvidenceSource := #[
  ⟨"gold", "GOLD. Global Strategy for Prevention, Diagnosis and Management of COPD, 2026.", "https://goldcopd.org/wp-content/uploads/2025/12/GOLD-REPORT-2026-v1.3-8Dec2025_WMV.pdf", "2026, v1.3", none⟩,
  ⟨"pcdt", "Ministério da Saúde. PCDT da Doença Pulmonar Obstrutiva Crônica, 2025.", "https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-da-doenca-pulmonar-obstrutiva-cronica/@@download/file", "Portaria Conjunta SAES/SCTIE nº 29/2025", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "abe", kind := .classification
        statement := "O GOLD 2026 classifica como E a partir de uma exacerbação moderada ou grave em 12 meses. O PCDT 2025 exige duas moderadas ou uma grave. Abaixo desse limiar, mMRC ≥2 ou CAT/CAAT ≥10 na escala aplicada distingue B de A."
        sources := #[⟨"gold", "Cap. 2, Combined initial COPD assessment e Figura 2.13, p. 43"⟩, ⟨"pcdt", "Quadros 2–3, classificação da gravidade e avaliação combinada"⟩]
        declarations := #["MedCalc.Calculators.GoldAbe.classify", "MedCalc.Calculators.GoldAbe.hasExacerbationRisk", "MedCalc.Calculators.GoldAbe.symptomBurden"]
        theorems := #["MedCalc.Calculators.GoldAbe.group_e_gold_2026", "MedCalc.Calculators.GoldAbe.group_e_pcdt_2025", "MedCalc.Calculators.GoldAbe.exacerbations_take_precedence"]
        support := .sourceVerified
        notes := "O texto do GOLD 2026 explicita a mudança no grupo E. O quadro brasileiro mantém o limiar anterior." },
      { id := "spirometry", kind := .classification
        statement := "VEF₁/CVF pós-BD <0,70 atende ao critério de obstrução. O VEF₁ pós-BD em porcentagem do previsto determina GOLD 1–4 pelos cortes 80, 50 e 30."
        sources := #[⟨"gold", "Cap. 2, Forced spirometry e Severity of airflow obstruction, Figuras 2.6 e 2.10"⟩, ⟨"pcdt", "Quadro 2, classificação espirométrica GOLD 1–4"⟩]
        declarations := #["MedCalc.Calculators.GoldAbe.obstructed", "MedCalc.Calculators.GoldAbe.spirometricGrade"]
        theorems := #["MedCalc.Calculators.GoldAbe.obstruction_cutoff", "MedCalc.Calculators.GoldAbe.spirometric_grade_range"]
        support := .sourceVerified
        notes := "Conferidos o critério pós-broncodilatador, a necessidade de confirmar relação limítrofe e os cortes da classificação espirométrica." },
      { id := "inputs", kind := .implementation
        statement := "Exige relação pós-BD. Usa GOLD 2026 por padrão, oferece o PCDT como opção explícita e pede a escala decisória quando ambas são fornecidas."
        sources := #[]
        declarations := #["MedCalc.Calculators.GoldAbe.parseInput", "MedCalc.Calculators.GoldAbe.selectedScale", "MedCalc.Calculators.GoldAbe.calculate"]
        theorems := #["MedCalc.Calculators.GoldAbe.obstructed_required"]
        support := .projectDecision
        notes := "Pode usar um escore já apurado e mostra discordância entre as escalas. VEF₁ previsto ausente mantém o grau indisponível." }]
    publicDocs := #[{
      claimIds := #["abe", "spirometry", "inputs"]
      method := "Grupo ABE para avaliação inicial da DPOC, com grau espirométrico opcional."
      population := "Adultos com DPOC confirmada e relação VEF₁/CVF pós-broncodilatador disponível."
      variant := "GOLD 2026, com seleção explícita do PCDT Brasil 2025 como alternativa."
      inputs := #[
        ⟨"VEF₁/CVF pós-broncodilatador", "razão de 0 a 1", none⟩,
        ⟨"VEF₁ pós-broncodilatador", "% do previsto", some "Opcional"⟩,
        ⟨"Exacerbações moderadas e graves", "episódios em 12 meses", some "Conte cada episódio na maior gravidade. Moderada foi tratada com antibiótico ou corticoide sistêmico. Grave levou a hospitalização."⟩,
        ⟨"mMRC ou CAT/CAAT", "pontos", some "Use mMRC 0–4 ou o total CAT/CAAT 0–40 de tosse, secreção, aperto torácico, dispneia em subida ou escada, atividade doméstica, confiança para sair de casa, sono e energia."⟩]
      calculation := "Determine primeiro se o histórico qualifica para E. Nos demais casos, use a escala de sintomas para escolher entre A e B. Classifique o VEF₁ opcional separadamente."
      thresholds := "VEF₁/CVF pós-BD <0,70. GOLD 2026: E com ≥1 moderada ou grave. PCDT 2025: E com ≥2 moderadas ou ≥1 grave. B com mMRC ≥2 ou CAT/CAAT ≥10 na escala aplicada. GOLD 1 ≥80%, GOLD 2 de 50 a <80%, GOLD 3 de 30 a <50% e GOLD 4 <30%."
      interpretation := "A e B distinguem a carga de sintomas abaixo do limiar de exacerbações da edição selecionada. E indica histórico acima desse limiar ou no próprio limiar. A graduação GOLD 1–4 descreve o grau de obstrução."
      limitations := "Use na avaliação inicial. Integre a espirometria ao contexto clínico. Resultados limítrofes de VEF₁/CVF podem exigir confirmação em nova espirometria."
      sources := #[
        ⟨"gold", .evidence "gold" none none, "definition", #["calculation", "thresholds"], "relevant-content-checked", "2026-11-22", "Capítulo 2 e Figura 2.13 confirmam os cortes internacionais e a mudança no grupo E."⟩,
        ⟨"pcdt", .evidence "pcdt" none none, "definition", #["variant", "thresholds"], "relevant-content-checked", "2026-11-22", "Quadros 2–3 confirmam os limiares do PCDT."⟩]
      correspondence := ⟨"matched", "Aplica os critérios da edição escolhida e apresenta grau espirométrico somente com dados disponíveis."⟩
      discrepancies := #[⟨"Limiar de exacerbações moderadas para E", "GOLD 2026 usa uma. PCDT Brasil 2025 usa duas.", #["gold", "pcdt"], "Edições clínicas distintas", "A edição selecionada permanece explícita no resultado."⟩] }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["strict-obstruction-cutoff", "edition-specific-exacerbation-thresholds", "exacerbation-priority", "spirometric-grade-range"],
    #["Confirmação clínica da DPOC, técnica espirométrica e classificação dos episódios exigem avaliação profissional."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Revise a espirometria, as contagens de exacerbações e os escores informados."

def descriptor : CalculatorDescriptor :=
  let nullable (kind : String) : Value := .obj #[("type", .arr #[.str kind, .str "null"])]
  { id := calculatorId, name := "DPOC · Classificação GOLD ABE", category := "respiratory-oxygenation"
    description := "Classificação ABE por exacerbações e sintomas com grau espirométrico GOLD opcional."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := Schema.object #[
      ("fev1FvcRatio", (NumberRange.fromNats 0 1).schema),
      ("moderateExacerbations", .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0)]),
      ("severeExacerbations", .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0)])
    ] #[("edition", Schema.stringEnum #["gold-2026", "pcdt-2025"]), ("fev1PercentPredicted", Schema.positive),
      ("symptomScale", Schema.stringEnum #["mmrc", "cat"]), ("mmrc", Schema.boundedNat 0 4), ("cat", Schema.boundedNat 0 40)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("edition", Schema.stringEnum #["gold-2026", "pcdt-2025"]), ("meetsObstructionCriterion", Schema.boolean),
      ("group", nullable "string"), ("spirometricGrade", nullable "integer"),
      ("symptomScaleUsed", nullable "string"), ("symptomScalesDisagree", Schema.boolean)
    ] Schema.string
    scoreBands := #[⟨"A", "Grupo A", 0, 0, .info, none⟩, ⟨"B", "Grupo B", 1, 1, .warning, none⟩, ⟨"E", "Grupo E", 2, 2, .warning, none⟩]
    evaluate := evaluateJson }

end MedCalc.Calculators.GoldAbe
