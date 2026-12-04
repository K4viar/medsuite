module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Rope

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "risco-de-embolia-paradoxal-rope"
def clinicalVersion := "1.1.1"

def ageBands : Vector (String × String) 6 :=
  #v[("18-29", "18-29 anos"), ("30-39", "30-39 anos"), ("40-49", "40-49 anos"),
    ("50-59", "50-59 anos"), ("60-69", "60-69 anos"), ("70-plus", "≥70 anos")]

def criteria : Vector (String × String) 5 :=
  #v[("noHypertension", "Sem hipertensão"), ("noDiabetes", "Sem diabetes"),
    ("noPriorStrokeOrTia", "Sem AVC/AIT prévio"), ("nonsmoker", "Não fumante"),
    ("corticalInfarct", "Infarto cortical em imagem")]

structure Input where
  ageBand : Fin 6
  findings : Vector Bool 5
  highRiskPfoFeature : Bool

def parseInput (input : Value) : Option Input := do
  let ageCode ← input.getStr? "ageBand"
  let ageBand ← (List.finRange 6).find? (fun index => ageBands[index].1 == ageCode)
  let findings ← criteria.mapM (fun (key, _) => input.getBool? key)
  let highRiskPfoFeature ← input.getBool? "highRiskPfoFeature"
  pure {ageBand, findings, highRiskPfoFeature}

def point (positive : Bool) : Nat := if positive then 1 else 0
def agePoints (ageBand : Fin 6) : Nat := 5 - ageBand.val

def score (input : Input) : Nat :=
  agePoints input.ageBand + point input.findings[0] + point input.findings[1] +
    point input.findings[2] + point input.findings[3] + point input.findings[4]

structure Estimate where
  band : String
  attributable : Nat
  attributableLow : Nat
  attributableHigh : Nat
  recurrence : Nat
  recurrenceLow : Nat
  recurrenceHigh : Nat

def estimate (total : Nat) : Estimate :=
  match total with
  | 0 | 1 | 2 | 3 => ⟨"0-3", 0, 0, 4, 20, 12, 28⟩
  | 4 => ⟨"4", 38, 25, 48, 12, 6, 18⟩
  | 5 => ⟨"5", 34, 21, 45, 7, 3, 11⟩
  | 6 => ⟨"6", 62, 54, 68, 8, 4, 12⟩
  | 7 => ⟨"7", 72, 66, 76, 6, 2, 10⟩
  | 8 => ⟨"8", 84, 79, 87, 6, 2, 10⟩
  | _ => ⟨"9-10", 88, 83, 91, 2, 0, 4⟩

def intervalJson (low high : Nat) : Value :=
  .obj #[("lower", Value.ofNat low), ("upper", Value.ofNat high)]

def Estimate.toJson (risk : Estimate) : Value :=
  .obj #[("scoreBand", .str risk.band),
    ("pfoAttributableFractionPercent", Value.ofNat risk.attributable),
    ("pfoAttributableFractionCiPercent", intervalJson risk.attributableLow risk.attributableHigh),
    ("twoYearStrokeTiaRecurrencePercent", Value.ofNat risk.recurrence),
    ("twoYearStrokeTiaRecurrenceCiPercent", intervalJson risk.recurrenceLow risk.recurrenceHigh)]

inductive Pascal where
  | unlikely | possible | probable
  deriving DecidableEq

def Pascal.code : Pascal → String
  | .unlikely => "unlikely"
  | .possible => "possible"
  | .probable => "probable"

def Pascal.label : Pascal → String
  | .unlikely => "improvável"
  | .possible => "possível"
  | .probable => "provável"

def Pascal.tone : Pascal → Tone
  | .unlikely => .neutral
  | .possible => .info
  | .probable => .warning

def Pascal.severity : Pascal → Severity
  | .unlikely => .none
  | .possible => .low
  | .probable => .moderate

def highRope (total : Nat) : Bool := decide (7 ≤ total)

def pascal (highScore hasRisk : Bool) : Pascal :=
  match highScore, hasRisk with
  | true, true => .probable
  | false, false => .unlikely
  | _, _ => .possible

def yesNo (answer : Bool) : String := if answer then "sim" else "não"

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let shown := JsonNum.ofNat total
  let highScore := highRope total
  let group := pascal highScore input.highRiskPfoFeature
  let risk := estimate total
  let items : Array BreakdownItem := (List.finRange 5).toArray.map fun index =>
    let observed := input.findings[index]
    {label := criteria[index].2, value := .str (yesNo observed), points := some (JsonNum.ofNat (point observed))}
  let ageItem : BreakdownItem :=
    { label := "Idade"
      value := .str ageBands[input.ageBand].2
      points := some (JsonNum.ofNat (agePoints input.ageBand)) }
  let pfoItem : BreakdownItem := {label := "Característica PFO de alto risco", value := .str (yesNo input.highRiskPfoFeature)}
  { title := "RoPE"
    value := .num shown
    unit := some "pontos"
    tone := group.tone
    metrics := some #[
      {label := "RoPE alto", value := .str (yesNo highScore)},
      {label := "PASCAL", value := .str group.label},
      {label := "Fração atribuível ao PFO (coorte RoPE)",
        value := .str s!"{risk.attributable}% (IC95% {risk.attributableLow}–{risk.attributableHigh}%)"},
      {label := "Recorrência AVC/AIT em 2 anos (com PFO)",
        value := .str s!"{risk.recurrence}% (IC95% {risk.recurrenceLow}–{risk.recurrenceHigh}%)"}]
    breakdown := some ((#[ageItem] ++ items).push pfoItem)
    interpretation :=
      { severity := group.severity
        summary := s!"RoPE {total}; classificação PASCAL {group.label} para AVC relacionado a PFO."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use em AVC criptogênico com PFO conhecido, junto com neurologia/cardiologia, anatomia do PFO e exclusão de mecanismos alternativos."]
        warnings := #[
          { level := .info
            message := "RoPE estima causalidade do PFO, não risco absoluto de recorrência nem indicação isolada de fechamento." },
          { level := .caution
            message := "Na coorte do RoPE, a fração atribuível pressupõe prevalência de FOP de 25% na população. A recorrência de AVC/AIT foi estimada em 1.324 participantes com FOP. São estimativas populacionais históricas." },
          { level := .info
            message := "A diretriz ESO 2024 recomenda discutir fechamento em 18–60 anos com AVC relacionado ao PFO (PASCAL possível/provável) após excluir outras causas. No Brasil, a SBAVC enfatiza investigação etiológica completa e decisão individual; não há um cutoff nacional independente do RoPE." }] }
    extraFields := #[("score", .num shown), ("pascalClass", .str group.code), ("riskEstimate", risk.toJson)] }

theorem score_at_most_10 (input : Input) : score input ≤ 10 := by
  have pointBound : ∀ answer, point answer ≤ 1 := by intro answer; cases answer <;> decide
  have a := pointBound input.findings[0]
  have b := pointBound input.findings[1]
  have c := pointBound input.findings[2]
  have d := pointBound input.findings[3]
  have e := pointBound input.findings[4]
  unfold score agePoints
  omega

theorem no_automatic_closure_order (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by simp [calculate]

theorem age_band_points : (List.finRange 6).map agePoints = [5, 4, 3, 2, 1, 0] := by decide

theorem estimates_within_intervals : ∀ n : Fin 11,
    let e := estimate n.val
    e.attributableLow ≤ e.attributable ∧ e.attributable ≤ e.attributableHigh ∧
    e.attributableHigh ≤ 100 ∧ e.recurrenceLow ≤ e.recurrence ∧
    e.recurrence ≤ e.recurrenceHigh ∧ e.recurrenceHigh ≤ 100 := by decide

theorem pascal_categories : pascal false false = .unlikely ∧ pascal true false = .possible ∧
    pascal false true = .possible ∧ pascal true true = .probable := by decide

theorem pascal_probable_iff (total : Nat) (hasRisk : Bool) :
    pascal (highRope total) hasRisk = .probable ↔ 7 ≤ total ∧ hasRisk = true := by
  by_cases high : 7 ≤ total <;> cases hasRisk <;> simp [pascal, highRope, high]

theorem estimate_for_top_two (total : Fin 11) (top : 9 ≤ total.val) :
    (estimate total.val).attributable = 88 ∧ (estimate total.val).recurrence = 2 := by
  have bound := total.isLt
  have highest : total.val = 9 ∨ total.val = 10 := by omega
  rcases highest with n | n <;> simp [n, estimate]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_10", "pascal_probable_requires_both_criteria", "top_cohort_estimates"]
    unverifiedScope := #[
      "The caller supplies PFO anatomy from echocardiography. The form preserves ESO 2024 excursion >10 mm, whereas the pooled PASCAL database used ≥10 mm.",
      "Cohort recurrence and attributable fractions do not validate an individual prognosis or closure indication."] }

def inputSchema : Value :=
  let ageSchema := .obj #[("type", .str "string"), ("oneOf", .arr (ageBands.toArray.map fun (code, label) =>
    Value.obj #[("const", .str code), ("title", .str label)]))]
  let pfoSchema := .obj #[("type", .str "boolean"), ("x-medcalc-display", .obj #[
    ("helper", .str "PASCAL (ESO 2024): grande shunt (>20 bolhas no átrio esquerdo na ETE) ou aneurisma do septo atrial (>10 mm de excursão a partir da linha média). Use o laudo do exame.")])]
  Schema.object (#[("ageBand", ageSchema), ("highRiskPfoFeature", pfoSchema)] ++
    criteria.toArray.map (fun (key, _) => (key, Schema.boolean)))

def evaluate (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe faixa etária, fatores clínicos e característica de PFO."
  | some parsed => okEnvelope calculatorId clinicalVersion verification (calculate parsed).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Kent DM, et al. An index to identify stroke-related vs incidental patent foramen ovale in cryptogenic stroke. Neurology. 2013;81:619–625. DOI: 10.1212/WNL.0b013e3182a08d59."
        url := "https://doi.org/10.1212/WNL.0b013e3182a08d59"
        version := "2013" },
      { id := "ref-2"
        citation := "Kent DM, et al. Pooled analysis of PFO closure trials, SCOPE. JAMA. 2021. PMCID: PMC8672231."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC8672231/"
        version := "2021" },
      { id := "ref-3"
        citation := "Caso V, et al. European Stroke Organisation guideline on the diagnosis and management of PFO after stroke. Eur Stroke J. 2024;9:800–834. DOI: 10.1177/23969873241247978."
        url := "https://doi.org/10.1177/23969873241247978"
        version := "2024" },
      { id := "scope-report"
        citation := "Kent DM, Saver JL, Kasner SE, et al. Evaluating Therapies to Prevent Future Stroke in Patients With Patent Foramen Ovale-Related Strokes — The SCOPE Study. PCORI. 2023."
        url := "https://www.ncbi.nlm.nih.gov/books/NBK592989/bin/Kent_RS-SCOPE-2019-001_Appendix_A.pdf"
        version := "2023; DOI: 10.25302/04.2023.RS.SCOPE2019001" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Escore RoPE. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/risco-de-embolia-paradoxal-rope.md", sha256 := "c7f29de5bcd16c2f2e0263578ef3373549e1ae1b1451bcaf4028976aae521c7e" } }
    ]
    claims := #[
      { id := "rope-score"
        kind := .formula
        statement := "RoPE soma cinco preditores clínicos/radiológicos e pontos por faixa etária adulta, variando de 0 a 10."
        sources := #[{ sourceId := "ref-3", locator := "Tabela 6, RoPE score, todos os componentes clínicos, radiológicos e a pontuação por idade" }, { sourceId := "ref-2", locator := "p. 2279, tabela 1, RoPE Score and PASCAL Classification System" }]
        declarations := #["MedCalc.Calculators.Rope.agePoints", "MedCalc.Calculators.Rope.criteria", "MedCalc.Calculators.Rope.score"]
        theorems := #["MedCalc.Calculators.Rope.age_band_points", "MedCalc.Calculators.Rope.score_at_most_10"]
        support := .sourceVerified
        notes := "Os cinco critérios de um ponto e as seis faixas etárias foram conferidos nas tabelas. Os limites de idade do escore começam em 18 anos." },
      { id := "historical-estimates"
        kind := .classification
        statement := "A fração atribuível ao FOP pressupõe prevalência populacional de 25%. A recorrência histórica de AVC/AIT em dois anos foi estimada entre participantes com FOP."
        sources := #[{ sourceId := "scope-report", locator := "Apêndice A2, p. 59, tabela 2, sete estratos e nota a" }, { sourceId := "ref-1", locator := "Tabela 5, PFO prevalence, attributable fraction, and estimated 2-year risk of stroke/TIA by point score strata" }]
        declarations := #["MedCalc.Calculators.Rope.estimate", "MedCalc.Calculators.Rope.Estimate.toJson", "MedCalc.Calculators.Rope.calculate"]
        theorems := #["MedCalc.Calculators.Rope.estimates_within_intervals", "MedCalc.Calculators.Rope.estimate_for_top_two"]
        support := .sourceVerified
        notes := "As sete linhas e os respectivos IC95% correspondem ao apêndice primário. A nota a atribui prevalência basal de FOP de 25% somente à fração atribuível. A recorrência de AVC ou AIT em dois anos foi estimada nos 1.324 participantes com FOP." },
      { id := "pascal-and-scope"
        kind := .domain
        statement := "PASCAL combina RoPE ≥7 com anatomia de alto risco; a aplicação exige AVC criptogênico com FOP e investigação etiológica apropriada."
        sources := #[{ sourceId := "ref-2", locator := "p. 2279, tabela 1 e nota sobre shunt e aneurisma" }, { sourceId := "ref-3", locator := "Tabela 7 e nota a, e PICO 2, indicação após excluir outras causas" }]
        declarations := #["MedCalc.Calculators.Rope.parseInput", "MedCalc.Calculators.Rope.highRope", "MedCalc.Calculators.Rope.pascal", "MedCalc.Calculators.Rope.calculate"]
        theorems := #["MedCalc.Calculators.Rope.pascal_categories", "MedCalc.Calculators.Rope.pascal_probable_iff"]
        support := .sourceVerified
        notes := "Com RoPE ≥7 e shunt grande ou aneurisma do septo, PASCAL é provável. Uma condição isolada dá possível, e nenhuma dá improvável. A ESO usa excursão septal >10 mm e o SCOPE usa ≥10 mm. O app recebe a classificação anatômica documentada." },
      { id := "no-closure-order"
        kind := .recommendation
        statement := "RoPE/PASCAL não emitem indicação automática de fechamento, antiagregação ou anticoagulação."
        sources := #[{ sourceId := "documentation-1", locator := "Orientação vigente e divergências" }]
        declarations := #["MedCalc.Calculators.Rope.calculate"]
        theorems := #["MedCalc.Calculators.Rope.no_automatic_closure_order"]
        support := .projectDecision
        notes := "O resultado requer discussão clínica e não resolve as divergências de recomendações entre sociedades." }
    ]
    publicDocs := #[
      { method := "RoPE e classificação PASCAL resumida para contexto de FOP após AVC criptogênico."
        population := "Adultos com FOP confirmado e investigação etiológica adequada; o escore não faz essa confirmação."
        variant := "RoPE Kent 2013 e PASCAL/SCOPE/ESO, sem algoritmo completo de seleção para fechamento."
        calculation := "Idade 18–29/30–39/40–49/50–59/60–69/≥70 dá 5/4/3/2/1/0; cada preditor favorável soma 1. Total 0–10. PASCAL combina RoPE ≥7 com anatomia de alto risco."
        thresholds := "Ambos presentes=provável; um=possível; nenhum=improvável. Tabela histórica exibe fração atribuível e recorrência em 2 anos com IC."
        interpretation := "Apoia discussão causal multidisciplinar; não autoriza fechamento, antiagregação ou anticoagulação."
        limitations := "Fração atribuível depende de prevalência assumida e não mede causalidade individual. Recorrência histórica não é risco após fechamento. Não substitui exclusão de outras causas."
        inputs := #[
          { label := "Idade", unit := "faixa adulta" },
          { label := "Sem HAS/diabetes/AVC-AIT/tabagismo; infarto cortical", unit := "cinco respostas" },
          { label := "Anatomia de alto risco do FOP", unit := "Sim/Não pelo laudo" }
        ]
        sources := #[
          { id := "scope2023"
            reference := .evidence "scope-report" (some "Kent et al. SCOPE Study. PCORI, 2023. Apêndice A2, tabela 2.") none
            role := "definition"
            supports := #["calculation", "thresholds", "interpretation", "population"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "As sete linhas incluem fração atribuível assumindo prevalência de FOP de 25% e recorrência de AVC/AIT em dois anos em 1.324 participantes com FOP." },
          { id := "eso-pfo2024"
            reference := .evidence "ref-3" (some "Caso et al. European Stroke Organisation guideline on PFO after stroke. Eur Stroke J. 2024;9:800–834.") none
            role := "definition"
            supports := #["method", "inputs", "thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabelas 6 e 7: escore de 0–10 e PASCAL conforme RoPE ≥7, shunt grande ou aneurisma do septo atrial." }
        ]
        correspondence :=
          { status := "matched"
            summary := "As sete linhas de estimativas históricas e seus IC95% conferem com o relatório SCOPE. As tabelas da ESO distinguem RoPE e classificação PASCAL." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let percent := (NumberRange.fromNats 0 100).schema true
  let interval := Schema.object #[("lower", percent), ("upper", percent)]
  { id := calculatorId
    name := "Escore RoPE"
    category := "neurology-stroke-coma"
    description := "RoPE e PASCAL após AVC criptogênico com PFO conhecido."
    clinicalVersion
    verification
    references := #[
      "Kent DM, et al. An index to identify stroke-related vs incidental patent foramen ovale in cryptogenic stroke. Neurology. 2013;81:619–625. DOI: 10.1212/WNL.0b013e3182a08d59.",
      "Kent DM, et al. Pooled analysis of PFO closure trials, SCOPE. JAMA. 2021. PMCID: PMC8672231.",
      "Caso V, et al. European Stroke Organisation guideline on the diagnosis and management of PFO after stroke. Eur Stroke J. 2024;9:800–834. DOI: 10.1177/23969873241247978.",
      "Kent DM, Saver JL, Kasner SE, et al. Evaluating Therapies to Prevent Future Stroke in Patients With Patent Foramen Ovale-Related Strokes — The SCOPE Study. PCORI. 2023."
    ]
    inputSchemaJson := inputSchema
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 10).schema true),
      ("pascalClass", Schema.stringEnum #["unlikely", "possible", "probable"]),
      ("riskEstimate", Schema.object #[
        ("scoreBand", Schema.stringEnum #["0-3", "4", "5", "6", "7", "8", "9-10"]),
        ("pfoAttributableFractionPercent", percent), ("pfoAttributableFractionCiPercent", interval),
        ("twoYearStrokeTiaRecurrencePercent", percent), ("twoYearStrokeTiaRecurrenceCiPercent", interval)])]
    scoreBands := #[
      { key := "rope-0-3", label := "Faixa histórica de RoPE 0–3",
        shortLabel := some "0–3", min := 0, max := 3, tone := .neutral },
      { key := "rope-4", label := "Faixa histórica de RoPE 4",
        shortLabel := some "4", min := 4, max := 4, tone := .neutral },
      { key := "rope-5", label := "Faixa histórica de RoPE 5",
        shortLabel := some "5", min := 5, max := 5, tone := .neutral },
      { key := "rope-6", label := "Faixa histórica de RoPE 6",
        shortLabel := some "6", min := 6, max := 6, tone := .neutral },
      { key := "rope-7", label := "Faixa histórica de RoPE 7",
        shortLabel := some "7", min := 7, max := 7, tone := .neutral },
      { key := "rope-8", label := "Faixa histórica de RoPE 8",
        shortLabel := some "8", min := 8, max := 8, tone := .neutral },
      { key := "rope-9-10", label := "Faixa histórica de RoPE 9–10",
        shortLabel := some "9–10", min := 9, max := 10, tone := .neutral }
    ]
    evaluate }

end MedCalc.Calculators.Rope
