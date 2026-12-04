module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Four

open MedCalc.Json MedCalc.Types

def calculatorId := "coma-four"
def clinicalVersion := "1.1.1"

structure Response where
  code : String
  label : String
  points : Fin 5
  deriving DecidableEq

structure Domain where
  key : String
  label : String
  initial : String
  responses : Array Response

def eye : Domain := ⟨"eye", "Olhos", "E", #[
  ⟨"tracking", "Pálpebras abertas ou abertas pelo examinador; rastreia ou pisca ao comando", 4⟩,
  ⟨"openNoTracking", "Pálpebras abertas, sem rastrear", 3⟩,
  ⟨"opensToVoice", "Abre os olhos ao chamado alto", 2⟩,
  ⟨"opensToPain", "Abre os olhos à dor", 1⟩,
  ⟨"none", "Sem abertura ocular", 0⟩
]⟩

def motor : Domain := ⟨"motor", "Motor", "M", #[
  ⟨"command", "Faz polegar para cima, punho fechado ou sinal de paz ao comando", 4⟩,
  ⟨"localizes", "Localiza dor", 3⟩,
  ⟨"flexion", "Resposta em flexão à dor", 2⟩,
  ⟨"extension", "Resposta em extensão à dor", 1⟩,
  ⟨"none", "Sem resposta motora à dor ou estado mioclônico generalizado", 0⟩
]⟩

def brainstem : Domain := ⟨"brainstem", "Tronco encefálico", "B", #[
  ⟨"allPresent", "Reflexos pupilar e corneano presentes", 4⟩,
  ⟨"onePupilFixed", "Uma pupila dilatada e fixa", 3⟩,
  ⟨"pupilOrCornealAbsent", "Reflexo pupilar ou corneano ausente", 2⟩,
  ⟨"pupilAndCornealAbsent", "Reflexos pupilar e corneano ausentes", 1⟩,
  ⟨"absentReflexes", "Reflexos pupilar, corneano e tosse ausentes", 0⟩
]⟩

def respiration : Domain := ⟨"respiration", "Respiração", "R", #[
  ⟨"regularNotIntubated", "Não intubado, respiração regular", 4⟩,
  ⟨"cheyneStokes", "Não intubado, Cheyne-Stokes", 3⟩,
  ⟨"irregularNotIntubated", "Não intubado, respiração irregular", 2⟩,
  ⟨"aboveVentilatorRate", "Intubado, respira acima da frequência do ventilador", 1⟩,
  ⟨"atVentilatorRateOrApnea", "Respira na frequência do ventilador ou está em apneia", 0⟩
]⟩

def Domain.parseResponse (domain : Domain) (code : String) : Option (Option Response) :=
  if code == "not-testable" then some none
  else (domain.responses.find? (·.code == code)).map some

structure Input where
  eye : Option Response
  motor : Option Response
  brainstem : Option Response
  respiration : Option Response

def parseInput (input : Value) : Option Input := do
  let eye ← (input.getStr? eye.key).bind eye.parseResponse
  let motor ← (input.getStr? motor.key).bind motor.parseResponse
  let brainstem ← (input.getStr? brainstem.key).bind brainstem.parseResponse
  let respiration ← (input.getStr? respiration.key).bind respiration.parseResponse
  return { eye, motor, brainstem, respiration }

def total (input : Input) : Option Nat := do
  let e ← input.eye
  let m ← input.motor
  let b ← input.brainstem
  let r ← input.respiration
  return e.points.val + m.points.val + b.points.val + r.points.val

def maxScore : Nat := 16

def calculate (input : Input) : SimpleClinicalResult :=
  let score := total input
  let rows := #[(eye, input.eye), (motor, input.motor), (brainstem, input.brainstem),
    (respiration, input.respiration)]
  let components := String.intercalate " " (rows.toList.map fun (domain, response) =>
    domain.initial ++ (response.map fun item => toString item.points.val).getD "NT")
  let breakdown := rows.map fun (domain, response) =>
    let label := (response.map Response.label).getD "Não testável"
    { label := domain.label, value := .str label
      points := response.map fun item => JsonNum.ofNat item.points.val }
  let extraFields : Array (String × Value) := #[
    ("score", (score.map Value.ofNat).getD .null),
    ("maxScore", Value.ofNat maxScore),
    ("isComplete", .bool score.isSome),
    ("notation", .str ((score.map fun n => s!"FOUR {n}: {components}").getD components))
  ]
  match score with
  | none =>
    { title := "FOUR"
      value := .str "NT"
      tone := .warning
      breakdown := some breakdown
      interpretation :=
        { severity := .none
          summary := s!"{components}: total FOUR não calculado porque há domínio NT."
          recommendationLevel := .notApplicable
          recommendations := #["Registre os domínios observáveis e o motivo de NT; não converta NT em zero."]
          warnings := #[{
            level := .caution
            message := "Sedação, bloqueio neuromuscular, trauma ocular e outras interferências devem ser documentados. Um domínio não testável impede o total."
          }] }
      extraFields }
  | some n =>
    { title := "FOUR"
      value := .num (JsonNum.ofNat n)
      unit := some "pontos"
      tone := .info
      breakdown := some breakdown
      interpretation :=
        { severity := .none
          summary := s!"FOUR {n}/{maxScore}; interprete os quatro componentes e a evolução seriada."
          recommendationLevel := .notApplicable
          recommendations := #[
            "Use para comunicação neurológica seriada, integrando causa do coma, sedação, pupilas e ventilação."
          ]
          warnings := #[{
            level := .info
            message := "Não há faixas universais de gravidade no instrumento original. O total não substitui os quatro domínios, avaliação neurológica ou investigação da etiologia do coma."
          }] }
      extraFields }

theorem table_one_points :
    [eye, motor, brainstem, respiration].map
      (fun domain => domain.responses.toList.map (fun response => (response.code, response.points.val))) =
      [[("tracking", 4), ("openNoTracking", 3), ("opensToVoice", 2), ("opensToPain", 1), ("none", 0)],
       [("command", 4), ("localizes", 3), ("flexion", 2), ("extension", 1), ("none", 0)],
       [("allPresent", 4), ("onePupilFixed", 3), ("pupilOrCornealAbsent", 2), ("pupilAndCornealAbsent", 1),
        ("absentReflexes", 0)],
       [("regularNotIntubated", 4), ("cheyneStokes", 3), ("irregularNotIntubated", 2),
        ("aboveVentilatorRate", 1), ("atVentilatorRateOrApnea", 0)]] := by
  simp [eye, motor, brainstem, respiration] <;> decide

theorem intubated_respiration_is_scored :
    (respiration.parseResponse "aboveVentilatorRate").map (Option.map (·.points.val)) = some (some 1) ∧
    (respiration.parseResponse "atVentilatorRateOrApnea").map (Option.map (·.points.val)) =
      some (some 0) := by decide

theorem reported_nt_is_not_zero (domain : Domain) : domain.parseResponse "not-testable" = some none := by
  simp [Domain.parseResponse]

theorem total_is_sum (e m b r : Response) :
    total ⟨some e, some m, some b, some r⟩ = some (e.points.val + m.points.val + b.points.val + r.points.val) := by
  rfl

theorem total_absent_iff_unassessable (input : Input) :
    total input = none ↔
      input.eye = none ∨ input.motor = none ∨ input.brainstem = none ∨ input.respiration = none := by
  cases eye : input.eye <;> cases motor : input.motor <;> cases brainstem : input.brainstem <;>
    cases breathing : input.respiration <;> simp [total, eye, motor, brainstem, breathing]

theorem total_at_most_sixteen (input : Input) (n : Nat) (computed : total input = some n) : n ≤ 16 := by
  cases eye : input.eye with
  | none => simp [total, eye] at computed
  | some e =>
    cases motor : input.motor with
    | none => simp [total, eye, motor] at computed
    | some m =>
      cases brainstem : input.brainstem with
      | none => simp [total, eye, motor, brainstem] at computed
      | some b =>
        cases breathing : input.respiration with
        | none => simp [total, eye, motor, brainstem, breathing] at computed
        | some r =>
          have eyeBound := e.points.isLt
          have motorBound := m.points.isLt
          have brainstemBound := b.points.isLt
          have respirationBound := r.points.isLt
          simp [total, eye, motor, brainstem, breathing] at computed
          omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "wijdicks_table_one_points_for_all_domain_responses",
      "intubated_respiration_rows_have_one_and_zero_points",
      "explicit_nt_is_not_zero",
      "complete_total_sums_four_components",
      "total_absent_if_and_only_if_any_domain_is_not_testable",
      "total_at_most_sixteen"
    ]
    unverifiedScope := #[
      "Wijdicks Table 1 supplies the four graded domains and ventilated respiration rows. MedCalc suppresses totals for explicitly untestable domains as a clinical safety policy.",
      "The examiner determines the best observable responses. Bedside assessment, applicability and Portuguese interpretation wording are outside the formal proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe os quatro domínios do FOUR."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Wijdicks EFM, et al. Ann Neurol. 2005;58(4):585–593. Table 1. https://doi.org/10.1002/ana.20611"
      url := "https://doi.org/10.1002/ana.20611"
      version := "Ano(s) explicitado(s) na referência: 2005" },
    { id := "reference-2"
      citation := "Iyer VN, et al. Validity of the FOUR Score Coma Scale in the Medical Intensive Care Unit. Mayo Clin Proc. 2009;84(8):694–701. https://pmc.ncbi.nlm.nih.gov/articles/PMC2719522/"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC2719522/"
      version := "Iyer et al., Mayo Clin Proc. 2009;84(8):694–701" },
    { id := "documentation-1"
      citation := "Registro interno MedCalc: Escala de Coma FOUR. Não equivale a conferência independente das fontes citadas."
      url := ""
      version := "Nota interna do repositório (integridade conferida por SHA-256)"
      artifact := some { path := "docs/clinical-references/medcalc/references/coma-four.md", sha256 := "49b31a72a030b0dcea532ded0fe1cec0ecebc25e67cbaa43f19ed68577ef8037" } }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "FOUR agrega resposta ocular, motora, reflexos de tronco e respiração; cada domínio varia de 0 a 4 e o total completo de 0 a 16."
      sources := #[{ sourceId := "reference-2", locator := "Abstract e descrição da escala no Methods" }]
      declarations := #["MedCalc.Calculators.Four.eye", "MedCalc.Calculators.Four.motor", "MedCalc.Calculators.Four.brainstem", "MedCalc.Calculators.Four.respiration", "MedCalc.Calculators.Four.total", "MedCalc.Calculators.Four.maxScore"]
      theorems := #["MedCalc.Calculators.Four.total_is_sum", "MedCalc.Calculators.Four.total_at_most_sixteen"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Artigo primário de validação de Iyer 2009. Conferidos os quatro domínios e a amplitude; esta conferência não cobre cada descritor da tabela original de 2005." },
    { id := "classification-2"
      kind := .classification
      statement := "Os quatro domínios têm cinco categorias. No domínio respiratório R1 corresponde a respirar acima da frequência do ventilador e R0 corresponde à frequência do ventilador ou apneia."
      sources := #[{ sourceId := "reference-2", locator := "Figura 1, p. 696, legenda completa dos quatro domínios, de E4 a R0" }]
      declarations := #["MedCalc.Calculators.Four.eye", "MedCalc.Calculators.Four.motor", "MedCalc.Calculators.Four.brainstem", "MedCalc.Calculators.Four.respiration"]
      theorems := #["MedCalc.Calculators.Four.table_one_points", "MedCalc.Calculators.Four.intubated_respiration_is_scored"]
      support := .sourceVerified
      notes := "Os vinte descritores foram comparados à figura publicada pela equipe do FOUR. O padrão R1 envolve respiração acima do ventilador. R0 abrange respiração na frequência do ventilador ou apneia." },
    { id := "domain-3"
      kind := .domain
      statement := "Quando um domínio não pode ser avaliado, o app registra NT e suprime o total; NT não recebe zero."
      sources := #[{ sourceId := "documentation-1", locator := "Escopo implementado, extensão NT" }]
      declarations := #["MedCalc.Calculators.Four.Domain.parseResponse", "MedCalc.Calculators.Four.total", "MedCalc.Calculators.Four.calculate"]
      theorems := #["MedCalc.Calculators.Four.reported_nt_is_not_zero", "MedCalc.Calculators.Four.total_absent_iff_unassessable"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. A alternativa NT é uma política conservadora de dados incompletos, não um novo componente da escala publicada." }
  ]
  publicDocs := #[
    { toolId := some "coma-four"
      method := "FOUR: avaliação ocular, motora, tronco encefálico e respiração."
      population := "Avaliação de coma em pacientes críticos; a derivação citada estudou UTI."
      variant := "FOUR 2005, sem componente verbal e sem conversão para GCS."
      calculation := "Soma dos quatro domínios, 0–16. Qualquer NT suprime o total."
      thresholds := "Sem faixas universais de gravidade. Respirar acima da frequência do ventilador vale 1. Respirar na frequência do ventilador ou estar em apneia vale 0."
      interpretation := "Comunicar componentes e trajetória; não gerar conduta ou prognóstico individual pelo total."
      limitations := "Sedação, bloqueio e limitação do exame precisam de registro. NT é extensão conservadora do produto, não categoria numérica original."
      inputs := #[
        { label := "Olhos, motor, tronco, respiração", unit := "0–4 por domínio ou NT" }
      ]
      sources := #[
        { id := "four2005"
          reference := .publicContext "Wijdicks et al. Ann Neurol. 2005;58:585–593." (some "https://pubmed.ncbi.nlm.nih.gov/16178024/")
          role := "definition"
          supports := #["method", "population", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "O estudo de derivação descreve os quatro domínios e a avaliação em 120 pacientes." },
        { id := "iyer2009"
          reference := .evidence "reference-2" (some "Iyer et al. Validity of the FOUR Score Coma Scale in the Medical Intensive Care Unit. Mayo Clin Proc. 2009;84:694–701.") none
          role := "definition"
          supports := #["inputs", "calculation", "thresholds", "interpretation"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "A figura 1 reproduz todas as opções dos quatro domínios. R1 corresponde a respirar acima da frequência do ventilador e R0 a respirar na frequência do ventilador ou estar em apneia." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Os 20 descritores e a soma 0–16 conferem com a figura da equipe original. O aplicativo conserva os componentes disponíveis e suprime o total quando há um NT." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreBounds : Array (String × Value) := #[("minimum", Value.ofNat 0), ("maximum", Value.ofNat maxScore)]
  let score := Value.obj (#[("type", .str "integer")] ++ scoreBounds)
  let nullableScore := Value.obj (#[("type", .arr #[.str "integer", .str "null"])] ++ scoreBounds)
  { id := calculatorId
    name := "Escala de Coma FOUR"
    category := "neurology-stroke-coma"
    description := "FOUR 0–16 por olhos, motor, tronco e respiração; intubação explícita e total suprimido com NT"
    clinicalVersion := clinicalVersion
    verification
    references := #[
      "Wijdicks EFM, et al. Ann Neurol. 2005;58(4):585–593. Table 1. https://doi.org/10.1002/ana.20611",
      "Iyer VN, et al. Validity of the FOUR Score Coma Scale in the Medical Intensive Care Unit. Mayo Clin Proc. 2009;84(8):694–701. https://pmc.ncbi.nlm.nih.gov/articles/PMC2719522/"
    ]
    inputSchemaJson := Schema.object (#[eye, motor, brainstem, respiration].map fun domain =>
      (domain.key, Schema.stringEnum ((domain.responses.map Response.code).push "not-testable")))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", nullableScore), ("maxScore", .obj #[("const", Value.ofNat maxScore)]),
      ("isComplete", Schema.boolean), ("notation", Schema.string)
    ] (valueSchema := .obj #[("oneOf", .arr #[score, Schema.stringEnum #["NT"]])])
    evaluate := evaluateJson }

end MedCalc.Calculators.Four
