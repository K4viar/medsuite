module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.HarveyBradshaw

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "harvey-bradshaw-para-doenca-de-crohn"
def clinicalVersion := "1.1.0"

private def maxSafeInteger : Nat := 9007199254740991
private def stoolRange := NumberRange.fromNats 0 maxSafeInteger
private def wellbeingRange := NumberRange.fromNats 0 4
private def painRange := NumberRange.fromNats 0 3
private def massRange := NumberRange.fromNats 0 3

private def complicationFields : Vector (String × String) 8 := #v[
  ("hasArthralgia", "Artralgia"),
  ("hasUveitis", "Uveíte"),
  ("hasErythemaNodosum", "Eritema nodoso"),
  ("hasAphthousUlcers", "Úlceras aftosas"),
  ("hasPyodermaGangrenosum", "Pioderma gangrenoso"),
  ("hasAnalFissure", "Fissura anal"),
  ("hasNewFistula", "Nova fístula"),
  ("hasAbscess", "Abscesso")
]

structure Input where
  wellbeing : Nat
  pain : Nat
  stools : Nat
  mass : Nat
  complications : Vector Bool 8

private def readCount (range : NumberRange) (json : Value) (key : String) : Option Nat := do
  let number ← range.read json key
  return (← number.toInt?).toNat

def parseInput (json : Value) : Option Input := do
  let wellbeing ← readCount wellbeingRange json "wellBeingScore"
  let pain ← readCount painRange json "abdominalPainScore"
  let stools ← readCount stoolRange json "liquidStoolsPerDay"
  let mass ← readCount massRange json "abdominalMassScore"
  let complications ← complicationFields.mapM (fun (key, _) => json.getBool? key)
  return ⟨wellbeing, pain, stools, mass, complications⟩

def complicationCount (input : Input) : Nat := input.complications.count true

theorem complication_count_bounded (input : Input) : complicationCount input ≤ 8 :=
  Vector.count_le_size

theorem each_new_complication_adds_one (input : Input) (index : Nat) (inRange : index < 8)
    (absent : input.complications[index] = false) :
    complicationCount { input with complications := input.complications.set index true } =
      complicationCount input + 1 := by
  simp [complicationCount, Vector.count_set inRange, absent]

def clinicalScore (input : Input) : Nat :=
  input.wellbeing + input.pain + input.stools + input.mass + complicationCount input

theorem each_liquid_stool_adds_one (input : Input) :
    clinicalScore { input with stools := input.stools + 1 } = clinicalScore input + 1 := by
  simp [clinicalScore, complicationCount]
  omega

theorem clinical_score_bounds (input : Input) (wellbeing : input.wellbeing ≤ 4)
    (pain : input.pain ≤ 3) (mass : input.mass ≤ 3) :
    input.stools ≤ clinicalScore input ∧ clinicalScore input ≤ input.stools + 18 := by
  have complications := complication_count_bounded input
  unfold clinicalScore
  omega

def score (input : Input) : Nat :=
  let exact := clinicalScore input
  if exact ≤ maxSafeInteger then exact
  else
    (Float.ofNat input.wellbeing + Float.ofNat input.pain + Float.ofNat input.stools +
      Float.ofNat input.mass + Float.ofNat (complicationCount input)).toUInt64.toNat

theorem score_is_exact_within_safe_integer_range (input : Input)
    (bound : clinicalScore input ≤ 9007199254740991) : score input = clinicalScore input := by
  simp [score, maxSafeInteger, bound]

inductive Activity where
  | remission | mildModerate | moderateSevere
  deriving DecidableEq

def classify (points : Nat) : Activity :=
  if points ≤ 4 then .remission
  else if points ≤ 7 then .mildModerate
  else .moderateSevere

theorem activity_bands (points : Nat) :
    (classify points = .remission ↔ points ≤ 4) ∧
    (classify points = .mildModerate ↔ 5 ≤ points ∧ points ≤ 7) ∧
    (classify points = .moderateSevere ↔ 8 ≤ points) := by
  by_cases a : points ≤ 4 <;> by_cases b : points ≤ 7 <;> simp [classify, a, b] <;> omega

private def Activity.key : Activity → String
  | .remission => "remission"
  | .mildModerate => "mild-moderate"
  | .moderateSevere => "moderate-severe"

private def Activity.label : Activity → String
  | .remission => "remissão"
  | .mildModerate => "atividade leve a moderada"
  | .moderateSevere => "atividade moderada a grave"

private def Activity.severity : Activity → Severity
  | .remission => .none
  | .mildModerate => .low
  | .moderateSevere => .high

private def Activity.tone : Activity → Tone
  | .remission => .success
  | .mildModerate => .info
  | .moderateSevere => .warning

private def row (label : String) (points : Nat) : BreakdownItem :=
  { label, value := .num (JsonNum.ofNat points), points := some (JsonNum.ofNat points) }

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let count := complicationCount input
  let activity := classify points
  let complicationRows : Array BreakdownItem := (complicationFields.zip input.complications).toArray.map
    fun ((_, label), present) =>
      { label, value := .str (if present then "sim" else "não"), points := some (JsonNum.ofNat present.toNat) }
  { title := "Harvey-Bradshaw"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := activity.tone
    metrics := some #[
      { label := "Evacuações líquidas/dia", value := .num (JsonNum.ofNat input.stools) },
      { label := "Complicações", value := .num (JsonNum.ofNat count) }
    ]
    breakdown := some (#[
      row "Bem-estar geral" input.wellbeing,
      row "Dor abdominal" input.pain,
      row "Evacuações líquidas" input.stools,
      row "Massa abdominal" input.mass
    ] ++ complicationRows)
    interpretation := {
      severity := activity.severity
      summary := s!"Índice Harvey-Bradshaw {points}: {activity.label} da doença de Crohn."
      recommendationLevel := .consider
      recommendations := #[
        "Integre com sintomas objetivos, biomarcadores, endoscopia/imagem e plano de tratamento da doença de Crohn."
      ]
      warnings := #[
        { level := .info
          message := "O agrupamento NCEPOD deste resultado começa em 8 para atividade moderada a grave. O PCDT brasileiro usa >8 e considera outros achados clínicos." },
        { level := .caution
          message := "Febre alta, vômitos persistentes, obstrução, caquexia, irritação peritoneal ou abscesso intra-abdominal exigem avaliação imediata, independentemente do IHB." },
        { level := .info
          message := "O IHB usa apenas um dia, pode subestimar atividade e não confirma remissão livre de corticosteroide nem atividade inflamatória objetiva." }
      ] }
    extraFields := #[("score", Value.ofNat points), ("activity", .str activity.key),
      ("complicationCount", Value.ofNat count)] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "at_most_eight_complication_points",
      "one_point_per_new_complication_and_liquid_stool",
      "clinical_total_is_bounded_by_daily_stools_plus_eighteen",
      "exact_total_within_safe_integer_range",
      "activity_band_cutoffs_four_seven_and_eight"
    ]
    unverifiedScope := #[
      "The one-day symptom window and complication assessment rely on the caller. The score neither confirms steroid-free remission nor measures objective inflammation.",
      "The display combines 8–16 and above 16 into a single moderate-to-severe band. The 2026 Brazilian PCDT prints >8 in its moderate-to-severe severity description and treatment section.",
      "At counts near the transport integer limit, binary64 rounding beyond the exact representable integer range is checked empirically."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe domínios e complicações válidos para o índice Harvey-Bradshaw."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Harvey RF, Bradshaw JM. Lancet. 1980;1(8167):514. DOI: 10.1016/S0140-6736(80)92767-1"
      url := "https://doi.org/10.1016/S0140-6736(80)92767-1"
      version := "Ano(s) explicitado(s) na referência: 1980" },
    { id := "reference-2"
      citation := "Ministério da Saúde. PCDT da Doença de Crohn. Portaria Conjunta SAES/SCTIE nº 51/2026, quadro 1, seções 3.4 e 6.2. https://www.gov.br/saude/pt-br/assuntos/pcdt/d/pcdt-doenca-de-crohn.pdf/@@download/file"
      url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/d/pcdt-doenca-de-crohn.pdf/@@download/file"
      version := "Portaria Conjunta SAES/SCTIE nº 51, 18 de maio de 2026" },
    { id := "reference-3"
      citation := "Del Hoyo J, et al. J Med Internet Res. 2018;20(11):e11602. https://www.jmir.org/2018/11/e11602/"
      url := "https://www.jmir.org/2018/11/e11602/"
      version := "Ano(s) explicitado(s) na referência: 2018" },
    { id := "reference-4"
      citation := "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline on Diagnostics and Monitoring of IBD: Part 2. 2025. DOI: 10.1093/ecco-jcc/jjaf107"
      url := "https://doi.org/10.1093/ecco-jcc/jjaf107"
      version := "Ano(s) explicitado(s) na referência: 2025" },
    { id := "ncepod"
      citation := "NCEPOD. Making the Cut? Crohn’s Disease, Clinician questionnaire, HBI cutoff categories. 2023."
      url := "https://ncepod.org.uk/2023crohns/Crohn%27s%20Disease_%20Clinician%20questionnaire.pdf"
      version := "2023" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "IHB soma bem-estar 0–4, dor abdominal 0–3, uma unidade por evacuação líquida, massa abdominal 0–3 e um ponto por complicação assinalada."
      sources := #[{ sourceId := "reference-1", locator := "p. 514, Method, itens A–E e parágrafo sobre o dia anterior" }, { sourceId := "reference-2", locator := "Quadro 1, pp. 4–5 do arquivo PDF" }]
      declarations := #["MedCalc.Calculators.HarveyBradshaw.complicationCount", "MedCalc.Calculators.HarveyBradshaw.clinicalScore", "MedCalc.Calculators.HarveyBradshaw.score"]
      theorems := #["MedCalc.Calculators.HarveyBradshaw.complication_count_bounded", "MedCalc.Calculators.HarveyBradshaw.each_new_complication_adds_one", "MedCalc.Calculators.HarveyBradshaw.each_liquid_stool_adds_one"]
      support := .sourceVerified
      notes := "Conferidos os cinco componentes na transcrição da página 514 de Harvey e Bradshaw e no Quadro 1 do PCDT de maio de 2026. O original refere bem-estar, dor e evacuações ao dia anterior e soma um ponto por complicação. O quadro não fixa um teto clínico para as evacuações." },
    { id := "classification-2"
      kind := .classification
      statement := "As faixas de atividade do instrumento e a interpretação do PCDT são apresentadas com suas diferenças; atividade sintomática não determina isoladamente inflamação endoscópica ou tratamento."
      sources := #[{ sourceId := "reference-2", locator := "PCDT Doença de Crohn, Quadro 1 e seção 6.2: ≤4, 5–7 e >8" }, { sourceId := "ncepod", locator := "Crohn’s Disease, clinician questionnaire p. 3, HBI <5, 5–7, 8–16, >16" }]
      declarations := #["MedCalc.Calculators.HarveyBradshaw.classify", "MedCalc.Calculators.HarveyBradshaw.calculate"]
      theorems := #["MedCalc.Calculators.HarveyBradshaw.activity_bands"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: o formulário do NCEPOD inclui 8 na faixa moderada. O PCDT escreve >8 e não explicita o 8. O aplicativo reúne moderada e grave a partir de 8 e não usa o total como indicação terapêutica." }
  ]
  publicDocs := #[
    { toolId := some "harvey-bradshaw-para-doenca-de-crohn"
      method := "Índice Harvey-Bradshaw de um dia."
      population := "Doença de Crohn em acompanhamento clínico."
      variant := "O NCEPOD inclui 8 no grupo de atividade moderada. A apresentação reúne atividade moderada e grave. A seção 3.4 do PCDT brasileiro de 2026 deixa o valor 8 sem faixa explícita."
      calculation := "Soma bem-estar +dor +fezes líquidas +massa +um ponto por complicação."
      thresholds := "≤4 remissão; 5–7 leve a moderada; ≥8 moderada a grave."
      interpretation := "Complementa sintomas, biomarcadores, endoscopia e imagem."
      limitations := "Um dia pode subestimar atividade; sinais de obstrução, abscesso ou toxicidade têm prioridade."
      inputs := #[
        { label := "Bem-estar, dor e massa abdominal", unit := "0–4; 0–3; 0–3" },
        { label := "Evacuações líquidas", unit := "número por dia" },
        { label := "Oito complicações", unit := "sim/não", notes := some "Artralgia, uveíte, eritema nodoso, aftas, pioderma, fissura, nova fístula e abscesso" }
      ]
      sources := #[
        { id := "harvey1980"
          reference := .publicContext "Harvey RF, Bradshaw JM. Lancet. 1980;1:514." (some "https://www.academia.edu/34068968/Simple_Index_of_Crohns_Disease_Activity")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Transcrição da página 514, seção Method. Os cinco componentes, as oito complicações e o período de um dia conferem com o cálculo. As faixas de atividade têm referência própria." },
        { id := "pcdt-crohn2026"
          reference := .evidence "reference-2" (some "Ministério da Saúde. PCDT Doença de Crohn, anexo alterado em 19/08/2026.") none
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "PDF oficial atual conferido na seção 3.4 e Quadro 1: HBI ≤4 e 5–7; texto usa >8, deixando exatamente 8 não atribuído." },
        { id := "ecco2025"
          reference := .publicContext "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline, Part 2. 2025;19:jjaf107." (some "https://academic.oup.com/ecco-jcc/article/19/7/jjaf107/8220327")
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Tabelas 1–3 consultadas: limitações específicas de CDAI, HBI, Mayo e UCEIS." },
        { id := "ncepod-hbi"
          reference := .publicContext "NCEPOD. Making the Cut? Crohn’s Disease, Clinician Questionnaire. 2023." (some "https://ncepod.org.uk/2023crohns/Crohn%27s%20Disease_%20Clinician%20questionnaire.pdf#page=3")
          role := "definition"
          supports := #["thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "A página 3 separa <5, 5–7, 8–16 e >16. O aplicativo reúne moderada e grave." }
      ]
      correspondence :=
        { status := "divergence"
          summary := "As faixas coincidem com o agrupamento usado no NCEPOD a partir de 8. O PCDT brasileiro imprime >8 e descreve outras características clínicas da doença grave." }
      discrepancies := #[
        { claim := "A faixa ≥8 coincide integralmente com o texto atual do PCDT."
          observed := "Código usa ≥8; PCDT de agosto de 2026 imprime >8 e deixa a igualdade em 8 sem faixa."
          sources := #["pcdt-crohn2026"]
          nature := "Inconsistência de fronteira/versão documental na fonte atual."
          humanDecision := "O resultado inclui 8 na faixa de atividade moderada a grave conforme o NCEPOD. O PCDT exige avaliação de outros sinais para caracterizar a doença grave." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  let nonnegativeInteger := Value.obj #[("type", .str "integer"), ("minimum", Value.ofNat 0)]
  { id := calculatorId
    name := "Índice Harvey-Bradshaw para Doença de Crohn"
    category := "gastro-hepatology"
    description := "Calcula índice Harvey-Bradshaw de atividade clínica na doença de Crohn"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Harvey RF, Bradshaw JM. Lancet. 1980;1(8167):514. DOI: 10.1016/S0140-6736(80)92767-1",
      "Ministério da Saúde. PCDT da Doença de Crohn. Portaria Conjunta SAES/SCTIE nº 51/2026, quadro 1, seções 3.4 e 6.2. https://www.gov.br/saude/pt-br/assuntos/pcdt/d/pcdt-doenca-de-crohn.pdf/@@download/file",
      "Del Hoyo J, et al. J Med Internet Res. 2018;20(11):e11602. https://www.jmir.org/2018/11/e11602/",
      "Yanai H, et al. ECCO-ESGAR-ESP-IBUS Guideline on Diagnostics and Monitoring of IBD: Part 2. 2025. DOI: 10.1093/ecco-jcc/jjaf107",
      "NCEPOD. Making the Cut? Crohn’s Disease, Clinician questionnaire, HBI cutoff categories. 2023."
    ]
    inputSchemaJson := Schema.object (#[
      ("wellBeingScore", wellbeingRange.schema true),
      ("abdominalPainScore", painRange.schema true),
      ("liquidStoolsPerDay", stoolRange.schema true),
      ("abdominalMassScore", massRange.schema true)
    ] ++ complicationFields.toArray.map (fun (key, _) => (key, Schema.boolean)))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", nonnegativeInteger),
      ("activity", Schema.stringEnum (#[Activity.remission, .mildModerate, .moderateSevere].map Activity.key)),
      ("complicationCount", (NumberRange.fromNats 0 8).schema true)
    ] nonnegativeInteger
    evaluate := evaluateJson }

end MedCalc.Calculators.HarveyBradshaw
