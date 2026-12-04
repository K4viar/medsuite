module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.PediatricBloodPressure

open MedCalc.Json MedCalc.Types

def calculatorId := "pressao-arterial-na-pediatria-1-a-13-anos"
def clinicalVersion := "1.1.1"

inductive Category where
  | normal | elevated | stage1 | stage2
  deriving DecidableEq

def Category.rank : Category → Nat
  | .normal => 0
  | .elevated => 1
  | .stage1 => 2
  | .stage2 => 3

def Category.key : Category → String
  | .normal => "normal"
  | .elevated => "elevated"
  | .stage1 => "stage-1"
  | .stage2 => "stage-2"

def Category.label (category : Category) (adolescent : Bool) : String :=
  match category with
  | .normal => "Normal"
  | .elevated => if adolescent then "Pré-hipertensão (PA elevada)" else "PA elevada (pré-hipertensão)"
  | .stage1 => "Hipertensão estágio 1"
  | .stage2 => "Hipertensão estágio 2"

def Category.tone : Category → Tone
  | .normal => .success
  | .elevated => .warning
  | .stage1 | .stage2 => .danger

def Category.severity : Category → Severity
  | .normal => .low
  | .elevated => .moderate
  | .stage1 | .stage2 => .high

def Category.recommendationLevel : Category → RecommendationLevel
  | .normal => .none
  | .elevated | .stage1 => .recommend
  | .stage2 => .urgent

def Category.recommendation : Category → String
  | .normal => "Continue medidas rotineiras com técnica e manguito adequados."
  | .elevated => "Repita a medida com técnica adequada e planeje reavaliação conforme diretriz/localidade."
  | .stage1 => "Confirme com novas medidas auscultatórias, avalie sintomas/risco e siga o fluxo local para hipertensão estágio 1."
  | .stage2 => "Confirme prontamente, avalie sintomas/lesão de órgão-alvo e considere encaminhamento/urgência conforme contexto clínico."

def adolescentAge : Nat := 13

structure Thresholds where
  elevated : Nat
  stage1 : Nat
  stage2 : Nat

def systolicChildThresholds (p90 p95 : Nat) : Thresholds :=
  ⟨min p90 120, min p95 130, min (p95 + 12) 140⟩

def diastolicChildThresholds (p90 p95 : Nat) : Thresholds :=
  ⟨min p90 80, min p95 80, min (p95 + 12) 90⟩

def childComponentCategory (thresholds : Thresholds) (value : Nat) : Category :=
  if value ≥ thresholds.stage2 then .stage2
  else if value ≥ thresholds.stage1 then .stage1
  else if value ≥ thresholds.elevated then .elevated
  else .normal

def adolescentSystolicCategory (systolic : Nat) : Category :=
  childComponentCategory ⟨120, 130, 140⟩ systolic

def adolescentDiastolicCategory (diastolic : Nat) : Category :=
  if diastolic ≥ 90 then .stage2
  else if diastolic ≥ 80 then .stage1
  else .normal

def highestCategory (systolic diastolic : Category) : Category :=
  if systolic.rank ≥ diastolic.rank then systolic else diastolic

structure Reading where
  systolic : Nat
  diastolic : Nat

structure Percentiles where
  systolicP90 : Nat
  systolicP95 : Nat
  diastolicP90 : Nat
  diastolicP95 : Nat

def Percentiles.inOrder (p : Percentiles) : Bool :=
  p.systolicP90 < p.systolicP95 && p.diastolicP90 < p.diastolicP95

inductive Patient where
  | child (percentiles : Percentiles)
  | adolescent

private def childWarning : ClinicalWarning :=
  {level := .caution, message :=
    "Para 1–12 anos, informe P90/P95 específicos para idade, sexo e altura obtidos da tabela normativa; este módulo classifica, mas não calcula percentil de altura/BP."}

private def diagnosticWarning : ClinicalWarning :=
  {level := .caution, message :=
    "Diagnóstico de hipertensão pediátrica requer técnica adequada, manguito correto e confirmação em medidas/visitas apropriadas, salvo urgência clínica."}

def ResultMetric.mmHg (label : String) (value : Nat) : ResultMetric :=
  {label, value := .num (JsonNum.ofNat value), unit := some "mmHg"}

def result (reading : Reading) (patient : Patient) : SimpleClinicalResult := Id.run do
  let (systolic, diastolic, branchMetric, adolescent) :=
    match patient with
    | .adolescent =>
      (adolescentSystolicCategory reading.systolic, adolescentDiastolicCategory reading.diastolic,
       {label := "Lógica aplicada", value := .str "≥13 anos: limiares absolutos AAP/DBHA 2025" : ResultMetric}, true)
    | .child p =>
      let sysThresholds := systolicChildThresholds p.systolicP90 p.systolicP95
      let diaThresholds := diastolicChildThresholds p.diastolicP90 p.diastolicP95
      (childComponentCategory sysThresholds reading.systolic,
       childComponentCategory diaThresholds reading.diastolic,
       {label := "Limiar P95+12 PAS/PAD", value := .str s!"{sysThresholds.stage2}/{diaThresholds.stage2}",
        unit := some "mmHg"}, false)
  let category := highestCategory systolic diastolic
  let label := category.label adolescent
  return {
    title := "Pressão arterial pediátrica"
    value := .str label
    tone := category.tone
    metrics := some #[
      ResultMetric.mmHg "PAS" reading.systolic, ResultMetric.mmHg "PAD" reading.diastolic, branchMetric]
    breakdown := some #[
      {label := "Classificação sistólica", value := .str (systolic.label adolescent)},
      {label := "Classificação diastólica", value := .str (diastolic.label adolescent)}]
    interpretation := {
      severity := category.severity
      summary := s!"PA {reading.systolic}/{reading.diastolic} mmHg: {label}."
      recommendationLevel := category.recommendationLevel
      recommendations := #[category.recommendation]
      warnings := if adolescent then #[diagnosticWarning] else #[childWarning, diagnosticWarning]
    }
    extraFields := #[
      ("category", .str category.key), ("systolicCategory", .str systolic.key),
      ("diastolicCategory", .str diastolic.key), ("usesAdolescentThresholds", .bool adolescent)]
  }

structure NumberField where
  key : String
  lower : Nat
  upper : Nat

private def systolic : NumberField := ⟨"systolicMmHg", 40, 260⟩
private def diastolic : NumberField := ⟨"diastolicMmHg", 20, 180⟩
private def systolicP90 : NumberField := ⟨"systolicP90MmHg", 40, 220⟩
private def systolicP95 : NumberField := ⟨"systolicP95MmHg", 40, 240⟩
private def diastolicP90 : NumberField := ⟨"diastolicP90MmHg", 20, 160⟩
private def diastolicP95 : NumberField := ⟨"diastolicP95MmHg", 20, 170⟩
private def age : NumberField := ⟨"ageYears", 1, adolescentAge⟩

private def NumberField.parse (field : NumberField) (input : Value) : Option Nat := do
  let value ← input.getInt? field.key
  guard (Int.ofNat field.lower ≤ value ∧ value ≤ Int.ofNat field.upper)
  return value.toNat

private def NumberField.schema (field : NumberField) : String × Value :=
  (field.key, .obj #[
    ("type", .str "integer"), ("minimum", Value.ofNat field.lower), ("maximum", Value.ofNat field.upper)])

def parsePatient (ageYears : Nat) (input : Value) : Option Patient := do
  if ageYears == adolescentAge then return .adolescent
  let s90 ← systolicP90.parse input
  let s95 ← systolicP95.parse input
  let d90 ← diastolicP90.parse input
  let d95 ← diastolicP95.parse input
  return .child ⟨s90, s95, d90, d95⟩

private def parseInput (input : Value) : Option (Reading × Patient) := do
  let ageYears ← age.parse input
  let sbp ← systolic.parse input
  let dbp ← diastolic.parse input
  let patient ← parsePatient ageYears input
  return (⟨sbp, dbp⟩, patient)

theorem highest_category_rank (sbp dbp : Category) :
    (highestCategory sbp dbp).rank = max sbp.rank dbp.rank := by
  unfold highestCategory
  split
  · exact (Nat.max_eq_left (by assumption)).symm
  · exact (Nat.max_eq_right (by omega)).symm

private theorem stage_two_iff (thresholds : Thresholds) (value : Nat) :
    childComponentCategory thresholds value = .stage2 ↔ thresholds.stage2 ≤ value := by
  unfold childComponentCategory
  split <;> simp_all
  split <;> simp_all
  split <;> simp_all

theorem child_systolic_stage_two_iff (p90 p95 sbp : Nat) :
    childComponentCategory (systolicChildThresholds p90 p95) sbp = .stage2 ↔
      p95 + 12 ≤ sbp ∨ 140 ≤ sbp := by
  rw [stage_two_iff]
  simp [systolicChildThresholds, Nat.min_def]
  split <;> omega

theorem child_diastolic_stage_two_iff (p90 p95 dbp : Nat) :
    childComponentCategory (diastolicChildThresholds p90 p95) dbp = .stage2 ↔
      p95 + 12 ≤ dbp ∨ 90 ≤ dbp := by
  rw [stage_two_iff]
  simp [diastolicChildThresholds, Nat.min_def]
  split <;> omega

private theorem highest_elevated_iff (sbp dbp : Category) :
    highestCategory sbp dbp = .elevated ↔
      (sbp = .elevated ∧ dbp = .normal) ∨ (dbp = .elevated ∧ sbp.rank ≤ 1) := by
  cases sbp <;> cases dbp <;> decide

private theorem adolescent_systolic_elevated_iff (sbp : Nat) :
    adolescentSystolicCategory sbp = .elevated ↔ 120 ≤ sbp ∧ sbp < 130 := by
  unfold adolescentSystolicCategory childComponentCategory
  dsimp
  split <;> simp_all <;> try omega
  split <;> simp_all <;> try omega

private theorem adolescent_diastolic_is_not_elevated (dbp : Nat) :
    adolescentDiastolicCategory dbp ≠ .elevated := by
  unfold adolescentDiastolicCategory
  split <;> simp_all
  split <;> simp_all

private theorem adolescent_diastolic_normal_iff (dbp : Nat) :
    adolescentDiastolicCategory dbp = .normal ↔ dbp < 80 := by
  unfold adolescentDiastolicCategory
  split <;> simp_all <;> try omega

theorem adolescent_elevated_iff (sbp dbp : Nat) :
    highestCategory (adolescentSystolicCategory sbp) (adolescentDiastolicCategory dbp) = .elevated ↔
      120 ≤ sbp ∧ sbp < 130 ∧ dbp < 80 := by
  rw [highest_elevated_iff, adolescent_systolic_elevated_iff, adolescent_diastolic_normal_iff]
  simp [adolescent_diastolic_is_not_elevated, and_assoc]

theorem age_thirteen_ignores_percentiles (input : Value) :
    parsePatient 13 input = some .adolescent := by simp [parsePatient, adolescentAge]

theorem required_child_percentiles (input : Value) (ageYears : Nat) (h : ageYears < 13)
    (missing : input.getInt? "systolicP90MmHg" = none) : parsePatient ageYears input = none := by
  have neq : ageYears ≠ adolescentAge := by unfold adolescentAge; omega
  simp [parsePatient, neq, NumberField.parse, systolicP90, missing]

theorem percentiles_in_order_iff (percentiles : Percentiles) :
    percentiles.inOrder = true ↔ percentiles.systolicP90 < percentiles.systolicP95 ∧
      percentiles.diastolicP90 < percentiles.diastolicP95 := by
  simp [Percentiles.inOrder]

theorem urgent_followup_iff_either_component_stage_two (systolic diastolic : Category) :
    (highestCategory systolic diastolic).recommendationLevel = .urgent ↔
      systolic = .stage2 ∨ diastolic = .stage2 := by cases systolic <;> cases diastolic <;> decide

def verification : VerificationReport := {
  status := .partiallyVerified
  provenProperties := #[
    "worst_component_defines_combined_category",
    "child_systolic_and_diastolic_stage_two_use_lower_of_p95_plus_twelve_and_absolute_cutoffs",
    "adolescent_elevated_iff_systolic_120_through_129_and_diastolic_below_80",
    "age_thirteen_ignores_percentile_fields",
    "child_requires_percentile_input",
    "percentile_pairs_require_strict_p90_below_p95"]
  unverifiedScope := #[
    "The tool classifies a single supplied reading. Diagnosis requires technique and confirmation as described by the guideline.",
    "For ages 1–12, the caller selects the appropriate normative P90 and P95 by age, sex and height. The engine does not select or verify the source table row.",
    "Other threshold properties and the interpretation wording are outside the Lean theorems."]
}

private def invalidInput (reason : String) :=
  errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => invalidInput "Informe idade e PA medida; para 1–12 anos, informe também P90/P95 plausíveis da tabela normativa."
  | some (reading, patient) =>
    match patient with
    | .child p =>
      if !p.inOrder then invalidInput "Os limiares P95 devem ser maiores que P90 para PAS e PAD."
      else okEnvelope calculatorId clinicalVersion verification (result reading patient).toJson
    | .adolescent => okEnvelope calculatorId clinicalVersion verification (result reading patient).toJson

def inputSchema : Value :=
  let measured := #[systolic.schema, diastolic.schema]
  .obj #[("oneOf", .arr #[
    Schema.object (measured ++ #[
      ({age with upper := adolescentAge - 1}).schema, systolicP90.schema, systolicP95.schema,
      diastolicP90.schema, diastolicP95.schema]),
    Schema.object (measured.push (age.key, .obj #[("const", Value.ofNat adolescentAge)]))])]

def resultSchema : Value :=
  let categories := Schema.stringEnum (#[Category.normal, .elevated, .stage1, .stage2].map Category.key)
  SimpleClinicalResult.schema #[
    ("category", categories), ("systolicCategory", categories),
    ("diastolicCategory", categories), ("usesAdolescentThresholds", Schema.boolean)] Schema.string

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Diretriz Brasileira de Hipertensão Arterial 2025. Arq Bras Cardiol. DOI: 10.36660/abc.20250624."
        url := "https://doi.org/10.36660/abc.20250624"
        version := "2025" },
      { id := "ref-2"
        citation := "Flynn JT, et al. Clinical Practice Guideline for Screening and Management of High Blood Pressure in Children and Adolescents. Pediatrics. 2017. DOI: 10.1542/peds.2017-1904."
        url := "https://doi.org/10.1542/peds.2017-1904"
        version := "2017" },
      { id := "ref-3"
        citation := "Pediatrics. Erratum to the 2017 pediatric blood pressure guideline. DOI: 10.1542/peds.2018-1739."
        url := "https://doi.org/10.1542/peds.2018-1739"
        version := "2018 erratum" }
    ]
    claims := #[
      { id := "percentiles-and-age"
        kind := .domain
        statement := "A classificação de 1 a 12 anos requer P90 e P95 já obtidos para sexo, idade e altura; a partir de 13 anos usa limites absolutos."
        sources := #[{ sourceId := "ref-1", locator := "Cap. 9, tabela 9.1, cabeçalho por faixa etária, e tabelas 9.2 e 9.3 por estatura e sexo" }, { sourceId := "ref-3", locator := "Erratum de setembro de 2018, correção do cabeçalho da primeira coluna da tabela 3" }]
        declarations := #["MedCalc.Calculators.PediatricBloodPressure.parsePatient", "MedCalc.Calculators.PediatricBloodPressure.adolescentAge", "MedCalc.Calculators.PediatricBloodPressure.Percentiles.inOrder"]
        theorems := #["MedCalc.Calculators.PediatricBloodPressure.age_thirteen_ignores_percentiles", "MedCalc.Calculators.PediatricBloodPressure.required_child_percentiles", "MedCalc.Calculators.PediatricBloodPressure.percentiles_in_order_iff"]
        support := .sourceVerified
        notes := "Conferidos os dois grupos etários e a necessidade de P90 e P95 nas tabelas normativas. O formulário abrange 1–13 anos e recebe os percentis selecionados pelo examinador." },
      { id := "classification"
        kind := .classification
        statement := "Em menores de 13 anos, os limites combinam percentis e limites absolutos; o estágio 2 usa o menor entre P95+12 e 140/90 mmHg. Prevalece a categoria mais alta entre PAS e PAD."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 9.1, colunas 1–12 e ≥13, quatro categorias de PA" }, { sourceId := "ref-2", locator := "Tabela 3, Updated Definitions of BP Categories and Stages" }]
        declarations := #["MedCalc.Calculators.PediatricBloodPressure.systolicChildThresholds", "MedCalc.Calculators.PediatricBloodPressure.diastolicChildThresholds", "MedCalc.Calculators.PediatricBloodPressure.childComponentCategory", "MedCalc.Calculators.PediatricBloodPressure.adolescentSystolicCategory", "MedCalc.Calculators.PediatricBloodPressure.adolescentDiastolicCategory", "MedCalc.Calculators.PediatricBloodPressure.highestCategory"]
        theorems := #["MedCalc.Calculators.PediatricBloodPressure.highest_category_rank", "MedCalc.Calculators.PediatricBloodPressure.child_systolic_stage_two_iff", "MedCalc.Calculators.PediatricBloodPressure.child_diastolic_stage_two_iff", "MedCalc.Calculators.PediatricBloodPressure.adolescent_elevated_iff"]
        support := .sourceVerified
        notes := "Conferidas as quatro categorias da PAS e da PAD, a adoção do menor limite aplicável e a transição para limites absolutos a partir dos 13 anos. Uma PAD ≥80 no adolescente já preenche estágio 1, mesmo que a PAS esteja abaixo de 130." },
      { id := "follow-up"
        kind := .recommendation
        statement := "A classificação pontual orienta confirmação e avaliação clínica; não estabelece diagnóstico de hipertensão por uma única medida."
        sources := #[{ sourceId := "ref-2", locator := "Tabela 1 e KAS 3 e 5; seção 4.3d, medidas auscultatórias em três consultas e avaliação do estágio 2" }]
        declarations := #["MedCalc.Calculators.PediatricBloodPressure.Category.recommendation", "MedCalc.Calculators.PediatricBloodPressure.result"]
        theorems := #["MedCalc.Calculators.PediatricBloodPressure.urgent_followup_iff_either_component_stage_two"]
        support := .sourceVerified
        notes := "A AAP requer confirmação auscultatória em três visitas para o diagnóstico ambulatorial usual e descreve avaliação imediata se houver sintomas de hipertensão grave. O escore classifica a leitura inserida." }
    ]
    publicDocs := #[
      { method := "Classificação de uma medida de PA usando percentis fornecidos manualmente."
        population := "Idade 1–13 anos; aos 13 usa limites absolutos. Não calcula percentil por sexo/estatura."
        variant := "Regras percentílicas AAP/DBHA declaradas no runtime; não é tabela automática de percentis."
        calculation := "Calcula categoria sistólica/diastólica e retorna a mais alta. Em 1–12 usa menor entre P90 e 120/80, P95 e 130/80, P95+12 e 140/90. Aos 13 ignora percentis."
        thresholds := "Aos 13: normal<120/<80; elevada PAS120–129 com PAD<80; estágio 1PAS130–139 ou PAD80–89; estágio 2≥140 ou≥90."
        interpretation := "Categoria de uma leitura não diagnostica hipertensão; técnica, repetição e confirmação ambulatorial quando indicada importam."
        limitations := "Usuário precisa selecionar a linha percentílica correta; sem sexo/estatura o produto não a verifica. Medidas graves/sintomáticas requerem avaliação urgente."
        inputs := #[
          { label := "Idade", unit := "anos inteiros" },
          { label := "PAS/PAD", unit := "mmHg inteiros" },
          { label := "P90/P95 de PAS/PAD", unit := "mmHg, obrigatórios em 1–12 anos" }
        ]
        sources := #[
          { id := "dbha2025"
            reference := .evidence "ref-1" (some "Brandão et al. Diretriz Brasileira de Hipertensão Arterial 2025. Arq Bras Cardiol. 2025;122:e20250624.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "population"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 9.1: categorias para 1–12 e ≥13 anos. As tabelas 9.2 e 9.3 fornecem os percentis por sexo, idade e estatura." },
          { id := "aap2017"
            reference := .evidence "ref-2" (some "Flynn et al. Screening and Management of High Blood Pressure in Children and Adolescents. Pediatrics. 2017.") none
            role := "context"
            supports := #["interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 3 e KAS 3: limites e confirmação auscultatória em três consultas no diagnóstico ambulatorial habitual." },
          { id := "aaperratum"
            reference := .evidence "ref-3" (some "AAP. Erratum. Pediatrics. 2018;142:e20181739.") none
            role := "definition"
            supports := #["population", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "O cabeçalho corrigido da primeira coluna da tabela 3 exclui a idade de 13 anos desse grupo." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Nos limites de idade atendidos pelo formulário, as categorias de PAS e PAD conferem com as diretrizes e a errata. A classificação depende da linha percentílica informada pelo usuário." } }
    ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "Classificação de PA pediátrica por limiares informados"
  category := "neonatal-pediatrics"
  description := "Classifica PA de 1–12 anos com P90/P95 específicos de idade, sexo e altura já consultados; aos 13 anos aplica limiares absolutos"
  clinicalVersion, verification
  references := #[
    "Diretriz Brasileira de Hipertensão Arterial 2025. Arq Bras Cardiol. DOI: 10.36660/abc.20250624.",
    "Flynn JT, et al. Clinical Practice Guideline for Screening and Management of High Blood Pressure in Children and Adolescents. Pediatrics. 2017. DOI: 10.1542/peds.2017-1904.",
    "Pediatrics. Erratum to the 2017 pediatric blood pressure guideline. DOI: 10.1542/peds.2018-1739."
  ]
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  evaluate := evaluateJson
}

end MedCalc.Calculators.PediatricBloodPressure
