module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.ChildPugh

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "child-pugh-cirrose"
def clinicalVersion : String := "1.2.0"

inductive Points where
  | one | two | three
  deriving DecidableEq

def Points.toNat : Points → Nat
  | .one => 1
  | .two => 2
  | .three => 3

structure ClinicalOption where
  code : String
  label : String
  points : Points

def ascitesOptions : Array ClinicalOption := #[
  ⟨"none", "Ausente", .one⟩,
  ⟨"mild", "Discreta ou controlada com medicamentos", .two⟩,
  ⟨"moderate-severe", "Moderada a acentuada ou mal controlada", .three⟩
]

def encephalopathyOptions : Array ClinicalOption := #[
  ⟨"none", "Ausente", .one⟩,
  ⟨"grade-1-2", "Grau I–II", .two⟩,
  ⟨"grade-3-4", "Grau III–IV", .three⟩
]

structure Input where
  bilirubinMgDl : JsonNum
  albuminGdl : JsonNum
  inr : JsonNum
  ascites : ClinicalOption
  encephalopathy : ClinicalOption

def bilirubinRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 80⟩
def albuminRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 8⟩
def inrRange : NumberRange := ⟨JsonNum.ofScaled 5 1, JsonNum.ofNat 20⟩

def readClinicalOption (json : Value) (key : String) (options : Array ClinicalOption) : Option ClinicalOption := do
  let code ← json.getStr? key
  options.find? (fun option => option.code == code)

def parseInput (json : Value) : Option Input := do
  return {
    bilirubinMgDl := ← bilirubinRange.read json "bilirubinMgDl"
    albuminGdl := ← albuminRange.read json "albuminGdl"
    inr := ← inrRange.read json "inr"
    ascites := ← readClinicalOption json "ascites" ascitesOptions
    encephalopathy := ← readClinicalOption json "encephalopathy" encephalopathyOptions }

def increasingPoints (value lower upper : ExactRat) : Points :=
  if value.lt lower then .one else if value.le upper then .two else .three

def bilirubinPoints (value : JsonNum) : Points :=
  increasingPoints (ExactRat.ofJsonNum value) (ExactRat.ofNat 2) (ExactRat.ofNat 3)

def inrPoints (value : JsonNum) : Points :=
  increasingPoints (ExactRat.ofJsonNum value) (ExactRat.ofJsonNum (JsonNum.ofScaled 17 1))
    (ExactRat.ofJsonNum (JsonNum.ofScaled 23 1))

def albuminPoints (value : JsonNum) : Points :=
  let albumin := ExactRat.ofJsonNum value
  if albumin.gt (ExactRat.ofJsonNum (JsonNum.ofScaled 35 1)) then .one
  else if albumin.ge (ExactRat.ofJsonNum (JsonNum.ofScaled 28 1)) then .two
  else .three

def score (input : Input) : Nat :=
  (bilirubinPoints input.bilirubinMgDl).toNat + (albuminPoints input.albuminGdl).toNat +
    (inrPoints input.inr).toNat + input.ascites.points.toNat + input.encephalopathy.points.toNat

inductive Class where
  | a | b | c
  deriving DecidableEq

def Class.code : Class → String
  | .a => "A"
  | .b => "B"
  | .c => "C"

def Class.tone : Class → Tone
  | .a => .info
  | .b => .warning
  | .c => .danger

def Class.severity : Class → Severity
  | .a => .low
  | .b => .moderate
  | .c => .high

def classify (total : Nat) : Class :=
  if total ≤ 6 then .a else if total ≤ 9 then .b else .c

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let riskClass := classify total
  let row (label : String) (value : DisplayValue) (points : Points) (unit : Option String := none) : BreakdownItem :=
    { label, value, unit, points := some (JsonNum.ofNat points.toNat) }
  { title := "Child-Pugh"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := riskClass.tone
    metrics := some #[{ label := "Classe", value := .str s!"classe {riskClass.code}" }]
    breakdown := some #[
      row "Bilirrubina" (.num input.bilirubinMgDl) (bilirubinPoints input.bilirubinMgDl) (some "mg/dL"),
      row "Albumina" (.num input.albuminGdl) (albuminPoints input.albuminGdl) (some "g/dL"),
      row "INR" (.num input.inr) (inrPoints input.inr),
      row "Ascite" (.str input.ascites.code) input.ascites.points,
      row "Encefalopatia" (.str input.encephalopathy.code) input.encephalopathy.points
    ]
    interpretation :=
      { severity := riskClass.severity
        summary := s!"Child-Pugh {total}/15: classe {riskClass.code}."
        recommendationLevel := .notApplicable
        recommendations := #["Interprete a classe em conjunto com MELD 3.0, etiologia, descompensações e avaliação hepatológica ou transplantadora quando aplicável."]
        warnings := #[
          { level := .caution
            message := "Julgue a ascite pela intensidade e pelo controle com medicamentos. Classifique a encefalopatia pelo grau atual." },
          { level := .info
            message := "Esta é a variante padrão com INR e bilirrubina total; variantes com pontos de corte próprios para doenças colestáticas não são calculadas." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("childPughClass", .str riskClass.code)] }

theorem points_bounds (points : Points) : 1 ≤ points.toNat ∧ points.toNat ≤ 3 := by
  cases points <;> decide

theorem clinical_option_points :
    ascitesOptions.toList.map (fun o => (o.code, o.points.toNat)) =
      [("none", 1), ("mild", 2), ("moderate-severe", 3)] ∧
    encephalopathyOptions.toList.map (fun o => (o.code, o.points.toNat)) =
      [("none", 1), ("grade-1-2", 2), ("grade-3-4", 3)] := by decide

theorem score_bounds (input : Input) : 5 ≤ score input ∧ score input ≤ 15 := by
  unfold score
  have := points_bounds (bilirubinPoints input.bilirubinMgDl)
  have := points_bounds (albuminPoints input.albuminGdl)
  have := points_bounds (inrPoints input.inr)
  have := points_bounds input.ascites.points
  have := points_bounds input.encephalopathy.points
  omega

theorem score_classes (input : Input) :
    let total := score input
    (classify total = .a ↔ 5 ≤ total ∧ total ≤ 6) ∧
    (classify total = .b ↔ 7 ≤ total ∧ total ≤ 9) ∧
    (classify total = .c ↔ 10 ≤ total ∧ total ≤ 15) := by
  dsimp only
  have bounds := score_bounds input
  by_cases low : score input ≤ 6 <;> by_cases middle : score input ≤ 9 <;>
    simp [classify, low, middle] <;> omega

theorem increasing_middle_band (value lower upper : ExactRat) :
    increasingPoints value lower upper = .two ↔ ¬ value.ltProp lower ∧ value.leProp upper := by
  by_cases low : value.ltProp lower <;> by_cases middle : value.leProp upper <;>
    simp [increasingPoints, ExactRat.lt_iff_ltProp, ExactRat.le_iff_leProp, low, middle]

theorem source_laboratory_middle_bands (value : JsonNum) :
    let lab := ExactRat.ofJsonNum value
    (bilirubinPoints value = .two ↔ (ExactRat.ofNat 2).leProp lab ∧ lab.leProp (ExactRat.ofNat 3)) ∧
    (albuminPoints value = .two ↔ (ExactRat.ofJsonNum (JsonNum.ofScaled 28 1)).leProp lab ∧
      lab.leProp (ExactRat.ofJsonNum (JsonNum.ofScaled 35 1))) ∧
    (inrPoints value = .two ↔ (ExactRat.ofJsonNum (JsonNum.ofScaled 17 1)).leProp lab ∧
      lab.leProp (ExactRat.ofJsonNum (JsonNum.ofScaled 23 1))) := by
  dsimp only
  rw [bilirubinPoints, inrPoints, increasing_middle_band, increasing_middle_band]
  constructor
  · simp [ExactRat.ltProp, ExactRat.leProp, Int.not_lt, Int.mul_comm]
  constructor
  · by_cases high : (ExactRat.ofJsonNum (JsonNum.ofScaled 35 1)).ltProp (ExactRat.ofJsonNum value) <;>
      by_cases middle : (ExactRat.ofJsonNum (JsonNum.ofScaled 28 1)).leProp (ExactRat.ofJsonNum value) <;>
      simp [albuminPoints, ExactRat.gt_iff_ltProp, ExactRat.ge, ExactRat.le_iff_leProp, high, middle] <;>
      simp_all [ExactRat.ltProp, ExactRat.leProp, Int.not_lt] <;> omega
  · simp [ExactRat.ltProp, ExactRat.leProp, Int.not_lt]

private theorem read_laboratory_within_limits (json : Value) (key : String) (range : NumberRange) (value : JsonNum)
    (read : range.read json key = some value) :
    json.getNum? key = some value ∧
    (ExactRat.ofJsonNum range.minimum).leProp (ExactRat.ofJsonNum value) ∧
    (ExactRat.ofJsonNum value).leProp (ExactRat.ofJsonNum range.maximum) := by
  cases supplied : json.getNum? key with
  | none => simp [NumberRange.read, supplied] at read
  | some number =>
    simp [NumberRange.read, supplied, ExactRat.le_iff_leProp] at read
    obtain ⟨⟨low, high⟩, rfl⟩ := read
    exact ⟨rfl, low, high⟩

theorem accepted_laboratory_values_are_documented_and_in_range (json : Value) (input : Input)
    (accepted : parseInput json = some input) :
    let recorded := fun (key : String) (range : NumberRange) (value : JsonNum) =>
      json.getNum? key = some value ∧
      (ExactRat.ofJsonNum range.minimum).leProp (ExactRat.ofJsonNum value) ∧
      (ExactRat.ofJsonNum value).leProp (ExactRat.ofJsonNum range.maximum)
    recorded "bilirubinMgDl" bilirubinRange input.bilirubinMgDl ∧
    recorded "albuminGdl" albuminRange input.albuminGdl ∧ recorded "inr" inrRange input.inr := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff] at accepted
  obtain ⟨_, bilirubin, _, albumin, _, inr, _, _, _, _, rfl, rfl, rfl, rfl, rfl⟩ := accepted
  exact ⟨read_laboratory_within_limits _ _ _ _ bilirubin,
    read_laboratory_within_limits _ _ _ _ albumin, read_laboratory_within_limits _ _ _ _ inr⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["accepted_laboratory_values_are_documented_and_in_range", "score_bounds_five_to_fifteen", "source_child_pugh_class_bands", "source_inclusive_laboratory_middle_bands", "source_clinical_category_points"]
    unverifiedScope := #[
      "PCDT 2023 INR variant. Pugh 1973 used PT prolongation, and cholestatic bilirubin variants are outside scope.",
      "The PCDT classification paragraph on PDF page 68 includes 10 in class C.",
      "Ascites considers severity and response to medication. Encephalopathy follows the current grade in the PCDT table. Clinical assessment and prognostic calibration are outside these proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe variáveis válidas para Child-Pugh."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def clinicalOptionSchema (options : Array ClinicalOption) : Value :=
  .obj #[("type", .str "string"), ("oneOf", .arr (options.map fun option => .obj #[
    ("const", .str option.code), ("title", .str s!"{option.label} ({option.points.toNat})")
  ]))]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Brasil. Ministério da Saúde. PCDT de Hepatite B e Coinfecções, 2023, Quadro 17."
        url := "https://www.gov.br/conitec/pt-br/midias/protocolos/20230524_Relatrio_PCDTHepatiteB.pdf/@@display-file/file"
        version := "PCDT Hepatite B e Coinfecções, versão final de 2023-06-21" },
      { id := "reference-2"
        citation := "Pugh RNH, et al. Br J Surg. 1973;60(8):646-649. DOI: 10.1002/bjs.1800600817."
        url := "https://doi.org/10.1002/bjs.1800600817"
        version := "1973" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Variante INR soma cinco domínios 1–3: bilirrubina <2/2–3/>3, albumina >3,5/2,8–3,5/<2,8, INR <1,7/1,7–2,3/>2,3, ascite ausente/discreta ou controlada/moderada a acentuada ou mal controlada; encefalopatia ausente/I–II/III–IV."
        sources := #[{ sourceId := "reference-1", locator := "PCDT Hepatite B 2023, PDF p. 69: tabela Child-Pugh, referida como Quadro 17 no texto e extraída como Quadro 7" }]
        declarations := #["MedCalc.Calculators.ChildPugh.bilirubinPoints", "MedCalc.Calculators.ChildPugh.albuminPoints", "MedCalc.Calculators.ChildPugh.inrPoints", "MedCalc.Calculators.ChildPugh.score", "MedCalc.Calculators.ChildPugh.ascitesOptions", "MedCalc.Calculators.ChildPugh.encephalopathyOptions"]
        theorems := #["MedCalc.Calculators.ChildPugh.score_bounds", "MedCalc.Calculators.ChildPugh.source_laboratory_middle_bands", "MedCalc.Calculators.ChildPugh.clinical_option_points"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferida a tabela ministerial de laboratórios, ascite e graus de encefalopatia. A numeração extraída diverge da remissão interna, por isso a página é registrada." },
      { id := "classification-1"
        kind := .classification
        statement := "Child-Pugh A corresponde a 5–6, B a 7–9 e C a ≥10 pontos; o módulo limita a soma ao máximo 15."
        sources := #[{ sourceId := "reference-1", locator := "PCDT Hepatite B 2023, PDF p. 68, parágrafo de classificação da cirrose" }]
        declarations := #["MedCalc.Calculators.ChildPugh.classify"]
        theorems := #["MedCalc.Calculators.ChildPugh.score_classes"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferidos os estratos A/B/C na mesma versão ministerial. Não confirma por si só recomendações transplantadoras ou variantes colestáticas." },
      { id := "domain-1"
        kind := .domain
        statement := "Os limites de bilirrubina, albumina e INR rejeitam ausência e dados implausíveis; não modificam os cortes do instrumento nem validam variantes colestáticas."
        sources := #[]
        declarations := #["MedCalc.Calculators.ChildPugh.parseInput", "MedCalc.Calculators.ChildPugh.calculate"]
        theorems := #["MedCalc.Calculators.ChildPugh.accepted_laboratory_values_are_documented_and_in_range"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente. A documentação registra que Pugh 1973 usava prolongamento do TP; a variante executada é a alternativa por INR. Para cada entrada aceita, a prova recupera os três resultados laboratoriais informados e estabelece a inclusão nos respectivos intervalos operacionais." }
    ]
    publicDocs := #[
      { toolId := some "child-pugh-cirrose"
        method := "Child-Pugh padrão com INR em cinco domínios."
        population := "Cirrose em avaliação de gravidade funcional."
        variant := "Variante padrão com INR, não transcrição literal do TP original."
        calculation := "Bilirrubina <2, 2–3 ou >3 vale 1/2/3; albumina >3,5, 2,8–3,5 ou <2,8 vale 1/2/3; INR <1,7, 1,7–2,3 ou >2,3 vale 1/2/3. Ascite ausente, discreta/controlada com medicamentos ou moderada a acentuada/mal controlada vale 1/2/3. Encefalopatia ausente, grau I–II ou grau III–IV vale 1/2/3."
        thresholds := "Total 5–6: classe A; 7–9: classe B; 10–15: classe C."
        interpretation := "Integrar MELD, etiologia, descompensações e avaliação hepatológica."
        limitations := "Ascite/encefalopatia são subjetivas; a variante colestática com outros cortes de bilirrubina não está implementada."
        inputs := #[
          { label := "Bilirrubina total e albumina", unit := "mg/dL; g/dL" },
          { label := "INR", unit := "razão" },
          { label := "Ascite e encefalopatia", unit := "categorias", notes := some "Ascite pela gravidade e pelo controle com medicação. Encefalopatia pelo grau atual." }
        ]
        sources := #[
          { id := "pugh1973"
            reference := .publicContext "Pugh RNH, et al. Br J Surg. 1973;60:646–649." (some "https://pubmed.ncbi.nlm.nih.gov/4541913/?dopt=Abstract")
            role := "definition"
            supports := #["method", "variant"]
            checkStatus := "metadata-checked"
            checkedOn := "2026-10-02"
            checkNote := "Registro histórico localizado; tabela integral não conferida e variante com INR não deve ser atribuída como transcrição literal de 1973." },
          { id := "pcdt-hbv2023"
            reference := .publicContext "Ministério da Saúde. PCDT Hepatite B e Coinfecções 2023, Quadro 17." (some "https://www.gov.br/conitec/pt-br/midias/protocolos/20230524_Relatrio_PCDTHepatiteB.pdf/@@display-file/file#page=69")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PDF, pp. 68–69. Conferidos os cinco componentes, os dois limites de cada exame, os graus de encefalopatia e a classificação A/B/C." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os cinco componentes e as classes de 5–6, 7–9 e 10–15 pontos coincidem com a variante por INR do Ministério da Saúde." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 5 15).schema true
  { id := calculatorId
    name := "Escore de Child-Pugh (Cirrose)"
    category := "gastro-hepatology"
    description := "Calcula a variante padrão do Child-Pugh com INR e classifica a cirrose em A, B ou C"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Brasil. Ministério da Saúde. PCDT de Hepatite B e Coinfecções, 2023, Quadro 17.",
      "Pugh RNH, et al. Br J Surg. 1973;60(8):646-649. DOI: 10.1002/bjs.1800600817."
    ]
    inputSchemaJson := Schema.object #[
      ("bilirubinMgDl", bilirubinRange.schema), ("albuminGdl", albuminRange.schema), ("inr", inrRange.schema),
      ("ascites", clinicalOptionSchema ascitesOptions),
      ("encephalopathy", clinicalOptionSchema encephalopathyOptions)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("childPughClass", Schema.stringEnum (#[Class.a, .b, .c].map Class.code))
    ] scoreSchema
    scoreBands := #[
      { key := Class.a.code, label := "Classe A",
        shortLabel := some "A", min := 5, max := 6, tone := Class.a.tone },
      { key := Class.b.code, label := "Classe B",
        shortLabel := some "B", min := 7, max := 9, tone := Class.b.tone },
      { key := Class.c.code, label := "Classe C",
        shortLabel := some "C", min := 10, max := 15, tone := Class.c.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.ChildPugh
