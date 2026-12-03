module

public import MedCalc.Calculators.GlasgowComa

public section

namespace MedCalc.Calculators.GlasgowPupil

open MedCalc.Json MedCalc.Types MedCalc.Calculators.GlasgowComa

def calculatorId := "glasgow-com-resposta-pupilar"
def clinicalVersion := "1.2.0"

structure Input where
  components : Components
  nonreactivePupils : Option (Fin 3)

private def parsePupils (input : Value) : Option (Option (Fin 3)) :=
  match input.getField? "unreactivePupils" with
  | some (.str "not-testable") => some none
  | some (.num n) => do
    let raw ← n.toInt?
    if bound : 0 ≤ raw ∧ raw.toNat < 3 then some (some ⟨raw.toNat, bound.2⟩) else none
  | _ => none

def parseInput (input : Value) : Option Input := do
  if input.getBool? "adultTraumaticBrainInjury" = some true then
    let components ← parseComponents input
    let nonreactivePupils ← parsePupils input
    return { components, nonreactivePupils }
  else none

def adjustedScore (gcsScore : Option Nat) (pupilReactivityScore : Option Nat) : Option Nat := do
  let gcs ← gcsScore
  let prs ← pupilReactivityScore
  return gcs - prs

private def displayScore (score : Option Nat) : DisplayValue :=
  (score.map fun n => .num (JsonNum.ofNat n)).getD (.str "NT")

private def scoreMetric (label unit : String) (score : Option Nat) : ResultMetric :=
  { label
    value := displayScore score
    unit := score.map fun _ => unit }

def calculate (input : Input) : SimpleClinicalResult :=
  let gcsScore := input.components.total
  let prs := input.nonreactivePupils.map Fin.val
  let gcsp := adjustedScore gcsScore prs
  let components := input.components.notation
  let pupilNotation := (prs.map toString).getD "NT"
  let formattedNotation := s!"{formatTotal gcsScore components}; PRS {pupilNotation}; GCS-P {(gcsp.map toString).getD "NT"}"
  let breakdown := #[
    input.components.eye.breakdown "Abertura ocular",
    input.components.verbal.breakdown "Resposta verbal",
    input.components.motor.breakdown "Resposta motora",
    { label := "Pupilas não reagentes"
      value := displayScore prs
      points := prs.map fun n => JsonNum.ofInt (-(Int.ofNat n)) }
  ]
  let extraFields := #[
    ("gcsScore", nullableNat gcsScore),
    ("pupilReactivityScore", nullableNat prs),
    ("gcspScore", nullableNat gcsp),
    ("isComplete", Value.bool gcsp.isSome),
    ("notation", .str formattedNotation)
  ]
  match gcsScore, prs, gcsp with
  | some gcs, some pupilCount, some score =>
    { title := "GCS-P"
      value := displayScore gcsp
      unit := some "pontos"
      tone := .info
      metrics := some #[scoreMetric "GCS clássico" "pontos" gcsScore, scoreMetric "PRS" "pontos subtraídos" prs]
      breakdown := some breakdown
      interpretation :=
        { severity := .none
          summary := s!"GCS {gcs} - PRS {pupilCount} = GCS-P {score}."
          recommendationLevel := .notApplicable
          recommendations := #[
            "Use o GCS-P como índice prognóstico em TCE, preservando GCS e resposta pupilar separadamente na avaliação seriada."
          ]
          warnings := #[{
            level := .caution
            message := "Derivado como índice prognóstico em adultos com TCE. Não há faixas terapêuticas implementadas; preserve GCS e pupilas separadamente e não use o índice isolado para limitar tratamento."
          }] }
      extraFields }
  | _, _, _ =>
    { title := "GCS-P"
      value := .str "NT"
      tone := .warning
      metrics := some #[scoreMetric "GCS clássico" "pontos" gcsScore, scoreMetric "PRS" "pontos" prs]
      breakdown := some breakdown
      interpretation :=
        { severity := .none
          summary := s!"{components}; PRS {pupilNotation}: GCS-P não calculado."
          recommendationLevel := .notApplicable
          recommendations := #[
            "Registre os componentes GCS disponíveis e o PRS separadamente; documente cada fator que tornou o exame NT."
          ]
          warnings := #[{
            level := .caution
            message := "O GCS-P exige total GCS e reatividade pupilar válidos. Não impute 1 ou 0 a componente/pupila NT para produzir o índice."
          }] }
      extraFields }

theorem requires_explicit_adult_tbi_context (input : Value)
    (notConfirmed : input.getBool? "adultTraumaticBrainInjury" ≠ some true) :
    parseInput input = none := by
  simp [parseInput, notConfirmed]

theorem adjusted_score_absent_iff_component_or_pupils_untestable (input : Input) :
    adjustedScore input.components.total (input.nonreactivePupils.map Fin.val) = none ↔
      input.components.eye.score = none ∨ input.components.verbal.score = none ∨
      input.components.motor.score = none ∨ input.nonreactivePupils = none := by
  have h := no_total_iff_any_component_untestable input.components
  rw [← or_assoc, ← or_assoc]
  cases total : input.components.total <;> cases pupils : input.nonreactivePupils <;>
    simp_all [adjustedScore, or_assoc]

theorem brennan_gcs_minus_prs (input : Input) (gcs : Nat) (pupilCount : Fin 3)
    (eyeVerbalMotorTestable : input.components.total = some gcs)
    (pupilsTestable : input.nonreactivePupils = some pupilCount) :
    adjustedScore input.components.total (input.nonreactivePupils.map Fin.val) = some (gcs - pupilCount.val) := by
  simp [adjustedScore, eyeVerbalMotorTestable, pupilsTestable]

theorem adjusted_score_bounds (input : Input) (score : Nat)
    (testable : adjustedScore input.components.total (input.nonreactivePupils.map Fin.val) = some score) :
    1 ≤ score ∧ score ≤ 15 := by
  cases gcs : input.components.total with
  | none => simp [adjustedScore, gcs] at testable
  | some gcsTotal =>
    cases pupils : input.nonreactivePupils with
    | none => simp [adjustedScore, gcs, pupils] at testable
    | some pupilCount =>
      have gcsBounds := total_bounds _ _ gcs
      have pupilsBound := pupilCount.isLt
      simp [adjustedScore, gcs, pupils] at testable
      omega

theorem two_nonreactive_pupils_are_exact_two_point_penalty (gcs : Nat) (minimum : 3 ≤ gcs) :
    ∃ adjusted, adjustedScore (some gcs) (some 2) = some adjusted ∧ adjusted + 2 = gcs := by
  refine ⟨gcs - 2, rfl, ?_⟩
  omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "adult_traumatic_brain_injury_context_must_be_explicit",
      "adjusted_score_absent_iff_any_component_or_pupils_untestable",
      "brennan_gcs_minus_prs_for_testable_inputs",
      "adjusted_score_in_one_to_fifteen",
      "two_nonreactive_pupils_subtract_exactly_two_points"
    ]
    unverifiedScope := #[
      "Brennan et al. derived the index from complete GCS and pupillary observations in head injury. The application requires explicit adult traumatic brain injury context and leaves any untestable component unscored.",
      "Pupil assessment, population applicability, prognosis and interpretation wording are outside the formal proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe componentes válidos do GCS e pupilas não reagentes."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Brennan PM, Murray GD, Teasdale GM. J Neurosurg. 2018;128(6):1612–1620. https://doi.org/10.3171/2017.12.JNS172780"
      url := "https://doi.org/10.3171/2017.12.JNS172780"
      version := "Ano(s) explicitado(s) na referência: 2018, 2017" },
    { id := "reference-2"
      citation := "Teasdale G, Jennett B. Lancet. 1974;2(7872):81-84. https://pubmed.ncbi.nlm.nih.gov/4136544/"
      url := "https://pubmed.ncbi.nlm.nih.gov/4136544/"
      version := "Ano(s) explicitado(s) na referência: 1974" },
    { id := "reference-3"
      citation := "University of Glasgow. GCS-Pupils score. https://www.glasgowcomascale.org/what-is-gcs-p/"
      url := "https://www.glasgowcomascale.org/what-is-gcs-p/"
      version := "GCS-P, modelo Brennan 2018; página oficial consultada em 2026-11-21" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "GCS-P = GCS − PRS; PRS é 0, 1 ou 2 conforme nenhuma, uma ou ambas as pupilas não reagem à luz."
      sources := #[{ sourceId := "reference-3", locator := "What is GCS-P, tabela Pupil Reactivity Score e equação" }]
      declarations := #["MedCalc.Calculators.GlasgowPupil.adjustedScore", "MedCalc.Calculators.GlasgowPupil.calculate"]
      theorems := #["MedCalc.Calculators.GlasgowPupil.brennan_gcs_minus_prs", "MedCalc.Calculators.GlasgowPupil.adjusted_score_bounds", "MedCalc.Calculators.GlasgowPupil.two_nonreactive_pupils_are_exact_two_point_penalty"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferidas a tabela de reatividade e a subtração na página oficial. A propriedade matemática não demonstra a calibração prognóstica em outra população." },
    { id := "domain-2"
      kind := .domain
      statement := "O app exige confirmação de adulto com TCE e suprime GCS-P quando GCS ou pupilas não são testáveis."
      sources := #[]
      declarations := #["MedCalc.Calculators.GlasgowPupil.parseInput", "MedCalc.Calculators.GlasgowPupil.adjustedScore"]
      theorems := #["MedCalc.Calculators.GlasgowPupil.requires_explicit_adult_tbi_context", "MedCalc.Calculators.GlasgowPupil.adjusted_score_absent_iff_component_or_pupils_untestable"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. Não extrapolar o escore para uma causa de coma sem a população requerida." }
  ]
  publicDocs := #[
    { toolId := some "glasgow-com-resposta-pupilar"
      method := "Combinação do GCS testável com reatividade pupilar."
      population := "Adultos com TCE confirmado no formulário; não extrapolado pelo avaliador a coma não traumático/pediatria."
      variant := "GCS-P Brennan 2018 com bloqueio conservador para NT."
      calculation := "GCS-P=GCS−PRS; PRS 0 quando ambas reagem, 1 quando uma não reage e 2 quando ambas não reagem. Total completo 1–15."
      thresholds := "Não há faixas terapêuticas. Pupilas NT suprimem GCS-P, preservando GCS completo; componente GCS NT suprime ambos totais."
      interpretation := "Índice contínuo para contexto prognóstico; manter relato E/V/M e pupilas."
      limitations := "Não implementa gráficos GCS-PA, idade prognóstica ou probabilidades de desfecho; não deve limitar tratamento isoladamente."
      inputs := #[
        { label := "E/V/M", unit := "componentes GCS ou NT" },
        { label := "Reatividade pupilar", unit := "ambas/uma/nenhuma ou NT" },
        { label := "Contexto adulto-TCE", unit := "confirmado" }
      ]
      sources := #[
        { id := "gcsp2018"
          reference := .evidence "reference-3" (some "Brennan PM, Murray GD, Teasdale GM. GCS-Pupils score. J Neurosurg. 2018;128:1612–1620; página oficial Glasgow.") none
          role := "definition"
          supports := #["method", "calculation", "population", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Página dos autores conferida para combinação de GCS com pupilas; sem revisão da calibração prognóstica de cada coorte." },
        { id := "glasgow-official"
          reference := .publicContext "University of Glasgow. Glasgow Coma Scale: FAQ e abordagem estruturada." (some "https://www.glasgowcomascale.org/faq/")
          role := "definition"
          supports := #["method", "population", "inputs", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Orientação oficial conferida: comunicar E/V/M, registrar NT em intubação/interferência e não informar total com componente NT." }
      ]
      correspondence :=
        { status := "partial"
          summary := "Conceito e cálculo documentados; prognóstico e extrapolações não são validados pelo módulo." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Glasgow com Resposta Pupilar"
    category := "neurology-stroke-coma"
    description := "GCS-P prognóstico para adultos com TCE: GCS testável menos pupilas não reagentes, sem imputar NT"
    clinicalVersion := clinicalVersion
    verification
    references := #[
      "Brennan PM, Murray GD, Teasdale GM. J Neurosurg. 2018;128(6):1612–1620. https://doi.org/10.3171/2017.12.JNS172780",
      "Teasdale G, Jennett B. Lancet. 1974;2(7872):81-84. https://pubmed.ncbi.nlm.nih.gov/4136544/",
      "University of Glasgow. GCS-Pupils score. https://www.glasgowcomascale.org/what-is-gcs-p/"
    ]
    inputSchemaJson := Schema.object (
      #[("adultTraumaticBrainInjury", .obj #[("const", .bool true)])] ++ componentInputFields ++
      #[("unreactivePupils", componentInputSchema 0 2)])
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("gcsScore", integerRange 3 15 true),
      ("pupilReactivityScore", integerRange 0 2 true),
      ("gcspScore", integerRange 1 15 true),
      ("isComplete", Schema.boolean),
      ("notation", Schema.string)
    ] (valueSchema := .obj #[("oneOf", .arr #[integerRange 1 15, Schema.stringEnum #["NT"]])])
    evaluate := evaluateJson }

end MedCalc.Calculators.GlasgowPupil
