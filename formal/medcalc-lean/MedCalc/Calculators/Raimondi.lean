module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Raimondi

open MedCalc.Json MedCalc.Types

def calculatorId := "raimondi-coma"
def clinicalVersion := "1.2.0"

structure Response (maximum : Nat) where
  score : Nat
  valid : 1 ≤ score ∧ score ≤ maximum
  label : String

def ocularOptions : Array (Response 4) := #[
  ⟨4, by decide, "Segue objeto com os olhos"⟩,
  ⟨3, by decide, "Motricidade ocular preservada e pupilas reativas"⟩,
  ⟨2, by decide, "Pupilas fixas ou motricidade ocular prejudicada"⟩,
  ⟨1, by decide, "Pupilas fixas e motricidade ocular paralisada"⟩
]

def verbalRespirationOptions : Array (Response 3) := #[
  ⟨3, by decide, "Choro preservado"⟩,
  ⟨2, by decide, "Respiração espontânea"⟩,
  ⟨1, by decide, "Apneia"⟩
]

def motorOptions : Array (Response 4) := #[
  ⟨4, by decide, "Flexiona e estende membros"⟩,
  ⟨3, by decide, "Retira ao estímulo doloroso"⟩,
  ⟨2, by decide, "Hipertonia"⟩,
  ⟨1, by decide, "Flacidez"⟩
]

structure Input where
  ageMonths : Nat
  ageRange : 1 ≤ ageMonths ∧ ageMonths ≤ 36
  ocular : Option (Response 4)
  verbalRespiration : Option (Response 3)
  motor : Option (Response 4)

def findResponse (responses : Array (Response maximum)) (score : Int) : Option (Response maximum) :=
  responses.find? (fun response => Int.ofNat response.score == score)

def parseComponent (responses : Array (Response maximum)) (input : Value) (key : String) :
    Option (Option (Response maximum)) :=
  match input.getField? key with
  | some (.str "not-testable") => some none
  | some (.num n) => (n.toInt?.bind (findResponse responses)).map some
  | _ => none

def parseInput (input : Value) : Option Input := do
  if input.getBool? "closedHeadInjury" ≠ some true then none else
    let rawAge ← input.getInt? "ageMonths"
    let age := rawAge.toNat
    if bounds : 1 ≤ age ∧ age ≤ 36 then
      let ocular ← parseComponent ocularOptions input "ocular"
      let verbalRespiration ← parseComponent verbalRespirationOptions input "verbalRespiration"
      let motor ← parseComponent motorOptions input "motor"
      return ⟨age, bounds, ocular, verbalRespiration, motor⟩
    else none

def total (input : Input) : Option Nat := do
  let ocular ← input.ocular
  let verbalRespiration ← input.verbalRespiration
  let motor ← input.motor
  return ocular.score + verbalRespiration.score + motor.score

private def notationFor (initial : String) (response : Option (Response maximum)) : String :=
  initial ++ (response.map fun item => toString item.score).getD "NT"

private def breakdownFor (label : String) (response : Option (Response maximum)) : BreakdownItem :=
  { label
    value := .str ((response.map Response.label).getD "NT")
    points := response.map fun item => JsonNum.ofNat item.score }

def calculate (input : Input) : SimpleClinicalResult :=
  let score := total input
  let components := s!"{notationFor "O" input.ocular} {notationFor "CR" input.verbalRespiration} {notationFor "M" input.motor}"
  let breakdown := #[
    { label := "Idade", value := .num (JsonNum.ofNat input.ageMonths), unit := some "meses" },
    { label := "População", value := .str "TCE fechado (população original)" },
    breakdownFor "Resposta ocular" input.ocular,
    breakdownFor "Choro/respiração" input.verbalRespiration,
    breakdownFor "Resposta motora" input.motor
  ]
  let extraFields := #[
    ("score", (score.map Value.ofNat).getD .null),
    ("isComplete", .bool score.isSome),
    ("notation", .str ((score.map fun n => s!"Raimondi {n}: {components}").getD components))
  ]
  match score with
  | none =>
    { title := "Escala de Raimondi"
      value := .str "NT"
      tone := .warning
      breakdown := some breakdown
      interpretation :=
        { severity := .none
          summary := s!"{components}: total não calculado porque há componente NT."
          recommendationLevel := .notApplicable
          recommendations := #[
            "Registre os componentes observáveis e o fator que impediu o exame; não impute a pior resposta."
          ]
          warnings := #[{
            level := .caution
            message := "A escala original não definiu uma regra para NT. Sedação, bloqueio neuromuscular, trauma ocular e ventilação devem ser documentados e impedem um total fabricado."
          }] }
      extraFields }
  | some n =>
    { title := "Escala de Raimondi"
      value := .num (JsonNum.ofNat n)
      unit := some "pontos"
      tone := .info
      breakdown := some breakdown
      interpretation :=
        { severity := .none
          summary := s!"Raimondi {n}/11; interprete os três componentes no contexto do TCE fechado."
          recommendationLevel := .notApplicable
          recommendations := #[
            "Preserve a notação por componentes; o estudo original correlacionou o escore de admissão com desfecho."
          ]
          warnings := #[{
            level := .caution
            message := "Não foram localizados cutoffs terapêuticos nem recomendação oficial atual para uso preferencial. Não substitui Glasgow pediátrica, exame neurológico ou decisão de via aérea."
          }] }
      extraFields }

theorem requires_confirmed_closed_head_injury (input : Value)
    (notConfirmed : input.getBool? "closedHeadInjury" ≠ some true) : parseInput input = none := by
  simp [parseInput, notConfirmed]

theorem rejects_age_outside_original_cohort (input : Value) (age : Int)
    (observed : input.getInt? "ageMonths" = some age) (outside : age < 1 ∨ 36 < age) :
    parseInput input = none := by
  by_cases confirmed : input.getBool? "closedHeadInjury" = some true
  · have invalid : ¬ (1 ≤ age.toNat ∧ age.toNat ≤ 36) := by omega
    have confirmedGuard : ¬ (input.getBool? "closedHeadInjury" ≠ some true) :=
      fun mismatch => mismatch confirmed
    unfold parseInput
    rw [ite_eq_right confirmedGuard, observed]
    change (if bounds : 1 ≤ age.toNat ∧ age.toNat ≤ 36 then _ else none) = none
    exact dite_eq_right invalid
  · exact requires_confirmed_closed_head_injury input confirmed

theorem scope_of_source_response_tables :
    ocularOptions.toList.map Response.score = [4, 3, 2, 1] ∧
    verbalRespirationOptions.toList.map Response.score = [3, 2, 1] ∧
    motorOptions.toList.map Response.score = [4, 3, 2, 1] := by
  simp [ocularOptions, verbalRespirationOptions, motorOptions]

theorem source_ocular_or_and_distinction :
    (findResponse ocularOptions 2).map Response.label = some "Pupilas fixas ou motricidade ocular prejudicada" ∧
    (findResponse ocularOptions 1).map Response.label = some "Pupilas fixas e motricidade ocular paralisada" := by
  decide

theorem total_absent_iff_any_component_is_not_testable (input : Input) :
    total input = none ↔ input.ocular = none ∨ input.verbalRespiration = none ∨ input.motor = none := by
  cases ocular : input.ocular <;> cases verbal : input.verbalRespiration <;> cases motor : input.motor <;>
    simp [total, ocular, verbal, motor]

theorem total_is_sum_of_observed_responses (input : Input)
    (ocular : Response 4) (verbal : Response 3) (motor : Response 4)
    (o : input.ocular = some ocular) (v : input.verbalRespiration = some verbal)
    (m : input.motor = some motor) :
    total input = some (ocular.score + verbal.score + motor.score) := by
  simp [total, o, v, m]

theorem complete_total_bounds (input : Input) (n : Nat) (present : total input = some n) :
    3 ≤ n ∧ n ≤ 11 := by
  cases o : input.ocular with
  | none => simp [total, o] at present
  | some ocular =>
    cases v : input.verbalRespiration with
    | none => simp [total, o, v] at present
    | some verbal =>
      cases m : input.motor with
      | none => simp [total, o, v, m] at present
      | some motor =>
        have ocularBound := ocular.valid
        have verbalBound := verbal.valid
        have motorBound := motor.valid
        simp [total, o, v, m] at present
        omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "confirmed_closed_head_injury_required",
      "rejects_ages_outside_original_cohort_interval",
      "published_response_point_ranges",
      "ocular_two_and_one_labels_distinguish_either_from_both_findings",
      "total_absent_iff_an_observation_is_not_testable",
      "total_is_sum_of_three_observations",
      "complete_total_between_three_and_eleven"
    ]
    unverifiedScope := #[
      "The primary abstract documents three domains and its 1–36 month closed-head injury cohort. Exact score rows were checked in published reproductions of the table; the publisher restricts the original full text.",
      "The score does not infer clinical observations. The explicit NT state is a MedCalc safety convention and prognostic interpretation is outside the formal proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe componentes válidos da escala de Raimondi."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

private def range (minimum maximum : Nat) (nullable : Bool := false) : Value :=
  let type := if nullable then .arr #[.str "integer", .str "null"] else .str "integer"
  .obj #[("type", type), ("minimum", Value.ofNat minimum), ("maximum", Value.ofNat maximum)]

private def componentSchema (choices : Array (Response maximum)) : Value :=
  let scored := choices.map fun option =>
    Value.obj #[("const", Value.ofNat option.score), ("title", .str option.label)]
  .obj #[("oneOf", .arr (scored.push (.obj #[("const", .str "not-testable")])))]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Raimondi AJ, Hirschauer J. Childs Brain. 1984;11(1):12–35. https://doi.org/10.1159/000120157"
        url := "https://doi.org/10.1159/000120157"
        version := "1984" },
      { id := "ref-2"
        citation := "Brookes MT. Paediatric Head Injury: Decisions in the Accident and Emergency Department. University of Liverpool, 1997. Vol. II, p. 316, Table 3(b)(iii)."
        url := "https://livrepository.liverpool.ac.uk/3175219/1/367030_Vol2.pdf"
        version := "1997, tese de MD, vol. II" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Escala de Raimondi (coma). Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/raimondi-coma.md", sha256 := "841050bf60858103ca87e8f1eaf25660a3af2867f6a7e1a0de4d973d9c85e962" } }
    ]
    claims := #[
      { id := "childrens-coma-score"
        kind := .formula
        statement := "A escala soma componentes ocular 1–4, verbal/respiratório 1–3 e motor 1–4; o descritor ocular diferencia combinação OR de pupilas/motilidade na categoria 2 e AND na categoria 1."
        sources := #[{ sourceId := "ref-2", locator := "Volume II, p. 316, tabela 3(b)(iii), linhas ocular, verbal e motor" }]
        declarations := #["MedCalc.Calculators.Raimondi.ocularOptions", "MedCalc.Calculators.Raimondi.verbalRespirationOptions", "MedCalc.Calculators.Raimondi.motorOptions", "MedCalc.Calculators.Raimondi.total"]
        theorems := #["MedCalc.Calculators.Raimondi.source_ocular_or_and_distinction", "MedCalc.Calculators.Raimondi.complete_total_bounds"]
        support := .sourceVerified
        notes := "Os onze descritores e pontos correspondem à reprodução publicada por Brookes. Ocular 2 usa pupilas fixas ou motricidade prejudicada, enquanto ocular 1 exige pupilas fixas e paralisia. O resumo do artigo de 1984 permite conferir a população, mas não traz a tabela original." },
      { id := "original-cohort"
        kind := .domain
        statement := "O recorte representado é criança de 1 a 36 meses com traumatismo craniano fechado confirmado."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, Methods: crianças de 1 a 36 meses com traumatismo craniano fechado, admitidas de 1959 a 1978" }]
        declarations := #["MedCalc.Calculators.Raimondi.parseInput"]
        theorems := #["MedCalc.Calculators.Raimondi.requires_confirmed_closed_head_injury", "MedCalc.Calculators.Raimondi.rejects_age_outside_original_cohort", "MedCalc.Calculators.Raimondi.scope_of_source_response_tables"]
        support := .sourceVerified
        notes := "A faixa etária, o tipo de trauma e o delineamento retrospectivo foram conferidos no resumo disponível na editora. A aplicação atual em outros tipos de coma não foi investigada nesse estudo." },
      { id := "not-testable"
        kind := .implementation
        statement := "A extensão NT mantém o componente não mensurável e suprime o total; o produto não inventa faixas prognósticas."
        sources := #[{ sourceId := "documentation-1", locator := "Dados não testáveis e interpretação" }]
        declarations := #["MedCalc.Calculators.Raimondi.parseComponent", "MedCalc.Calculators.Raimondi.total", "MedCalc.Calculators.Raimondi.calculate"]
        theorems := #["MedCalc.Calculators.Raimondi.total_absent_iff_any_component_is_not_testable", "MedCalc.Calculators.Raimondi.total_is_sum_of_observed_responses"]
        support := .projectDecision
        notes := "NT é uma extensão de tratamento de dados ausentes do produto, não uma categoria numérica do instrumento original. Suprimir o total evita atribuir a pontuação mínima a um componente não examinado; essa decisão não valida um prognóstico alternativo." }
    ]
    publicDocs := #[
      { toolId := some "raimondi-coma"
        method := "Children’s Coma Score histórico de Raimondi/Hirschauer."
        population := "Idade 1–36 meses e traumatismo craniano fechado, ambos exigidos."
        variant := "Raimondi 1984 para lactentes/crianças pequenas com TCE fechado."
        calculation := "Soma completa 3–11; O2 usa pupilas fixas OU motricidade prejudicada; O1 exige ambas condições. Qualquer NT suprime total."
        thresholds := "Não há bandas prognósticas/terapêuticas implementadas."
        interpretation := "Descrição histórica da resposta; não substitui avaliação especializada ou Glasgow pediátrica."
        limitations := "Coorte retrospectiva antiga; não há regra original de NT, adicionada conservadoramente. Os descritores provêm da reprodução da tabela por Brookes (1997)."
        inputs := #[
          { label := "Idade", unit := "meses inteiros" },
          { label := "TCE fechado", unit := "confirmado" },
          { label := "Ocular/motor/choro-respiração", unit := "1–4/1–4/1–3 ou NT" }
        ]
        sources := #[
          { id := "raimondi1984"
            reference := .publicContext "Raimondi e Hirschauer. Head injury in the infant and toddler. Childs Brain. 1984;11:12–35." (some "https://pubmed.ncbi.nlm.nih.gov/6705608/")
            role := "definition"
            supports := #["method", "population", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Coorte retrospectiva de crianças de 1–36 meses com TCE fechado, admitidas de 1959 a 1978." },
          { id := "brookes1997"
            reference := .evidence "ref-2" (some "Brookes MT. Paediatric Head Injury. University of Liverpool, 1997. Vol. II.") none
            role := "definition"
            supports := #["inputs", "calculation", "thresholds", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 3(b)(iii), p. 316. A reprodução apresenta 4 opções oculares, 3 verbais/respiratórias e 4 motoras. Ocular 2 aceita alteração pupilar ou ocular; ocular 1 exige ambas." }
        ]
        correspondence :=
          { status := "matched"
            summary := "O resumo primário confirma a população. Os 11 descritores foram comparados à reprodução acadêmica da tabela de 1984; o tratamento de NT pertence ao aplicativo." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escala de Raimondi (coma)"
    category := "neurology-stroke-coma"
    description := "Children’s Coma Score de Raimondi para TCE fechado em crianças de 1 a 36 meses"
    clinicalVersion := clinicalVersion
    verification
    references := #[
      "Raimondi AJ, Hirschauer J. Childs Brain. 1984;11(1):12–35. https://doi.org/10.1159/000120157",
      "Brookes MT. Paediatric Head Injury: Decisions in the Accident and Emergency Department. University of Liverpool, 1997. Vol. II, p. 316, Table 3(b)(iii)."
    ]
    inputSchemaJson := Schema.object #[
      ("ageMonths", range 1 36), ("closedHeadInjury", .obj #[("const", .bool true)]),
      ("ocular", componentSchema ocularOptions),
      ("verbalRespiration", componentSchema verbalRespirationOptions),
      ("motor", componentSchema motorOptions)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", range 3 11 true), ("isComplete", Schema.boolean), ("notation", Schema.string)
    ] (valueSchema := .obj #[("oneOf", .arr #[range 3 11, Schema.stringEnum #["NT"]])])
    evaluate := evaluateJson }

end MedCalc.Calculators.Raimondi
