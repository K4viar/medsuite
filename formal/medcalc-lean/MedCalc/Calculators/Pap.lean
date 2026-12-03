module

public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Pap

open MedCalc.Json MedCalc.Types

def calculatorId : String := "prognostico-paliativo-pap"
def clinicalVersion : String := "2.0.0"

def pointsJson (halfPoints : Nat) : JsonNum := JsonNum.ofScaled (Int.ofNat (5 * halfPoints)) 1

structure Band (pointBound : Nat) where
  code : String
  title : String
  halfPoints : Fin pointBound
  breakdownLabel : Option String := none

def kpsOptions : Array (Band 6) := #[⟨"at-least-30", "KPS ≥30%", 0, none⟩, ⟨"10-20", "KPS 10–20%", 5, none⟩]

def predictionOptions : Array (Band 18) := #[
  ⟨"over-12", ">12 semanas", 0, none⟩,
  ⟨"11-12", "11-12 semanas", 4, some "11–12 semanas"⟩,
  ⟨"9-10", "9-10 semanas", 5, some "9–10 semanas"⟩,
  ⟨"7-8", "7-8 semanas", 5, some "7–8 semanas"⟩,
  ⟨"5-6", "5-6 semanas", 9, some "5–6 semanas"⟩,
  ⟨"3-4", "3-4 semanas", 12, some "3–4 semanas"⟩,
  ⟨"1-2", "1-2 semanas", 17, some "1–2 semanas"⟩
]

def leukocyteOptions : Array (Band 4) := #[
  ⟨"4.8-to-8.5", "4,8–8,5 × 10⁹/L", 0, none⟩,
  ⟨"over-8.5-to-11", ">8,5–11 × 10⁹/L", 1, none⟩,
  ⟨"over-11", ">11 × 10⁹/L", 3, none⟩
]

def lymphocyteOptions : Array (Band 6) := #[
  ⟨"20-to-40", "20–40%", 0, none⟩,
  ⟨"12-19.9", "12-19,9%", 2, some "12–19,9%"⟩,
  ⟨"less-than-12", "<12%", 5, none⟩
]

structure Input where
  hasDyspnea : Bool
  hasAnorexia : Bool
  kps : Band 6
  prediction : Band 18
  leukocytes : Band 4
  lymphocytes : Band 6

def readBand (json : Value) (field : String) (options : Array (Band pointBound)) : Option (Band pointBound) := do
  let code ← json.getStr? field
  options.find? (fun option => option.code == code)

def parseInput (json : Value) : Option Input := do
  return {
    hasDyspnea := ← json.getBool? "hasDyspnea"
    hasAnorexia := ← json.getBool? "hasAnorexia"
    kps := ← readBand json "kpsBand" kpsOptions
    prediction := ← readBand json "clinicalPredictionWeeks" predictionOptions
    leukocytes := ← readBand json "wbcBand" leukocyteOptions
    lymphocytes := ← readBand json "lymphocytePercentBand" lymphocyteOptions }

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
  [ .flag "Dispneia" input.hasDyspnea 2
  , .flag "Anorexia" input.hasAnorexia 3
  , input.kps.criterion "Karnofsky"
  , input.prediction.criterion "Predição clínica"
  , input.leukocytes.criterion "Leucócitos"
  , input.lymphocytes.criterion "Linfócitos"
  ]

def scoreHalfPoints (input : Input) : Nat := ((criteria input).map Criterion.halfPoints).sum

inductive RiskGroup where
  | a | b | c
  deriving DecidableEq

def RiskGroup.code : RiskGroup → String
  | .a => "A"
  | .b => "B"
  | .c => "C"

def RiskGroup.label : RiskGroup → String
  | .a => "sobrevida em 30 dias >70%"
  | .b => "sobrevida em 30 dias 30-70%"
  | .c => "sobrevida em 30 dias <30%"

def RiskGroup.tone : RiskGroup → Tone
  | .a => .info
  | .b => .warning
  | .c => .danger

def RiskGroup.severity : RiskGroup → Severity
  | .a => .low
  | .b => .moderate
  | .c => .high

def classify (halfPoints : Nat) : RiskGroup :=
  if halfPoints ≤ 11 then .a else if halfPoints ≤ 22 then .b else .c

def calculate (input : Input) : SimpleClinicalResult :=
  let halfPoints := scoreHalfPoints input
  let total := pointsJson halfPoints
  let group := classify halfPoints
  { title := "PaP"
    value := .num total
    unit := some "pontos"
    tone := group.tone
    breakdown := some ((criteria input).map Criterion.toBreakdown).toArray
    interpretation :=
      { severity := group.severity
        summary := s!"PaP {total.toString}; grupo {group.code}, {group.label}."
        recommendationLevel := .consider
        recommendations := #["Use como apoio à comunicação prognóstica em câncer avançado, alinhando incerteza, evolução longitudinal e objetivos de cuidado."]
        warnings := #[
          { level := .info
            message := "As categorias PaP são probabilidades populacionais de sobrevida em 30 dias (>70%, 30–70% ou <30%), não um prazo individual." },
          { level := .caution
            message := "PaP depende de uma predição clínica subjetiva e foi validado principalmente em câncer avançado; reavalie a trajetória e não use o escore isoladamente para limitar tratamento, reanimação ou acesso a cuidados." }
        ] }
    extraFields := #[("score", .num total), ("riskGroup", .str group.code)] }

theorem flag_weight_bound (present : Bool) (weight : Nat) : flagPoints present weight ≤ weight := by
  cases present <;> simp [flagPoints]

theorem score_at_most_seventeen_and_half (input : Input) : scoreHalfPoints input ≤ 35 := by
  have := input.kps.halfPoints.isLt
  have := input.prediction.halfPoints.isLt
  have := input.leukocytes.halfPoints.isLt
  have := input.lymphocytes.halfPoints.isLt
  have := flag_weight_bound input.hasDyspnea 2
  have := flag_weight_bound input.hasAnorexia 3
  simp only [scoreHalfPoints, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Criterion.flag, Band.criterion]
  omega

theorem laboratory_score_tables :
    leukocyteOptions.toList.map (fun band => (band.code, band.halfPoints.val)) =
      [("4.8-to-8.5", 0), ("over-8.5-to-11", 1), ("over-11", 3)] ∧
    lymphocyteOptions.toList.map (fun band => (band.code, band.halfPoints.val)) =
      [("20-to-40", 0), ("12-19.9", 2), ("less-than-12", 5)] := by decide

theorem middle_prediction_bands_have_equal_weights :
    (predictionOptions.find? (fun band => band.code == "7-8")).map (fun band => band.halfPoints.val) = some 5 ∧
      (predictionOptions.find? (fun band => band.code == "9-10")).map (fun band => band.halfPoints.val) = some 5 := by decide

theorem source_group_boundaries (halfPoints : Nat) :
    (classify halfPoints = .a ↔ halfPoints ≤ 11) ∧
    (classify halfPoints = .b ↔ 12 ≤ halfPoints ∧ halfPoints ≤ 22) ∧
    (classify halfPoints = .c ↔ 23 ≤ halfPoints) := by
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
    provenProperties := #["score_at_most_seventeen_and_half", "original_laboratory_categories_and_half_point_weights", "equal_weights_for_7_to_8_and_9_to_10_cps_weeks",
      "pirovano_30_day_group_boundaries_on_half_point_grid"]
    unverifiedScope := #[
      "The original table does not assign points to WBC below 4,800/mm³ or lymphocytes above 40%. A category-only input requires confirmation of the laboratory interval.",
      "The original 5.6 and 11.1 categories are interpreted on the attainable half-point grid. Clinical prediction assessment, calibration and individual survival are outside these proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe domínios PaP válidos."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Pirovano M, et al. J Pain Symptom Manage. 1999;17(4):231-239. DOI: 10.1016/S0885-3924(98)00145-6."
      url := "https://doi.org/10.1016/S0885-3924(98)00145-6"
      version := "Ano(s) explicitado(s) na referência: 1999" },
    { id := "reference-2"
      citation := "Maltoni M, et al. J Pain Symptom Manage. 1999;17(4):240-247. DOI: 10.1016/S0885-3924(98)00146-8."
      url := "https://www.jpsmjournal.com/article/S0885-3924(98)00146-8/fulltext"
      version := "Ano(s) explicitado(s) na referência: 1999" },
    { id := "reference-3"
      citation := "Naylor C, et al. J Pain Symptom Manage. 2010;39(1):69-75. DOI: 10.1016/j.jpainsymman.2009.05.020."
      url := "https://doi.org/10.1016/j.jpainsymman.2009.05.020"
      version := "Ano(s) explicitado(s) na referência: 2010, 2009" },
    { id := "reference-4"
      citation := "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro: INCA, 2022. Quadro 4, p. 41."
      url := "https://ninho.inca.gov.br/jspui/handle/123456789/11605"
      version := "2022, v. 1, Quadro 4" },
    { id := "reference-5"
      citation := "Scarpi E, et al. Development and Validation of the PaP Score Nomogram for Terminally Ill Cancer Patients. Cancers. 2022;14:2510. DOI: 10.3390/cancers14102510."
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC9139266/"
      version := "2022" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "PaP combina dispneia, anorexia, KPS, predição clínica de sobrevida, leucócitos e linfócitos; mantém meios pontos, total máximo 17,5 e os cortes laboratoriais da tabela original."
      sources := #[{ sourceId := "reference-2", locator := "Métodos e Tabela 1, PaP Score and Classification of Patients in Three Risk Groups" }, { sourceId := "reference-5", locator := "Seção 2.1, Tabela 1 intitulada Original PaP score; seis componentes e pontos parciais" }]
      declarations := #["MedCalc.Calculators.Pap.criteria", "MedCalc.Calculators.Pap.kpsOptions", "MedCalc.Calculators.Pap.predictionOptions", "MedCalc.Calculators.Pap.leukocyteOptions", "MedCalc.Calculators.Pap.lymphocyteOptions", "MedCalc.Calculators.Pap.scoreHalfPoints"]
      theorems := #["MedCalc.Calculators.Pap.flag_weight_bound", "MedCalc.Calculators.Pap.score_at_most_seventeen_and_half", "MedCalc.Calculators.Pap.middle_prediction_bands_have_equal_weights", "MedCalc.Calculators.Pap.laboratory_score_tables"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferidos todos os pesos e intervalos, incluindo leucócitos de 4.800 a 8.500/mm³ e linfócitos de 20 a 40% para zero pontos. As duas faixas clínicas de 7–8 e 9–10 semanas valem 2,5. O Quadro 4 do INCA adota limites leucocitários diferentes." },
    { id := "classification-2"
      kind := .classification
      statement := "Grupos A ≤5,5, B >5,5–11 e C >11 têm estimativas populacionais de sobrevida em 30 dias; não são um prazo individual nem critério isolado de limitação de cuidado."
      sources := #[{ sourceId := "reference-1", locator := "Resumo, resultados: seis fatores e grupos de sobrevida em 30 dias" }, { sourceId := "reference-2", locator := "Tabela 1 e resultados da validação multicêntrica italiana" }, { sourceId := "reference-3", locator := "Resumo, resultados da coorte de mulheres atendidas no Brasil" }, { sourceId := "reference-4", locator := "Quadro 4, p. 41, classificação dos grupos A, B e C" }]
      declarations := #["MedCalc.Calculators.Pap.classify", "MedCalc.Calculators.Pap.calculate"]
      theorems := #["MedCalc.Calculators.Pap.source_group_boundaries"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Validação e INCA delimitam os grupos por 5,5 e 11 pontos; devido aos meios pontos, os primeiros valores atingíveis dos grupos seguintes são 6 e 11,5. As probabilidades >70%, 30–70% e <30% dizem respeito ao grupo." }
  ]
  publicDocs := #[
    { toolId := some "prognostico-paliativo-pap"
      method := "Palliative Prognostic Score (PaP) para probabilidade de sobrevida em 30 dias em câncer avançado, combinando sintomas, performance, predição clínica e hemograma."
      population := "Desenvolvido/validado em adultos com câncer avançado/terminal em cuidados paliativos. Existe validação brasileira externa em mulheres com câncer, sem recalibração nacional universal."
      variant := "Tabela original Pirovano/Maltoni com leucócitos 4,8–8,5 / >8,5–11 / >11 e linfócitos 20–40 / 12–19,9 / <12; grupos A/B/C por 5,5 e 11."
      calculation := "Pontos: dispneia 1; anorexia 1,5; KPS 10–20 =2,5; CPS >12=0, 11–12=2, 9–10=2,5, 7–8=2,5, 5–6=4,5, 3–4=6, 1–2=8,5; leucócitos 4,8–8,5=0, >8,5–11=0,5, >11=1,5; linfócitos 20–40=0, 12–19,9=1, <12=2,5. Total 0–17,5."
      thresholds := "Grupo A ≤5,5: probabilidade de sobrevida em 30 dias >70%; grupo B >5,5–11: 30–70%; grupo C >11: <30%. Os endpoints 5,5 e 11 permanecem nos grupos A e B, respectivamente."
      interpretation := "O PaP estratifica probabilidade populacional, não produz prazo individual. A predição clínica de sobrevida é componente subjetivo importante e deve refletir avaliação longitudinal de profissional que conhece a trajetória."
      limitations := "Validado principalmente em câncer avançado; não deve limitar tratamento/ressuscitação/acesso a cuidados isoladamente. A tabela original/reproduções usa cortes leucocitários 8,5 e 11×10⁹/L; materiais brasileiros podem usar faixas laboratoriais distintas. A tabela publicada não atribui pontos para leucócitos <4,8 ×10⁹/L ou linfócitos >40%. KPS ≥30 agrega categorias com peso zero."
      inputs := #[
        { label := "Dispneia", unit := "presente/ausente" },
        { label := "Anorexia", unit := "presente/ausente" },
        { label := "KPS", unit := "10–20% ou ≥30%" },
        { label := "Predição clínica de sobrevida", unit := ">12, 11–12, 9–10, 7–8, 5–6, 3–4 ou 1–2 semanas" },
        { label := "Leucócitos totais", unit := "×10⁹/L por faixas 4,8–8,5; >8,5–11; >11" },
        { label := "Linfócitos", unit := "% por faixas 20–40; 12–19,9; <12" }
      ]
      sources := #[
        { id := "pirovano1999"
          reference := .publicContext "Pirovano M, Maltoni M, Nanni O, et al. A new palliative prognostic score: a first step for the staging of terminally ill cancer patients. J Pain Symptom Manage. 1999;17:231–239. PMID: 10203875." (some "https://pubmed.ncbi.nlm.nih.gov/10203875/")
          role := "definition"
          supports := #["method", "population", "thresholds", "interpretation", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "Resumo original conferido: seis fatores (CPS, KPS, anorexia, dispneia, leucócitos e linfócitos) e grupos A ≤5,5 (>70% sobrevida em 30 dias), B 5,6–11 (30–70%) e C >11 (<30%)." },
        { id := "maltoni1999"
          reference := .evidence "reference-2" (some "Maltoni M, Nanni O, Pirovano M, et al. Successful validation of the Palliative Prognostic Score in terminally ill cancer patients. J Pain Symptom Manage. 1999;17:240–247. PMID: 10203876.") none
          role := "definition"
          supports := #["population", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Métodos e Tabela 1 conferidos. A validação inclui 451 pacientes, seis fatores e três grupos com sobrevida em 30 dias de 86,6%, 51,6% e 16,9%." },
        { id := "papTable"
          reference := .evidence "reference-5" (some "Scarpi E, Nanni O, Maltoni M. Development and Validation of the PaP Score Nomogram for Terminally Ill Cancer Patients. Cancers. 2022;14:2510. Tabela 1, escore original.") none
          role := "context"
          supports := #["inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabela de componentes conferida: dispneia 1; anorexia 1,5; KPS 10–20 =2,5; CPS >12/11–12/7–10/5–6/3–4/1–2 =0/2/2,5/4,5/6/8,5; leucócitos 4,8–8,5/>8,5–11/>11 =0/0,5/1,5; linfócitos 20–40/12–19,9/<12 =0/1/2,5." },
        { id := "naylor2010"
          reference := .publicContext "Naylor C, et al. Survival of women with cancer in palliative care: use of the PaP score in a population of Brazilian women. J Pain Symptom Manage. 2010;39:69–75. PMID: 20117695." (some "https://pubmed.ncbi.nlm.nih.gov/20117695/")
          role := "context"
          supports := #["population", "interpretation", "limitations"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "Validação brasileira externa conferida: medianas de sobrevida 142/39/9 dias nos grupos A/B/C e sobrevida em 30 dias 91,4%/57,1%/0% na coorte estudada." },
        { id := "incaPalliative2022"
          reference := .evidence "reference-4" (some "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro, 2022.") none
          role := "context"
          supports := #["population", "inputs", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Quadro 4, p. 41, reproduz os grupos PaP e usa leucócitos 4.600–10.200, >10.200–<15.000 e ≥15.000/mm³. O Quadro 11, p. 47, registra os componentes do PPI e os cortes estritos >4 e >6." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Os seis fatores, seus pesos e os grupos conferem com a Tabela 1 de Maltoni et al. e com a reprodução dos próprios autores em 2022. O INCA usa outra tabela leucocitária." }
      discrepancies := #[
        { claim := "Qualquer tabela brasileira PaP é intercambiável com os cortes leucocitários originais."
          observed := "Runtime usa 4,8–8,5 / >8,5–11 / >11 ×10⁹/L. Materiais brasileiros institucionais publicados usam faixas laboratoriais diferentes; misturar tabelas altera pontuação."
          sources := #["maltoni1999", "papTable", "incaPalliative2022"]
          nature := "Diferença de variante de faixa laboratorial, com potencial para reclassificação."
          humanDecision := "Definir protocolo institucional brasileiro antes de substituir a tabela original implementada." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := .obj #[("type", .str "number"), ("minimum", Value.ofNat 0),
    ("maximum", .num (pointsJson 35)), ("multipleOf", .num (pointsJson 1))]
  { id := calculatorId
    name := "Escore Prognóstico Paliativo (PaP)"
    category := "functional-palliative"
    description := "Calcula Palliative Prognostic Score para sobrevida em 30 dias em câncer avançado"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Pirovano M, et al. J Pain Symptom Manage. 1999;17(4):231-239. DOI: 10.1016/S0885-3924(98)00145-6.",
      "Maltoni M, et al. J Pain Symptom Manage. 1999;17(4):240-247. DOI: 10.1016/S0885-3924(98)00146-8.",
      "Naylor C, et al. J Pain Symptom Manage. 2010;39(1):69-75. DOI: 10.1016/j.jpainsymman.2009.05.020.",
      "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro: INCA, 2022. Quadro 4, p. 41.",
      "Scarpi E, et al. Development and Validation of the PaP Score Nomogram for Terminally Ill Cancer Patients. Cancers. 2022;14:2510. DOI: 10.3390/cancers14102510."
    ]
    inputSchemaJson := Schema.object #[("hasDyspnea", Schema.boolean), ("hasAnorexia", Schema.boolean),
      ("kpsBand", bandSchema kpsOptions), ("clinicalPredictionWeeks", bandSchema predictionOptions),
      ("wbcBand", bandSchema leukocyteOptions), ("lymphocytePercentBand", bandSchema lymphocyteOptions)]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("riskGroup", Schema.stringEnum (#[RiskGroup.a, .b, .c].map RiskGroup.code))] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Pap
