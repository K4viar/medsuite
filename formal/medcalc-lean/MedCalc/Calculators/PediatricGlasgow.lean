module

public import MedCalc.Calculators.GlasgowComa

public section

namespace MedCalc.Calculators.PediatricGlasgow

open MedCalc.Json MedCalc.Types MedCalc.Calculators.GlasgowComa

def calculatorId := "glasgow-pediatrica"
def clinicalVersion := "1.3.1"

def maxAgeMonths : Nat := 59
def minimumChildAgeMonths : Nat := 24

inductive DescriptorSet where
  | infant | child
  deriving DecidableEq

def DescriptorSet.minimum : DescriptorSet → Nat
  | .infant => 0
  | .child => minimumChildAgeMonths

def DescriptorSet.maximum : DescriptorSet → Nat
  | .infant => minimumChildAgeMonths - 1
  | .child => maxAgeMonths

def DescriptorSet.key : DescriptorSet → String
  | .infant => "infant"
  | .child => "child"

def DescriptorSet.label : DescriptorSet → String
  | .infant => s!"Lactente (< {minimumChildAgeMonths} meses)"
  | .child => s!"Criança ({minimumChildAgeMonths}–{maxAgeMonths} meses)"

def descriptorsForAge (age : Fin (maxAgeMonths + 1)) : DescriptorSet :=
  if age.val < minimumChildAgeMonths then .infant else .child

structure Input where
  ageMonths : Fin (maxAgeMonths + 1)
  components : Components

def parseInput (input : Value) : Option Input := do
  let raw ← input.getInt? "ageMonths"
  if bounds : 0 ≤ raw ∧ raw.toNat < maxAgeMonths + 1 then
    let components ← parseComponents input
    return ⟨⟨raw.toNat, bounds.2⟩, components⟩
  else none

inductive TbiBand where
  | severe | moderate | mild
  deriving DecidableEq

def TbiBand.reference : TbiBand → ScoreBand
  | .severe => { key := "severe", label := "grave", min := 3, max := 8, tone := .danger }
  | .moderate => { key := "moderate", label := "moderada", min := 9, max := 13, tone := .warning }
  | .mild => { key := "mild", label := "leve", min := 14, max := 15, tone := .success }

def TbiBand.rangeLabel (band : TbiBand) : String :=
  s!"{band.reference.min}–{band.reference.max}"

def tbiBand (total : Nat) : TbiBand :=
  if total ≤ TbiBand.severe.reference.max then .severe
  else if total ≤ TbiBand.moderate.reference.max then .moderate
  else .mild

def tbiClassificationNote : String :=
  let nice := GlasgowComa.TbiBand.rangeLabel
  s!"Neste modo, o protocolo pediátrico brasileiro HINSG/SESA-ES (2026) classifica TCE como leve em {TbiBand.mild.rangeLabel}, moderado em {TbiBand.moderate.rangeLabel} e grave em {TbiBand.severe.rangeLabel}; o NICE NG232 usa {nice .mild}, {nice .moderate} e {nice .severe}. A faixa brasileira foi aplicada aqui; nenhuma delas substitui E/V/M ou deve ser extrapolada para causas não traumáticas."

def calculate (input : Input) : SimpleClinicalResult :=
  let score := input.components.total
  let components := input.components.notation
  let descriptor := descriptorsForAge input.ageMonths
  let breakdown : Array BreakdownItem := #[
    { label := "Idade", value := .num (JsonNum.ofNat input.ageMonths.val), unit := some "meses" },
    { label := "Descritores aplicados", value := .str descriptor.label },
    input.components.eye.breakdown "Abertura ocular",
    input.components.verbal.breakdown "Resposta verbal pediátrica",
    input.components.motor.breakdown "Resposta motora pediátrica"
  ]
  match score with
  | none =>
    { title := "Glasgow Pediátrica"
      value := .str "NT"
      tone := .warning
      breakdown := some breakdown
      interpretation :=
        { severity := .none
          summary := s!"{components}: total não calculado porque há componente não testável."
          recommendationLevel := .notApplicable
          recommendations := #[
            "Registre os três componentes separadamente e documente o motivo de cada componente não testável."
          ]
          warnings := #[{
            level := .caution
            message := "Intubação é VNT. Não converta NT em 1 ou 0 e não informe total quando qualquer componente não puder ser testado."
          }] }
      extraFields := #[
        ("score", .null), ("severityBand", .null), ("isComplete", .bool false), ("notation", .str components)
      ] }
  | some total =>
    let band := tbiBand total
    let severity := match band with
      | .severe => Severity.high
      | .moderate => .moderate
      | .mild => .low
    let mild := band = .mild
    { title := "Glasgow Pediátrica"
      value := .num (JsonNum.ofNat total)
      unit := some "pontos"
      tone := band.reference.tone
      breakdown := some breakdown
      interpretation :=
        { severity
          summary := s!"GCS pediátrico {total}/{TbiBand.mild.reference.max} ({components}); em TCE, faixa {band.reference.label} ({band.rangeLabel})."
          recommendationLevel := if mild then .none else .urgent
          recommendations := #[
            if mild
              then "Mantenha avaliação seriada; GCS 15 não exclui déficit focal ou TCE, e GCS abaixo do basal requer contextualização."
              else "Em TCE, esta faixa exige avaliação e reavaliação conforme protocolo pediátrico local, sem usar o total isoladamente."
          ]
          warnings := #[{ level := .caution, message := tbiClassificationNote }] }
      extraFields := #[
        ("score", nullableNat score),
        ("severityBand", .str band.reference.key),
        ("isComplete", .bool true),
        ("notation", .str (formatTotal score components))
      ] }

theorem infant_descriptors_iff_under_twenty_four_months (age : Fin (maxAgeMonths + 1)) :
    descriptorsForAge age = .infant ↔ age.val < 24 := by
  by_cases infant : age.val < 24 <;> simp [descriptorsForAge, minimumChildAgeMonths, infant]

theorem exactly_two_years_uses_child_descriptors :
    descriptorsForAge ⟨24, by decide⟩ = .child := by decide

theorem selected_age_group_matches_published_intervals (age : Fin (maxAgeMonths + 1)) :
    let group := descriptorsForAge age
    group.minimum ≤ age.val ∧ age.val ≤ group.maximum := by
  have ageBound := age.isLt
  unfold maxAgeMonths at ageBound
  by_cases infant : age.val < 24 <;>
    simp [descriptorsForAge, minimumChildAgeMonths, DescriptorSet.minimum, DescriptorSet.maximum,
      maxAgeMonths, infant] <;> omega

theorem age_interval_rejection (input : Value) (age : Int) (provided : input.getInt? "ageMonths" = some age)
    (outside : age < 0 ∨ 60 ≤ age) : parseInput input = none := by
  have invalid : ¬ (0 ≤ age ∧ age.toNat < maxAgeMonths + 1) := by
    unfold maxAgeMonths
    omega
  unfold parseInput
  rw [provided]
  change (if bounds : 0 ≤ age ∧ age.toNat < maxAgeMonths + 1 then _ else none) = none
  exact dite_eq_right invalid

theorem severe_iff_hinsg_band (score : Nat) (minimum : 3 ≤ score) :
    tbiBand score = .severe ↔ 3 ≤ score ∧ score ≤ 8 := by
  by_cases severe : score ≤ 8 <;> by_cases moderate : score ≤ 13 <;>
    simp [tbiBand, TbiBand.reference, minimum, severe, moderate]

theorem moderate_iff_hinsg_band (score : Nat) :
    tbiBand score = .moderate ↔ 9 ≤ score ∧ score ≤ 13 := by
  by_cases severe : score ≤ 8 <;> by_cases moderate : score ≤ 13 <;>
    simp [tbiBand, TbiBand.reference, severe, moderate] <;> omega

theorem mild_iff_hinsg_band (score : Nat) (maximum : score ≤ 15) :
    tbiBand score = .mild ↔ 14 ≤ score ∧ score ≤ 15 := by
  by_cases severe : score ≤ 8 <;> by_cases moderate : score ≤ 13 <;>
    simp [tbiBand, TbiBand.reference, maximum, severe, moderate] <;> omega

theorem untestable_result_never_has_classification (input : Input) (absent : input.components.total = none) :
    (calculate input).extraFields = #[
      ("score", .null), ("severityBand", .null), ("isComplete", .bool false),
      ("notation", .str input.components.notation)
    ] := by
  simp [calculate, absent]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "infant_descriptors_apply_below_twenty_four_months",
      "twenty_four_months_uses_child_descriptors",
      "selected_age_group_matches_input_schema_intervals",
      "rejects_ages_outside_zero_to_fifty_nine_months",
      "hinsg_tbi_bands_severe_3_to_8_moderate_9_to_13_mild_14_to_15",
      "untestable_total_has_no_tbi_classification"
    ]
    unverifiedScope := #[
      "Uses HINSG/SESA-ES Table 1 pediatric descriptors and unadjusted E/V/M, with age 24 months assigned to the child group by MedCalc because the source labels its columns <2 and >2 years.",
      "HINSG bands are specific to TBI and differ from NICE. Reilly et al. motivate age-adjusted responses below five years but are not the source of the two MedCalc description groups. Bedside assessment and clinical wording are outside the proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe componentes pediátricos válidos do Glasgow."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Hospital Infantil Nossa Senhora da Glória/SESA-ES. PRT.HINSG.018, 2026. Seção 7.2.3 e Tabela 1. https://saude.es.gov.br/media/HINSG/prt-hinsg-018-manejo-de-traumatismo-cranioencefalico-no-pronto-socorro.pdf"
        url := "https://saude.es.gov.br/media/HINSG/prt-hinsg-018-manejo-de-traumatismo-cranioencefalico-no-pronto-socorro.pdf"
        version := "PRT.HINSG.018, versão 000, documento de 02/04/2026" },
      { id := "ref-2"
        citation := "Reilly PL, Simpson DA, Sprod R, Thomas L. Childs Nerv Syst. 1988;4(1):30–33. https://pubmed.ncbi.nlm.nih.gov/3135935/"
        url := "https://pubmed.ncbi.nlm.nih.gov/3135935/"
        version := "1988" },
      { id := "ref-3"
        citation := "University of Glasgow. Glasgow Coma Scale FAQ. https://www.glasgowcomascale.org/faq/"
        url := "https://www.glasgowcomascale.org/faq/"
        version := "FAQ institucional, página sem data nem número de edição declarados; consulta em 21/11/2026" },
      { id := "ref-4"
        citation := "NICE. Head injury: assessment and early management (NG232). https://www.nice.org.uk/guidance/ng232/chapter/recommendations#terms-used-in-this-guideline"
        url := "https://www.nice.org.uk/guidance/ng232/chapter/recommendations#terms-used-in-this-guideline"
        version := "NICE NG232, publicada em 18/05/2023, PDF com atualização editorial de março de 2025, ISBN 978-1-4731-5026-3" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Escala de Glasgow Pediátrica. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/glasgow-pediatrica.md", sha256 := "b350841d9099ceefeac2326bcb146b16ddbb576fd73791bf6cc8a55f02d22e35" } }
    ]
    claims := #[
      { id := "age-descriptors"
        kind := .formula
        statement := "A escala pediátrica soma abertura ocular, resposta verbal e resposta motora com descritores pediátricos dependentes da idade."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 1, página impressa 6/23 (PDF página 6/24), colunas lactentes e crianças" }]
        declarations := #["MedCalc.Calculators.PediatricGlasgow.descriptorsForAge", "MedCalc.Calculators.PediatricGlasgow.calculate"]
        theorems := #["MedCalc.Calculators.PediatricGlasgow.infant_descriptors_iff_under_twenty_four_months", "MedCalc.Calculators.PediatricGlasgow.selected_age_group_matches_published_intervals", "MedCalc.Calculators.GlasgowComa.total_is_sum_of_tested_components", "MedCalc.Calculators.GlasgowComa.total_bounds"]
        support := .sourceVerified
        notes := "Tabela 1 lida e conferida visualmente no PDF oficial em 2026-11-21. A tabela distingue <2 e >2 anos, deixando exatamente 2 anos sem especificação explícita." },
      { id := "hinsg-bands"
        kind := .classification
        statement := "A variante HINSG classifica TCE leve em 14–15, moderado em 9–13 e grave em 3–8; esses limites não são intercambiáveis com os limites NICE."
        sources := #[{ sourceId := "ref-1", locator := "§7.2.3, página impressa 5/23 (PDF 5/24), três linhas de classificação do TCE" }]
        declarations := #["MedCalc.Calculators.PediatricGlasgow.tbiBand", "MedCalc.Calculators.PediatricGlasgow.tbiClassificationNote"]
        theorems := #["MedCalc.Calculators.PediatricGlasgow.severe_iff_hinsg_band", "MedCalc.Calculators.PediatricGlasgow.moderate_iff_hinsg_band", "MedCalc.Calculators.PediatricGlasgow.mild_iff_hinsg_band"]
        support := .sourceVerified
        notes := "Faixas conferidas visualmente na página oficial em 2026-11-21; confirmação limitada ao protocolo HINSG, não a um consenso universal." },
      { id := "age-and-nt"
        kind := .domain
        statement := "A interface limita a aplicação a menores de 5 anos, atribui exatamente 24 meses aos descritores de crianças a partir de 2 anos e não produz total/classificação quando um componente é não testável."
        sources := #[{ sourceId := "documentation-1", locator := "Pontuação, dados ausentes e interpretação" }]
        declarations := #["MedCalc.Calculators.PediatricGlasgow.maxAgeMonths", "MedCalc.Calculators.PediatricGlasgow.minimumChildAgeMonths", "MedCalc.Calculators.PediatricGlasgow.parseInput", "MedCalc.Calculators.PediatricGlasgow.calculate"]
        theorems := #["MedCalc.Calculators.PediatricGlasgow.exactly_two_years_uses_child_descriptors", "MedCalc.Calculators.PediatricGlasgow.age_interval_rejection", "MedCalc.Calculators.PediatricGlasgow.untestable_result_never_has_classification"]
        support := .projectDecision
        notes := "A fronteira exata de 24 meses resolve uma lacuna da redação HINSG. NT é preservado como ausência de mensuração, não como pontuação mínima." }
    ]
    publicDocs := #[
      { toolId := some "glasgow-pediatrica"
        method := "GCS pediátrica com descritores selecionados por meses de idade."
        population := "Crianças 0–59 meses; <24 usa lactente, 24–59 usa criança."
        variant := "Descritores HINSG/SESA-ES 2026; não atribuir a tabela exata à escala Adelaide/Reilly."
        calculation := "E+V+M, 3–15 somente com três componentes testáveis. Aos 24 meses muda o conjunto descritivo, sem arredondar idade."
        thresholds := "Via HINSG: 14–15 leve, 9–13 moderado, 3–8 grave em TCE. Difere do NICE, em que 13 é leve."
        interpretation := "Classificação de TCE da fonte institucional selecionada, não de toda causa de rebaixamento."
        limitations := "Intubação é VNT. Um exame parcial preserva E/V/M e suprime o total. AVPU/AVDI ou a resposta motora isolada não são convertidos em Glasgow. Desenvolvimento, sedação e déficit basal interferem. Aos 24 meses, a escolha da coluna é do aplicativo."
        inputs := #[
          { label := "Idade", unit := "meses completos" },
          { label := "Olhos/verbal/motor", unit := "1–4/1–5/1–6 ou NT" }
        ]
        sources := #[
          { id := "hinsg2026"
            reference := .evidence "ref-1" (some "HINSG/SESA-ES. Protocolo PRT.HINSG.018: manejo de TCE no pronto-socorro. 2026.") none
            role := "definition"
            supports := #["method", "population", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PRT.HINSG.018, versão 000: página 5 com os limites de TCE, tabela 1 da página 6 com as respostas oculares, verbais e motoras por idade. Aos 24 meses, a escolha da coluna de crianças é convenção do aplicativo." },
          { id := "glasgow-official"
            reference := .evidence "ref-3" (some "University of Glasgow. Glasgow Coma Scale: FAQ e abordagem estruturada.") none
            role := "definition"
            supports := #["method", "population", "inputs", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Orientação oficial conferida: comunicar E/V/M, registrar NT em intubação/interferência e não informar total com componente NT." },
          { id := "nice-ng232"
            reference := .publicContext "NICE. Head injury: assessment and early management. NG232. 2023." (some "https://www.nice.org.uk/guidance/ng232/chapter/recommendations")
            role := "definition"
            supports := #["thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto oficial indexado conferido para comunicação de componentes e faixas TCE 13–15/9–12/≤8." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "A variante brasileira é explicitada e não misturada à convenção NICE." }
        discrepancies := #[
          { claim := "GCS 13 recebe a mesma categoria em todos os protocolos."
            observed := "Runtime/HINSG: moderado; NICE: leve."
            sources := #["hinsg2026", "nice-ng232"]
            nature := "Divergência institucional de classificação, sem alteração da soma."
            humanDecision := "Confirmar qual via deverá ser normativa no serviço; não alternar limites silenciosamente." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  let bands := #[TbiBand.severe, .moderate, .mild].map TbiBand.reference
  let minimum := TbiBand.severe.reference.min
  let maximum := TbiBand.mild.reference.max
  let ages : Value := .obj #[
    ("type", .str "integer"),
    ("minimum", Value.ofNat 0),
    ("maximum", Value.ofNat maxAgeMonths),
    ("oneOf", .arr (#[DescriptorSet.infant, .child].map fun group =>
      .obj #[("title", .str group.key),
        ("minimum", Value.ofNat group.minimum), ("maximum", Value.ofNat group.maximum)]))
  ]
  let schema := Schema.object (#[("ageMonths", ages)] ++ componentInputFields)
  { id := calculatorId
    name := "Escala de Glasgow Pediátrica"
    category := "neurology-stroke-coma"
    description := "GCS para 0–59 meses com descritores por idade, intubação/NT explícitos e total apenas completo"
    clinicalVersion := clinicalVersion
    verification
    references := #[
      "Hospital Infantil Nossa Senhora da Glória/SESA-ES. PRT.HINSG.018, 2026. Seção 7.2.3 e Tabela 1. https://saude.es.gov.br/media/HINSG/prt-hinsg-018-manejo-de-traumatismo-cranioencefalico-no-pronto-socorro.pdf",
      "Reilly PL, Simpson DA, Sprod R, Thomas L. Childs Nerv Syst. 1988;4(1):30–33. https://pubmed.ncbi.nlm.nih.gov/3135935/",
      "University of Glasgow. Glasgow Coma Scale FAQ. https://www.glasgowcomascale.org/faq/",
      "NICE. Head injury: assessment and early management (NG232). https://www.nice.org.uk/guidance/ng232/chapter/recommendations#terms-used-in-this-guideline"
    ]
    inputSchemaJson := match schema with
      | .obj fields => .obj (fields.push ("description", .str tbiClassificationNote))
      | value => value
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", integerRange minimum maximum true),
      ("severityBand", .obj #[("enum", .arr ((bands.map fun band => .str band.key).push .null))]),
      ("isComplete", Schema.boolean), ("notation", Schema.string)
    ] (valueSchema := .obj #[("oneOf", .arr #[integerRange minimum maximum, Schema.stringEnum #["NT"]])])
    evaluate := evaluateJson }

end MedCalc.Calculators.PediatricGlasgow
