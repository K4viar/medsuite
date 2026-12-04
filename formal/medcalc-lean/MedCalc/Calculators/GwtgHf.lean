module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.GwtgHf

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "risco-de-mortalidade-na-ic-gwtg"
def clinicalVersion := "1.2.0"

private def ageRange := NumberRange.fromNats 18 120
private def systolicRange := NumberRange.fromNats 40 260
private def bunRange := NumberRange.fromNats 0 250
private def pulseRange := NumberRange.fromNats 20 260
private def sodiumRange := NumberRange.fromNats 110 180

structure Input where
  age : Nat
  systolic : JsonNum
  bun : JsonNum
  pulse : JsonNum
  sodium : JsonNum
  hasCopd : Bool
  isBlackRace : Bool

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let systolic ← systolicRange.read json "systolicBpMmHg"
  let bun ← bunRange.read json "bloodUreaNitrogenMgDl"
  let pulse ← pulseRange.read json "heartRateBpm"
  let sodium ← sodiumRange.read json "sodiumMEqL"
  let copd ← json.getBool? "hasCopd"
  let blackRace ← json.getBool? "isBlackRace"
  return ⟨age.toNat, systolic, bun, pulse, sodium, copd, blackRace⟩

private def ageTable : Vector Nat 12 := #v[0, 0, 3, 5, 8, 11, 14, 16, 19, 22, 25, 27]

def agePoints (age : Nat) : Nat :=
  ageTable.get ⟨min (age / 10) 11, Nat.lt_succ_of_le (Nat.min_le_right _ _)⟩

theorem poster_age_variants_are_preserved :
    (∀ age : Fin 10, agePoints (30 + age.val) = 5) ∧
    (∀ age : Fin 10, agePoints (70 + age.val) = 16) ∧
    (∀ age : Fin 11, agePoints (110 + age.val) = 27) := by
  decide

private def pointsBelow (value : ExactRat) (otherwise : Nat) : List (Nat × Nat) → Nat
  | [] => otherwise
  | (cutoff, points) :: rest =>
    if value.lt (ExactRat.ofNat cutoff) then points else pointsBelow value otherwise rest

private theorem pointsBelow_bound (value : ExactRat) (otherwise bound : Nat)
    (endBound : otherwise ≤ bound) (table : List (Nat × Nat))
    (rowsBound : ∀ row ∈ table, row.2 ≤ bound) :
    pointsBelow value otherwise table ≤ bound := by
  induction table with
  | nil => exact endBound
  | cons row tail ih =>
    rcases row with ⟨cutoff, points⟩
    by_cases h : value.lt (ExactRat.ofNat cutoff)
    · simpa [pointsBelow, h] using rowsBound (cutoff, points) (by simp)
    · simpa [pointsBelow, h] using ih (fun row inTail => rowsBound row (by simp [inTail]))

private def systolicTable : List (Nat × Nat) := [
  (60, 28), (70, 26), (80, 24), (90, 23), (100, 21), (110, 19), (120, 17), (130, 15),
  (140, 13), (150, 11), (160, 9), (170, 8), (180, 6), (190, 4), (200, 2)
]

private def bunTable : List (Nat × Nat) := [
  (10, 0), (20, 2), (30, 4), (40, 6), (50, 8), (60, 9), (70, 11), (80, 13),
  (90, 15), (100, 17), (110, 19), (120, 21), (130, 23), (140, 25), (150, 27)
]

private def pulseTable : List (Nat × Nat) :=
  [(80, 0), (85, 1), (90, 3), (95, 4), (100, 5), (105, 6)]

def systolicPoints (value : JsonNum) : Nat := pointsBelow (ExactRat.ofJsonNum value) 0 systolicTable
def bunPoints (value : JsonNum) : Nat := pointsBelow (ExactRat.ofJsonNum value) 28 bunTable
def pulsePoints (value : JsonNum) : Nat := pointsBelow (ExactRat.ofJsonNum value) 8 pulseTable

def sodiumPoints (value : JsonNum) : Nat :=
  let exact := ExactRat.ofJsonNum value
  if exact.le (ExactRat.ofNat 130) then 4
  else pointsBelow exact 0 [(134, 3), (137, 2), (139, 1)]

theorem sodium_four_points_iff (value : JsonNum) :
    sodiumPoints value = 4 ↔ (ExactRat.ofJsonNum value).leProp (ExactRat.ofNat 130) := by
  by_cases low : (ExactRat.ofJsonNum value).le (ExactRat.ofNat 130) = true
  · simp [sodiumPoints, low, ← ExactRat.le_iff_leProp]
  · have upper := pointsBelow_bound (ExactRat.ofJsonNum value) 0 3 (by decide)
      [(134, 3), (137, 2), (139, 1)] (by decide)
    simp [sodiumPoints, low, ← ExactRat.le_iff_leProp]
    omega

def copdPoints (hasCopd : Bool) : Nat := if hasCopd then 2 else 0
def racePoints (isBlackRace : Bool) : Nat := if isBlackRace then 0 else 3

def score (input : Input) : Nat :=
  agePoints input.age + systolicPoints input.systolic + bunPoints input.bun +
  pulsePoints input.pulse + sodiumPoints input.sodium + copdPoints input.hasCopd + racePoints input.isBlackRace

theorem score_le_hundred (input : Input) : score input ≤ 100 := by
  have age : agePoints input.age ≤ 27 := by
    exact (show ∀ i : Fin 12, ageTable.get i ≤ 27 by decide) _
  have systolic : systolicPoints input.systolic ≤ 28 :=
    pointsBelow_bound _ _ _ (by decide) _ (by decide)
  have bun : bunPoints input.bun ≤ 28 :=
    pointsBelow_bound _ _ _ (by decide) _ (by decide)
  have pulse : pulsePoints input.pulse ≤ 8 :=
    pointsBelow_bound _ _ _ (by decide) _ (by decide)
  have sodium : sodiumPoints input.sodium ≤ 4 := by
    simp only [sodiumPoints]
    split
    · decide
    · exact pointsBelow_bound _ _ _ (by decide) _ (by decide)
  have copd : copdPoints input.hasCopd ≤ 2 := by cases input.hasCopd <;> decide
  have race : racePoints input.isBlackRace ≤ 3 := by cases input.isBlackRace <;> decide
  unfold score
  omega

structure Risk where
  text : String
  severity : Severity
  tone : Tone

private def mortalityBands : Vector Risk 9 := #v[
  ⟨"<1%", .low, .info⟩,
  ⟨"1-5%", .moderate, .info⟩,
  ⟨">5-10%", .high, .warning⟩,
  ⟨">10-15%", .high, .warning⟩,
  ⟨">15-20%", .critical, .danger⟩,
  ⟨">20-30%", .critical, .danger⟩,
  ⟨">30-40%", .critical, .danger⟩,
  ⟨">40-50%", .critical, .danger⟩,
  ⟨">50%", .critical, .danger⟩
]

private def mortalityCutoffs : List Nat := [33, 50, 57, 61, 65, 70, 74, 78]

private def cutoffsPassed (points : Nat) : List Nat → Nat
  | [] => 0
  | cutoff :: rest => (if cutoff < points then 1 else 0) + cutoffsPassed points rest

private theorem cutoffsPassed_le_length (points : Nat) (cutoffs : List Nat) :
    cutoffsPassed points cutoffs ≤ cutoffs.length := by
  induction cutoffs with
  | nil => simp [cutoffsPassed]
  | cons cutoff rest ih =>
    by_cases h : cutoff < points <;> simp [cutoffsPassed, h] <;> omega

def mortalityBandIndex (points : Nat) : Fin 9 :=
  ⟨cutoffsPassed points mortalityCutoffs, Nat.lt_succ_of_le (cutoffsPassed_le_length points mortalityCutoffs)⟩

theorem mortality_band_never_decreases (a b : Nat) (h : a ≤ b) :
    mortalityBandIndex a ≤ mortalityBandIndex b := by
  change cutoffsPassed a mortalityCutoffs ≤ cutoffsPassed b mortalityCutoffs
  generalize mortalityCutoffs = cutoffs
  induction cutoffs with
  | nil => simp [cutoffsPassed]
  | cons cutoff rest ih =>
    by_cases ha : cutoff < a
    · have hb : cutoff < b := by omega
      simpa [cutoffsPassed, ha, hb] using ih
    · by_cases hb : cutoff < b <;> simp [cutoffsPassed, ha, hb] <;> omega

theorem mortality_extremes (points : Nat) :
    (mortalityBandIndex points = 0 ↔ points ≤ 33) ∧
    (mortalityBandIndex points = 8 ↔ 79 ≤ points) := by
  have at33 : mortalityBandIndex 33 = 0 := by decide
  have at34 : mortalityBandIndex 34 = 1 := by decide
  have at78 : mortalityBandIndex 78 = 7 := by decide
  have at79 : mortalityBandIndex 79 = 8 := by decide
  constructor <;> constructor
  · intro band
    by_cases bound : points ≤ 33
    · exact bound
    · have h := mortality_band_never_decreases 34 points (by omega)
      simp [band, at34, Fin.le_def] at h
  · intro bound
    have h := mortality_band_never_decreases points 33 bound
    rw [at33] at h
    apply Fin.ext
    simp [Fin.le_def] at h
    simpa using h
  · intro band
    by_cases bound : 79 ≤ points
    · exact bound
    · have h := mortality_band_never_decreases points 78 (by omega)
      simp [band, at78, Fin.le_def] at h
      omega
  · intro bound
    have h := mortality_band_never_decreases 79 points bound
    rw [at79] at h
    have upper := (mortalityBandIndex points).isLt
    apply Fin.ext
    simp [Fin.le_def] at h
    change (mortalityBandIndex points).val = 8
    omega

private def numericRow (label : String) (value : JsonNum) (unit : String) (points : Nat) : BreakdownItem :=
  { label, value := .num value, unit := some unit, points := some (JsonNum.ofNat points) }

private def booleanRow (label : String) (value : Bool) (points : Nat) : BreakdownItem :=
  { label, value := .str (if value then "sim" else "não"), points := some (JsonNum.ofNat points) }

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let risk := mortalityBands[mortalityBandIndex points]
  { title := "GWTG-HF"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := risk.tone
    metrics := some #[{ label := "Mortalidade intra-hospitalar (faixa original)", value := .str risk.text }]
    breakdown := some #[
      numericRow "Idade" (JsonNum.ofNat input.age) "anos" (agePoints input.age),
      numericRow "Pressão sistólica" input.systolic "mmHg" (systolicPoints input.systolic),
      numericRow "BUN" input.bun "mg/dL" (bunPoints input.bun),
      numericRow "Frequência cardíaca" input.pulse "bpm" (pulsePoints input.pulse),
      numericRow "Sódio" input.sodium "mEq/L" (sodiumPoints input.sodium),
      booleanRow "DPOC" input.hasCopd (copdPoints input.hasCopd),
      booleanRow "Raça não negra (modelo original)" (!input.isBlackRace) (racePoints input.isBlackRace)
    ]
    interpretation := {
      severity := risk.severity
      summary := s!"GWTG-HF {points}: faixa original de mortalidade intra-hospitalar {risk.text}."
      recommendationLevel := .notApplicable
      recommendations := #[
        "Use para estratificação prognóstica de internação por insuficiência cardíaca junto com julgamento clínico e trajetória do paciente."
      ]
      warnings := #[
        { level := .caution
          message := "Em uma coorte multicêntrica brasileira publicada em 2025, o GWTG-HF teve discriminação limitada e superestimou a mortalidade. O PCDT brasileiro de ICFEr não usa o GWTG-HF para definir terapia." },
        { level := .caution
          message := "A fórmula original inclui raça negra versus não negra. Use apenas autodeclaração, não interprete raça como fator biológico e nunca use este item para restringir cuidado ou tratamento." },
        { level := .info
          message := "Esta versão usa as pontuações etárias do pôster AHA 2006. Em 30–39, 70–79 e ≥110 anos, o pôster atribui 5, 16 e 27 pontos; a publicação de Peterson atribui 6, 17 e 28. A inclusão do sódio 130 mEq/L segue a tabela de Nagai." }
      ] }
    extraFields := #[("score", Value.ofNat points), ("mortalityRiskText", .str risk.text)] }

theorem score_does_not_select_therapy (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by
  simp only [calculate]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "poster_age_points_for_decades_that_differ_from_the_2010_publication",
      "sodium_inclusive_130_cutoff_yields_four_points",
      "score_does_not_select_therapy",
      "seven_component_score_is_bounded_by_100",
      "mortality_strata_monotone_with_extreme_band_cutoffs"
    ]
    unverifiedScope := #[
      "The caller supplies admission data for adults hospitalized with heart failure, BUN rather than total urea, and self-identified race. These prognostic bands are not a treatment rule.",
      "The app preserves the AHA 2006 poster age table (5, 16, 27 at ages 30–39, 70–79 and 110+) and extends the lowest systolic band below 50 mmHg. Peterson 2010 Figure 2 and Nagai Table S1-1 use 6, 17 and 28 for the corresponding age cells and explicitly include sodium 130.",
      "The 2025 multicenter Brazilian cohort found limited discrimination and overprediction; this implementation does not recalibrate the published bands."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe variáveis válidas para o GWTG-HF."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Peterson PN, et al. Circ Cardiovasc Qual Outcomes. 2010;3(1):25-32, Figure 2. https://www.ahajournals.org/doi/pdf/10.1161/CIRCOUTCOMES.109.854877"
      url := "https://www.ahajournals.org/doi/pdf/10.1161/CIRCOUTCOMES.109.854877"
      version := "Ano(s) explicitado(s) na referência: 2010" },
    { id := "reference-2"
      citation := "American Heart Association. GWTG-HF risk score poster, 2006, age points and mortality bands. https://www.heart.org/-/media/data-import/downloadables/f/8/e/mortality-risk-score-ucm_464284.pdf"
      url := "https://www.heart.org/-/media/data-import/downloadables/f/8/e/mortality-risk-score-ucm_464284.pdf"
      version := "Ano(s) explicitado(s) na referência: 2006" },
    { id := "reference-3"
      citation := "Nagai T, et al. Eur J Heart Fail. 2018;20(8):1179-1190, Supplementary Table S1-1. https://eprints.gla.ac.uk/161322/7/161322.pdf"
      url := "https://eprints.gla.ac.uk/161322/7/161322.pdf"
      version := "Ano(s) explicitado(s) na referência: 2018" },
    { id := "reference-4"
      citation := "Ferreira MBD, et al. Arq Bras Cardiol. 2025;122(11):e20250136. DOI: 10.36660/abc.20250136"
      url := "https://doi.org/10.36660/abc.20250136"
      version := "Ano(s) explicitado(s) na referência: 2025" },
    { id := "reference-5"
      citation := "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024. https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca"
      url := "https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca"
      version := "Ano(s) explicitado(s) na referência: 2024" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "O GWTG-HF apresentado usa a tabela do pôster AHA de 2006 para idade, PAS, BUN, pulso, sódio, DPOC e o componente racial histórico. As nove faixas expressam mortalidade hospitalar."
      sources := #[{ sourceId := "reference-2", locator := "Pôster AHA/HFSA 2006, Calculating the risk score, sete preditores e faixas de mortalidade" }, { sourceId := "reference-3", locator := "Nagai, Supplementary Table S1-1, tabela posterior com diferenças de idade" }]
      declarations := #["MedCalc.Calculators.GwtgHf.agePoints", "MedCalc.Calculators.GwtgHf.systolicPoints", "MedCalc.Calculators.GwtgHf.bunPoints", "MedCalc.Calculators.GwtgHf.pulsePoints", "MedCalc.Calculators.GwtgHf.sodiumPoints", "MedCalc.Calculators.GwtgHf.copdPoints", "MedCalc.Calculators.GwtgHf.racePoints", "MedCalc.Calculators.GwtgHf.score", "MedCalc.Calculators.GwtgHf.mortalityBandIndex"]
      theorems := #["MedCalc.Calculators.GwtgHf.poster_age_variants_are_preserved", "MedCalc.Calculators.GwtgHf.score_le_hundred", "MedCalc.Calculators.GwtgHf.mortality_band_never_decreases", "MedCalc.Calculators.GwtgHf.mortality_extremes"]
      support := .sourceVerified
      notes := "Conferidos os componentes e as nove faixas do pôster da AHA. O pôster atribui 5, 16 e 27 nas idades de 30–39, 70–79 e ≥110, enquanto a tabela de Nagai traz 6, 17 e 28. O aplicativo identifica sua variante." },
    { id := "classification-2"
      kind := .classification
      statement := "Sódio ≤130 recebe quatro pontos; a convenção no limite exato é apoiada pela tabela suplementar de Nagai e resolve a lacuna do pôster AHA."
      sources := #[{ sourceId := "reference-3", locator := "Supplementary Table S1-1, Sodium, mEq/L: ≤130 dá 4 pontos" }, { sourceId := "reference-2", locator := "Pôster AHA, primeira linha de sódio e linhas 131 a 139" }]
      declarations := #["MedCalc.Calculators.GwtgHf.sodiumPoints"]
      theorems := #["MedCalc.Calculators.GwtgHf.sodium_four_points_iff"]
      support := .sourceVerified
      notes := "As faixas do pôster começam com <130 e seguem em 131. Nagai explicita ≤130 na primeira célula. A decisão sobre 130 segue essa tabela." },
    { id := "brazilian-calibration"
      kind := .recommendation
      statement := "Na coorte brasileira de Ferreira et al., o GWTG-HF superestimou mortalidade hospitalar. O aplicativo utiliza o escore para prognóstico e não seleciona a terapia de ICFEr."
      sources := #[{ sourceId := "reference-4", locator := "Resultados, Calibração do modelo e Figura 4; desempenho do GWTG-HF no conjunto de teste" }, { sourceId := "reference-5", locator := "PCDT ICFEr, seção Tratamento, terapia farmacológica e classes funcionais" }]
      declarations := #["MedCalc.Calculators.GwtgHf.calculate"]
      theorems := #["MedCalc.Calculators.GwtgHf.score_does_not_select_therapy"]
      support := .sourceVerified
      notes := "Ferreira et al. encontraram AUC 0,616 no conjunto de teste e superestimação da mortalidade. O PCDT define as indicações de tratamento pela avaliação clínica e critérios próprios." }
  ]
  publicDocs := #[
    { toolId := some "risco-de-mortalidade-na-ic-gwtg"
      method := "Soma de sete fatores de admissão do GWTG-HF."
      population := "Adultos internados por insuficiência cardíaca; desfecho de mortalidade intra-hospitalar."
      variant := "Tabela etária do pôster AHA de 2006: 30–39, 70–79 e ≥110 anos recebem 5, 16 e 27 pontos; Peterson e Nagai usam 6, 17 e 28. Sódio ≤130 mEq/L recebe 4 conforme Nagai, Tabela S1-1."
      calculation := "Tabelas discretas: idade 0–27, PAS 0–28, BUN 0–28, FC 0–8 e sódio 0–4 pontos; DPOC +2 e raça não negra +3. Soma 0–100."
      thresholds := "≤33: <1%; 34–50: 1–5%; 51–57: >5–10%; 58–61: >10–15%; 62–65: >15–20%; 66–70: >20–30%; 71–74: >30–40%; 75–78: >40–50%; ≥79: >50%."
      interpretation := "Faixa prognóstica histórica, sem decisão terapêutica isolada."
      limitations := "Raça é categoria histórica autodeclarada e não fator biológico; não usar para restringir cuidado. Calibração local contemporânea não está assegurada."
      inputs := #[
        { label := "Idade, FC, PAS", unit := "anos; bpm; mmHg" },
        { label := "BUN e sódio", unit := "mg/dL; mEq/L", notes := some "BUN não é ureia total" },
        { label := "DPOC e raça autodeclarada negra", unit := "sim/não" }
      ]
      sources := #[
        { id := "nagai2018"
          reference := .evidence "reference-3" (some "Nagai T, et al. Eur J Heart Fail. 2018;20:1179–1190. Supplementary Table S1-1.") none
          role := "context"
          supports := #["calculation", "thresholds", "interpretation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "O suplemento inclui sódio 130 na primeira faixa e explicita a pontuação etária do modelo posterior." },
        { id := "peterson2010"
          reference := .publicContext "Peterson PN, et al. Circ Cardiovasc Qual Outcomes. 2010;3:25–32." (some "https://pubmed.ncbi.nlm.nih.gov/20123668")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Resumo primário conferido: internação por IC, sete preditores e mortalidade intra-hospitalar." },
        { id := "aha-gwtg-table"
          reference := .publicContext "AHA. GWTG-HF Risk Score for In-Hospital Mortality, tabela oficial." (some "https://www.heart.org/-/media/data-import/downloadables/f/8/e/mortality-risk-score-ucm_464284.pdf?la=en")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "PDF oficial de uma página, tabela de pontos/faixas extraída e conferida parcialmente. A apresentação usa limites como <130/131–133 para sódio, deixando igualdade 130 não explícita." }
      ]
      correspondence :=
        { status := "divergence"
          summary := "A pontuação etária corresponde ao pôster AHA de 2006, com três diferenças de um ponto frente a Peterson/Nagai. A inclusão do sódio 130 segue a Tabela S1-1." }
      discrepancies := #[
        { claim := "Todos os limites numéricos são explícitos na tabela original."
          observed := "A tabela da AHA imprime Na <130 e inicia a próxima faixa em 131. A implementação atribui 4 pontos a Na ≤130 mEq/L."
          sources := #["aha-gwtg-table", "nagai2018"]
          nature := "O pôster omite sódio exatamente 130 mEq/L; o suplemento S1-1 de Nagai inclui o limite no grupo de quatro pontos."
          humanDecision := "O escore aplica 4 pontos a Na ≤130 mEq/L, conforme a Tabela S1-1 de Nagai, e usa os pontos de idade do pôster AHA de 2006." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Risco de Mortalidade na IC (GWTG)"
    category := "cardiovascular"
    description := "Faixa de mortalidade intra-hospitalar na admissão por insuficiência cardíaca com a pontuação etária do pôster AHA de 2006"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Peterson PN, et al. Circ Cardiovasc Qual Outcomes. 2010;3(1):25-32, Figure 2. https://www.ahajournals.org/doi/pdf/10.1161/CIRCOUTCOMES.109.854877",
      "American Heart Association. GWTG-HF risk score poster, 2006, age points and mortality bands. https://www.heart.org/-/media/data-import/downloadables/f/8/e/mortality-risk-score-ucm_464284.pdf",
      "Nagai T, et al. Eur J Heart Fail. 2018;20(8):1179-1190, Supplementary Table S1-1. https://eprints.gla.ac.uk/161322/7/161322.pdf",
      "Ferreira MBD, et al. Arq Bras Cardiol. 2025;122(11):e20250136. DOI: 10.36660/abc.20250136",
      "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024. https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true),
      ("systolicBpMmHg", systolicRange.schema),
      ("bloodUreaNitrogenMgDl", bunRange.schema),
      ("heartRateBpm", pulseRange.schema),
      ("sodiumMEqL", sodiumRange.schema),
      ("hasCopd", Schema.boolean),
      ("isBlackRace", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 100).schema true),
      ("mortalityRiskText", Schema.stringEnum (mortalityBands.toArray.map Risk.text))
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.GwtgHf
