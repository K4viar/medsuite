module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.HcmRiskScd

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "estratificacao-de-morte-subita-na-cardiomiopatia-hipertrofica-hcm-risk"
def clinicalVersion := "1.1.0"

private def ageRange := NumberRange.fromNats 16 80
private def wallRange := NumberRange.fromNats 10 35
private def atriumRange := NumberRange.fromNats 28 67
private def gradientRange := NumberRange.fromNats 0 154

structure Input where
  ageYears : JsonNum
  maxWallThicknessMm : JsonNum
  leftAtrialDiameterMm : JsonNum
  maxLvotGradientMmHg : JsonNum
  hasFamilyHistoryScd : Bool
  hasNsvt : Bool
  hasUnexplainedSyncope : Bool
  hasPriorCardiacArrestVfOrSustainedVt : Bool
  hasLvefBelow50Percent : Bool
  hasLvApicalAneurysm : Bool
  hasExtensiveLge : Bool

def parseInput (input : Value) : Option Input := do
  let age ← ageRange.read input "ageYears"
  let wall ← wallRange.read input "maxWallThicknessMm"
  let atrium ← atriumRange.read input "leftAtrialDiameterMm"
  let gradient ← gradientRange.read input "maxLvotGradientMmHg"
  let history ← input.getBool? "hasFamilyHistoryScd"
  let nsvt ← input.getBool? "hasNsvt"
  let syncope ← input.getBool? "hasUnexplainedSyncope"
  let prior ← input.getBool? "hasPriorCardiacArrestVfOrSustainedVt"
  let lowLvef ← input.getBool? "hasLvefBelow50Percent"
  let aneurysm ← input.getBool? "hasLvApicalAneurysm"
  let lge ← input.getBool? "hasExtensiveLge"
  return ⟨age, wall, atrium, gradient, history, nsvt, syncope, prior, lowLvef, aneurysm, lge⟩

def prognosticIndex (input : Input) : Float :=
  let wall := input.maxWallThicknessMm.toFloat
  0.15939858 * wall - 0.00294271 * (wall * wall) +
    0.0259082 * input.leftAtrialDiameterMm.toFloat +
    0.00446131 * input.maxLvotGradientMmHg.toFloat +
    0.4583082 * Float.ofNat input.hasFamilyHistoryScd.toNat +
    0.82639195 * Float.ofNat input.hasNsvt.toNat +
    0.71650361 * Float.ofNat input.hasUnexplainedSyncope.toNat -
    0.01799934 * input.ageYears.toFloat

def riskPercentForIndex (index : Float) : Float :=
  (1 - (0.998 : Float).pow index.exp) * 100

def hasMajorMarker (input : Input) (wallCutoff : Nat) : Bool :=
  (ExactRat.ofJsonNum input.maxWallThicknessMm).ge (ExactRat.ofNat wallCutoff) ||
    input.hasFamilyHistoryScd || input.hasUnexplainedSyncope ||
    input.hasLvefBelow50Percent || input.hasLvApicalAneurysm

inductive RiskBand where
  | low | intermediate | high
  deriving DecidableEq

def classify (riskPercent : Float) : RiskBand :=
  if riskPercent < 4 then .low else if riskPercent < 6 then .intermediate else .high

def RiskBand.code : RiskBand → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "baixo risco (<4%)"
  | .intermediate => "risco intermediário (4% a <6%)"
  | .high => "alto risco (≥6%)"

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .intermediate => .moderate
  | .high => .high

def RiskBand.tone (band : RiskBand) (otherMarkers : Bool) : Tone :=
  match band with
  | .low => if otherMarkers then .warning else .success
  | .intermediate => .warning
  | .high => .danger

def RiskBand.recommendation : RiskBand → String
  | .high =>
    "Risco ESC ≥6%: CDI deve ser considerado após avaliação detalhada de benefícios, complicações e contexto do paciente."
  | .intermediate =>
    "Risco ESC 4% a <6%: CDI pode ser considerado individualmente após avaliação detalhada e decisão compartilhada."
  | .low =>
    "Risco ESC <4%: o valor isolado não favorece CDI; revise todos os marcadores prognósticos antes da decisão compartilhada."

private def warnings (input : Input) : Array ClinicalWarning :=
  let wall := ExactRat.ofJsonNum input.maxWallThicknessMm
  #[
    { level := .caution
      message := "O HCM Risk-SCD não substitui julgamento especializado e não se aplica a prevenção secundária após parada, FV ou TV sustentada." },
    { level := .info
      message := "As vias não são intercambiáveis: a SBC 2024 prioriza fatores de risco e idade, a ESC 2023 começa pelo HCM Risk-SCD e a AHA/ACC 2024 usa uma estratégia por marcadores maiores e modificadores." },
    { level := .info
      message := "O coeficiente familiar usa a definição original: morte súbita em familiar de 1º grau com <40 anos ou com CMH confirmada em qualquer idade. A SBC 2024 também considera familiares de 1º ou 2º grau com ≤50 anos e, quando múltiplos, de 3º grau." }
  ] ++
    (if wall.ge (ExactRat.ofNat 35) then #[
      { level := .caution
        message := "Use o percentual com cautela quando a espessura máxima do VE é 35 mm: a relação no modelo é não linear e há poucos dados nessa faixa extrema." }
    ] else #[]) ++
    (if wall.ge (ExactRat.ofNat 28) then #[
      { level := .caution
        message := "A SBC 2024 considera espessura máxima ≥28 mm um fator maior; a AHA/ACC 2024 usa ≥30 mm. Nenhum desses cortes deve ser substituído pela categoria percentual ESC." }
    ] else #[]) ++
    (if input.hasNsvt then #[
      { level := .info
        message := "O modelo usa TVNS como variável binária (≥3 batimentos, ≥120 bpm e <30 s). Na via SBC 2024, o peso próprio para CDI depende de episódios frequentes (≥3), longos (≥10 batimentos) e rápidos (≥200 bpm)." }
    ] else #[]) ++
    (if input.hasLvefBelow50Percent || input.hasLvApicalAneurysm || input.hasExtensiveLge then #[
      { level := .caution
        message := "FEVE <50%, aneurisma apical e realce tardio extenso não entram na fórmula HCM Risk-SCD; não reduza a decisão ao percentual calculado." }
    ] else #[])

private def recommendations (input : Input) (band : RiskBand) (sbc aha : Bool) : Array String :=
  #[band.recommendation] ++
    (if sbc then #[
      "Há marcador maior pela via brasileira de 2024 nesta entrada. Discuta a indicação de CDI conforme idade e conjunto de fatores em Heart Team; um percentual ESC baixo não deve rebaixar essa avaliação."
    ] else #[]) ++
    (if aha then #[
      "A AHA/ACC 2024 considera razoável oferecer CDI a adultos com pelo menos um marcador maior, após avaliação especializada e decisão compartilhada."
    ] else #[]) ++
    (if input.hasNsvt then #[
      "A AHA/ACC 2024 permite considerar CDI quando há TVNS sem marcador maior; a SBC 2024 exige o padrão de maior carga para dar peso próprio. Confirme frequência, duração e velocidade antes de aplicar a via vigente."
    ] else #[]) ++
    (if input.hasExtensiveLge then #[
      "Realce tardio extenso pode apoiar a consideração de CDI quando a decisão permanece incerta; confirme extensão e contexto na ressonância."
    ] else #[])

private def boolRow (label : String) (answer : Bool) : BreakdownItem :=
  { label, value := .str (if answer then "sim" else "não") }

def calculate (input : Input) : SimpleClinicalResult :=
  let index := prognosticIndex input
  let risk := riskPercentForIndex index
  let band := classify risk
  let displayedRisk := JsonNum.ofScaled (Int.ofNat (risk * 100).floor.toUInt64.toNat) 2
  let displayedIndex := floatRoundedToJsonNum index 3
  let sbc := hasMajorMarker input 28
  let aha := hasMajorMarker input 30
  let otherMarkers := sbc || aha || input.hasNsvt || input.hasExtensiveLge
  { title := "HCM Risk-SCD"
    value := .num displayedRisk
    unit := some "%"
    tone := band.tone otherMarkers
    metrics := some #[
      { label := "Categoria ESC", value := .str band.label },
      { label := "Índice prognóstico", value := .num displayedIndex }
    ]
    breakdown := some #[
      { label := "Idade clínica", value := .num input.ageYears, unit := some "anos" },
      { label := "Espessura máxima do VE", value := .num input.maxWallThicknessMm, unit := some "mm" },
      { label := "Diâmetro do átrio esquerdo", value := .num input.leftAtrialDiameterMm, unit := some "mm" },
      { label := "Gradiente máximo da VSVE", value := .num input.maxLvotGradientMmHg, unit := some "mmHg" },
      boolRow "História familiar de MSC" input.hasFamilyHistoryScd,
      boolRow "TV não sustentada" input.hasNsvt,
      boolRow "Síncope inexplicada" input.hasUnexplainedSyncope,
      boolRow "FEVE <50%" input.hasLvefBelow50Percent,
      boolRow "Aneurisma apical do VE" input.hasLvApicalAneurysm,
      boolRow "Realce tardio extenso" input.hasExtensiveLge
    ]
    interpretation :=
      { severity := band.severity
        summary := s!"Risco de morte súbita em 5 anos: {displayedRisk.toString}% ({band.label})."
        recommendationLevel := if otherMarkers || band != .low then .consider else .none
        recommendations := recommendations input band sbc aha
        warnings := warnings input }
    extraFields := #[("prognosticIndex", .num displayedIndex), ("riskPercent", .num displayedRisk),
      ("riskBand", .str band.code)] }

theorem esc_cutoffs (risk : Float) :
    (classify risk = .low ↔ risk < 4) ∧
    (classify risk = .intermediate ↔ ¬ risk < 4 ∧ risk < 6) ∧
    (classify risk = .high ↔ ¬ risk < 4 ∧ ¬ risk < 6) := by
  by_cases four : risk < 4 <;> by_cases six : risk < 6 <;> simp [classify, four, six]

theorem external_markers_do_not_enter_index (input : Input) (lowLvef aneurysm lge : Bool) :
    prognosticIndex { input with
      hasLvefBelow50Percent := lowLvef
      hasLvApicalAneurysm := aneurysm
      hasExtensiveLge := lge } = prognosticIndex input := by
  rfl

theorem external_markers_do_not_change_five_year_risk (input : Input) (lowLvef aneurysm lge : Bool) :
    riskPercentForIndex (prognosticIndex { input with
      hasLvefBelow50Percent := lowLvef
      hasLvApicalAneurysm := aneurysm
      hasExtensiveLge := lge }) =
    riskPercentForIndex (prognosticIndex input) := by
  rw [external_markers_do_not_enter_index]

theorem major_wall_cutoffs (input : Input) (noHistory : input.hasFamilyHistoryScd = false)
    (noSyncope : input.hasUnexplainedSyncope = false) (noLvef : input.hasLvefBelow50Percent = false)
    (noAneurysm : input.hasLvApicalAneurysm = false) :
    (hasMajorMarker input 28 = true ↔ (ExactRat.ofNat 28).leProp (ExactRat.ofJsonNum input.maxWallThicknessMm)) ∧
    (hasMajorMarker input 30 = true ↔ (ExactRat.ofNat 30).leProp (ExactRat.ofJsonNum input.maxWallThicknessMm)) := by
  simp [hasMajorMarker, noHistory, noSyncope, noLvef, noAneurysm, ExactRat.ge, ExactRat.le_iff_leProp]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "esc_risk_category_cutoffs", "original_index_excludes_modern_markers", "separate_sbc_and_aha_wall_cutoffs",
      "secondary_prevention_has_no_estimate"
    ]
    unverifiedScope := #[
      "The coefficients, domain guidance, and contextual warnings follow their cited sources. The numerical error of exp and pow is not formally bounded.",
      "Population applicability, marker ascertainment, guideline nuances, and decisions about an ICD require clinical assessment. Percentages use binary64 and truncate to two decimal places for display."
    ] }

def evaluateInput (input : Input) : Value :=
  if input.hasPriorCardiacArrestVfOrSustainedVt then
    errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE"
      "HCM Risk-SCD não se aplica à prevenção secundária após parada cardíaca, FV ou TV sustentada; encaminhe para avaliação especializada de CDI."
  else okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

theorem secondary_prevention_has_no_estimate (input : Input)
    (prior : input.hasPriorCardiacArrestVfOrSustainedVt = true) :
    (evaluateInput input).getBool? "ok" = some false := by
  simp [evaluateInput, prior] <;> decide

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe variáveis clínicas válidas para o HCM Risk-SCD."
  | some data => evaluateInput data

def evidence : ScientificEvidence := {
  sources := #[
    { id := "esc-model-2014"
      citation := "Elliott PM, et al. 2014 ESC Guidelines on diagnosis and management of hypertrophic cardiomyopathy. Eur Heart J. 2014;35:2733–2779."
      url := "https://doi.org/10.1093/eurheartj/ehu284"
      version := "ESC, 2014" },
    { id := "reference-1"
      citation := "O’Mahony C, et al. Eur Heart J. 2014;35:2010-2020. DOI: 10.1093/eurheartj/eht439"
      url := "https://doi.org/10.1093/eurheartj/eht439"
      version := "Ano(s) explicitado(s) na referência: 2014, 2010, 2020" },
    { id := "reference-2"
      citation := "SBC. Diretriz sobre Diagnóstico e Tratamento da Cardiomiopatia Hipertrófica – 2024. DOI: 10.36660/abc.20240415"
      url := "https://doi.org/10.36660/abc.20240415"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-3"
      citation := "2023 ESC Guidelines for the management of cardiomyopathies. DOI: 10.1093/eurheartj/ehad194"
      url := "https://doi.org/10.1093/eurheartj/ehad194"
      version := "Ano(s) explicitado(s) na referência: 2023" },
    { id := "reference-4"
      citation := "2024 AHA/ACC Multisociety Guideline for HCM. DOI: 10.1161/CIR.0000000000001250"
      url := "https://doi.org/10.1161/CIR.0000000000001250"
      version := "Ano(s) explicitado(s) na referência: 2024" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "HCM Risk-SCD usa idade, espessura máxima e seu termo quadrático, diâmetro atrial, gradiente de via de saída, história familiar, TV não sustentada e síncope inexplicada para estimar risco em cinco anos."
      sources := #[{ sourceId := "reference-1", locator := "O’Mahony et al., predição de morte súbita em cinco anos por HCM Risk-SCD" }, { sourceId := "esc-model-2014", locator := "ESC 2014, seção 9.5.2, prognostic index e Probability SCD at 5 years, com 0,998 elevado a exp(índice)" }]
      declarations := #["MedCalc.Calculators.HcmRiskScd.prognosticIndex", "MedCalc.Calculators.HcmRiskScd.riskPercentForIndex"]
      theorems := #["MedCalc.Calculators.HcmRiskScd.external_markers_do_not_enter_index", "MedCalc.Calculators.HcmRiskScd.external_markers_do_not_change_five_year_risk"]
      support := .sourceVerified
      notes := "Comparados os oito coeficientes numéricos, incluindo o termo quadrático da espessura, os sete preditores e a sobrevida basal 0,998. As provas verificam que os marcadores modernos não alteram o índice ou seu risco. A precisão numérica das transcendentes permanece fora do escopo." },
    { id := "classification-2"
      kind := .classification
      statement := "As faixas ESC usam <4%, 4–<6% e ≥6%; marcadores externos não entram no índice e prevenção secundária não recebe essa estimativa de prevenção primária."
      sources := #[{ sourceId := "esc-model-2014", locator := "ESC 2014, Figura 7, menores de 4%, 4 a <6% e ≥6%; avaliação inicial e prevenção primária" }, { sourceId := "reference-3", locator := "ESC 2023, seção 7.1.5.3, prevenção de morte súbita em CMH e marcadores que refinam a decisão" }]
      declarations := #["MedCalc.Calculators.HcmRiskScd.classify", "MedCalc.Calculators.HcmRiskScd.hasMajorMarker", "MedCalc.Calculators.HcmRiskScd.evaluateInput"]
      theorems := #["MedCalc.Calculators.HcmRiskScd.esc_cutoffs", "MedCalc.Calculators.HcmRiskScd.external_markers_do_not_enter_index", "MedCalc.Calculators.HcmRiskScd.major_wall_cutoffs", "MedCalc.Calculators.HcmRiskScd.secondary_prevention_has_no_estimate"]
      support := .sourceVerified
      notes := "Os limites e o uso em prevenção primária são da estratégia ESC. FEVE, aneurisma e realce tardio informam contexto e não entram na equação publicada." }
  ]
  publicDocs := #[
    { method := "Modelo HCM Risk-SCD para risco de morte súbita em cinco anos."
      population := "Prevenção primária em CMH; a implementação aceita idade 16–80 anos, espessura 10–35 mm, átrio esquerdo 28–67 mm e gradiente 0–154 mmHg."
      variant := "Modelo original de 2014 com alertas externos SBC 2024, ESC 2023 e AHA 2024; os marcadores dessas diretrizes permanecem separados dos coeficientes da equação."
      calculation := "PI = 0,15939858 × espessura − 0,00294271 × espessura² + 0,0259082 × AE + 0,00446131 × gradiente + 0,4583082 × história familiar + 0,82639195 × TVNS + 0,71650361 × síncope − 0,01799934 × idade. Risco = 100 × [1 − 0,998^exp(PI)]. O percentual exibido é truncado a duas casas; a categoria usa o valor bruto."
      thresholds := "<4% baixo; 4 a <6% intermediário; ≥6% alto. Marcadores contemporâneos alteram avisos e recomendações, não o percentual."
      interpretation := "Apoia discussão especializada e compartilhada de CDI; vias SBC, ESC e AHA não são intercambiáveis."
      limitations := "PCR, FV ou TV sustentada prévias bloqueiam o cálculo. Não extrapolar faixas; espessura de 35 mm tem alerta. Não aplicar automaticamente a menores de 16 anos, atletas, fenocópias ou terapia septal."
      inputs := #[
        { label := "Idade", unit := "anos" },
        { label := "Espessura VE e diâmetro AE", unit := "mm" },
        { label := "Gradiente máximo VSVE em repouso/Valsalva", unit := "mmHg" },
        { label := "História familiar, TVNS, síncope, evento arrítmico prévio, FE <50%, aneurisma e LGE extenso", unit := "sim/não" }
      ]
      sources := #[
        { id := "esc-hcm-model"
          reference := .evidence "esc-model-2014" (some "ESC Guidelines on diagnosis and management of hypertrophic cardiomyopathy. Eur Heart J. 2014;35:2733–2779.") none
          role := "definition"
          supports := #["calculation", "thresholds", "interpretation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Seção 9.5, oito coeficientes de sete preditores, sobrevida basal de 0,998, horizonte de cinco anos e faixas ESC." },
        { id := "omahony2014"
          reference := .publicContext "O’Mahony C, et al. HCM Risk-SCD. Eur Heart J. 2014;35:2010–2020." (some "https://pubmed.ncbi.nlm.nih.gov/24126876/")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "Resumo primário conferido: coorte 3675, sete preditores e desfecho em 5 anos. Coeficientes e todos os limites de aplicabilidade não estão no resumo." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Índice e transformação de risco confirmados na publicação da ESC. A estimativa usa prevenção primária e os marcadores externos refinam a avaliação clínica." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Estratificação de Morte Súbita na Cardiomiopatia Hipertrófica"
    category := "cardiovascular"
    description := "Estima risco de morte súbita em cinco anos na prevenção primária, com contexto das diretrizes ESC, SBC e AHA/ACC"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Elliott PM, et al. 2014 ESC Guidelines on diagnosis and management of hypertrophic cardiomyopathy. Eur Heart J. 2014;35:2733–2779.",
      "O’Mahony C, et al. Eur Heart J. 2014;35:2010-2020. DOI: 10.1093/eurheartj/eht439",
      "SBC. Diretriz sobre Diagnóstico e Tratamento da Cardiomiopatia Hipertrófica – 2024. DOI: 10.36660/abc.20240415",
      "2023 ESC Guidelines for the management of cardiomyopathies. DOI: 10.1093/eurheartj/ehad194",
      "2024 AHA/ACC Multisociety Guideline for HCM. DOI: 10.1161/CIR.0000000000001250"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema), ("maxWallThicknessMm", wallRange.schema),
      ("leftAtrialDiameterMm", atriumRange.schema), ("maxLvotGradientMmHg", gradientRange.schema),
      ("hasFamilyHistoryScd", Schema.boolean), ("hasNsvt", Schema.boolean),
      ("hasUnexplainedSyncope", Schema.boolean), ("hasPriorCardiacArrestVfOrSustainedVt", Schema.boolean),
      ("hasLvefBelow50Percent", Schema.boolean), ("hasLvApicalAneurysm", Schema.boolean),
      ("hasExtensiveLge", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("prognosticIndex", Schema.number), ("riskPercent", (NumberRange.fromNats 0 100).schema),
      ("riskBand", Schema.stringEnum #["low", "intermediate", "high"])
    ] (valueSchema := Schema.number)
    evaluate := evaluateJson }

end MedCalc.Calculators.HcmRiskScd
