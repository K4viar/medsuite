module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.SevillaCandidemia

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "sevilla-candidemia"
def clinicalVersion : String := "1.2.0"

inductive Colonization where
  | absent | oneOrTwoSites | threeOrMoreSites
  deriving DecidableEq

inductive IcuStay where
  | lessThanSevenDays | sevenToFifteenDays | moreThanFifteenDays
  deriving DecidableEq

inductive ClinicalStatus where
  | asymptomatic | sepsis | severeSepsis | septicShock
  deriving DecidableEq

inductive RiskBand where
  | low | moderate | high
  deriving DecidableEq

structure Input where
  candidaColonization : Colonization
  hasCandiduriaGreaterThan10kCfuMl : Bool
  icuStay : IcuStay
  hasBroadSpectrumAntibioticsLongerThan7Days : Bool
  hasApacheIiGreaterThan15AtIcuAdmission : Bool
  hasMajorAbdominalSurgeryOrPancreatitis : Bool
  hasHemodialysisOrContinuousHemodiafiltration : Bool
  hasPrednisoneEquivalentGreaterThan500MgPast15Days : Bool
  hasAtLeastTwoInvasiveDevices : Bool
  hasParenteralNutrition : Bool
  clinicalStatus : ClinicalStatus
  hasImprovementAfterVascularAccessRemoval : Bool

structure Criterion where
  label : String
  answer : String
  points : Int

def Criterion.toBreakdown (item : Criterion) : BreakdownItem :=
  { label := item.label, value := .str item.answer, points := some (JsonNum.ofInt item.points) }

def booleanPoints (present : Bool) (weight : Int := 1) : Int := if present then weight else 0

def Criterion.boolean (label : String) (present : Bool) (weight : Int := 1) : Criterion :=
  { label, answer := if present then "sim" else "não", points := booleanPoints present weight }

def Colonization.criterion (value : Colonization) : Criterion :=
  let (answer, points) := match value with
    | .absent => ("ausente", -1)
    | .oneOrTwoSites => ("1-2 sítios", 2)
    | .threeOrMoreSites => ("3 ou mais sítios", 3)
  { label := "Colonização por Candida", answer, points }

def IcuStay.criterion (value : IcuStay) : Criterion :=
  let (answer, points) := match value with
    | .lessThanSevenDays => ("<7 dias", -1)
    | .sevenToFifteenDays => ("7-15 dias", 0)
    | .moreThanFifteenDays => (">15 dias", 1)
  { label := "Tempo de UTI", answer, points }

def ClinicalStatus.criterion (value : ClinicalStatus) : Criterion :=
  let (answer, points) := match value with
    | .asymptomatic => ("assintomático", -1)
    | .sepsis => ("sepse", 1)
    | .severeSepsis => ("sepse grave", 4)
    | .septicShock => ("choque séptico", 6)
  { label := "Estado clínico atual", answer, points }

def criteria (input : Input) : List Criterion :=
  [ input.candidaColonization.criterion
  , .boolean "Candidúria >10⁴ UFC/mL" input.hasCandiduriaGreaterThan10kCfuMl
  , input.icuStay.criterion
  , .boolean "Antibiótico amplo espectro por >7 dias" input.hasBroadSpectrumAntibioticsLongerThan7Days
  , .boolean "APACHE II na admissão à UTI >15" input.hasApacheIiGreaterThan15AtIcuAdmission
  , .boolean "Cirurgia abdominal maior ou pancreatite" input.hasMajorAbdominalSurgeryOrPancreatitis
  , .boolean "Hemodiálise ou hemodiafiltração contínua" input.hasHemodialysisOrContinuousHemodiafiltration
  , .boolean "Prednisona-equivalente >500 mg nos 15 dias prévios" input.hasPrednisoneEquivalentGreaterThan500MgPast15Days
  , .boolean "Pelo menos 2 dispositivos invasivos" input.hasAtLeastTwoInvasiveDevices
  , .boolean "Nutrição parenteral" input.hasParenteralNutrition
  , input.clinicalStatus.criterion
  , .boolean "Melhora após retirada de acesso vascular" input.hasImprovementAfterVascularAccessRemoval (-1)
  ]

def score (input : Input) : Int := ((criteria input).map Criterion.points).sum

def lowLimit : Int := 8
def moderateMax : Int := 12

def classify (score : Int) : RiskBand :=
  if score < lowLimit then .low else if score ≤ moderateMax then .moderate else .high

def RiskBand.toString : RiskBand → String
  | .low => "low"
  | .moderate => "moderate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "baixo"
  | .moderate => "moderado"
  | .high => "alto"

def interpret (score : Int) (risk : RiskBand) : ClinicalInterpretation :=
  { severity := .none
    summary := s!"Escore de Sevilla {score}: classificação histórica de risco {risk.label} para candidíase invasiva."
    recommendationLevel := .consider
    recommendations := #[
      "Não inicie nem omita antifúngico com base no Sevilla. Integre avaliação clínica, culturas de sangue e sítios estéreis, biomarcadores quando disponíveis, epidemiologia local e stewardship."
    ]
    warnings := #[
      { level := .caution
        message := "Escopo histórico: paciente crítico adulto, não neutropênico, em UTI. O escore foi construído por consenso, não foi validado prospectivamente e seus pontos de corte são orientativos." },
      { level := .caution
        message := "Diretrizes vigentes divergem: o padrão latino-americano publicado pela SBI em 2025 cita CCI, Candida score e EORTC/MSG, não Sevilla, e desencoraja terapia empírica rotineira em baixo risco; a ATS sugere contra profilaxia ou terapia empírica rotineira em críticos não neutropênicos sem transplante." },
      { level := .info
        message := "“Sepse grave” conserva a definição histórica Sepsis-2 do instrumento: sepse associada a disfunção orgânica, hipoperfusão ou hipotensão." }
    ] }

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let risk := classify total
  { title := "Escore de Sevilla"
    value := .num (JsonNum.ofInt total)
    unit := some "pontos"
    tone := .neutral
    metrics := some #[{ label := "Faixa histórica de alto risco", value := .str s!">{moderateMax}" }]
    breakdown := some ((criteria input).map Criterion.toBreakdown).toArray
    interpretation := interpret total risk
    extraFields := #[("score", Value.ofInt total), ("riskBand", .str risk.toString)] }

def colonizationOptions : Array (String × Colonization) :=
  #[("absent", .absent), ("one-or-two-sites", .oneOrTwoSites), ("three-or-more-sites", .threeOrMoreSites)]

def icuStayOptions : Array (String × IcuStay) :=
  #[("less-than-7-days", .lessThanSevenDays), ("7-to-15-days", .sevenToFifteenDays),
    ("more-than-15-days", .moreThanFifteenDays)]

def clinicalStatusOptions : Array (String × ClinicalStatus) :=
  #[("asymptomatic", .asymptomatic), ("sepsis", .sepsis), ("severe-sepsis", .severeSepsis),
    ("septic-shock", .septicShock)]

def readOption {α : Type} (json : Value) (key : String) (options : Array (String × α)) : Option α := do
  let value ← json.getStr? key
  return (← options.find? fun (code, _) => code == value).2

def parseInput (json : Value) : Option Input := do
  return {
    candidaColonization := ← readOption json "candidaColonization" colonizationOptions
    hasCandiduriaGreaterThan10kCfuMl := ← json.getBool? "hasCandiduriaGreaterThan10kCfuMl"
    icuStay := ← readOption json "icuStay" icuStayOptions
    hasBroadSpectrumAntibioticsLongerThan7Days := ← json.getBool? "hasBroadSpectrumAntibioticsLongerThan7Days"
    hasApacheIiGreaterThan15AtIcuAdmission := ← json.getBool? "hasApacheIiGreaterThan15AtIcuAdmission"
    hasMajorAbdominalSurgeryOrPancreatitis := ← json.getBool? "hasMajorAbdominalSurgeryOrPancreatitis"
    hasHemodialysisOrContinuousHemodiafiltration := ← json.getBool? "hasHemodialysisOrContinuousHemodiafiltration"
    hasPrednisoneEquivalentGreaterThan500MgPast15Days := ← json.getBool? "hasPrednisoneEquivalentGreaterThan500MgPast15Days"
    hasAtLeastTwoInvasiveDevices := ← json.getBool? "hasAtLeastTwoInvasiveDevices"
    hasParenteralNutrition := ← json.getBool? "hasParenteralNutrition"
    clinicalStatus := ← readOption json "clinicalStatus" clinicalStatusOptions
    hasImprovementAfterVascularAccessRemoval := ← json.getBool? "hasImprovementAfterVascularAccessRemoval" }

theorem historical_bands (points : Int) :
    (classify points = .low ↔ points < 8) ∧
    (classify points = .moderate ↔ 8 ≤ points ∧ points ≤ 12) ∧
    (classify points = .high ↔ 12 < points) := by
  by_cases low : points < 8 <;> by_cases moderate : points ≤ 12 <;>
    simp [classify, lowLimit, moderateMax, low, moderate] <;> omega

theorem positive_point_bounds (present : Bool) :
    0 ≤ booleanPoints present ∧ booleanPoints present ≤ 1 := by
  cases present <;> decide

theorem score_bounds (input : Input) : -4 ≤ score input ∧ score input ≤ 18 := by
  have c : -1 ≤ input.candidaColonization.criterion.points ∧ input.candidaColonization.criterion.points ≤ 3 := by
    cases input.candidaColonization <;> decide
  have d : -1 ≤ input.icuStay.criterion.points ∧ input.icuStay.criterion.points ≤ 1 := by
    cases input.icuStay <;> decide
  have s : -1 ≤ input.clinicalStatus.criterion.points ∧ input.clinicalStatus.criterion.points ≤ 6 := by
    cases input.clinicalStatus <;> decide
  have a : -1 ≤ booleanPoints input.hasImprovementAfterVascularAccessRemoval (-1) ∧
      booleanPoints input.hasImprovementAfterVascularAccessRemoval (-1) ≤ 0 := by
    cases input.hasImprovementAfterVascularAccessRemoval <;> decide
  simp only [score, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Criterion.boolean]
  have := positive_point_bounds input.hasCandiduriaGreaterThan10kCfuMl
  have := positive_point_bounds input.hasBroadSpectrumAntibioticsLongerThan7Days
  have := positive_point_bounds input.hasApacheIiGreaterThan15AtIcuAdmission
  have := positive_point_bounds input.hasMajorAbdominalSurgeryOrPancreatitis
  have := positive_point_bounds input.hasHemodialysisOrContinuousHemodiafiltration
  have := positive_point_bounds input.hasPrednisoneEquivalentGreaterThan500MgPast15Days
  have := positive_point_bounds input.hasAtLeastTwoInvasiveDevices
  have := positive_point_bounds input.hasParenteralNutrition
  omega

theorem access_removal_improvement_subtracts_one (input : Input) :
    score { input with hasImprovementAfterVascularAccessRemoval := true } =
      score { input with hasImprovementAfterVascularAccessRemoval := false } - 1 := by
  simp only [score, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil,
    Criterion.boolean, booleanPoints, Bool.false_eq_true, ite_true, ite_false]
  omega

theorem displayed_classification_remains_historical (input : Input) :
    (calculate input).tone = .neutral ∧ (calculate input).interpretation.severity = .none ∧
    (calculate input).interpretation.recommendationLevel = .consider := by
  exact ⟨rfl, rfl, rfl⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_bounds_minus_four_to_eighteen", "garnacho_table_ii_historical_bands",
      "access_removal_improvement_subtracts_one",
      "all_bands_keep_neutral_tone_and_no_clinical_severity"]
    unverifiedScope := #[
      "Clinical criteria, prose and treatment effects are outside these proofs. Historical consensus bands have no prospective validation.",
      "The app assigns a stay of exactly 15 days to the 7–15 day category. Some historical reproductions use overlapping categories at 15 days.",
      "The wire format requires all score criteria. The historical ICU population is described in warnings and is not confirmed by separate input fields."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe todos os critérios do escore de Sevilla."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Garnacho-Montero J, León Gil C. Farm Hosp. 2005;29(4):283-289. DOI: 10.1016/S1130-6343(05)73677-1."
        url := "https://www.revistafarmaciahospitalaria.es/es-download-pdf-13118515"
        version := "2005" },
      { id := "ref-2"
        citation := "Hernández Sierra B, et al. Med Intensiva. 2009;33(3):144-147. PMID: 19406088."
        url := "https://pubmed.ncbi.nlm.nih.gov/19406088/"
        version := "2009" },
      { id := "ref-3"
        citation := "Cortés JA, et al. Braz J Infect Dis. 2025;29:104495. DOI: 10.1016/j.bjid.2024.104495."
        url := "https://doi.org/10.1016/j.bjid.2024.104495"
        version := "2025" },
      { id := "ref-4"
        citation := "Epelbaum O, et al. Official ATS guideline. DOI: 10.1164/rccm.202410-2045ST."
        url := "https://doi.org/10.1164/rccm.202410-2045ST"
        version := "2025" }
    ]
    claims := #[
      { id := "historical-score"
        kind := .formula
        statement := "O escore de Sevilla combina colonização, permanência na UTI, fatores do hospedeiro, estado clínico e melhora após retirada de acesso; alguns componentes subtraem um ponto."
        sources := #[{ sourceId := "ref-1", locator := "p. 286, Tabela II, itens 1–3 e nota sobre multi-instrumentação" }]
        declarations := #["MedCalc.Calculators.SevillaCandidemia.Colonization.criterion", "MedCalc.Calculators.SevillaCandidemia.IcuStay.criterion", "MedCalc.Calculators.SevillaCandidemia.ClinicalStatus.criterion", "MedCalc.Calculators.SevillaCandidemia.criteria", "MedCalc.Calculators.SevillaCandidemia.score"]
        theorems := #["MedCalc.Calculators.SevillaCandidemia.score_bounds", "MedCalc.Calculators.SevillaCandidemia.access_removal_improvement_subtracts_one"]
        support := .sourceVerified
        notes := "Conferidos os pesos e os sinais das três seções. A tabela sobrepõe 15 dias na linha de +1 e na faixa neutra 7–15. A implementação preserva 15 na faixa neutra e aplica +1 acima de 15." },
      { id := "historical-bands"
        kind := .classification
        statement := "As categorias históricas são <8, 8–12 e >12; não equivalem a um limiar atual validado de iniciar antifúngico."
        sources := #[{ sourceId := "ref-1", locator := "p. 286, texto imediatamente anterior à Tabela II" }]
        declarations := #["MedCalc.Calculators.SevillaCandidemia.classify", "MedCalc.Calculators.SevillaCandidemia.interpret"]
        theorems := #["MedCalc.Calculators.SevillaCandidemia.historical_bands", "MedCalc.Calculators.SevillaCandidemia.displayed_classification_remains_historical"]
        support := .sourceVerified
        notes := "O texto confirma <8, 8–12 e >12. A última faixa usa desigualdade estrita conforme o texto, que esclarece a notação abreviada da tabela. As faixas vêm do consenso de 2005." },
      { id := "population-and-caution"
        kind := .domain
        statement := "A proposta histórica pertence a pacientes críticos não neutropênicos; o módulo não estende seu desempenho a qualquer candidemia nem emite terapia empírica."
        sources := #[{ sourceId := "ref-1", locator := "pp. 283 e 286, escopo e classificação de risco em pacientes de UTI" }, { sourceId := "ref-3", locator := "Seção sobre início do tratamento empírico e papel dos escores de Candida" }, { sourceId := "ref-4", locator := "Question 2, Recommendation, pacientes críticos sem neutropenia ou transplante" }]
        declarations := #["MedCalc.Calculators.SevillaCandidemia.parseInput", "MedCalc.Calculators.SevillaCandidemia.calculate"]
        theorems := #["MedCalc.Calculators.SevillaCandidemia.displayed_classification_remains_historical"]
        support := .sourceVerified
        notes := "O consenso aplica-se a pacientes críticos não neutropênicos. O padrão SBI trata o uso empírico pelo risco e a ATS sugere evitar o uso rotineiro nessa população sem transplante. As faixas históricas são exibidas sem prescrição. A prova caracteriza o nível de orientação e de gravidade exibido. A população e a evidência de tratamento dependem dos estudos citados." }
    ]
    publicDocs := #[
      { method := "Soma histórica de fatores de colonização, hospedeiro e estado séptico para candidíase invasiva."
        population := "Paciente crítico não neutropênico; escala histórica de consenso."
        variant := "Consenso Sevilla 2005; diferente do Candida score arredondado."
        calculation := "Colonização 3+/1–2/ausente: +3/+2/−1; UTI >15/7–15/<7 dias: +1/0/−1. Estado assintomático/sepse/sepse grave/choque: −1/+1/+4/+6; demais fatores somam 1, melhora após retirada do acesso subtrai 1."
        thresholds := "Total −4 a 18; <8 baixo, 8–12 moderado, >12 alto, sempre como faixas históricas."
        interpretation := "Não transporta as antigas ordens terapêuticas para o resultado. Não diagnostica candidemia nem autoriza antifúngico."
        limitations := "A Tabela II sobrepõe as categorias aos 15 dias. O aplicativo inclui o 15º dia na faixa neutra. Sepse grave é termo Sepsis-2. Não há validação prospectiva estabelecida no material local; desempenho contemporâneo não demonstrado."
        inputs := #[
          { label := "Colonização/candidúria", unit := "sítios e >10⁴ UFC/mL" },
          { label := "UTI/APACHE-II", unit := "dias e >15" },
          { label := "NPT, antibiótico, cirurgia, diálise, corticoide, dispositivos", unit := "critérios Sim/Não" },
          { label := "Estado clínico e melhora após retirar cateter", unit := "categorias/Sim/Não" }
        ]
        sources := #[
          { id := "sevilla2005"
            reference := .evidence "ref-1" (some "Garnacho Montero J, León Gil C. Recomendaciones terapéuticas para infecciones fúngicas en el paciente crítico no neutropénico. Farm Hosp. 2005;29:283–289. DOI: 10.1016/S1130-6343(05)73677-1.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela II e parágrafo anterior conferidos na p. 286, incluindo o limite estrito de >12." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Tabela histórica rastreada; isso não confirma eficácia clínica atual ou uso como gatilho de tratamento." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.mk (JsonNum.ofInt (-4)) (JsonNum.ofInt 18)).schema true
  { id := calculatorId
    name := "Escore de Sevilla"
    category := "critical-care-sepsis"
    description := "Faixas históricas de risco de candidíase invasiva em paciente crítico não neutropênico"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Garnacho-Montero J, León Gil C. Farm Hosp. 2005;29(4):283-289. DOI: 10.1016/S1130-6343(05)73677-1.",
      "Hernández Sierra B, et al. Med Intensiva. 2009;33(3):144-147. PMID: 19406088.",
      "Cortés JA, et al. Braz J Infect Dis. 2025;29:104495. DOI: 10.1016/j.bjid.2024.104495.",
      "Epelbaum O, et al. Official ATS guideline. DOI: 10.1164/rccm.202410-2045ST."
    ]
    inputSchemaJson := Schema.object #[
      ("candidaColonization", Schema.stringEnum (colonizationOptions.map Prod.fst)),
      ("hasCandiduriaGreaterThan10kCfuMl", Schema.boolean),
      ("icuStay", Schema.stringEnum (icuStayOptions.map Prod.fst)),
      ("hasBroadSpectrumAntibioticsLongerThan7Days", Schema.boolean),
      ("hasApacheIiGreaterThan15AtIcuAdmission", Schema.boolean),
      ("hasMajorAbdominalSurgeryOrPancreatitis", Schema.boolean),
      ("hasHemodialysisOrContinuousHemodiafiltration", Schema.boolean),
      ("hasPrednisoneEquivalentGreaterThan500MgPast15Days", Schema.boolean),
      ("hasAtLeastTwoInvasiveDevices", Schema.boolean),
      ("hasParenteralNutrition", Schema.boolean),
      ("clinicalStatus", Schema.stringEnum (clinicalStatusOptions.map Prod.fst)),
      ("hasImprovementAfterVascularAccessRemoval", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema),
      ("riskBand", Schema.stringEnum (#[RiskBand.low, .moderate, .high].map RiskBand.toString))
    ] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.SevillaCandidemia
