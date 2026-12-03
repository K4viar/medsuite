module

public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Ppi

open MedCalc.Json MedCalc.Types

def calculatorId : String := "prognostico-paliativo-ppi"
def clinicalVersion : String := "1.3.0"

def pointsJson (halfPoints : Nat) : JsonNum := JsonNum.ofScaled (Int.ofNat (5 * halfPoints)) 1

structure Band (pointBound : Nat) where
  code : String
  title : String
  halfPoints : Fin pointBound
  breakdownLabel : Option String := none

def ppsOptions : Array (Band 9) := #[
  ⟨"60-100", "PPS ≥60%", 0, none⟩, ⟨"30-50", "PPS 30–50%", 5, none⟩, ⟨"10-20", "PPS 10–20%", 8, none⟩
]

def intakeOptions : Array (Band 6) := #[
  ⟨"normal", "Normal", 0, some "normal"⟩,
  ⟨"parenteral-nutrition", "Nutrição parenteral total ou parcial", 0, some "nutrição parenteral total ou parcial"⟩,
  ⟨"reduced", "Reduzida, mais que poucos goles", 2, some "reduzida (mais que poucos goles)"⟩,
  ⟨"mouthfuls-or-less", "Poucos goles ou menos", 5, some "poucos goles ou menos"⟩
]

inductive Delirium where
  | absent | singleMedicationReversible | present

def Delirium.toBand (status : Delirium) : Band 9 :=
  match status with
  | .absent => ⟨"absent", "Ausente", 0, some "ausente"⟩
  | .singleMedicationReversible => ⟨"single-medication-reversible",
      "Causado apenas por um medicamento e potencialmente reversível", 0,
      some "causa medicamentosa única e potencialmente reversível"⟩
  | .present => ⟨"present", "Presente, sem essa causa medicamentosa isolada", 8, some "presente"⟩

def deliriumOptions : Array Delirium := #[.absent, .singleMedicationReversible, .present]

structure Input where
  pps : Band 9
  oralIntake : Band 6
  hasEdema : Bool
  hasDyspneaAtRest : Bool
  delirium : Delirium

def readBand (json : Value) (field : String) (options : Array (Band pointBound)) : Option (Band pointBound) := do
  let code ← json.getStr? field
  options.find? (fun option => option.code == code)

def parseInput (json : Value) : Option Input := do
  let deliriumCode ← json.getStr? "deliriumStatus"
  return {
    pps := ← readBand json "ppsBand" ppsOptions
    oralIntake := ← readBand json "oralIntake" intakeOptions
    hasEdema := ← json.getBool? "hasEdema"
    hasDyspneaAtRest := ← json.getBool? "hasDyspneaAtRest"
    delirium := ← deliriumOptions.find? (fun status => status.toBand.code == deliriumCode) }

structure Criterion where
  name : String
  answer : String
  halfPoints : Nat

def flagPoints (present : Bool) (weight : Nat) : Nat := if present then weight else 0

def Criterion.flag (name : String) (present : Bool) (weight : Nat) : Criterion :=
  { name, answer := if present then "sim" else "não", halfPoints := flagPoints present weight }

def Band.criterion (band : Band pointBound) (name : String) : Criterion :=
  { name, answer := band.breakdownLabel.getD band.title, halfPoints := band.halfPoints.val }

def Criterion.toBreakdown (criterion : Criterion) : BreakdownItem :=
  { label := criterion.name, value := .str criterion.answer, points := some (pointsJson criterion.halfPoints) }

def criteria (input : Input) : List Criterion :=
  [ input.pps.criterion "PPS"
  , input.oralIntake.criterion "Ingesta oral"
  , .flag "Edema" input.hasEdema 2
  , .flag "Dispneia em repouso" input.hasDyspneaAtRest 7
  , input.delirium.toBand.criterion "Delirium"
  ]

def scoreHalfPoints (input : Input) : Nat := ((criteria input).map Criterion.halfPoints).sum

inductive PrognosisBand where
  | moreThanSixWeeks | lessThanSixWeeks | lessThanThreeWeeks
  deriving DecidableEq

def PrognosisBand.code : PrognosisBand → String
  | .moreThanSixWeeks => "more-than-six-weeks"
  | .lessThanSixWeeks => "less-than-six-weeks"
  | .lessThanThreeWeeks => "less-than-three-weeks"

def PrognosisBand.label : PrognosisBand → String
  | .moreThanSixWeeks => "sobrevida provavelmente >6 semanas"
  | .lessThanSixWeeks => "sobrevida provavelmente <6 semanas"
  | .lessThanThreeWeeks => "sobrevida provavelmente <3 semanas"

def PrognosisBand.tone : PrognosisBand → Tone
  | .moreThanSixWeeks => .info
  | .lessThanSixWeeks => .warning
  | .lessThanThreeWeeks => .danger

def PrognosisBand.severity : PrognosisBand → Severity
  | .moreThanSixWeeks => .low
  | .lessThanSixWeeks => .moderate
  | .lessThanThreeWeeks => .high

def classify (halfPoints : Nat) : PrognosisBand :=
  if 12 < halfPoints then .lessThanThreeWeeks else if 8 < halfPoints then .lessThanSixWeeks else .moreThanSixWeeks

def calculate (input : Input) : SimpleClinicalResult :=
  let halfPoints := scoreHalfPoints input
  let total := pointsJson halfPoints
  let band := classify halfPoints
  { title := "PPI"
    value := .num total
    unit := some "pontos"
    tone := band.tone
    breakdown := some ((criteria input).map Criterion.toBreakdown).toArray
    interpretation :=
      { severity := band.severity
        summary := s!"PPI {total.toString}: {band.label}."
        recommendationLevel := .consider
        recommendations := #["Use como apoio prognóstico em cuidados paliativos oncológicos, sempre junto da avaliação longitudinal e dos objetivos de cuidado."]
        warnings := #[
          { level := .info
            message := "As faixas PPI (≤4: provavelmente >6 semanas; >4: <6 semanas; >6: <3 semanas) são estimativas populacionais, não um prazo individual; integre-as à trajetória clínica e à comunicação compartilhada." },
          { level := .info
            message := "No PPI, delirium atribuído exclusivamente a um único medicamento e potencialmente reversível recebe 0 ponto; delirium presente sem essa exclusão recebe 4 pontos." },
          { level := .caution
            message := "O PPI foi validado principalmente em câncer avançado; não use isoladamente para limitar tratamento, reanimação ou acesso a cuidados." }
        ] }
    extraFields := #[("score", .num total), ("prognosisBand", .str band.code)] }

theorem flag_weight_bound (present : Bool) (weight : Nat) : flagPoints present weight ≤ weight := by
  cases present <;> simp [flagPoints]

theorem score_at_most_fifteen (input : Input) : scoreHalfPoints input ≤ 30 := by
  have := input.pps.halfPoints.isLt
  have := input.oralIntake.halfPoints.isLt
  have := input.delirium.toBand.halfPoints.isLt
  have := flag_weight_bound input.hasEdema 2
  have := flag_weight_bound input.hasDyspneaAtRest 7
  simp only [scoreHalfPoints, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Criterion.flag, Band.criterion]
  omega

theorem medication_reversible_delirium_does_not_add_points (input : Input) :
    scoreHalfPoints { input with delirium := .singleMedicationReversible } = scoreHalfPoints { input with delirium := .absent } := rfl

theorem parenteral_nutrition_has_zero_intake_points :
    (intakeOptions.find? (fun band => band.code == "parenteral-nutrition")).map (fun band => band.halfPoints.val) = some 0 := by decide

theorem active_delirium_adds_four (input : Input) :
    scoreHalfPoints { input with delirium := .present } = scoreHalfPoints { input with delirium := .absent } + 8 := by
  simp only [scoreHalfPoints, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Band.criterion, Delirium.toBand]
  omega

theorem strict_prognosis_thresholds (halfPoints : Nat) :
    (classify halfPoints = .moreThanSixWeeks ↔ halfPoints ≤ 8) ∧
    (classify halfPoints = .lessThanSixWeeks ↔ 8 < halfPoints ∧ halfPoints ≤ 12) ∧
    (classify halfPoints = .lessThanThreeWeeks ↔ 12 < halfPoints) := by
  unfold classify
  split
  · simp_all <;> omega
  · split <;> simp_all <;> omega

def bandSchema (options : Array (Band pointBound)) : Value :=
  .obj #[("type", .str "string"), ("oneOf", .arr (options.map fun band =>
    let points := (pointsJson band.halfPoints.val).toString.replace "." ","
    .obj #[("const", .str band.code), ("title", .str s!"{band.title} ({points})")]))]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_fifteen", "single_medication_reversible_delirium_adds_zero",
      "other_delirium_adds_four", "parenteral_nutrition_has_zero_intake_points", "strict_morita_cutoffs_above_four_and_six"]
    unverifiedScope := #[
      "The app reports mutually exclusive bands for the three- and six-week cutoffs. Morita also reported descriptive groups with different boundaries.",
      "Clinical descriptor assignment, transportability and individual survival are outside these proofs. The additional oral-intake category identifies the parenteral nutrition convention used in the Brazilian validation."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe PPS, ingesta, sintomas e a situação do delirium válidos para o PPI."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Morita T, et al. Support Care Cancer. 1999;7(3):128-133. DOI: 10.1007/s005200050242."
        url := "https://doi.org/10.1007/s005200050242"
        version := "1999" },
      { id := "ref-2"
        citation := "Fernandes M, et al. ecancermedicalscience. 2021;15:1228. DOI: 10.3332/ecancer.2021.1228."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC8183653/"
        version := "2021; ecancermedicalscience 15:1228" },
      { id := "ref-3"
        citation := "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro: INCA, 2022. Quadro 11, p. 47."
        url := "https://ninho.inca.gov.br/jspui/handle/123456789/11605"
        version := "2022, v. 1, Quadro 11" }
    ]
    claims := #[
      { id := "ppi-components"
        kind := .formula
        statement := "O PPI combina PPS, ingestão oral, edema, dispneia em repouso e delirium; nutrição parenteral total ou parcial pontua zero em ingestão na validação brasileira, e delirium causado exclusivamente por um medicamento e potencialmente reversível vale zero."
        sources := #[{ sourceId := "ref-2", locator := "Tabela 1, notas a e b e parágrafos de Methods sobre nutrição parenteral total/parcial e delirium" }]
        declarations := #["MedCalc.Calculators.Ppi.ppsOptions", "MedCalc.Calculators.Ppi.intakeOptions", "MedCalc.Calculators.Ppi.Delirium.toBand", "MedCalc.Calculators.Ppi.criteria", "MedCalc.Calculators.Ppi.scoreHalfPoints"]
        theorems := #["MedCalc.Calculators.Ppi.medication_reversible_delirium_does_not_add_points", "MedCalc.Calculators.Ppi.active_delirium_adds_four", "MedCalc.Calculators.Ppi.parenteral_nutrition_has_zero_intake_points", "MedCalc.Calculators.Ppi.score_at_most_fifteen"]
        support := .sourceVerified
        notes := "Tabela e notas do estudo primário brasileiro lidas via Europe PMC em 2026-11-21. Trata-se da tabela reproduzida nesse estudo, não de nova validação independente de cada regra original." },
      { id := "ppi-cutoffs"
        kind := .classification
        statement := "Os cortes históricos são estritos: PPI >4 para sobrevida inferior a seis semanas e >6 para inferior a três semanas."
        sources := #[{ sourceId := "ref-2", locator := "Tabela 4, definição das duas previsões comparadas ao estudo de Morita" }]
        declarations := #["MedCalc.Calculators.Ppi.classify", "MedCalc.Calculators.Ppi.calculate"]
        theorems := #["MedCalc.Calculators.Ppi.strict_prognosis_thresholds"]
        support := .sourceVerified
        notes := "Cabeçalho e linhas da Tabela 4 conferidos no texto integral PMC8183653 em 2026-11-21; os cortes não são estimativas determinísticas de sobrevida individual." },
      { id := "palliative-context"
        kind := .domain
        statement := "O instrumento pertence ao contexto de cuidados paliativos estudado e não escolhe tratamento nem prevê uma data individual de morte."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, população de pacientes com câncer terminal e predição de sobrevida" }, { sourceId := "ref-2", locator := "Methods, Advanced cancer patients; Discussion, limitações de discriminação e prognóstico individual" }, { sourceId := "ref-3", locator := "Seção Palliative Prognostic Index, Quadro 11, p. 47" }]
        declarations := #["MedCalc.Calculators.Ppi.parseInput", "MedCalc.Calculators.Ppi.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: A derivação e a validação brasileira avaliaram sobrevida em grupos de adultos com câncer avançado em cuidados paliativos. Os cortes estimam intervalos em semanas. A coorte brasileira observou sobreposição de tempos de sobrevida." }
    ]
    publicDocs := #[
      { toolId := some "prognostico-paliativo-ppi"
        method := "Palliative Prognostic Index (PPI) para estimativa de janelas curtas de sobrevida em câncer avançado, sem exames laboratoriais."
        population := "Desenvolvido em pacientes com câncer terminal em unidade de cuidados paliativos/hospice; possui validações em outros cenários e uma grande coorte brasileira hospitalar, mas desempenho/calibração variam por população."
        variant := "PPI de Morita 1999, cinco domínios, total 0–15, com as convenções da validação brasileira para nutrição parenteral e delirium medicamentoso reversível."
        calculation := "PPS 10–20=4, 30–50=2,5, ≥60=0; ingesta poucos goles ou menos=2,5, reduzida=1, normal ou nutrição parenteral total/parcial=0; edema=1; dispneia em repouso=3,5; delirium presente=4. Delirium atribuído exclusivamente a um único medicamento e potencialmente reversível recebe 0. Total 0–15."
        thresholds := "≤4: sobrevida provavelmente >6 semanas; >4: provavelmente <6 semanas; >6: provavelmente <3 semanas. Exatamente 4 permanece na primeira faixa; exatamente 6 permanece na faixa <6 semanas, não <3."
        interpretation := "São estimativas populacionais para apoio prognóstico/comunicação e planejamento compartilhado. Na validação brasileira, as sensibilidades/especificidades foram inferiores às originais, reforçando a necessidade de contexto e trajetória longitudinal."
        limitations := "PPS e ingesta dependem de avaliação clínica; o PPI foi validado principalmente em câncer avançado. Nutrição parenteral e causas reversíveis de delirium exigem mapeamento cuidadoso. Não é gatilho automático para alta, limitação terapêutica, reanimação ou acesso a cuidados."
        inputs := #[
          { label := "PPS", unit := "10–20%, 30–50% ou ≥60%" },
          { label := "Ingesta oral", unit := "normal, reduzida, poucos goles ou menos ou nutrição parenteral total/parcial" },
          { label := "Edema", unit := "presente/ausente" },
          { label := "Dispneia em repouso", unit := "presente/ausente" },
          { label := "Delirium", unit := "ausente; medicamento único reversível; presente" }
        ]
        sources := #[
          { id := "morita1999"
            reference := .publicContext "Morita T, Tsunoda J, Inoue S, Chihara S. The Palliative Prognostic Index: a scoring system for survival prediction of terminally ill cancer patients. Support Care Cancer. 1999;7:128–133. PMID: 10335930." (some "https://pubmed.ncbi.nlm.nih.gov/10335930/")
            role := "definition"
            supports := #["method", "population", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo original conferido: PPI >6 prediz sobrevida <3 semanas (80%/85% sensibilidade/especificidade) e >4 prediz <6 semanas (80%/77%)." },
          { id := "ppiTableBrazil"
            reference := .evidence "ref-2" (some "Fernandes M, et al. Palliative Prognostic Index accuracy in a Brazilian tertiary hospital. ecancermedicalscience. 2021;15:1228.") none
            role := "definition"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela PPI conferida: PPS 10–20=4, 30–50=2,5, ≥60=0; ingesta poucos goles=2,5, reduzida=1, normal=0; edema=1; dispneia em repouso=3,5; delirium=4; delirium por único medicamento é excluído." },
          { id := "ppiBrazil2021"
            reference := .publicContext "Fernandes M, et al. Palliative Prognostic Index accuracy of survival prediction in an inpatient palliative care service at a Brazilian tertiary hospital. ecancermedicalscience. 2021;15:1228." (some "https://ecancer.org/en/journal/article/1228-palliative-prognostic-index-accuracy-of-survival-prediction-in-an-inpatient-palliative-care-service-at-a-brazilian-tertiary-hospital")
            role := "context"
            supports := #["population", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Coorte brasileira de 1.376 pacientes conferida: medianas 44/20/8 dias por grupos e desempenho diferente do estudo original; confirma utilidade discriminativa sem recalibrar universalmente o instrumento." },
          { id := "incaPalliative2022"
            reference := .evidence "ref-3" (some "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro, 2022.") none
            role := "context"
            supports := #["population", "inputs", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Quadro 4, p. 41, reproduz os grupos PaP e usa leucócitos 4.600–10.200, >10.200–<15.000 e ≥15.000/mm³. O Quadro 11, p. 47, registra os componentes do PPI e os cortes estritos >4 e >6." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os cinco componentes e os cortes estritos correspondem ao PPI. As duas notas da Tabela 1 de Fernandes et al. sustentam as opções de nutrição parenteral e delirium medicamentoso." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := .obj #[("type", .str "number"), ("minimum", Value.ofNat 0),
    ("maximum", .num (pointsJson 30)), ("multipleOf", .num (pointsJson 1))]
  let prognoses : Array PrognosisBand := #[.moreThanSixWeeks, .lessThanSixWeeks, .lessThanThreeWeeks]
  { id := calculatorId
    name := "Índice de Prognóstico Paliativo (PPI)"
    category := "functional-palliative"
    description := "Calcula Palliative Prognostic Index por PPS, ingesta oral e sintomas"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Morita T, et al. Support Care Cancer. 1999;7(3):128-133. DOI: 10.1007/s005200050242.",
      "Fernandes M, et al. ecancermedicalscience. 2021;15:1228. DOI: 10.3332/ecancer.2021.1228.",
      "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro: INCA, 2022. Quadro 11, p. 47."
    ]
    inputSchemaJson := Schema.object #[("ppsBand", bandSchema ppsOptions), ("oralIntake", bandSchema intakeOptions),
      ("hasEdema", Schema.boolean), ("hasDyspneaAtRest", Schema.boolean),
      ("deliriumStatus", bandSchema (deliriumOptions.map Delirium.toBand))]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("prognosisBand", Schema.stringEnum (prognoses.map PrognosisBand.code))] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Ppi
