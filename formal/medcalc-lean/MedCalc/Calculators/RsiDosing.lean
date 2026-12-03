module

public import MedCalc.Types
public import MedCalc.Math
import MedCalc.FloatDecimal

public section

namespace MedCalc.Calculators.RsiDosing

open MedCalc.Json MedCalc.Types MedCalc.Math MedCalc.FloatDecimal

def calculatorId := "doses-para-sequencia-rapida-de-iot"
def clinicalVersion := "2.3.0"

def adultAgeMinimum : Nat := 18
def adultAgeMaximum : Nat := 120

inductive WeightBasis where
  | totalBodyWeight | protocolDefined

def WeightBasis.key : WeightBasis → String
  | .totalBodyWeight => "total-body-weight"
  | .protocolDefined => "protocol-defined"

def WeightBasis.label : WeightBasis → String
  | .totalBodyWeight => "peso corporal total (PCT)"
  | .protocolDefined => "peso definido pelo protocolo"

private def WeightBasis.parse : String → Option WeightBasis
  | "total-body-weight" => some .totalBodyWeight
  | "protocol-defined" => some .protocolDefined
  | _ => none

inductive Role where
  | induction | neuromuscularBlocker
  deriving DecidableEq

def Role.label : Role → String
  | .induction => "Indução"
  | .neuromuscularBlocker => "Bloqueio neuromuscular"

structure Profile where
  key : String
  medication : String
  role : Role
  referenceTenths : Nat
  minimumTenths : Nat
  maximumTenths : Nat
  caution : String

def profiles : Array Profile := #[
  ⟨"etomidate", "Etomidato", .induction, 3, 2, 6,
    "Na obesidade, a ABRAMEDE/ABESO usa peso corporal total para etomidato. Usual RSI 0,3 mg/kg; a bula adulta descreve 0,2–0,6 mg/kg individualizados. Reduza em idosos/debilitados conforme protocolo."⟩,
  ⟨"ketamine", "Cetamina", .induction, 20, 10, 20,
    "Na obesidade, a ABRAMEDE/ABESO usa peso corporal total nas classes I–II e peso ideal na classe III ou superior para cetamina. AMIB/SBPT descreve 1–2 mg/kg (referência 2 mg/kg); titule e evite quando elevação importante da pressão for perigosa."⟩,
  ⟨"propofol", "Propofol", .induction, 20, 15, 30,
    "Na obesidade, a ABRAMEDE/ABESO usa peso magro para a indução com propofol. AMIB/SBPT descreve 1,5–3 mg/kg; hipotensão é dose-dependente. Bula reduz a dose em idosos, debilitados ou ASA III/IV."⟩,
  ⟨"succinylcholine", "Succinilcolina", .neuromuscularBlocker, 15, 10, 20,
    "Na obesidade, a ABRAMEDE/ABESO e a SOBA usam peso corporal total para succinilcolina. RSI usual 1,5 mg/kg; a tabela AMIB/SBPT de bloqueadores lista 1–2 mg/kg. Confira contraindicações de hipercalemia, miopatia, queimadura/trauma/desnervação e hipertermia maligna."⟩,
  ⟨"rocuronium", "Rocurônio", .neuromuscularBlocker, 12, 6, 12,
    "Na obesidade, a ABRAMEDE/ABESO usa peso magro ou ideal para rocurônio, e a SOBA indica peso magro. A bula EUA especifica peso real para a dose inicial de 0,6 mg/kg. Escolha um protocolo completo. Este painel segue Ministério da Saúde/DailyMed: referência 1,2 mg/kg e faixa 0,6–1,2 mg/kg. A tabela RSI AMIB/SBPT lista 1,5 mg/kg; não misture os protocolos e confirme a fonte institucional escolhida."⟩
]

structure Input where
  ageYears : Nat
  weightKg : JsonNum
  weightBasis : WeightBasis
  selectedMedication : Option Profile

def parseInput (input : Value) : Option Input := do
  guard (input.getBool? "rsiSafetyConfirmed" = some true)
  let age ← input.getInt? "ageYears"
  guard (Int.ofNat adultAgeMinimum ≤ age ∧ age ≤ Int.ofNat adultAgeMaximum)
  let weightKg ← input.getNum? "weightKg"
  guard (weightKg.toFloat.isFinite && weightKg.toFloat > 0)
  let weightBasis ← (input.getStr? "weightBasis").bind WeightBasis.parse
  let selectedMedication ← match input.getField? "medication" with
    | none | some (.str "all") => some none
    | some (.str key) => (profiles.find? (·.key == key)).map some
    | _ => none
  return {ageYears := age.toNat, weightKg, weightBasis, selectedMedication}

private def maxFloat : Float := Float.ofBits 0x7fefffffffffffff

private def roundedPositiveTenth (value : Float) : Option Float := do
  guard (value > 0 && value ≤ maxFloat / 10)
  let scaled := value * 10
  let whole := scaled.floor
  let rounded := (if scaled - whole < 0.5 then whole else whole + 1) / 10
  guard (rounded.isFinite && rounded > 0)
  return rounded

private def formattedWeight (weightKg : Float) : DisplayValue :=
  match roundedPositiveTenth weightKg with
  | some rounded => .num (toJsonNum rounded)
  | none => .str (formatExponentialValue weightKg 1)

private def displayText (value : DisplayValue) : String :=
  match value with
  | .num n => formatInputNumber n
  | .str text => text

private def formatPerKg (tenths : Nat) : String :=
  (JsonNum.ofScaled (Int.ofNat tenths) 1).toString

private def formatScientificDose (perKg weightKg : Float) : Option String := do
  let digits := 15
  let .ok (.num scientific) := parse (formatExponentialValue weightKg digits) | none
  let mantissa := {scientific with exp := -Int.ofNat digits}
  let exponent := scientific.exp + Int.ofNat digits
  return formatExponentialValue (mantissa.toFloat * perKg) 1 exponent

def exactDose (tenths : Nat) (weight : ExactRat) : ExactRat :=
  (weight.mul (ExactRat.ofNat tenths)).divPosNat 10 (by decide)

theorem ten_times_dose_equals_weight_times_source_rate (tenths : Nat) (weight : ExactRat) :
    ((exactDose tenths weight).mul (ExactRat.ofNat 10)).eqVal
      (weight.mul (ExactRat.ofNat tenths)) := by
  simp only [exactDose, ExactRat.eqVal, ExactRat.mul, ExactRat.ofNat, ExactRat.divPosNat,
    Int.natCast_mul]
  grind

private def formattedDose (tenths : Nat) (weightKg : JsonNum) : Option String := do
  let perKg := tenths.toFloat / 10
  let rounded := (exactDose tenths (ExactRat.ofJsonNum weightKg)).roundToJsonNum 1
  if rounded.mantissa != 0 && perKg * weightKg.toFloat ≤ maxFloat / 10 then
    return formatInputNumber rounded
  formatScientificDose perKg weightKg.toFloat

structure DoseItem where
  profile : Profile
  doseText : String
  doseRangeText : String
  referenceText : String
  rangeText : String

private def DoseItem.toJson (item : DoseItem) : Value :=
  .obj #[
    ("medication", .str item.profile.medication),
    ("role", .str item.profile.role.label),
    ("route", .str "IV"),
    ("dosePerKgText", .str item.referenceText),
    ("doseRangePerKgText", .str item.rangeText),
    ("doseText", .str item.doseText),
    ("doseRangeText", .str item.doseRangeText),
    ("caution", .str item.profile.caution)]

private def DoseItem.breakdown (item : DoseItem) : BreakdownItem :=
  {label := item.profile.medication, value := .str
    s!"{item.profile.role.label}: {item.doseText}; faixa {item.doseRangeText}; {item.referenceText} (faixa {item.rangeText}). {item.profile.caution}"}

private def calculateItem (weightKg : JsonNum) (profile : Profile) : Option DoseItem := do
  let reference ← formattedDose profile.referenceTenths weightKg
  let minimum ← formattedDose profile.minimumTenths weightKg
  let maximum ← formattedDose profile.maximumTenths weightKg
  return {
    profile
    doseText := s!"{reference} mg IV"
    doseRangeText := s!"{minimum}-{maximum} mg IV"
    referenceText := s!"{formatPerKg profile.referenceTenths} mg/kg"
    rangeText := s!"{formatPerKg profile.minimumTenths}-{formatPerKg profile.maximumTenths} mg/kg"}

private def interpretation (input : Input) (weight : DisplayValue) : ClinicalInterpretation :=
  { severity := .moderate
    summary := s!"Suporte de cálculo para RSI em adulto ({input.ageYears} anos), {displayText weight} kg ({input.weightBasis.label}). Resultado não prescritivo."
    recommendationLevel := .notApplicable
    recommendations := #[
      "Escolha um único agente de indução e um bloqueador neuromuscular conforme fisiologia, contraindicações, alergias e protocolo local; não combine opções nem trate a faixa exibida como prescrição.",
      "Administre sedativo-hipnótico adequado antes ou junto do bloqueador; deixe analgesia/sedação pós-intubação pronta antes da paralisia sempre que possível.",
      "Confirme apresentação, concentração, via IV, dose final, eventuais limites máximos e arredondamento com a bula e o protocolo institucional antes de administrar."]
    warnings := #[
      {level := .danger, message :=
        "Não administre bloqueador neuromuscular a paciente consciente nem sem equipe treinada, monitorização, oxigênio/ventilação, acesso IV e plano de resgate de via aérea imediatamente disponíveis."},
      {level := .caution, message :=
        "O peso informado é aplicado igualmente às opções e não é convertido automaticamente para peso ideal, ajustado, magro ou outro escalar; não há limite máximo por fármaco codificado. Em obesidade, baixo peso, edema, amputação, gestação/cesariana ou extremos corporais, confirme o peso escalar e o limite específico de cada fármaco no protocolo local; não reutilize esta saída sem essa confirmação."},
      {level := .caution, message :=
        "Succinilcolina: contraindicada em miopatias, hipersensibilidade, suscetibilidade pessoal/familiar à hipertermia maligna ou após a fase aguda de grandes queimaduras, trauma múltiplo, desnervação extensa ou lesão de neurônio motor superior; evite em hipercalemia, doenças neurológicas/neuromusculares e déficit de colinesterase plasmática, e confirme ECG/eletrólitos conforme protocolo."},
      {level := .caution, message :=
        "Rocurônio: contraindicado em hipersensibilidade ao fármaco ou a outros bloqueadores neuromusculares; tenha ventilação, oxigênio, monitorização neuromuscular e antagonista quando indicados, pois o bloqueio pode durar mais que o da succinilcolina. A bula DailyMed não recomenda RSI em cesariana; gestação/obstetrícia exige protocolo específico."},
      {level := .caution, message :=
        "Cetamina: contraindicada se uma elevação importante da pressão for perigosa ou houver hipersensibilidade; pode elevar PA/FC e também causar depressão cardiovascular em catecolamina-depleção. Propofol: contraindicado em hipersensibilidade ao produto/componentes e, conforme a bula consultada, alergia a ovo/soja; não recomendado em obstetrícia/cesárea e pode causar hipotensão/apneia, sobretudo em idosos, debilitados, ASA III/IV ou choque. Etomidato: contraindicado em hipersensibilidade, não fornece analgesia e pode suprimir o córtex adrenal. Em choque, instabilidade, doença cardiovascular ou hipertensão intracraniana, a escolha e a titulação são exclusivamente clínicas."},
      {level := .info, message :=
        "As fontes divergem em alguns valores: AMIB/SBPT (tabela RSI) lista rocurônio 1,5 mg/kg, enquanto o Ministério da Saúde e a bula DailyMed usam 1,2 mg/kg ou 0,6–1,2 mg/kg. Este painel implementa a faixa 0,6–1,2 mg/kg (ref. 1,2) e não mistura protocolos; siga a fonte institucional escolhida."}] }

def profileSelection (input : Input) : Array Profile :=
  match input.selectedMedication with
  | none => profiles
  | some selected => #[selected]

theorem selected_drug_uses_only_its_own_profile (input : Input) (profile : Profile)
    (selected : input.selectedMedication = some profile) : profileSelection input = #[profile] := by
  simp [profileSelection, selected]

private def result (input : Input) : Option SimpleClinicalResult := do
  let doses ← (profileSelection input).mapM (calculateItem input.weightKg)
  let weight := formattedWeight input.weightKg.toFloat
  let optionCount (role : Role) : DisplayValue :=
    .num <| JsonNum.ofNat (doses.filter fun dose => dose.profile.role == role).size
  return {
    title := "Sequência rápida de IOT — suporte de dose"
    value := weight
    unit := some "kg"
    tone := .info
    metrics := some #[
      {label := "Indução", value := optionCount .induction, unit := some "opções"},
      {label := "Bloqueio", value := optionCount .neuromuscularBlocker, unit := some "opções"},
      {label := "Via", value := .str "IV"},
      {label := "Base do peso", value := .str input.weightBasis.label}]
    breakdown := some (doses.map DoseItem.breakdown)
    interpretation := interpretation input weight
    extraFields := #[
      ("population", .str "adult"), ("route", .str "IV"), ("weightBasis", .str input.weightBasis.key),
      ("isPrescriptive", .bool false), ("doses", .arr (doses.map DoseItem.toJson))]}

theorem refuses_unconfirmed_assessment (input : Value)
    (notConfirmed : input.getBool? "rsiSafetyConfirmed" ≠ some true) : parseInput input = none := by
  simp [parseInput, notConfirmed, guard]

theorem each_reference_is_within_its_source_range :
    profiles.toList.all (fun profile =>
      0 < profile.minimumTenths && profile.minimumTenths ≤ profile.referenceTenths &&
        profile.referenceTenths ≤ profile.maximumTenths) = true := by decide

theorem exact_weight_scaling_preserves_dose_range (weight lower reference upper : Nat)
    (minBound : lower ≤ reference) (maxBound : reference ≤ upper) :
    weight * lower ≤ weight * reference ∧ weight * reference ≤ weight * upper :=
  ⟨Nat.mul_le_mul_left weight minBound, Nat.mul_le_mul_left weight maxBound⟩

theorem rocuronium_reference_rsi_range_matches_label :
    (profiles[4]?.map (fun profile => (profile.minimumTenths, profile.referenceTenths, profile.maximumTenths))) =
      some (6, 12, 12) := by decide

theorem formulary_roles :
    (profiles.filter (·.role == .induction)).size = 3 ∧
    (profiles.filter (·.role == .neuromuscularBlocker)).size = 2 := by decide

def verification : VerificationReport := {
  status := .partiallyVerified
  provenProperties := #[
    "safety_confirmation_is_required_before_calculation",
    "published_dose_references_inside_their_ranges",
    "exact_nonnegative_weight_scaling_preserves_the_source_range_order",
    "rocuronium_label_range_0_6_to_1_2_mg_kg_with_1_2_reference",
    "three_induction_options_and_two_neuromuscular_blockers", "chosen_medication_receives_only_its_own_weight",
    "exact_weight_times_source_dose"]
  unverifiedScope := #[
    "The formulary is an adult IV arithmetic support table. Choice, indications, contraindications, monitoring, rescue strategies, maximal doses and weight scalars remain clinical decisions.",
    "The selected rocuronium range uses the adult DailyMed label and Brazilian Ministry of Health reference. The AMIB/SBPT RSI table uses a different reference dose.",
    "The ordinary dose uses the exact decimal weight and source coefficient and rounds once to a tenth of a milligram. The extreme-value scientific display, patient-specific pharmacokinetics and the clinical choice of body-weight scalar are outside the proof."
  ]}

private def basisSchema : Value := Schema.stringEnum #[WeightBasis.totalBodyWeight.key, WeightBasis.protocolDefined.key]

def inputSchema : Value :=
  Schema.object #[
    ("ageYears", .obj #[("type", .str "integer"), ("minimum", Value.ofNat adultAgeMinimum),
      ("maximum", Value.ofNat adultAgeMaximum)]),
    ("weightKg", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]),
    ("weightBasis", basisSchema), ("rsiSafetyConfirmed", .obj #[("const", .bool true)])]
    #[("medication", Schema.stringEnum (#["all"] ++ profiles.map (·.key)))]

private def doseSchema : Value :=
  Schema.object #[
    ("medication", Schema.string), ("role", Schema.stringEnum #[Role.induction.label, Role.neuromuscularBlocker.label]),
    ("route", .obj #[("const", .str "IV")]),
    ("dosePerKgText", Schema.string), ("doseRangePerKgText", Schema.string),
    ("doseText", Schema.string), ("doseRangeText", Schema.string), ("caution", Schema.string)]

def resultSchema : Value :=
  SimpleClinicalResult.schema #[
    ("population", .obj #[("const", .str "adult")]),
    ("route", .obj #[("const", .str "IV")]),
    ("weightBasis", basisSchema), ("isPrescriptive", .obj #[("const", .bool false)]),
    ("doses", Schema.array doseSchema)] (.obj #[("type", .arr #[.str "number", .str "string"])])

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Informe idade adulta (18–120 anos), peso finito >0 kg, base do peso e confirme que a RSI está indicada e preparada."
  | some input =>
    match result input with
    | some computed => okEnvelope calculatorId clinicalVersion verification computed.toJson
    | none => errorEnvelope calculatorId clinicalVersion "EVALUATION_ERROR" "Não foi possível formatar as estimativas de dose."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "soba-2025"
        citation := "SOBA. Airway management in patients living with obesity: best practice recommendations. Anaesthesia. 2025;80:1103–1114."
        url := "https://doi.org/10.1111/anae.16647"
        version := "SOBA, 2025" },
      { id := "abeso-2025"
        citation := "ABRAMEDE/ABESO. Care of patients with obesity in the Emergency Department. Arch Endocrinol Metab. 2025. Tabela 2."
        url := "https://www.scielo.br/j/aem/a/pK4f34pX7XQ8TsBCjtP3jjj/?lang=en"
        version := "Posicionamento ABRAMEDE/ABESO, 2025" },
      { id := "ref-1"
        citation := "AMIB/SBPT. Orientações Práticas em Ventilação Mecânica. 2024."
        url := "https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/18120131/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-17.pdf"
        version := "2024" },
      { id := "ref-2"
        citation := "Ministério da Saúde. Orientações sobre intubação orotraqueal em pacientes com COVID-19."
        url := "https://www.gov.br/saude/pt-br/assuntos/saude-de-a-a-z/c/covid-19/publicacoes-tecnicas/recomendacoes/orientacoes-sobre-intubacao-orotraqueal-em-pacientes-com-covid-19"
        version := "Documento de orientação COVID-19; data específica pendente" },
      { id := "ref-3"
        citation := "SCCM. Guidelines for Rapid Sequence Intubation in the Critically Ill Adult Patient. 2023."
        url := "https://www.sccm.org/clinical-resources/guidelines/guidelines/guidelines-rapid-sequence-intubation"
        version := "2023" },
      { id := "ref-4"
        citation := "DailyMed. Rocuronium bromide injection, solution. Fresenius Kabi USA. Set ID ad34ecc7-ff1f-4ee5-a235-e453873d0313."
        url := "https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=ad34ecc7-ff1f-4ee5-a235-e453873d0313"
        version := "Prescribing information revised February 2024" },
      { id := "ref-5"
        citation := "DailyMed. Etomidate injection, solution. Set ID f38fad46-f2dd-4692-a2a9-a13d0a717bf8."
        url := "https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=f38fad46-f2dd-4692-a2a9-a13d0a717bf8"
        version := "Issued March 2023; DailyMed updated 10/08/2023" },
      { id := "ref-6"
        citation := "DailyMed. Succinylcholine chloride injection. Hikma Pharmaceuticals USA. Set ID cb5b3361-9099-4a12-b545-f1e50b0781dd."
        url := "https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=cb5b3361-9099-4a12-b545-f1e50b0781dd"
        version := "SPL version 7, effective 02/03/2026; prescribing information revised April 2024" },
      { id := "ref-7"
        citation := "DailyMed. Propofol injection, emulsion. Set ID 99af9e0a-c268-84ca-e053-2a95a90a0a3e."
        url := "https://dailymed.nlm.nih.gov/dailymed/lookup.cfm?setid=99af9e0a-c268-84ca-e053-2a95a90a0a3e"
        version := "DailyMed updated 08/01/2025" },
      { id := "ref-8"
        citation := "DailyMed. Ketamine hydrochloride injection, solution, concentrate. Set ID bb912318-2e22-4469-b0a2-774803ee1bb8."
        url := "https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=bb912318-2e22-4469-b0a2-774803ee1bb8"
        version := "Prescribing information revised May 2026" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Doses para sequência rápida de IOT. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/doses-para-sequencia-rapida-de-iot.md", sha256 := "3db8e19e1afe31567d7b5fc32e85f79501407c03b55fa64eb7942ff41b7ec29c" } }
    ]
    claims := #[
      { id := "dose-scaling"
        kind := .formula
        statement := "Para cada perfil, a dose calculada é o peso selecionado multiplicado pela referência mg/kg; as faixas são preservadas separadamente da referência exibida."
        sources := #[{ sourceId := "ref-1", locator := "AMIB/SBPT, capítulo de intubação, Tabela 2, p. 54 e tabela geral de bloqueadores no capítulo de sedação" }, { sourceId := "ref-2", locator := "Ministério da Saúde, seção Sedativos e Bloqueadores Neuromusculares, doses IV do protocolo adulto para COVID-19" }, { sourceId := "ref-5", locator := "Etomidato, DOSAGE AND ADMINISTRATION, indução de adulto" }, { sourceId := "ref-4", locator := "Rocurônio §2.3, intervalo de RSI" }, { sourceId := "abeso-2025", locator := "ABRAMEDE/ABESO, Tabela 2, coluna Reference weight e notas por agente" }]
        declarations := #["MedCalc.Calculators.RsiDosing.profiles", "MedCalc.Calculators.RsiDosing.evaluateJson"]
        theorems := #["MedCalc.Calculators.RsiDosing.each_reference_is_within_its_source_range", "MedCalc.Calculators.RsiDosing.exact_weight_scaling_preserves_dose_range", "MedCalc.Calculators.RsiDosing.ten_times_dose_equals_weight_times_source_rate"]
        support := .sourceVerified
        notes := "Conferidos os cinco fármacos e o contexto de cada faixa. AMIB/MS fornecem as referências pontuais. Etomidato e rocurônio usam as faixas das bulas. O peso em kg deve ser apropriado a cada agente antes de converter para mg. Cada dose usa multiplicação decimal exata antes de arredondar." },
      { id := "rocuronium-divergence"
        kind := .recommendation
        statement := "A referência de rocurônio 1,2 mg/kg do fluxo difere dos 1,5 mg/kg descritos na tabela AMIB; não há harmonização automática entre esses protocolos."
        sources := #[{ sourceId := "ref-1", locator := "AMIB/SBPT, Tabela 2 de drogas para intubação com sequência rápida, p. 54" }, { sourceId := "ref-2", locator := "MS, bloqueadores neuromusculares, item Rocurônio para IOT em adultos com COVID-19" }, { sourceId := "ref-4", locator := "DailyMed, §2.3 Rapid Sequence Intubation e subseção Obese Patients em Dosing in Specific Populations" }, { sourceId := "soba-2025", locator := "SOBA, Tracheal intubation, peso magro para não despolarizante e total para despolarizante" }]
        declarations := #["MedCalc.Calculators.RsiDosing.profiles"]
        theorems := #["MedCalc.Calculators.RsiDosing.rocuronium_reference_rsi_range_matches_label"]
        support := .sourceVerified
        notes := "O protocolo federal usa 1,2 mg/kg; AMIB/SBPT, 1,5 mg/kg; a bula dos EUA admite 0,6–1,2 mg/kg para RSI e explicita peso real em obesidade para a dose inicial de 0,6 mg/kg. A SOBA usa peso magro para os bloqueadores não despolarizantes em pessoas com obesidade." },
      { id := "verified-etomidate-rocuronium-labels"
        kind := .formula
        statement := "A bula consultada de etomidato descreve 0,2–0,6 mg/kg IV para indução e dose usual de 0,3 mg/kg; a bula de rocurônio descreve 0,6–1,2 mg/kg para sequência rápida."
        sources := #[{ sourceId := "ref-5", locator := "DOSAGE AND ADMINISTRATION, primeiro parágrafo" }, { sourceId := "ref-4", locator := "§2.3 Rapid Sequence Intubation e resumo de Dosage and Administration" }]
        declarations := #["MedCalc.Calculators.RsiDosing.profiles"]
        theorems := #["MedCalc.Calculators.RsiDosing.rocuronium_reference_rsi_range_matches_label"]
        support := .sourceVerified
        notes := "Doses, vias/contexto e revisões das duas bulas DailyMed lidos em 2026-11-21. Confirma somente esses perfis nas bulas dos EUA; não confirma os demais agentes, a tabela AMIB, a base de peso ou equivalência com bula Anvisa." },
      { id := "agent-weight-in-obesity"
        kind := .domain
        statement := "O posicionamento brasileiro para obesidade distingue os pesos de referência para os cinco fármacos. O cálculo aceita o peso já determinado para o agente selecionado."
        sources := #[{ sourceId := "abeso-2025", locator := "Tabela 2, Reference weight, cinco linhas do painel e categorias de obesidade para cetamina" }, { sourceId := "soba-2025", locator := "Tracheal intubation, escalar conforme bloqueador despolarizante ou não despolarizante" }, { sourceId := "ref-4", locator := "Obese Patients, peso corporal real na dose inicial de 0,6 mg/kg de rocurônio" }]
        declarations := #["MedCalc.Calculators.RsiDosing.profiles", "MedCalc.Calculators.RsiDosing.profileSelection"]
        theorems := #["MedCalc.Calculators.RsiDosing.selected_drug_uses_only_its_own_profile"]
        support := .sourceVerified
        notes := "Conferidos peso total para etomidato e succinilcolina, magro para propofol, magro ou ideal para rocurônio e a distinção entre classes I–II e III para cetamina na Tabela 2. As particularidades da bula de rocurônio estão descritas no perfil." },
      { id := "formulation-and-units"
        kind := .domain
        statement := "O painel expressa doses em mg IV. A preparação e a compatibilidade dependem da apresentação específica."
        sources := #[{ sourceId := "ref-4", locator := "Compatibility e How Supplied, rocuronium bromide injection" }, { sourceId := "ref-5", locator := "Dosage and Administration e How Supplied, etomidate injection" }, { sourceId := "ref-6", locator := "Dosage and Administration, diluição para infusão contínua de succinilcolina" }, { sourceId := "ref-7", locator := "Dosage and Administration, Compatibility and Stability, emulsão de propofol pronta para uso" }, { sourceId := "ref-8", locator := "§§2.1 e 2.3, ketamine hydrochloride concentrate e advertência de diluição IV da apresentação concentrada" }]
        declarations := #["MedCalc.Calculators.RsiDosing.resultSchema", "MedCalc.Calculators.RsiDosing.profiles"]
        theorems := #[]
        support := .sourceVerified
        notes := "As cinco bulas identificam via e apresentação. Cetamina concentrada exige diluição apropriada antes do uso IV, a emulsão de propofol é pronta para uso e a diluição na bula selecionada de succinilcolina se refere à infusão contínua. A compatibilidade do rocurônio está na bula específica. O painel não transforma mg em mL nem fornece preparo." },
      { id := "adult-weight-confirmations"
        kind := .domain
        statement := "O fluxo exige adulto, confirmação de indicação e equipe e base de peso. A seleção individual usa o peso do fármaco; a comparação é indicada quando o mesmo peso é apropriado aos cinco."
        sources := #[{ sourceId := "documentation-1", locator := "Clinical safety gates, seleção de medicamento e comparação com peso comum" }]
        declarations := #["MedCalc.Calculators.RsiDosing.adultAgeMinimum", "MedCalc.Calculators.RsiDosing.adultAgeMaximum", "MedCalc.Calculators.RsiDosing.WeightBasis.key", "MedCalc.Calculators.RsiDosing.parseInput", "MedCalc.Calculators.RsiDosing.evaluateJson"]
        theorems := #["MedCalc.Calculators.RsiDosing.refuses_unconfirmed_assessment", "MedCalc.Calculators.RsiDosing.selected_drug_uses_only_its_own_profile"]
        support := .projectDecision
        notes := "Os limites de idade, a confirmação de preparo e a seleção do fármaco delimitam a interface. As tabelas não especificam um escalar único para todos os fármacos." },
      { id := "hypnotic-with-paralytic"
        kind := .recommendation
        statement := "Rocurônio deve ser acompanhado de anestesia ou sedação adequadas e de recursos imediatamente disponíveis para intubação, ventilação e oxigenação."
        sources := #[{ sourceId := "ref-4", locator := "§§5.1 Appropriate Administration and Monitoring e 5.4 Need for Adequate Anesthesia" }]
        declarations := #["MedCalc.Calculators.RsiDosing.Role.label", "MedCalc.Calculators.RsiDosing.profiles", "MedCalc.Calculators.RsiDosing.evaluateJson"]
        theorems := #["MedCalc.Calculators.RsiDosing.formulary_roles"]
        support := .sourceVerified
        notes := "Advertências da bula DailyMed de rocurônio lidas em 2026-11-21. A lista de papéis farmacológicos é uma propriedade do cadastro, não prova de adequação anestésica individual." }
    ]
    publicDocs := #[
      { method := "Suporte não prescritivo de doses IV adultas para RSI, multiplicando peso selecionado por doses/faixas de referência de cinco fármacos."
        population := "Adultos 18–120 anos em RSI quando indicação, equipe, monitorização, oxigenação/ventilação, acesso IV e plano de resgate foram confirmados."
        variant := "Painel adulto IV composto AMIB/MS/DailyMed; rocurônio referencia 1,2 mg/kg, faixa 0,6–1,2."
        calculation := "Etomidato referência 0,3 (0,2–0,6) mg/kg; cetamina 2 (1–2); propofol 2 (1,5–3); succinilcolina 1,5 (1–2); rocurônio 1,2 (0,6–1,2). Dose total = peso informado × dose/kg."
        thresholds := "Não há dose “correta” única nem teto universal embutido; ranges são suporte de cálculo e arredondamento de exibição a 0,1 mg."
        interpretation := "Escolher um indutor e um bloqueador conforme hemodinâmica, contraindicações, via aérea e protocolo; confirmar apresentação, concentração, máximo local e sedação pós-IOT."
        limitations := "Cada fármaco admite peso conforme o protocolo específico. Na obesidade, o posicionamento ABRAMEDE/ABESO distingue pesos total, ideal e magro conforme o agente e a classe de obesidade. O cálculo termina em mg e o preparo depende da apresentação. AMIB traz 1,5 mg/kg de rocurônio em uma tabela RSI, enquanto MS/DailyMed sustentam 1,2/0,6–1,2; runtime declara essa escolha."
        inputs := #[
          { label := "Idade", unit := "anos" },
          { label := "Peso usado para dose", unit := "kg" },
          { label := "Base do peso", unit := "peso total ou definido pelo protocolo" },
          { label := "Medicamento", unit := "agente individual; painel apenas se o mesmo peso for adequado aos cinco" },
          { label := "Confirmação de segurança RSI", unit := "Sim obrigatório" }
        ]
        sources := #[
          { id := "sccmRsi2023"
            reference := .evidence "ref-3" none none
            role := "context"
            supports := #["population", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Diretriz confere uso de hipnótico com BNM e rocurônio ou succinilcolina quando não há contraindicação; não fixa todos os números de dose do painel." },
          { id := "amibRsi2024"
            reference := .evidence "ref-1" (some "AMIB/SBPT. Orientações Práticas de Ventilação Mecânica 2024.") none
            role := "definition"
            supports := #["inputs", "calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Fonte brasileira do projeto conferida para etomidato, cetamina, propofol, succinilcolina e rocurônio; a própria documentação registra tabelas AMIB diferentes para rocurônio." },
          { id := "rsiObesity"
            reference := .evidence "abeso-2025" (some "ABRAMEDE/ABESO. Care of patients with obesity in the Emergency Department, 2025.") none
            role := "context"
            supports := #["inputs", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 2: denominadores de peso por medicamento e classe de obesidade." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Os agentes e faixas principais são fonte-correspondentes, mas a referência de rocurônio seleciona uma variante MS/DailyMed diferente da tabela RSI AMIB e o painel combina várias fontes." }
        discrepancies := #[
          { claim := "Todas as tabelas de RSI consultadas usam a mesma dose de rocurônio."
            observed := "Runtime usa referência 1,2 mg/kg/faixa 0,6–1,2; a tabela RSI AMIB/SBPT citada lista 1,5 mg/kg."
            sources := #["amibRsi2024", "sccmRsi2023"]
            nature := "Diferença de protocolo de dose."
            humanDecision := "Seguir protocolo institucional e fonte selecionada; não harmonizar numericamente sem decisão clínica." }
        ] }
    ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "Doses para sequência rápida de IOT"
  category := "perioperative-anesthesia"
  description := "Suporte não prescritivo de doses IV adultas para indução e bloqueio na RSI"
  clinicalVersion, verification
  references := #[
    "SOBA. Airway management in patients living with obesity: best practice recommendations. Anaesthesia. 2025;80:1103–1114.",
    "ABRAMEDE/ABESO. Care of patients with obesity in the Emergency Department. Arch Endocrinol Metab. 2025. Tabela 2.",
    "AMIB/SBPT. Orientações Práticas em Ventilação Mecânica. 2024.",
    "Ministério da Saúde. Orientações sobre intubação orotraqueal em pacientes com COVID-19.",
    "SCCM. Guidelines for Rapid Sequence Intubation in the Critically Ill Adult Patient. 2023.",
    "DailyMed. Rocuronium bromide injection, solution. Fresenius Kabi USA. Set ID ad34ecc7-ff1f-4ee5-a235-e453873d0313.",
    "DailyMed. Etomidate injection, solution. Set ID f38fad46-f2dd-4692-a2a9-a13d0a717bf8.",
    "DailyMed. Succinylcholine chloride injection. Hikma Pharmaceuticals USA. Set ID cb5b3361-9099-4a12-b545-f1e50b0781dd.",
    "DailyMed. Propofol injection, emulsion. Set ID 99af9e0a-c268-84ca-e053-2a95a90a0a3e.",
    "DailyMed. Ketamine hydrochloride injection, solution, concentrate. Set ID bb912318-2e22-4469-b0a2-774803ee1bb8."
  ]
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  evaluate := evaluateJson
}

end MedCalc.Calculators.RsiDosing
