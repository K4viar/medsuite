module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Capurro

open MedCalc.Json MedCalc.Types

structure Observation (maximum : Nat) where
  code : String
  description : String
  points : Nat
  bounded : points ≤ maximum

def Observation.label (observation : Observation maximum) : String :=
  s!"{observation.points} - {observation.description}"

structure Sign (maximum : Nat) where
  key : String
  label : String
  observations : Array (Observation maximum)

def Sign.parse (sign : Sign maximum) (input : Value) : Option (Observation maximum) := do
  let code ← input.getStr? sign.key
  sign.observations.find? (·.code == code)

def Sign.breakdown (sign : Sign maximum) (observation : Observation maximum) : BreakdownItem :=
  { label := sign.label, value := .str observation.label, points := some (JsonNum.ofNat observation.points) }

def Sign.schema (sign : Sign maximum) : String × Value :=
  (sign.key, .obj #[
    ("type", .str "string"),
    ("title", .str sign.label),
    ("oneOf", .arr (sign.observations.map fun observation =>
      .obj #[("const", .str observation.code), ("title", .str observation.label)]))
  ])

def nipple : Sign 15 := ⟨"nipple", "Formação do mamilo", #[
  ⟨"barely-visible", "pouco visível, sem aréola", 0, by decide⟩,
  ⟨"visible-flat-small", "nítido, aréola lisa < 0,75 cm", 5, by decide⟩,
  ⟨"flat-large-areola", "aréola pontiaguda > 0,75 cm, borda plana", 10, by decide⟩,
  ⟨"raised-large-areola", "aréola pontiaguda > 0,75 cm, borda elevada", 15, by decide⟩
]⟩

def skin : Sign 20 := ⟨"skin", "Textura da pele", #[
  ⟨"gelatinous", "fina, gelatinosa", 0, by decide⟩,
  ⟨"thin-smooth", "fina e lisa", 5, by decide⟩,
  ⟨"smooth-peeling", "algo mais grossa, discreta descamação superficial", 10, by decide⟩,
  ⟨"thick-superficial-cracks", "grossa, sulcos superficiais/descamação", 15, by decide⟩,
  ⟨"parchment-deep-cracks", "espessa, pergaminhada, sulcos profundos", 20, by decide⟩
]⟩

def ear : Sign 24 := ⟨"ear", "Forma da orelha", #[
  ⟨"flat", "pavilhão achatado, sem encurvamento", 0, by decide⟩,
  ⟨"partial-upper-curvature", "borda superior parcialmente encurvada", 8, by decide⟩,
  ⟨"upper-curved", "pavilhão encurvado em toda a borda superior", 16, by decide⟩,
  ⟨"fully-curved", "pavilhão espesso, encurvado por completo", 24, by decide⟩
]⟩

def breast : Sign 15 := ⟨"breast", "Glândula mamária", #[
  ⟨"not-palpable", "tecido mamário não palpável", 0, by decide⟩,
  ⟨"less-than-5-mm", "diâmetro < 5 mm", 5, by decide⟩,
  ⟨"5-to-10-mm", "diâmetro entre 5 e 10 mm", 10, by decide⟩,
  ⟨"greater-than-10-mm", "diâmetro > 10 mm", 15, by decide⟩
]⟩

def plantar : Sign 20 := ⟨"plantar", "Pregas plantares", #[
  ⟨"absent", "pregas plantares ausentes", 0, by decide⟩,
  ⟨"poor-anterior-half", "marcas mal definidas na metade anterior", 5, by decide⟩,
  ⟨"defined-anterior-third", "marcas na metade anterior e sulcos no terço anterior", 10, by decide⟩,
  ⟨"grooves-anterior-half", "sulcos na metade anterior", 15, by decide⟩,
  ⟨"grooves-more-than-half", "sulcos em mais da metade anterior", 20, by decide⟩
]⟩

structure CommonSigns where
  skinFinding : Observation 20
  earFinding : Observation 24
  breastFinding : Observation 15
  plantarFinding : Observation 20

def CommonSigns.parse (input : Value) : Option CommonSigns := do
  let skinFinding ← skin.parse input
  let earFinding ← ear.parse input
  let breastFinding ← breast.parse input
  let plantarFinding ← plantar.parse input
  return { skinFinding, earFinding, breastFinding, plantarFinding }

def CommonSigns.score (signs : CommonSigns) : Nat :=
  signs.skinFinding.points + signs.earFinding.points + signs.breastFinding.points + signs.plantarFinding.points

theorem common_score_is_sum (signs : CommonSigns) :
    signs.score = signs.skinFinding.points + signs.earFinding.points +
      signs.breastFinding.points + signs.plantarFinding.points := by
  rfl

def CommonSigns.breakdown (signs : CommonSigns) : Array BreakdownItem := #[
  skin.breakdown signs.skinFinding, ear.breakdown signs.earFinding,
  breast.breakdown signs.breastFinding, plantar.breakdown signs.plantarFinding
]

def commonSignSchemas : Array (String × Value) :=
  #[skin.schema, ear.schema, breast.schema, plantar.schema]

theorem common_score_at_most_seventy_nine (signs : CommonSigns) : signs.score ≤ 79 := by
  have skinBound := signs.skinFinding.bounded
  have earBound := signs.earFinding.bounded
  have breastBound := signs.breastFinding.bounded
  have plantarBound := signs.plantarFinding.bounded
  unfold CommonSigns.score
  omega

def completedWeeks (days : Nat) : Nat := days / 7
def remainingDays (days : Nat) : Nat := days % 7
def decimalWeeksTenths (days : Nat) : Nat := (10 * days + 3) / 7

theorem week_day_decomposition (days : Nat) :
    completedWeeks days * 7 + remainingDays days = days ∧ remainingDays days < 7 := by
  have division := Nat.mod_add_div days 7
  have remainder := Nat.mod_lt days (by decide : 0 < 7)
  unfold completedWeeks remainingDays
  omega

theorem decimal_weeks_rounded_to_nearest_tenth (days : Nat) :
    7 * decimalWeeksTenths days ≤ 10 * days + 3 ∧
      10 * days ≤ 7 * decimalWeeksTenths days + 3 := by
  have division := Nat.mod_add_div (10 * days + 3) 7
  have remainder := Nat.mod_lt (10 * days + 3) (by decide : 0 < 7)
  unfold decimalWeeksTenths
  omega

inductive Maturity where
  | preterm | term | postterm
  deriving DecidableEq

def Maturity.key : Maturity → String
  | .preterm => "preterm"
  | .term => "term"
  | .postterm => "postterm"

def Maturity.label : Maturity → String
  | .preterm => "pré-termo"
  | .term => "termo"
  | .postterm => "pós-termo"

def Maturity.tone : Maturity → Tone
  | .preterm => .warning
  | .term => .success
  | .postterm => .info

def classify (days : Nat) : Maturity :=
  if days < 37 * 7 then .preterm else if 42 * 7 ≤ days then .postterm else .term

theorem icd11_maturity_boundaries (days : Nat) :
    (classify days = .preterm ↔ days < 259) ∧
    (classify days = .term ↔ 259 ≤ days ∧ days < 294) ∧
    (classify days = .postterm ↔ 294 ≤ days) := by
  by_cases preterm : days < 259 <;> by_cases postterm : 294 ≤ days <;>
    simp [classify, preterm, postterm] <;> omega

theorem missing_observation_is_not_zero (sign : Sign maximum) (input : Value)
    (absent : input.getStr? sign.key = none) : sign.parse input = none := by
  simp [Sign.parse, absent]

def buildResult (title : String) (points days : Nat) (breakdown : Array BreakdownItem)
    (recommendation : String) (warnings : Array ClinicalWarning) : SimpleClinicalResult :=
  let weeks := completedWeeks days
  let extraDays := remainingDays days
  let age := s!"{weeks}+{extraDays}"
  let decimal := JsonNum.ofScaled (Int.ofNat (decimalWeeksTenths days)) 1
  let maturity := classify days
  { title
    value := .str age
    unit := some "semanas+dias"
    tone := maturity.tone
    metrics := some #[
      { label := "Pontuação", value := .num (JsonNum.ofNat points), unit := some "pontos" },
      { label := "Idade em dias", value := .num (JsonNum.ofNat days), unit := some "dias" },
      { label := "Idade decimal", value := .num decimal, unit := some "semanas" }
    ]
    breakdown := some breakdown
    interpretation :=
      { severity := if maturity = .term then .low else .moderate
        summary := s!"{title} {points} pontos: idade gestacional estimada {age} semanas ({maturity.label})."
        recommendationLevel := .notApplicable
        recommendations := #[recommendation]
        warnings }
    extraFields := #[
      ("score", Value.ofNat points), ("gestationalAgeDays", Value.ofNat days),
      ("completedWeeks", Value.ofNat weeks), ("remainingDays", Value.ofNat extraDays),
      ("decimalWeeks", .num decimal), ("maturityBand", .str maturity.key)
    ] }

private def integerRange (minimum maximum : Nat) : Value :=
  .obj #[("type", .str "integer"), ("minimum", Value.ofNat minimum), ("maximum", Value.ofNat maximum)]

def resultSchema (maximumScore baseDays : Nat) : Value :=
  SimpleClinicalResult.schema #[
    ("score", integerRange 0 maximumScore),
    ("gestationalAgeDays", integerRange baseDays (baseDays + maximumScore)),
    ("completedWeeks", integerRange (completedWeeks baseDays) (completedWeeks (baseDays + maximumScore))),
    ("remainingDays", integerRange 0 6),
    ("decimalWeeks", Schema.number),
    ("maturityBand", Schema.stringEnum (#[Maturity.preterm, .term, .postterm].map Maturity.key))
  ] (valueSchema := Schema.string)

def inputSchema (fields : Array (String × Value)) (description : String) : Value :=
  match Schema.object fields with
  | .obj keys => .obj (keys.push ("description", .str description))
  | value => value

def sharedProvenProperties : Array String := #[
  "four_common_physical_signs_score_at_most_seventy_nine",
  "exact_days_to_completed_weeks_and_remainder",
  "decimal_weeks_nearest_tenth_with_integer_arithmetic",
  "icd11_maturity_bands_at_37_and_42_completed_weeks",
  "missing_sign_is_not_imputed"
]

end MedCalc.Calculators.Capurro

namespace MedCalc.Calculators.CapurroSomatic

open MedCalc.Json MedCalc.Types MedCalc.Calculators.Capurro

def calculatorId := "idade-gestacional-por-capurro-somatico"
def clinicalVersion := "1.2.0"
def baseDays : Nat := 204
def maximumScore : Nat := 94

structure Input where
  nippleFinding : Observation 15
  common : CommonSigns

def parseInput (input : Value) : Option Input := do
  let nippleFinding ← nipple.parse input
  let common ← CommonSigns.parse input
  return { nippleFinding, common }

def score (input : Input) : Nat :=
  input.nippleFinding.points + input.common.score

def gestationalAgeDays (input : Input) : Nat :=
  baseDays + score input

def calculate (input : Input) : SimpleClinicalResult :=
  buildResult "Capurro somático" (score input) (gestationalAgeDays input)
    (#[nipple.breakdown input.nippleFinding] ++ input.common.breakdown)
    "Compare com DUM, ultrassom precoce e dados obstétricos; use o exame neonatal como estimativa quando a datação pré-natal é incerta."
    #[
      { level := .caution
        message := "O método é descrito para recém-nascidos de aproximadamente 29 semanas ou mais e deve ser aplicado após exame neonatal padronizado." },
      { level := .info
        message := s!"A fórmula somática produz de {baseDays} a {baseDays + maximumScore} dias. O erro padrão da estimativa no estudo original foi de 9,2 dias." },
      { level := .info
        message := "No guia brasileiro do Ministério da Saúde, o Capurro somático é usado quando a DUM não é conhecida; datação obstétrica confiável e ultrassom precoce continuam prioritários." }
    ]

theorem ministry_chart_11_points :
    nipple.observations.toList.map Observation.points = [0, 5, 10, 15] ∧
    skin.observations.toList.map Observation.points = [0, 5, 10, 15, 20] ∧
    ear.observations.toList.map Observation.points = [0, 8, 16, 24] ∧
    breast.observations.toList.map Observation.points = [0, 5, 10, 15] ∧
    plantar.observations.toList.map Observation.points = [0, 5, 10, 15, 20] := by
  simp [nipple, skin, ear, breast, plantar]

theorem ministry_chart_11_formula (input : Input) :
    gestationalAgeDays input = 204 + input.nippleFinding.points + input.common.skinFinding.points +
      input.common.earFinding.points + input.common.breastFinding.points + input.common.plantarFinding.points := by
  simp [gestationalAgeDays, baseDays, score, CommonSigns.score, Nat.add_assoc]

theorem somatic_age_interval (input : Input) :
    204 ≤ gestationalAgeDays input ∧ gestationalAgeDays input ≤ 298 := by
  have commonBound := common_score_at_most_seventy_nine input.common
  have nippleBound := input.nippleFinding.bounded
  unfold gestationalAgeDays baseDays score
  omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "health_ministry_chart_11_point_tables",
      "health_ministry_formula_five_physical_signs_plus_204_days",
      "somatic_output_in_204_to_298_days"
    ] ++ sharedProvenProperties
    unverifiedScope := #[
      "O Quadro 11 não atribui categoria ao diâmetro areolar exatamente igual a 7,5 mm. A seleção deve considerar os achados do exame descritos pelo manual.",
      "O estudo de 1978 estima erro padrão de 9,2 dias. As provas cobrem a tabela e os limites aritméticos. A validade do exame realizado à beira do leito depende do observador e da população."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe achados somáticos válidos do Capurro."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Capurro H, et al. J Pediatr. 1978;93(1):120–122. https://pubmed.ncbi.nlm.nih.gov/650322/"
        url := "https://doi.org/10.1016/S0022-3476(78)80621-0"
        version := "1978" },
      { id := "reference-2"
        citation := "Ministério da Saúde. Atenção à saúde do recém-nascido, volume I, Quadro 11. https://bvsms.saude.gov.br/bvs/publicacoes/atencao_saude_recem_nascido_v1.pdf"
        url := "https://bvsms.saude.gov.br/bvs/publicacoes/atencao_saude_recem_nascido_v1.pdf"
        version := "2ª edição atualizada, 2014" },
      { id := "reference-3"
        citation := "Instituto Nacional de Salud Pública, México. Manual de Llenado del Certificado de Nacimiento, método somático. https://riisp.insp.mx/nada/files_nesstar/SINAC_Nacimientos/Referencias/Formato_de_Captacion/CN_ManualLlenado2015.pdf"
        url := "https://riisp.insp.mx/nada/files_nesstar/SINAC_Nacimientos/Referencias/Formato_de_Captacion/CN_ManualLlenado2015.pdf"
        version := "Subsistema de Información sobre Nacimientos, 2015" },
      { id := "reference-4"
        citation := "WHO, ICD-11 Reference Guide, section 2.25.4.3. https://icdcdn.who.int/icd11referenceguide/en-2025-01/refguide.pdf"
        url := "https://icdcdn.who.int/icd11referenceguide/en-2025-01/refguide.pdf"
        version := "ICD-11 Reference Guide, janeiro de 2025" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: docs/clinical-references/medcalc/references/idade-gestacional-por-capurro-somatico.md. Interpretação documentada; não é a publicação científica original."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/idade-gestacional-por-capurro-somatico.md", sha256 := "96a70c6eb57ee7faa79ee1ab9f36afb04d48b82724c0381cefa0ed6b71af370e" } }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Capurro somático soma cinco sinais físicos; idade em dias = 204 + pontos, com total máximo de 94 e saída em semanas completas e dias restantes."
        sources := #[{ sourceId := "reference-1", locator := "p. 122, Results of the simplification, método A" }, { sourceId := "reference-2", locator := "p. 172, Quadro 11, cinco sinais e cálculo" }, { sourceId := "reference-3", locator := "p. 81, cinco sinais físicos e constante 204" }]
        declarations := #["MedCalc.Calculators.CapurroSomatic.baseDays", "MedCalc.Calculators.CapurroSomatic.maximumScore", "MedCalc.Calculators.CapurroSomatic.score", "MedCalc.Calculators.CapurroSomatic.gestationalAgeDays"]
        theorems := #["MedCalc.Calculators.CapurroSomatic.ministry_chart_11_points", "MedCalc.Calculators.CapurroSomatic.ministry_chart_11_formula", "MedCalc.Calculators.CapurroSomatic.somatic_age_interval", "MedCalc.Calculators.Capurro.week_day_decomposition"]
        support := .sourceVerified
        notes := "Conferidos os cinco conjuntos de opções e a constante 204 no Quadro 11. O total máximo de 94 resulta da soma dos máximos da tabela. O estudo de 1978, p. 122, confirma a constante e o método físico." },
      { id := "domain-1"
        kind := .domain
        statement := "O Ministério da Saúde indica o exame somático quando a DUM é desconhecida, em especial a partir de 29 semanas. No estudo original, o erro padrão da estimativa foi de 9,2 dias."
        sources := #[{ sourceId := "reference-1", locator := "p. 122, método A, erro padrão da estimativa" }, { sourceId := "reference-2", locator := "p. 172, indicação do método somático antes do Quadro 11" }, { sourceId := "reference-3", locator := "p. 81, margem de erro do método de cinco sinais físicos" }]
        declarations := #["MedCalc.Calculators.CapurroSomatic.parseInput", "MedCalc.Calculators.CapurroSomatic.calculate"]
        theorems := #["MedCalc.Calculators.Capurro.missing_observation_is_not_zero", "MedCalc.Calculators.Capurro.decimal_weeks_rounded_to_nearest_tenth"]
        support := .sourceVerified
        notes := "População e indicação conferidas no manual brasileiro. O erro do estudo original descreve a amostra e não fornece um intervalo individual de confiança." },
      { id := "classification-1"
        kind := .classification
        statement := "Idade abaixo de 259 dias classifica como pré-termo, de 259 a 293 como termo e a partir de 294 como pós-termo."
        sources := #[{ sourceId := "reference-4", locator := "ICD-11 Reference Guide, § 2.25.4.3, Preterm, Term e Post-term" }]
        declarations := #["MedCalc.Calculators.Capurro.classify"]
        theorems := #["MedCalc.Calculators.Capurro.icd11_maturity_boundaries"]
        support := .sourceVerified
        notes := "A OMS especifica os dois limites em dias e semanas completas. A classificação utiliza a idade estimada e herda a incerteza do exame." },
      { id := "presentation-1"
        kind := .domain
        statement := "Todos os sinais exigem resposta. A interface apresenta semanas completas, dias de resto e semanas decimais arredondadas ao décimo."
        sources := #[{ sourceId := "documentation-1", locator := "Sources and formulas, apresentação do resultado e sinais obrigatórios" }]
        declarations := #["MedCalc.Calculators.Capurro.Sign.parse", "MedCalc.Calculators.Capurro.decimalWeeksTenths"]
        theorems := #["MedCalc.Calculators.Capurro.missing_observation_is_not_zero", "MedCalc.Calculators.Capurro.week_day_decomposition", "MedCalc.Calculators.Capurro.decimal_weeks_rounded_to_nearest_tenth"]
        support := .projectDecision
        notes := "A ausência de um sinal não equivale a uma pontuação zero. A apresentação decimal não acrescenta precisão clínica." }
    ]
    publicDocs := #[
      { toolId := some "idade-gestacional-por-capurro-somatico"
        method := "Estimativa pós-natal de maturidade por cinco sinais físicos."
        population := "RN, em geral a partir de cerca de 29 semanas; comparar com datação obstétrica disponível."
        variant := "Capurro somático, constante 204; não somatoneurológico."
        calculation := "Dias=204+soma dos pontos; semanas completas=floor(dias/7), dias restantes=módulo 7. Pontuação 0–94 resulta em 204–298 dias."
        thresholds := "Classificação pelo valor em dias: <37 semanas pré-termo;37–<42 termo;≥42 pós-termo."
        interpretation := "É estimativa, não datação exata. O runtime informa erro padrão histórico de cerca de ±9,2 dias."
        limitations := "Edema, doença, restrição de crescimento, anomalia e variabilidade do observador afetam sinais. Faixa matemática não prova adequação a todos os RN nela."
        inputs := #[
          { label := "Orelha, glândula mamária, aréola, pele, pregas plantares", unit := "categoria observada de cada sinal" }
        ]
        sources := #[
          { id := "ms-newborn"
            reference := .evidence "reference-2" (some "Ministério da Saúde. Atenção à saúde do recém-nascido: guia para profissionais. Vol. I.") none
            role := "definition"
            supports := #["method", "population", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PDF oficial conferido; quadro 11 traz cinco sinais do Capurro somático e constante 204. Não é fonte de validação da variante neurológica." },
          { id := "capurro1978"
            reference := .evidence "reference-1" (some "Capurro H, et al. A simplified method for diagnosis of gestational age in the newborn infant. J Pediatr. 1978;93:120–122. DOI: 10.1016/S0022-3476(78)80621-0.") (some "https://www.scribd.com/document/246301150/Gestational-Age")
            role := "definition"
            supports := #["variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Reprodução digital da p. 122, Results of the simplification. Foram conferidas as constantes de 204 e 200 dias e os erros-padrão de 9,2 e 8,4 dias para as variantes somática e combinada, respectivamente." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Cinco sinais e constante conferidos no Quadro 11 do Ministério da Saúde. O artigo de Capurro, p. 122, informa erro-padrão de 9,2 dias para o método somático." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Idade gestacional por Capurro somático"
    category := "neonatal-pediatrics"
    description := "Estimativa neonatal de idade gestacional pelo método de Capurro somático"
    clinicalVersion := clinicalVersion
    verification
    references := #[
      "Capurro H, et al. J Pediatr. 1978;93(1):120–122. https://pubmed.ncbi.nlm.nih.gov/650322/",
      "Ministério da Saúde. Atenção à saúde do recém-nascido, volume I, Quadro 11. https://bvsms.saude.gov.br/bvs/publicacoes/atencao_saude_recem_nascido_v1.pdf",
      "Instituto Nacional de Salud Pública, México. Manual de Llenado del Certificado de Nacimiento, método somático. https://riisp.insp.mx/nada/files_nesstar/SINAC_Nacimientos/Referencias/Formato_de_Captacion/CN_ManualLlenado2015.pdf",
      "WHO, ICD-11 Reference Guide, section 2.25.4.3. https://icdcdn.who.int/icd11referenceguide/en-2025-01/refguide.pdf"
    ]
    inputSchemaJson := inputSchema (#[nipple.schema] ++ commonSignSchemas)
      s!"Somatório dos cinco sinais somáticos com constante de {baseDays} dias."
    resultSchemaJson := resultSchema maximumScore baseDays
    evaluate := evaluateJson }

end MedCalc.Calculators.CapurroSomatic
