module

public import MedCalc.Types
import MedCalc.FloatDecimal

public section

namespace MedCalc.Calculators.PediatricFluids

open MedCalc.Json MedCalc.Types MedCalc.FloatDecimal

def calculatorId := "pediatric-fluids"
def clinicalVersion := "1.1.1"

private def minAgeMonths : Nat := 1
private def maxAgeMonths : Nat := 216
private def minWeightKg : Float := 0.5
private def maxWeightKg : Float := 120
private def minBolusMlKg : Float := 10
private def maxBolusMlKg : Float := 20
private def severeDeficitPercent : Float := 10
private def maxDeficitPercent : Float := 15
def highDailyVolumeMl : Nat := 2000

def firstTierKg : Float := 10
def secondTierKg : Float := 20

structure TierRates where
  first : Float
  next : Float
  rest : Float

def hourlyRates : TierRates := ⟨4, 2, 1⟩
def dailyRates : TierRates := ⟨100, 50, 20⟩

def tieredMl (rates : TierRates) (kg : Float) : Float :=
  if kg ≤ firstTierKg then kg * rates.first
  else if kg ≤ secondTierKg then firstTierKg * rates.first + (kg - firstTierKg) * rates.next
  else firstTierKg * rates.first + (secondTierKg - firstTierKg) * rates.next + (kg - secondTierKg) * rates.rest

def roundNonnegative (volume : Float) : Nat :=
  let integral := volume.floor
  integral.toUInt64.toNat + (if volume - integral < 0.5 then 0 else 1)

private def segmentText (kg : Float) : String :=
  (JsonNum.ofScaled (Int.ofNat (roundNonnegative (kg * 100))) 2).toString

private def segments (kg : Float) : Array String :=
  let first := if kg ≤ firstTierKg then kg else firstTierKg
  let next := if kg ≤ secondTierKg then kg - firstTierKg else secondTierKg - firstTierKg
  #[s!"{segmentText first} kg iniciais"] ++
    (if firstTierKg < kg then #[s!"{segmentText next} kg seguintes"] else #[]) ++
    (if secondTierKg < kg then #[s!"{segmentText (kg - secondTierKg)} kg acima de 20 kg"] else #[])

structure Input where
  ageMonths : Nat
  weightKg : Float
  bolusMlPerKg : Option Float
  dehydrationPercent : Option Float
  highRiskContext : Bool

def bolusEstimate (kg : Float) (selectedAliquot : Option Float) : Option Nat :=
  selectedAliquot.map fun aliquot => roundNonnegative (kg * aliquot)

def deficitEstimate (kg : Float) (percentage : Option Float) : Option Nat :=
  percentage.map fun percent => roundNonnegative (kg * (percent / 100) * 1000)

def hasSevereDehydration (percentage : Option Float) : Bool :=
  percentage.any fun percent => percent ≥ severeDeficitPercent

def exceedsUsualDailyVolume (roundedVolume : Nat) : Bool := roundedVolume > highDailyVolumeMl

structure Projection where
  hourlyTenthsMl : Nat
  dailyMl : Nat
  bolusMl : Option Nat
  deficitMl : Option Nat

def project (input : Input) : Projection :=
  { hourlyTenthsMl := roundNonnegative (tieredMl hourlyRates input.weightKg * 10)
    dailyMl := roundNonnegative (tieredMl dailyRates input.weightKg)
    bolusMl := bolusEstimate input.weightKg input.bolusMlPerKg
    deficitMl := deficitEstimate input.weightKg input.dehydrationPercent }

private def hourlyJson (result : Projection) : JsonNum :=
  JsonNum.ofScaled (Int.ofNat result.hourlyTenthsMl) 1

private def interpretation (input : Input) (result : Projection) : ClinicalInterpretation :=
  let hasBolus := result.bolusMl.isSome
  let severe := hasSevereDehydration input.dehydrationPercent
  let highVolume := exceedsUsualDailyVolume result.dailyMl
  let highRisk := input.highRiskContext || hasBolus || severe || highVolume
  let bolusRecommendation := match result.bolusMl, input.bolusMlPerKg with
    | some ml, some aliquot =>
      s!"Alíquota aritmética: {ml} mL ({formatInputNumber (toJsonNum aliquot)} mL/kg). Use somente se um protocolo aplicável a indicar e reavalie após cada alíquota."
    | _, _ => "Bolus não calculado; manutenção não implica indicação de expansão volêmica."
  let deficitRecommendation := match result.deficitMl with
    | some ml => s!"Déficit estimado: {ml} mL antes de ajustar por manutenção, perdas e plano de reposição."
    | none => "Déficit não estimado; informe percentual de desidratação apenas quando clinicamente apropriado."
  let warnings := #[
    {level := if highRisk then WarningLevel.danger else .caution, message :=
      "Os valores são estimativas brutas, não uma prescrição. Confirme peso atual ou seco, via, outros aportes, perdas, balanço, glicemia, eletrólitos e solução antes de definir volume e velocidade."},
    {level := .caution, message :=
      "A regra horária 4-2-1 é um atalho aproximado e não corresponde exatamente ao Holliday-Segar diário dividido por 24; interprete os dois resultados separadamente."},
    {level := .caution, message :=
      "Não use este fluxo em menores de 1 mês. Choque, cetoacidose diabética, cardiopatia, doença renal ou hepática, desnutrição, distúrbios do sódio, neurocirurgia e queimaduras exigem protocolos específicos."}
  ] ++ (if input.highRiskContext then #[
    {level := .danger, message :=
      "A SBP 2025 recomenda considerar 50% a 80% da manutenção calculada em risco de SIADH, hiponatremia ou estados edematosos, conforme o cenário. Este modo exibe 100% e não aplica essa restrição automaticamente."}
  ] else #[]) ++ (if hasBolus then #[
    {level := .danger, message :=
      "As diretrizes divergem conforme o contexto. No choque séptico, a SSC 2026 considera 10–20 mL/kg por alíquota, com reavaliação hemodinâmica. Para sepse sem hipotensão em serviço sem terapia intensiva, recomenda evitar bolus. NICE e ANZCOR usam 10 mL/kg em seus protocolos."}
  ] else #[]) ++ (if severe then #[
    {level := .danger, message :=
      "Desidratação estimada entre 10% e 15% é grave na referência SBP 2025. Priorize estabilização e protocolo específico; desconte expansões já administradas do plano de correção do déficit."}
  ] else #[]) ++ (if highVolume then #[
    {level := .caution, message :=
      "O Holliday-Segar bruto ultrapassou 2.000 mL/dia. Segundo o NICE, as necessidades raramente excedem 2.000 mL em meninas ou 2.500 mL em meninos. Para pesos acima de 60 kg, o guia do Royal Children’s Hospital usa 100 mL/h como máximo usual. A taxa 4–2–1 exibida é a extrapolação aritmética."}
  ] else #[])
  { severity := if highRisk then .moderate else .none
    summary := s!"Estimativas brutas: 4-2-1 de {(hourlyJson result).toString} mL/h e Holliday-Segar de {result.dailyMl} mL/24 h."
    recommendationLevel := if highRisk then .consider else .none
    recommendations := #[bolusRecommendation, deficitRecommendation,
      "Quando manutenção intravenosa estiver indicada na população coberta, a SBP 2025 prioriza solução isotônica com glicose; potássio depende de função renal, diurese e nível sérico."]
    warnings }

private def resultJson (input : Input) : Value :=
  let value := project input
  .obj #[
    ("hourlyMaintenanceMl", .num (hourlyJson value)),
    ("dailyMaintenanceMl", Value.ofNat value.dailyMl),
    ("bolusMl", (value.bolusMl.map Value.ofNat).getD .null),
    ("fluidDeficitMl", (value.deficitMl.map Value.ofNat).getD .null),
    ("maintenanceSegments", .arr ((segments input.weightKg).map Value.str)),
    ("interpretation", (interpretation input value).toJson)]

private def readBoundedFloat (input : Value) (key : String) (min max : Float) : Option Float := do
  let number ← input.getNum? key
  let value := number.toFloat
  guard (value.isFinite && min ≤ value && value ≤ max)
  return value

private def readOptionalBoundedFloat (input : Value) (key : String) (min max : Float) : Option (Option Float) :=
  if (input.getField? key).isNone then some none else (readBoundedFloat input key min max).map some

private def parseInput (input : Value) : Option Input := do
  let ageMonths ← input.getInt? "ageMonths"
  guard (Int.ofNat minAgeMonths ≤ ageMonths ∧ ageMonths ≤ Int.ofNat maxAgeMonths)
  let weightKg ← readBoundedFloat input "weightKg" minWeightKg maxWeightKg
  let bolusMlPerKg ← readOptionalBoundedFloat input "bolusMlPerKg" minBolusMlKg maxBolusMlKg
  let dehydrationPercent ← readOptionalBoundedFloat input "dehydrationPercent" 0 maxDeficitPercent
  let highRiskContext ← input.getBool? "highRiskContext"
  return {ageMonths := ageMonths.toNat, weightKg, bolusMlPerKg, dehydrationPercent, highRiskContext}

theorem hourly_first_ten_kg (weight : Float) (first : weight ≤ 10) :
    tieredMl hourlyRates weight = weight * 4 := by
  simp [tieredMl, hourlyRates, firstTierKg, first]

theorem hourly_second_ten_kg (weight : Float) (pastFirst : ¬ weight ≤ 10) (byTwenty : weight ≤ 20) :
    tieredMl hourlyRates weight = 10 * 4 + (weight - 10) * 2 := by
  simp [tieredMl, hourlyRates, firstTierKg, secondTierKg, pastFirst, byTwenty]

theorem hourly_above_twenty_kg (weight : Float) (pastFirst : ¬ weight ≤ 10) (pastSecond : ¬ weight ≤ 20) :
    tieredMl hourlyRates weight = 10 * 4 + (20 - 10) * 2 + (weight - 20) * 1 := by
  simp [tieredMl, hourlyRates, firstTierKg, secondTierKg, pastFirst, pastSecond]

theorem daily_first_ten_kg (weight : Float) (first : weight ≤ 10) :
    tieredMl dailyRates weight = weight * 100 := by
  simp [tieredMl, dailyRates, firstTierKg, first]

theorem daily_second_ten_kg (weight : Float) (pastFirst : ¬ weight ≤ 10) (byTwenty : weight ≤ 20) :
    tieredMl dailyRates weight = 10 * 100 + (weight - 10) * 50 := by
  simp [tieredMl, dailyRates, firstTierKg, secondTierKg, pastFirst, byTwenty]

theorem daily_above_twenty_kg (weight : Float) (pastFirst : ¬ weight ≤ 10) (pastSecond : ¬ weight ≤ 20) :
    tieredMl dailyRates weight = 10 * 100 + (20 - 10) * 50 + (weight - 20) * 20 := by
  simp [tieredMl, dailyRates, firstTierKg, secondTierKg, pastFirst, pastSecond]

theorem maintenance_unadjusted_under_high_risk (input : Input) :
    project {input with highRiskContext := true} = project {input with highRiskContext := false} := by
  cases input
  simp [project]

theorem absent_optional_estimates (weight : Float) :
    bolusEstimate weight none = none ∧ deficitEstimate weight none = none := by
  simp [bolusEstimate, deficitEstimate]

theorem two_liter_caution_strict (volumeMl : Nat) :
    exceedsUsualDailyVolume volumeMl = true ↔ 2000 < volumeMl := by
  simp [exceedsUsualDailyVolume, highDailyVolumeMl]

theorem no_severe_dehydration_inferred_without_percent : hasSevereDehydration none = false := by
  simp [hasSevereDehydration]

def verification : VerificationReport := {
  status := .partiallyVerified
  provenProperties := #[
    "hourly_421_tier_formulas",
    "daily_holliday_segar_tier_formulas",
    "high_risk_context_does_not_automatically_reduce_the_projection",
    "missing_bolus_and_deficit_inputs_stay_absent",
    "volume_caution_strictly_above_2000_ml",
    "no_severe_dehydration_flag_without_a_percentage"]
  unverifiedScope := #[
    "Volumes are unadjusted estimates. Fluid indication, protocol, route, solution, dry weight and electrolyte monitoring remain clinician decisions.",
    "The hourly 4-2-1 shortcut and Holliday-Segar daily equations are separate estimates. Float operations and the preserved binary64 rounding are outside the formal arithmetic proofs.",
    "One completed month is used as a conservative input granularity and excludes neonates, including the few days between day 28 and a completed month."
  ]
}

private def boundedSchema (kind : String) (minimum maximum : JsonNum) : Value :=
  .obj #[("type", .str kind), ("minimum", .num minimum), ("maximum", .num maximum)]

def inputSchema : Value :=
  Schema.object #[
    ("ageMonths", boundedSchema "integer" (JsonNum.ofNat minAgeMonths) (JsonNum.ofNat maxAgeMonths)),
    ("weightKg", boundedSchema "number" (toJsonNum minWeightKg) (toJsonNum maxWeightKg)),
    ("highRiskContext", Schema.boolean)
  ] #[
    ("bolusMlPerKg", boundedSchema "number" (toJsonNum minBolusMlKg) (toJsonNum maxBolusMlKg)),
    ("dehydrationPercent", boundedSchema "number" (JsonNum.ofNat 0) (toJsonNum maxDeficitPercent))
  ]

def resultSchema : Value :=
  let nullableInteger := .obj #[("type", Value.arr #[.str "integer", .str "null"])]
  Schema.object #[
    ("hourlyMaintenanceMl", Schema.number), ("dailyMaintenanceMl", Schema.integer),
    ("bolusMl", nullableInteger), ("fluidDeficitMl", nullableInteger),
    ("maintenanceSegments", Schema.array Schema.string), ("interpretation", ClinicalInterpretation.schema)
  ]

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | some value => okEnvelope calculatorId clinicalVersion verification (resultJson value)
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Entrada inválida para fluidos pediátricos."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Holliday MA, Segar WE. The maintenance need for water in parenteral fluid therapy. Pediatrics. 1957;19(5):823–832. DOI: 10.1542/peds.19.5.823."
        url := "https://doi.org/10.1542/peds.19.5.823"
        version := "1957" },
      { id := "ref-2"
        citation := "https://www.sbp.com.br/fileadmin/user_upload/sbp/2025/julho/07/24906f-Pronap_cXXVII_n1_SITE.pdf"
        url := "https://www.sbp.com.br/fileadmin/user_upload/sbp/2025/julho/07/24906f-Pronap_cXXVII_n1_SITE.pdf"
        version := "PRONAP, vol. 27, nº 1, 2025" },
      { id := "ref-3"
        citation := "https://doi.org/10.1542/peds.2018-3083"
        url := "https://doi.org/10.1542/peds.2018-3083"
        version := "2018" },
      { id := "ref-4"
        citation := "NICE NG29. Intravenous fluid therapy in children and young people in hospital. Recommendations."
        url := "https://www.nice.org.uk/guidance/ng29/chapter/recommendations"
        version := "NG29, recommendations amended 2020; consulted 2026-11-21" },
      { id := "ref-5"
        citation := "https://www.anzcor.org/home/paediatric-advanced-life-support/guideline-12-2-paediatric-advanced-life-support-pals"
        url := "https://www.anzcor.org/home/paediatric-advanced-life-support/guideline-12-2-paediatric-advanced-life-support-pals"
        version := "Guideline 12.2, approved April 2026" },
      { id := "ref-6"
        citation := "https://sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-campaign-international-guidelines-for-the-management-of-sepsis-and-septic-shock-in"
        url := "https://doi.org/10.1007/s00134-026-08360-2"
        version := "SSC pediátrica, 2026" },
      { id := "rch"
        citation := "Royal Children’s Hospital Melbourne. Clinical Practice Guidelines: Intravenous fluids. January 2026."
        url := "https://www.rch.org.au/clinicalguide/guideline_index/Intravenous_Fluids/"
        version := "Clinical Practice Guidelines, janeiro de 2026" },
      { id := "nhs"
        citation := "Wrightington, Wigan and Leigh Teaching Hospitals NHS Foundation Trust. CG20-028, Paediatric IV Fluid Management. Fluid Calculations Sheet."
        url := "https://www.wwl.nhs.uk/media/FOI/202526/08%20-%20November%202025/11146%20-%20Paediatric%20Medical%20Guideline_%20IV%20Fluid%20Management.pdf"
        version := "CG20-028, publicação pelo NHS em 2025" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Pediatric Fluids. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/pediatric-fluids.md", sha256 := "8353ff7d6e232d4be591830871932c54cff0f11aecb85eb5d28dbfe937c0b98f" } }
    ]
    claims := #[
      { id := "daily-maintenance"
        kind := .formula
        statement := "A manutenção diária usa 100 mL/kg para os primeiros 10 kg, 50 mL/kg para os 10 kg seguintes e 20 mL/kg acima de 20 kg."
        sources := #[{ sourceId := "ref-4", locator := "Recomendação 1.4.1, Holliday–Segar" }]
        declarations := #["MedCalc.Calculators.PediatricFluids.dailyRates", "MedCalc.Calculators.PediatricFluids.tieredMl", "MedCalc.Calculators.PediatricFluids.project"]
        theorems := #["MedCalc.Calculators.PediatricFluids.daily_first_ten_kg", "MedCalc.Calculators.PediatricFluids.daily_second_ten_kg", "MedCalc.Calculators.PediatricFluids.daily_above_twenty_kg"]
        support := .sourceVerified
        notes := "Recomendação 1.4.1 consultada no texto oficial NICE em 2026-11-21; isso não confirma a fórmula horária 4–2–1 nem prescreve volume para uma criança específica." },
      { id := "hourly-and-optional-volumes"
        kind := .formula
        statement := "A aproximação horária 4–2–1 é calculada separadamente da manutenção diária; bolus e déficit são estimativas opcionais por peso."
        sources := #[{ sourceId := "rch", locator := "Calculating fluid rate, tabela de manutenção; Resuscitation fluid, alíquotas de 10–20 mL/kg" }, { sourceId := "nhs", locator := "Anexo Fluid Calculations Sheet, linha Fluid Deficit Calculation" }, { sourceId := "ref-2", locator := "Cap. 2, pp. 43–44, tabela 7; p. 47, alíquotas de expansão" }]
        declarations := #["MedCalc.Calculators.PediatricFluids.hourlyRates", "MedCalc.Calculators.PediatricFluids.tieredMl", "MedCalc.Calculators.PediatricFluids.bolusEstimate", "MedCalc.Calculators.PediatricFluids.deficitEstimate"]
        theorems := #["MedCalc.Calculators.PediatricFluids.hourly_first_ten_kg", "MedCalc.Calculators.PediatricFluids.hourly_second_ten_kg", "MedCalc.Calculators.PediatricFluids.hourly_above_twenty_kg", "MedCalc.Calculators.PediatricFluids.absent_optional_estimates"]
        support := .sourceVerified
        notes := "As três inclinações horárias conferem com a tabela do Royal Children’s Hospital até 60 kg. Acima de 60 kg o guia limita a referência a 100 mL/h; a aplicação informa a extrapolação aritmética. A folha do NHS confirma déficit em mL = 10 × peso em kg × percentual informado. A alíquota opcional pressupõe indicação e reavaliação." },
      { id := "guardrails"
        kind := .domain
        statement := "Os limites de idade e peso e o aviso acima de 2.000 mL/dia são guardas operacionais; não são uma indicação de fluido ou um teto universal."
        sources := #[{ sourceId := "documentation-1", locator := "Clinical interpretation and exclusions" }]
        declarations := #["MedCalc.Calculators.PediatricFluids.inputSchema", "MedCalc.Calculators.PediatricFluids.highDailyVolumeMl", "MedCalc.Calculators.PediatricFluids.exceedsUsualDailyVolume", "MedCalc.Calculators.PediatricFluids.evaluateJson"]
        theorems := #["MedCalc.Calculators.PediatricFluids.two_liter_caution_strict"]
        support := .projectDecision
        notes := "Os envelopes de idade e peso evitam entradas incompatíveis com o formulário. O alerta único acima de 2.000 mL/dia é uma decisão conservadora de apresentação; a diretriz descreve necessidades que variam com sexo e contexto, não um teto de prescrição universal." },
      { id := "fluid-context"
        kind := .recommendation
        statement := "Manutenção inicial e expansão exigem avaliação do contexto; NICE orienta fluidos isotônicos, reavaliação após bolus e possível restrição de manutenção diante de risco de secreção não osmótica de ADH."
        sources := #[{ sourceId := "ref-4", locator := "Recomendações 1.3.1, 1.3.5, 1.4.3 e 1.4.9" }, { sourceId := "ref-6", locator := "Fluid therapy, três recomendações sobre disponibilidade de UTI e presença de hipotensão" }, { sourceId := "ref-2", locator := "Cap. 2, tabela 7, pp. 43–44, e resumo, manutenção, restrição e expansão, pp. 46–48" }]
        declarations := #["MedCalc.Calculators.PediatricFluids.project", "MedCalc.Calculators.PediatricFluids.evaluateJson"]
        theorems := #["MedCalc.Calculators.PediatricFluids.maintenance_unadjusted_under_high_risk"]
        support := .sourceVerified
        notes := "NICE adota 10 mL/kg no seu cenário de ressuscitação. SSC 2026 prevê 10–20 mL/kg no choque séptico conforme recursos e hemodinâmica; em serviços sem UTI recomenda evitar bolus para sepse sem hipotensão. O app só calcula a alíquota informada." }
    ]
    publicDocs := #[
      { toolId := some "pediatric-fluids"
        method := "Estimativas aritméticas de manutenção, alíquota escolhida e déficit hídrico."
        population := "Schema:1–216 meses, peso 0,5–120 kg; não é protocolo neonatal ou para doenças especiais."
        variant := "Holliday–Segar diário e atalho horário separados; alíquota escolhida, sem protocolo de ressuscitação automático."
        calculation := "Manutenção diária:100/50/20 mL/kg/dia nas parcelas até 10,10–20 e>20 kg. Atalho horário:4/2/1 mL/kg/h. Bolus=peso×alíquota; déficit=peso×percentual×10 mL."
        thresholds := "Faixas de peso são cumulativas. ≥10% desidratação aciona alerta. Volume diário>2000 mL recebe cautela, sem teto universal automático."
        interpretation := "Mostra 100% da estimativa; não aplica restrição silenciosa. Bolus só após seleção/indicação e requer reavaliação, não repetição automática."
        limitations := "4-2-1 não é exatamente Holliday–Segar/24. Solução, eletrólitos, via e ajustes dependem do quadro. Choque, DKA, queimadura, cardiopatia, nefropatia e disnatremias exigem vias próprias."
        inputs := #[
          { label := "Idade/peso", unit := "meses completos/kg" },
          { label := "Indicação de bolus e risco de restrição", unit := "confirmação explícita" },
          { label := "Alíquota opcional", unit := "10–20 mL/kg" },
          { label := "Desidratação opcional", unit := "0–15%" }
        ]
        sources := #[
          { id := "nice-ng29"
            reference := .evidence "ref-4" (some "NICE. Intravenous fluid therapy in children and young people in hospital. NG29.") none
            role := "definition"
            supports := #["method", "calculation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendação 1.4.1 para o esquema diário de Holliday–Segar. A seção 1.3 descreve expansão e reavaliação." },
          { id := "rch-iv"
            reference := .evidence "rch" (some "Royal Children’s Hospital Melbourne. Clinical Practice Guidelines: Intravenous fluids.") none
            role := "definition"
            supports := #["calculation", "thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A tabela de manutenção dá as inclinações 4/2/1 até 60 kg e máximo usual de 100 mL/h acima. A seção de ressuscitação usa 10–20 mL/kg com reavaliação." },
          { id := "nhs-deficit"
            reference := .evidence "nhs" (some "Wrightington, Wigan and Leigh Teaching Hospitals NHS Foundation Trust. Paediatric IV Fluid Management CG20-028.") none
            role := "definition"
            supports := #["calculation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A linha Fluid Deficit Calculation da folha de cálculo apresenta percentual de desidratação × peso em kg × 10, em mL." }
        ]
        correspondence :=
          { status := "matched"
            summary := "A manutenção diária, o atalho horário, as alíquotas e a estimativa de déficit foram conferidos separadamente. Acima de 60 kg o resultado horário bruto pode superar o máximo usual de 100 mL/h da referência australiana." } }
    ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "Fluidos pediátricos"
  category := "neonatal-pediatrics"
  description := "Estimativas brutas 4-2-1/Holliday-Segar, alíquota por peso e déficit hídrico"
  clinicalVersion, verification
  references := #[
    "Holliday MA, Segar WE. The maintenance need for water in parenteral fluid therapy. Pediatrics. 1957;19(5):823–832. DOI: 10.1542/peds.19.5.823.",
    "https://www.sbp.com.br/fileadmin/user_upload/sbp/2025/julho/07/24906f-Pronap_cXXVII_n1_SITE.pdf",
    "https://doi.org/10.1542/peds.2018-3083",
    "NICE NG29. Intravenous fluid therapy in children and young people in hospital. Recommendations.",
    "https://www.anzcor.org/home/paediatric-advanced-life-support/guideline-12-2-paediatric-advanced-life-support-pals",
    "https://sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-campaign-international-guidelines-for-the-management-of-sepsis-and-septic-shock-in",
      "Royal Children’s Hospital Melbourne. Clinical Practice Guidelines: Intravenous fluids. January 2026.",
      "Wrightington, Wigan and Leigh Teaching Hospitals NHS Foundation Trust. CG20-028, Paediatric IV Fluid Management. Fluid Calculations Sheet."
  ]
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  evaluate := evaluateJson
}

end MedCalc.Calculators.PediatricFluids
