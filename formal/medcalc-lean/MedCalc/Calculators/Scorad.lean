module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Scorad

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "gravidade-da-dermatite-atopica-scorad"
def clinicalVersion := "1.1.1"

def intensityFields : Array (String × String) :=
  #[("erythema", "Eritema"), ("edemaPapulation", "Edema/papulação"), ("oozingCrusting", "Exsudação/crostas"),
    ("excoriation", "Escoriação"), ("lichenification", "Liquenificação"), ("dryness", "Xerose")]

structure Input where
  extent : JsonNum
  signs : Fin 6 → Fin 4
  pruritus : JsonNum
  sleepLoss : JsonNum

def extentRange := NumberRange.fromNats 0 100
def subjectiveRange := NumberRange.fromNats 0 10

def parseInput (input : Value) : Option Input := do
  let extent ← extentRange.read input "extentPercent"
  let levels ← intensityFields.mapM fun (key, _) => do
    let value ← input.getInt? key
    if value < 0 then none else
      if valid : value.toNat < 4 then some (⟨value.toNat, valid⟩ : Fin 4) else none
  let pruritus ← subjectiveRange.read input "pruritus"
  let sleepLoss ← subjectiveRange.read input "sleepLoss"
  if complete : levels.size = 6 then
    pure { extent, signs := fun index => levels[index.val]'(by simp [complete]), pruritus, sleepLoss }
  else none

def intensityScore (input : Input) : Nat :=
  (input.signs 0).val + (input.signs 1).val + (input.signs 2).val +
    (input.signs 3).val + (input.signs 4).val + (input.signs 5).val

def exactScore (input : Input) : ExactRat :=
  let extent := (ExactRat.ofJsonNum input.extent).divPosNat 5 (by decide)
  let intensity := (ExactRat.ofNat (7 * intensityScore input)).divPosNat 2 (by decide)
  let subjective := (ExactRat.ofJsonNum input.pruritus).add (ExactRat.ofJsonNum input.sleepLoss)
  (extent.add intensity).add subjective

inductive Band where
  | clear | mild | moderate | severe
  deriving DecidableEq

def Band.code : Band → String
  | .clear => "clear"
  | .mild => "mild"
  | .moderate => "moderate"
  | .severe => "severe"

def Band.label : Band → String
  | .clear => "limpa"
  | .mild => "leve"
  | .moderate => "moderada"
  | .severe => "grave"

def Band.severity : Band → Severity
  | .clear => .none
  | .mild => .low
  | .moderate => .moderate
  | .severe => .high

def Band.tone : Band → Tone
  | .clear | .mild => .success
  | .moderate => .warning
  | .severe => .danger

def classify (score : ExactRat) : Band :=
  if score.num < 10 * (score.den : Int) then .clear
  else if score.num < 29 * (score.den : Int) then .mild
  else if score.num < 49 * (score.den : Int) then .moderate
  else .severe

def calculate (input : Input) : SimpleClinicalResult :=
  let intensity := intensityScore input
  let subjective := input.pruritus.toFloat + input.sleepLoss.toFloat
  let extentPoints := input.extent.toFloat / 5
  let displayed := floatRoundedToJsonNum (extentPoints + 3.5 * Float.ofNat intensity + subjective) 2
  let band := classify (exactScore input)
  let signs : Array BreakdownItem := (Array.range 6).map fun index =>
    let level := (input.signs (Fin.ofNat 6 index)).val
    { label := (intensityFields[index]?).map Prod.snd |>.getD ""
      value := .num (JsonNum.ofNat level)
      points := some (JsonNum.ofScaled (Int.ofNat (35 * level)) 1) }
  let subjectiveShown := FloatDecimal.toJsonNum subjective
  let extentItem : BreakdownItem :=
    { label := "Extensão (A/5)"
      value := .str (FloatDecimal.formatInputNumber input.extent ++ "%")
      points := some (floatRoundedToJsonNum extentPoints 2) }
  { title := "SCORAD"
    value := .num displayed
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Extensão", value := .num input.extent, unit := some "%" },
      { label := "Intensidade", value := .num (JsonNum.ofNat intensity), unit := some "/18" },
      { label := "Sintomas subjetivos", value := .num subjectiveShown, unit := some "/20" }]
    breakdown := some (#[extentItem] ++ signs ++ #[
      { label := "Prurido", value := .num input.pruritus, points := some input.pruritus },
      { label := "Perda de sono", value := .num input.sleepLoss, points := some input.sleepLoss }])
    interpretation :=
      { severity := band.severity
        summary := s!"SCORAD {displayed.toString}: dermatite atópica {band.label}."
        recommendationLevel := .consider
        recommendations := #[
          "Use em conjunto com exame dermatológico, impacto funcional, infecção secundária e resposta ao tratamento."]
        warnings := #[
          { level := .info
            message := "SCORAD é uma medida de gravidade da dermatite atópica, não um teste diagnóstico nem uma decisão terapêutica isolada. Em crianças pequenas, prurido e perda de sono podem exigir relato do cuidador." },
          { level := .info
            message := "As faixas exibidas seguem o PCDT brasileiro de 2025: limpa 0–9,9; leve 10–28,9; moderada 29–48,9; grave 49–103. Publicações internacionais podem usar cortes <25, 25–50 e >50; não misture essas classificações." },
          { level := .info
            message := "SCORAD e EASI são usados principalmente em ensaios clínicos e exigem avaliação clínica; considere também impacto funcional, qualidade de vida, sítios especiais e resposta ao tratamento." },
          { level := .info
            message := "Esta implementação calcula a fórmula a partir de valores numéricos; ela não reproduz diagramas ou formulários proprietários do SCORAD." }] }
    extraFields := #[("score", .num displayed), ("intensityScore", Value.ofNat intensity),
      ("subjectiveScore", .num subjectiveShown), ("severityBand", .str band.code)] }

theorem intensity_bound (input : Input) : intensityScore input ≤ 18 := by
  have a := (input.signs 0).isLt
  have b := (input.signs 1).isLt
  have c := (input.signs 2).isLt
  have d := (input.signs 3).isLt
  have e := (input.signs 4).isLt
  have f := (input.signs 5).isLt
  unfold intensityScore
  omega

theorem brazilian_cutoffs (score : ExactRat) :
    (classify score = .clear ↔ score.ltProp (ExactRat.ofNat 10)) ∧
    (classify score = .mild ↔ (ExactRat.ofNat 10).leProp score ∧ score.ltProp (ExactRat.ofNat 29)) ∧
    (classify score = .moderate ↔ (ExactRat.ofNat 29).leProp score ∧ score.ltProp (ExactRat.ofNat 49)) ∧
    (classify score = .severe ↔ (ExactRat.ofNat 49).leProp score) := by
  have positive := score.denPos
  by_cases clear : score.num < 10 * (score.den : Int) <;>
    by_cases mild : score.num < 29 * (score.den : Int) <;>
    by_cases moderate : score.num < 49 * (score.den : Int) <;>
    simp [classify, ExactRat.ltProp, ExactRat.leProp, ExactRat.ofNat, clear, mild, moderate] <;> omega

private theorem mapped_items_were_supplied {items : Array α} {read : α → Option β} {levels : Array β}
    (success : items.mapM read = some levels) : ∀ item ∈ items, ∃ level, read item = some level := by
  obtain ⟨items⟩ := items
  cases computed : items.mapM read with
  | none => simp [List.mapM_toArray, computed] at success
  | some results =>
    clear success
    induction items generalizing results with
    | nil => simp
    | cons head rest ih =>
      simp [List.mapM_cons, Option.bind_eq_some_iff] at computed
      obtain ⟨val, hv, tail, ht, _⟩ := computed
      intro x hx
      rcases List.mem_cons.mp (by simpa using hx) with h | h
      · exact ⟨val, h ▸ hv⟩
      · exact ih tail ht x (by simpa using h)

theorem accepted_requires_extent_six_signs_and_both_symptoms (json : Value) (input : Input)
    (accepted : parseInput json = some input) :
    extentRange.read json "extentPercent" = some input.extent ∧
    subjectiveRange.read json "pruritus" = some input.pruritus ∧
    subjectiveRange.read json "sleepLoss" = some input.sleepLoss ∧
    ∀ item ∈ intensityFields, ∃ level, json.getInt? item.1 = some level ∧ 0 ≤ level ∧ level ≤ 3 := by
  simp [parseInput, Option.bind_eq_some_iff] at accepted
  obtain ⟨ext, he, levels, hl, itch, hi, sleep, hs, complete⟩ := accepted
  obtain ⟨_, rfl⟩ := complete
  refine ⟨he, hi, hs, ?_⟩
  intro item member
  obtain ⟨level, response⟩ := mapped_items_were_supplied hl item member
  simp [Option.bind_eq_some_iff] at response
  obtain ⟨n, hn, inRange⟩ := response
  obtain ⟨lower, upper, _⟩ := inRange
  exact ⟨n, hn, by omega, by omega⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["accepted_requires_extent_six_signs_and_both_symptoms", "six_signs_intensity_at_most_18", "brazilian_cutoffs_on_exact_decimal_total"]
    unverifiedScope := #[
      "Display retains the binary64 rounding convention. Its complete numerical error bound has not been proved.",
      "Extent and symptom scores are supplied by the caller. The calculation does not validate the clinical examination."] }

def inputSchema : Value :=
  Schema.object ( #[("extentPercent", extentRange.schema)] ++
    (intensityFields.map fun (key, _) => (key, (NumberRange.fromNats 0 3).schema true)) ++
    #[("pruritus", subjectiveRange.schema), ("sleepLoss", subjectiveRange.schema)])

def evaluate (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe extensão, intensidade e sintomas subjetivos dentro das faixas do SCORAD."
  | some parsed => okEnvelope calculatorId clinicalVersion verification (calculate parsed).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "European Task Force on Atopic Dermatitis. Severity scoring of atopic dermatitis: the SCORAD index. Dermatology. 1993. DOI: 10.1159/000247298."
        url := "https://doi.org/10.1159/000247298"
        version := "Dermatology 1993;186(1):23–31 (PMID 8435513)" },
      { id := "ref-2"
        citation := "Kunz B, et al. Clinical validation and guidelines for the SCORAD index. Dermatology. 1997. DOI: 10.1159/000245677."
        url := "https://doi.org/10.1159/000245677"
        version := "Dermatology 1997;195(1):10–19 (PMID 9267730)" },
      { id := "ref-3"
        citation := "Ministério da Saúde. PCDT de Dermatite Atópica. Portaria Conjunta SAES/SECTICS nº 28, 27/11/2025."
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/d/dermatite-atopica"
        version := "Portaria Conjunta SAES/SECTICS nº 28, 2025-11-27" },
      { id := "oranje-2007"
        citation := "Oranje AP, Glazenburg EJ, Wolkerstorfer A, de Waard-van der Spek FB. Practical issues on interpretation of scoring atopic dermatitis: the SCORAD index, objective SCORAD and the three-item severity score. Br J Dermatol. 2007;157(4):645–648. https://pubmed.ncbi.nlm.nih.gov/17714568/"
        url := "https://pubmed.ncbi.nlm.nih.gov/17714568/"
        version := "Br J Dermatol 2007;157(4):645–648 (PMID 17714568)" }
    ]
    claims := #[
      { id := "scorad-equation"
        kind := .formula
        statement := "SCORAD = A/5 + 7B/2 + C, com extensão A, seis sinais de intensidade B e prurido/sono C; a amplitude é 0–103."
        sources := #[
          { sourceId := "oranje-2007", locator := "Resumo (PMID 17714568): A (0–100) pela regra dos nove, B (0–18) soma de seis sinais 0–3, C (0–20) prurido e perda de sono em EVA 0–10, fórmula A/5 + 7B/2 + C e máximo 103" },
          { sourceId := "ref-1", locator := "Resumo (PMID 8435513): composição do SCORAD por extensão (regra dos nove, ~20%), seis itens de intensidade (~60%) e sintomas subjetivos (~20%)" },
          { sourceId := "ref-2", locator := "Resumo (PMID 9267730): combinação de extensão, intensidade e prurido/perda de sono" }
        ]
        declarations := #["MedCalc.Calculators.Scorad.intensityScore", "MedCalc.Calculators.Scorad.exactScore", "MedCalc.Calculators.Scorad.calculate"]
        theorems := #["MedCalc.Calculators.Scorad.intensity_bound"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 no resumo de Oranje et al. 2007 (PMID 17714568) e nos resumos do ETFAD 1993 (PMID 8435513) e Kunz et al. 1997 (PMID 9267730): fórmula explícita A/5 + 7B/2 + C, seis itens de intensidade graduados de 0 a 3 (máximo 18), prurido e perda de sono em EVA de 0 a 10 (máximo 20), extensão 0–100 e pontuação máxima 103." },
      { id := "brazilian-bands"
        kind := .classification
        statement := "O PCDT brasileiro apresenta limpo 0–9,9, leve 10–28,9, moderado 29–48,9 e grave 49–103."
        sources := #[{ sourceId := "ref-3", locator := "Quadro 5, linha SCORAD, página 7 do PDF" }]
        declarations := #["MedCalc.Calculators.Scorad.classify", "MedCalc.Calculators.Scorad.Band.label"]
        theorems := #["MedCalc.Calculators.Scorad.brazilian_cutoffs"]
        support := .sourceVerified
        notes := "Quadro 5 conferido visualmente no PDF oficial recuperado em 2026-11-21. A implementação estende os intervalos aos números intermediários por cortes <10, <29 e <49; não afirma que esses intervalos substituem outras versões publicadas." },
      { id := "assessment-domain"
        kind := .domain
        statement := "A avaliação requer extensão da dermatite, seis sinais graduados e sintomas subjetivos; não é diagnóstico autônomo nem escolha de medicamento pelo total."
        sources := #[
          { sourceId := "oranje-2007", locator := "Resumo (PMID 17714568): preenchimento obrigatório de extensão, seis itens de intensidade e dois sintomas subjetivos" },
          { sourceId := "ref-2", locator := "Resumo (PMID 9267730): variabilidade interobservador e papel do SCORAD no seguimento" },
          { sourceId := "ref-3", locator := "§3.1 Diagnóstico e Quadro 5 (pp. 6–7) e §6 Critérios de inclusão (pp. 12–13): avaliação clínica e múltiplas escalas" }
        ]
        declarations := #["MedCalc.Calculators.Scorad.parseInput", "MedCalc.Calculators.Scorad.inputSchema", "MedCalc.Calculators.Scorad.calculate"]
        theorems := #["MedCalc.Calculators.Scorad.accepted_requires_extent_six_signs_and_both_symptoms"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 no PDF oficial do PCDT de Dermatite Atópica 2025 (§3.1, Quadro 5 e §6), em Kunz et al. 1997 (PMID 9267730) e em Oranje et al. 2007 (PMID 17714568). Em toda avaliação aceita, a extensão, o prurido e a perda de sono foram informados e cada um dos seis sinais tem um valor inteiro de 0 a 3." }
    ]
    publicDocs := #[
      { toolId := some "gravidade-da-dermatite-atopica-scorad"
        method := "SCORAD completo para gravidade da dermatite atópica, combinando extensão, seis sinais de intensidade e dois sintomas subjetivos."
        population := "Pessoas com dermatite atópica avaliada clinicamente. Os sinais exigem treinamento/exame, e prurido/perda de sono são relatados pelo paciente ou cuidador quando necessário."
        variant := "Fórmula SCORAD original/completa A/5 + 7B/2 + C, com classificação de gravidade do PCDT brasileiro 2025 em vez das bandas internacionais <25/25–50/>50."
        calculation := "B = soma dos seis sinais (0–18); C = prurido + perda de sono (0–20). SCORAD = A/5 + 7B/2 + C, máximo 103. A classificação usa o total decimal exato. A exibição arredonda a duas casas."
        thresholds := "Variante PCDT Brasil 2025: <10 limpa; 10–<29 leve; 29–<49 moderada; ≥49 grave. O próprio PCDT imprime 0–9,9 / 10–28,9 / 29–48,9 / 49–103. Não misturar com faixas internacionais comuns <25 / 25–50 / >50."
        interpretation := "SCORAD é medida de extensão/gravidade e acompanhamento, não diagnóstico ou decisão terapêutica isolada. O PCDT também considera outras escalas, impacto funcional, qualidade de vida e resposta."
        limitations := "Estimativa de extensão e sinais tem variabilidade interobservador; xerose deve ser avaliada fora de área inflamada. A interface aceita números e não reproduz o diagrama corporal/formulário oficial. Em crianças pequenas, sintomas subjetivos podem depender do cuidador."
        inputs := #[
          { label := "Extensão acometida A", unit := "% de superfície corporal, 0–100" },
          { label := "Eritema, edema/papulação, exsudação/crostas, escoriação, liquenificação e xerose", unit := "0 ausente a 3 intenso cada" },
          { label := "Prurido", unit := "0–10 nos últimos 3 dias" },
          { label := "Perda de sono", unit := "0–10 nos últimos 3 dias" }
        ]
        sources := #[
          { id := "scorad1993"
            reference := .evidence "ref-1" (some "European Task Force on Atopic Dermatitis. Severity scoring of atopic dermatitis: the SCORAD index. Dermatology. 1993;186:23–31. DOI: 10.1159/000247298.") (some "https://pubmed.ncbi.nlm.nih.gov/8435513/")
            role := "definition"
            supports := #["method", "population", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original conferido (PMID 8435513): extensão pela regra dos nove (~20% do total), seis itens de intensidade (~60%) e sintomas subjetivos (~20%) compõem o índice SCORAD." },
          { id := "kunz1997"
            reference := .evidence "ref-2" (some "Kunz B, Oranje AP, Labrèze L, Stalder JF, Ring J, Taïeb A. Clinical validation and guidelines for the SCORAD index: consensus report of the European Task Force on Atopic Dermatitis. Dermatology. 1997;195(1):10–19. DOI: 10.1159/000245677.") (some "https://pubmed.ncbi.nlm.nih.gov/9267730/")
            role := "context"
            supports := #["population", "inputs", "interpretation", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original conferido (PMID 9267730): avalia variabilidade interobservador dos critérios objetivos (extensão e seis sinais de intensidade), benefício de treinamento e uso do SCORAD completo (com prurido diurno e perda de sono) no seguimento." },
          { id := "scoradPractice"
            reference := .evidence "oranje-2007" (some "Oranje AP, Glazenburg EJ, Wolkerstorfer A, de Waard-van der Spek FB. Practical issues on interpretation of scoring atopic dermatitis: the SCORAD index, objective SCORAD and the three-item severity score. Br J Dermatol. 2007;157(4):645–648.") none
            role := "definition"
            supports := #["inputs", "calculation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo oficial no PubMed (PMID 17714568) conferido: explicita integralmente os componentes e a fórmula SCORAD = A/5 + 7B/2 + C, com extensão A (0–100 pela regra dos nove), seis sinais de intensidade B (0–3 cada, total 0–18), prurido e perda de sono C (EVA 0–10 cada, total 0–20) e máximo 103." },
          { id := "brazilAd2025"
            reference := .publicContext "Ministério da Saúde. PCDT da Dermatite Atópica. Portaria Conjunta SAES/SECTICS nº 28, de 27 de novembro de 2025." (some "https://www.gov.br/saude/pt-br/assuntos/pcdt/d/dermatite-atopica/@@download/file")
            role := "context"
            supports := #["population", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "PDF oficial conferido (§3.1, Quadro 5 na p. 7 e §6 nas pp. 12–13): SCORAD limpo 0–9,9; leve 10–28,9; moderado 29–48,9; grave 49–103; o PCDT também ressalta o uso de múltiplas escalas e avaliação clínica." }
        ]
        correspondence :=
          { status := "matched"
            summary := "A fórmula/componentes correspondem ao SCORAD publicado e as faixas de interpretação correspondem exatamente ao PCDT brasileiro 2025 declarado como variante." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Gravidade da Dermatite Atópica (SCORAD)"
    category := "rheumatology-dermatology"
    description := "SCORAD pela extensão, intensidade e sintomas subjetivos, com faixas do PCDT brasileiro."
    clinicalVersion
    verification
    references := #[
      "European Task Force on Atopic Dermatitis. Severity scoring of atopic dermatitis: the SCORAD index. Dermatology. 1993. DOI: 10.1159/000247298.",
      "Kunz B, et al. Clinical validation and guidelines for the SCORAD index. Dermatology. 1997. DOI: 10.1159/000245677.",
      "Ministério da Saúde. PCDT de Dermatite Atópica. Portaria Conjunta SAES/SECTICS nº 28, 27/11/2025.",
      "Oranje AP, Glazenburg EJ, Wolkerstorfer A, de Waard-van der Spek FB. Practical issues on interpretation of scoring atopic dermatitis: the SCORAD index, objective SCORAD and the three-item severity score. Br J Dermatol. 2007;157(4):645–648. https://pubmed.ncbi.nlm.nih.gov/17714568/"
    ]
    inputSchemaJson := inputSchema
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 103).schema),
      ("intensityScore", (NumberRange.fromNats 0 18).schema true),
      ("subjectiveScore", (NumberRange.fromNats 0 20).schema),
      ("severityBand", Schema.stringEnum #[Band.clear.code, Band.mild.code, Band.moderate.code, Band.severe.code])]
    evaluate }

end MedCalc.Calculators.Scorad
