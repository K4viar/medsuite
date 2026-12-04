module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Iss

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "iss-gravidade-no-trauma"
def clinicalVersion := "1.1.0"

structure Region where
  key : String
  label : String

def regions : Vector Region 6 := #v[
  ⟨"headNeckAis", "Cabeça/pescoço"⟩,
  ⟨"faceAis", "Face"⟩,
  ⟨"chestAis", "Tórax"⟩,
  ⟨"abdomenPelvisAis", "Abdome/pelve"⟩,
  ⟨"extremitiesPelvicGirdleAis", "Extremidades/cintura pélvica"⟩,
  ⟨"externalAis", "Externo"⟩
]

abbrev Ais := Fin 7
abbrev Input := Vector Ais 6

def parseInput (json : Value) : Option Input :=
  regions.mapM fun region => do
    let raw ← json.getInt? region.key
    if raw < 0 then none
    else if valid : raw.toNat < 7 then some ⟨raw.toNat, valid⟩
    else none

structure Entry where
  region : Region
  ais : Ais

def entries (input : Input) : List Entry :=
  (regions.zipWith Entry.mk input).toList

private def descending (left right : Entry) : Bool := decide (right.ais.val ≤ left.ais.val)

def rankedEntries (input : Input) : List Entry :=
  (entries input).mergeSort descending

def topThree (input : Input) : List Entry := (rankedEntries input).take 3

theorem ranking_preserves_all_regions (input : Input) :
    (rankedEntries input).Perm (entries input) :=
  List.mergeSort_perm _ _

theorem ranking_orders_largest_first (input : Input) :
    (rankedEntries input).Pairwise (fun left right => right.ais.val ≤ left.ais.val) := by
  have trans : ∀ (a b c : Entry), descending a b → descending b c → descending a c := by
    intro a b c ab bc
    simp only [descending, decide_eq_true_eq] at *
    exact Nat.le_trans bc ab
  have total : ∀ (a b : Entry), descending a b || descending b a := by
    intro a b
    simpa [descending] using Nat.le_total b.ais.val a.ais.val
  simpa [rankedEntries, descending] using
    (List.pairwise_mergeSort (le := descending) trans total (entries input))

theorem ranks_exactly_three_regions (input : Input) : (topThree input).length = 3 := by
  simp [topThree, rankedEntries, entries]

def hasMaximumAis (input : Input) : Bool :=
  (entries input).any fun entry => entry.ais.val == 6

def Entry.square (entry : Entry) : Nat := entry.ais.val * entry.ais.val

def score (input : Input) : Nat :=
  if hasMaximumAis input then 75 else ((topThree input).map Entry.square).sum

theorem ais_six_sets_maximum (input : Input)
    (hasSix : ∃ entry ∈ entries input, entry.ais.val = 6) : score input = 75 := by
  have maximum : hasMaximumAis input = true := by
    simpa [hasMaximumAis] using hasSix
  simp [score, maximum]

private theorem sum_of_squares_bound (selected : List Entry)
    (noSix : ∀ entry ∈ selected, entry.ais.val ≤ 5) :
    (selected.map Entry.square).sum ≤ 25 * selected.length := by
  induction selected with
  | nil => simp
  | cons first rest bound =>
    have firstBound : first.ais.val ≤ 5 := noSix first (by simp)
    have squareBound : first.square ≤ 25 := Nat.mul_le_mul firstBound firstBound
    have restBound := bound (fun entry mem => noSix entry (List.mem_cons_of_mem _ mem))
    simp only [List.map_cons, List.sum_cons, List.length_cons]
    omega

theorem score_bound (input : Input) : score input ≤ 75 := by
  by_cases max : hasMaximumAis input
  · simp [score, max]
  · have noSix : ∀ entry ∈ entries input, entry.ais.val ≠ 6 := by
      have absent : hasMaximumAis input = false := by cases value : hasMaximumAis input <;> simp_all
      simpa [hasMaximumAis] using absent
    have bound := sum_of_squares_bound (topThree input) (fun entry mem => by
      have original := (ranking_preserves_all_regions input).mem_iff.mp (List.mem_of_mem_take mem)
      have notSix := noSix entry original
      have valid := entry.ais.isLt
      omega)
    simpa [score, max, ranks_exactly_three_regions] using bound

theorem three_ais_fives_also_set_maximum (input : Input)
    (threeFives : (topThree input).map (fun entry => entry.ais.val) = [5, 5, 5]) :
    score input = 75 := by
  by_cases max : hasMaximumAis input
  · simp [score, max]
  · have squares := congrArg (fun (severities : List Nat) => (severities.map (fun ais => ais * ais)).sum) threeFives
    rw [score, ite_eq_right max]
    change ((topThree input).map (fun entry => entry.ais.val * entry.ais.val)).sum = 75
    simpa [List.map_map, Function.comp_def] using squares

inductive SeverityBand where
  | none | minor | moderate | severe | verySevere | maximum
  deriving DecidableEq

def classify (points : Nat) : SeverityBand :=
  if points = 0 then .none else if points < 9 then .minor else if points < 16 then .moderate
  else if points < 25 then .severe else if points < 75 then .verySevere else .maximum

def SeverityBand.key : SeverityBand → String
  | .none => "none" | .minor => "minor" | .moderate => "moderate"
  | .severe => "severe" | .verySevere => "very-severe" | .maximum => "maximum"

def SeverityBand.label (hasSix : Bool) : SeverityBand → String
  | .none => "sem lesão AIS informada"
  | .minor => "trauma leve"
  | .moderate => "trauma moderado"
  | .severe => "trauma grave"
  | .verySevere => "trauma muito grave"
  | .maximum => if hasSix then "ISS 75 por regra AIS 6" else "ISS 75 por três regiões AIS 5"

def SeverityBand.tone : SeverityBand → Tone
  | .none => .neutral | .minor => .success | .moderate => .info
  | .severe => .warning | .verySevere | .maximum => .danger

def SeverityBand.severity : SeverityBand → Severity
  | .none => .none | .minor => .low | .moderate => .moderate
  | .severe | .verySevere => .high | .maximum => .critical

theorem presentation_bands (points : Nat) :
    (classify points = .none ↔ points = 0) ∧
    (classify points = .minor ↔ 1 ≤ points ∧ points < 9) ∧
    (classify points = .moderate ↔ 9 ≤ points ∧ points < 16) ∧
    (classify points = .severe ↔ 16 ≤ points ∧ points < 25) ∧
    (classify points = .verySevere ↔ 25 ≤ points ∧ points < 75) ∧
    (classify points = .maximum ↔ 75 ≤ points) := by
  unfold classify
  split <;> (try split) <;> (try split) <;> (try split) <;> (try split) <;> (simp_all <;> omega)

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let hasSix := hasMaximumAis input
  let highest := topThree input
  let band := classify points
  let label := band.label hasSix
  let detail := (entries input).toArray.map fun entry =>
    if hasSix then
      { label := entry.region.label
        value := if entry.ais.val == 6 then .str "AIS 6 (regra especial)" else .num (JsonNum.ofNat entry.ais.val) : BreakdownItem }
    else
      let included := highest.any (fun top => top.region.key == entry.region.key)
      { label := entry.region.label
        value := .num (JsonNum.ofNat entry.ais.val)
        points := some (JsonNum.ofNat (if included then entry.square else 0)) : BreakdownItem }
  let detail := if hasSix then detail.push {
    label := "Regra especial AIS 6"
    value := .str "ISS fixado em 75 quando qualquer região tem AIS 6"
    points := some (JsonNum.ofNat 75)
  } else detail
  { title := "ISS"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Classificação", value := .str label },
      { label := "Maiores regiões AIS", value := .str (String.intercalate ", " (highest.map fun item =>
        s!"{item.region.label} {item.ais.val}")) }
    ]
    breakdown := some detail
    interpretation :=
      { severity := band.severity
        summary := s!"ISS {points}: {label}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use apenas quando as lesões já foram codificadas por AIS; o módulo não atribui códigos AIS a partir de descrições clínicas."
        ]
        warnings := #[
          { level := .caution
            message := "A codificação AIS completa é uma taxonomia específica; informar severidades incorretas altera diretamente o ISS." },
          { level := .caution
            message := "O ISS é um índice anatômico e não deve ser usado isoladamente para triagem ou conduta; combine-o com avaliação fisiológica, idade, comorbidades e contexto do trauma." },
          { level := .info
            message := "ISS 75 representa pontuação máxima; pode decorrer de AIS 6 ou de três regiões AIS 5 e não deve ser lido isoladamente como óbito certo." }
        ] }
    extraFields := #[("score", Value.ofNat points), ("severityBand", .str band.key)] }

theorem anatomical_score_does_not_select_treatment (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by
  simp [calculate]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "rank_preserves_all_six_regions_and_orders_highest_first",
      "ordinary_score_uses_exactly_three_regions",
      "bounded_score_between_zero_and_seventy_five",
      "ais_six_and_three_ais_fives_each_yield_seventy_five",
      "app_descriptive_band_thresholds"
    ]
    unverifiedScope := #[
      "The caller supplies one already coded AIS severity per region. AIS version, completeness, diagnostic coding, and treatment decisions are outside these proofs.",
      "MedCalc accepts six explicit 0–6 values. It can display 0 for all six AIS zeros and reaches scores 1 and 2, whereas the Brazilian protocol presents a 3–75 injured-region range. Presentation bands are descriptive."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe severidades AIS de 0 a 6 nas seis regiões ISS."

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Baker SP, et al. J Trauma. 1974;14(3):187-196. DOI: 10.1097/00005373-197403000-00001"
      url := "https://pubmed.ncbi.nlm.nih.gov/4814394/"
      version := "1974; PMID 4814394" },
    { id := "reference-2"
      citation := "Brasil. Ministério da Saúde; Hospital São Rafael – Monte Tabor. Protocolos da Unidade de Emergência. 10ª ed., 2002, seção Índice de gravidade da lesão (ISS), p. 27. https://bvsms.saude.gov.br/bvs/publicacoes/partes/protocolos_unidade1.pdf"
      url := "https://bvsms.saude.gov.br/bvs/publicacoes/partes/protocolos_unidade1.pdf"
      version := "10ª ed., 2002; p. 27" },
    { id := "reference-3"
      citation := "Peng J, et al. PLoS One. 2015;10(7):e0134821. DOI: 10.1371/journal.pone.0134821"
      url := "https://doi.org/10.1371/journal.pone.0134821"
      version := "2015" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "ISS soma os quadrados dos três maiores AIS de regiões distintas; qualquer AIS 6 determina 75. Três AIS 5 também totalizam 75."
      sources := #[
        { sourceId := "reference-2", locator := "Página 27, Índice de gravidade da lesão (ISS): seis regiões, três maiores valores de segmentos distintos ao quadrado, AIS 6 fixa 75 e exemplo 4²+4²+4²=48" },
        { sourceId := "reference-3", locator := "Introduction e Methods (Statistical Analysis): soma dos quadrados das três regiões mais gravemente lesadas, AIS 6 fixa 75 e três AIS 5 também geram 75" }
      ]
      declarations := #["MedCalc.Calculators.Iss.rankedEntries", "MedCalc.Calculators.Iss.topThree", "MedCalc.Calculators.Iss.hasMaximumAis", "MedCalc.Calculators.Iss.score"]
      theorems := #["MedCalc.Calculators.Iss.ranking_preserves_all_regions", "MedCalc.Calculators.Iss.ranking_orders_largest_first", "MedCalc.Calculators.Iss.ranks_exactly_three_regions", "MedCalc.Calculators.Iss.ais_six_sets_maximum", "MedCalc.Calculators.Iss.score_bound", "MedCalc.Calculators.Iss.three_ais_fives_also_set_maximum"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21 no PDF oficial do Ministério da Saúde (10ª ed., 2002, p. 27) e no texto integral aberto de Peng et al. (PLoS One 2015). O artigo original de Baker 1974 (PMID 4814394) está em PDF sob paywall sem resumo no PubMed e não foi relido integralmente." },
    { id := "iss-75-and-standalone-limits"
      kind := .recommendation
      statement := "ISS é um índice anatômico que não deve ser usado isoladamente para triagem ou conduta, e ISS 75 não equivale a óbito certo."
      sources := #[
        { sourceId := "reference-2", locator := "Página 27, Limitações: não considera múltiplas lesões no mesmo segmento, desconsidera idade e comorbidades e adverte para não usar isoladamente" },
        { sourceId := "reference-3", locator := "Results e Discussion: 48,6% de sobrevida hospitalar/alta nos registros ISS=75 avaliados e definição AAAM de que AIS 6 (ISS 75) não equivale a morte" }
      ]
      declarations := #["MedCalc.Calculators.Iss.calculate"]
      theorems := #["MedCalc.Calculators.Iss.anatomical_score_does_not_select_treatment"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21 no PDF do Ministério da Saúde (p. 27) e no texto integral de Peng et al. (2015). A prova refere-se ao campo de conduta do resultado. A sobrevida observada provém da coorte citada." },
    { id := "classification-2"
      kind := .classification
      statement := "As faixas exibidas de gravidade são descritivas do app e não definem uma decisão terapêutica; o usuário fornece AIS previamente classificado."
      sources := #[]
      declarations := #["MedCalc.Calculators.Iss.parseInput", "MedCalc.Calculators.Iss.classify", "MedCalc.Calculators.Iss.calculate"]
      theorems := #["MedCalc.Calculators.Iss.presentation_bands"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. O cálculo não atribui códigos AIS a lesões. Permitir entradas matemáticas 0–2 (contra a faixa 3–75 de três regiões lesadas no manual brasileiro) não amplia a população ou validação descrita nos estudos." }
  ]
  publicDocs := #[
    { method := "Resumo anatômico por maior gravidade AIS de cada região corporal."
      population := "Registro de trauma com AIS já codificado por profissional/fonte qualificada."
      variant := "ISS tradicional, não NISS; AIS0 deve ser ausência documentada, nunca região não avaliada."
      calculation := "Soma dos quadrados das três maiores regiões distintas; qualquerAIS6 fixaISS75."
      thresholds := "Runtime aceita 0 sem lesão informada;1–8,9–15,16–24,25–74,75 são faixas descritivas. Nem todos inteiros são atingíveis."
      interpretation := "Não é probabilidade individual de morte. ISS75 pode vir deAIS6 ou trêsAIS5 e não significa morte certa."
      limitations := "Não atribuiAIS pela descrição, não registra ediçãoAIS, nem inclui fisiologia/idade. Várias lesões numa região não se acumulam."
      inputs := #[
        { label := "Cabeça/pescoço, face, tórax, abdome/pelve, extremidades/cintura pélvica, externo", unit := "seis valoresAIS0–6" }
      ]
      sources := #[
        { id := "iss-ms"
          reference := .evidence "reference-2" (some "Brasil. Ministério da Saúde; Hospital São Rafael – Monte Tabor. Protocolos da Unidade de Emergência. 10ª ed., 2002, seção Índice de gravidade da lesão (ISS), p. 27.") none
          role := "definition"
          supports := #["method", "calculation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Página 27 conferida (10ª ed., 2002): seis regiões, três maiores valores distintos ao quadrado, AIS 6 fixa 75, exemplo 4²+4²+4²=48 e alerta contra uso isolado." },
        { id := "peng2015"
          reference := .evidence "reference-3" (some "Peng J, et al. Trauma with Injury Severity Score of 75: Are These Unsurvivable Injuries? PLoS One. 2015;10(7):e0134821. DOI: 10.1371/journal.pone.0134821.") none
          role := "context"
          supports := #["calculation", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Texto integral conferido: soma dos quadrados das três maiores regiões, AIS 6 ou três AIS 5 geram 75, e ISS 75 não equivale a óbito certo (48,6% de alta vivos na coorte NEDS). Baker 1974 (PMID 4814394) permanece em PDF sob paywall." }
      ]
      correspondence :=
        { status := "partial"
          summary := "Fórmula, regra AIS6 e três AIS5 conferidas em fontes integrais; faixas de exibição e entrada 0–2 são escolhas descritivas do aplicativo." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 75).schema true
  let aisSchema := (NumberRange.fromNats 0 6).schema true
  let bands : Array SeverityBand := #[.none, .minor, .moderate, .severe, .verySevere, .maximum]
  { id := calculatorId
    name := "ISS (Gravidade no Trauma)"
    category := "emergency-trauma"
    description := "Calcula Injury Severity Score a partir das maiores severidades AIS por região corporal"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Baker SP, et al. J Trauma. 1974;14(3):187-196. DOI: 10.1097/00005373-197403000-00001",
      "Brasil. Ministério da Saúde; Hospital São Rafael – Monte Tabor. Protocolos da Unidade de Emergência. 10ª ed., 2002, seção Índice de gravidade da lesão (ISS), p. 27. https://bvsms.saude.gov.br/bvs/publicacoes/partes/protocolos_unidade1.pdf",
      "Peng J, et al. PLoS One. 2015;10(7):e0134821. DOI: 10.1371/journal.pone.0134821"
    ]
    inputSchemaJson := Schema.object (regions.toArray.map fun region => (region.key, aisSchema))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("severityBand", Schema.stringEnum (bands.map SeverityBand.key))
    ] scoreSchema
    scoreBands := #[
      { key := SeverityBand.none.key, label := SeverityBand.none.label false,
        shortLabel := some "Sem lesão", min := 0, max := 0, tone := SeverityBand.none.tone },
      { key := SeverityBand.minor.key, label := SeverityBand.minor.label false,
        shortLabel := some "Leve", min := 1, max := 8, tone := SeverityBand.minor.tone },
      { key := SeverityBand.moderate.key, label := SeverityBand.moderate.label false,
        shortLabel := some "Moderado", min := 9, max := 15, tone := SeverityBand.moderate.tone },
      { key := SeverityBand.severe.key, label := SeverityBand.severe.label false,
        shortLabel := some "Grave", min := 16, max := 24, tone := SeverityBand.severe.tone },
      { key := SeverityBand.verySevere.key, label := SeverityBand.verySevere.label false,
        shortLabel := some "Muito grave", min := 25, max := 74, tone := SeverityBand.verySevere.tone },
      { key := SeverityBand.maximum.key, label := "ISS máximo",
        shortLabel := some "Máximo", min := 75, max := 75, tone := SeverityBand.maximum.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Iss
