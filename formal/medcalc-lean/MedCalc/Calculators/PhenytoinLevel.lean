module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.PhenytoinLevel

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "nivel-serico-total-de-fenitoina"
def clinicalVersion := "1.4.0"

private def ageRange := NumberRange.fromNats 18 120
private def albuminRange : NumberRange := ⟨JsonNum.ofScaled 5 1, JsonNum.ofNat 6⟩

structure Input where
  measuredTotal : JsonNum
  albumin : JsonNum
  renalFailureOrUremia : Bool
  confirmedClearanceBelow20 : Bool
  hepaticDisease : Bool
  pregnant : Bool
  criticallyIll : Bool
  bindingAltered : Bool

def parseInput (json : Value) : Option Input := do
  let _ ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let measured ← json.getNum? "measuredTotalLevelMcgMl"
  let actual := measured.toFloat
  if actual.isFinite && decide (0 < actual ∧ actual ≤ 100) then
    let albumin ← albuminRange.read json "albuminGdl"
    let renal ← json.getBool? "renalFailureOrUremia"
    let lowClearance ← match json.getField? "creatinineClearanceBelow20" with
      | none => some false
      | some (.bool value) => some value
      | _ => none
    guard (!lowClearance || renal)
    let hepatic ← json.getBool? "hasHepaticDisease"
    let pregnant ← json.getBool? "isPregnant"
    let critical ← json.getBool? "isCriticallyIll"
    let binding ← json.getBool? "hasProteinBindingDisplacerOrAlteration"
    return ⟨measured, albumin, renal, lowClearance, hepatic, pregnant, critical, binding⟩
  else none

def lowAlbumin (albumin : JsonNum) : Bool :=
  (ExactRat.ofJsonNum albumin).le (ExactRat.ofJsonNum (JsonNum.ofScaled 32 1))

def belowCorrectionCutoff (albumin : JsonNum) : Bool :=
  (ExactRat.ofJsonNum albumin).lt (ExactRat.ofJsonNum (JsonNum.ofScaled 32 1))

def albuminCoefficient (input : Input) : Option JsonNum :=
  if !belowCorrectionCutoff input.albumin then none
  else if input.renalFailureOrUremia then
    if input.confirmedClearanceBelow20 then some (JsonNum.ofScaled 2 1) else none
  else some (JsonNum.ofScaled 275 3)

theorem renal_coefficient_requires_both_cutoffs (input : Input)
    (renal : input.renalFailureOrUremia = true) :
    albuminCoefficient input = some (JsonNum.ofScaled 2 1) ↔
      belowCorrectionCutoff input.albumin = true ∧ input.confirmedClearanceBelow20 = true := by
  cases low : belowCorrectionCutoff input.albumin <;> cases cr : input.confirmedClearanceBelow20 <;>
    simp [albuminCoefficient, renal, low, cr]

theorem nonrenal_correction_requires_albumin_below_3_2 (input : Input)
    (renal : input.renalFailureOrUremia = false) :
    albuminCoefficient input = some (JsonNum.ofScaled 275 3) ↔
      (ExactRat.ofJsonNum input.albumin).ltProp (ExactRat.ofJsonNum (JsonNum.ofScaled 32 1)) := by
  rw [← ExactRat.lt_iff_ltProp]
  change _ ↔ belowCorrectionCutoff input.albumin = true
  cases h : belowCorrectionCutoff input.albumin <;> simp [albuminCoefficient, renal, h]

def freeReasons (input : Input) : List String :=
  [(lowAlbumin input.albumin, "hipoalbuminemia"),
    (input.renalFailureOrUremia, "falência renal ou uremia"),
    (input.hepaticDisease, "doença hepática"),
    (input.pregnant, "gestação"),
    (input.criticallyIll, "doença crítica ou UTI"),
    (input.bindingAltered, "alteração ou deslocamento da ligação proteica")].filterMap
      fun (present, reason) => if present then some reason else none

def requiresFree (input : Input) : Bool := !(freeReasons input).isEmpty

theorem free_level_required_for_any_binding_concern (input : Input) :
    requiresFree input = true ↔ lowAlbumin input.albumin = true ∨ input.renalFailureOrUremia = true ∨
      input.hepaticDisease = true ∨ input.pregnant = true ∨ input.criticallyIll = true ∨ input.bindingAltered = true := by
  cases input with
  | mk measured albumin renal _ hepatic pregnancy critical binding =>
    cases low : lowAlbumin albumin <;> cases renal <;> cases hepatic <;> cases pregnancy <;> cases critical <;>
      cases binding <;> simp [requiresFree, freeReasons, low]

inductive Band where
  | below | therapeutic | above | freeRequired
  deriving DecidableEq

def classifyMeasuredTotal (level : JsonNum) : Band :=
  let value := ExactRat.ofJsonNum level
  if value.lt (ExactRat.ofNat 10) then .below
  else if (ExactRat.ofNat 20).lt value then .above
  else .therapeutic

theorem measured_total_reference_interval_is_closed (level : JsonNum) :
    classifyMeasuredTotal level = .therapeutic ↔
      (ExactRat.ofNat 10).leProp (ExactRat.ofJsonNum level) ∧
      (ExactRat.ofJsonNum level).leProp (ExactRat.ofNat 20) := by
  have within : classifyMeasuredTotal level = .therapeutic ↔
      ¬(ExactRat.ofJsonNum level).ltProp (ExactRat.ofNat 10) ∧
      ¬(ExactRat.ofNat 20).ltProp (ExactRat.ofJsonNum level) := by
    by_cases below : (ExactRat.ofJsonNum level).lt (ExactRat.ofNat 10) = true <;>
      by_cases above : (ExactRat.ofNat 20).lt (ExactRat.ofJsonNum level) = true <;>
      simp [classifyMeasuredTotal, below, above, ← ExactRat.lt_iff_ltProp]
  simpa only [ExactRat.ltProp, ExactRat.leProp, Int.not_lt] using within

def classify (input : Input) : Band :=
  if requiresFree input then .freeRequired else classifyMeasuredTotal input.measuredTotal

theorem altered_binding_suppresses_measured_total_classification (input : Input)
    (altered : requiresFree input = true) : classify input = .freeRequired := by simp [classify, altered]

theorem any_albumin_correction_suppresses_therapeutic_classification (input : Input)
    (corrected : (albuminCoefficient input).isSome = true) : classify input = .freeRequired := by
  apply altered_binding_suppresses_measured_total_classification
  apply (free_level_required_for_any_binding_concern input).2
  by_cases renal : input.renalFailureOrUremia = true
  · exact Or.inr (Or.inl renal)
  · cases h : belowCorrectionCutoff input.albumin with
    | false => simp [albuminCoefficient, h] at corrected
    | true =>
      apply Or.inl
      apply (ExactRat.le_iff_leProp ..).2
      exact Int.le_of_lt ((ExactRat.lt_iff_ltProp ..).1 h)

private def Band.key : Band → String
  | .below => "below-range"
  | .therapeutic => "therapeutic-range"
  | .above => "above-range"
  | .freeRequired => "free-level-required"

private def Band.tone : Band → Tone
  | .below | .freeRequired => .warning
  | .therapeutic => .success
  | .above => .danger

private def Band.label : Band → String
  | .below => "abaixo da faixa usual"
  | .therapeutic => "na faixa usual"
  | .above => "acima da faixa usual"
  | .freeRequired => "nível livre necessário"

private def Band.severity : Band → Severity
  | .below | .freeRequired => .moderate
  | .therapeutic => .none
  | .above => .high

def calculate (input : Input) : SimpleClinicalResult :=
  let coefficient := albuminCoefficient input
  let denominator := (coefficient.map fun factor => factor.toFloat * input.albumin.toFloat + 0.1).getD 1
  let raw := input.measuredTotal.toFloat / denominator
  let corrected := toJsonNum (roundFloatTo raw 1)
  let freeNeeded := requiresFree input
  let band := classify input
  let reasonSummary := String.intercalate ", " (freeReasons input)
  let correctionValue := (coefficient.map Value.num).getD .null
  { title := if coefficient.isSome then "Estimativa de total normalizado" else "Fenitoína total medida"
    value := .num corrected
    unit := some "mcg/mL"
    tone := band.tone
    metrics := some #[
      { label := "Total medido", value := .num input.measuredTotal, unit := some "mcg/mL" },
      { label := "Albumina", value := .num input.albumin, unit := some "g/dL" },
      { label := "Coeficiente", value := (coefficient.map DisplayValue.num).getD (.str "não aplicado") }
    ]
    breakdown := some #[
      { label := "Denominador", value := .num (toJsonNum (roundFloatTo denominator 3)) },
      { label := "Faixa usual total", value := .str "10-20", unit := some "mcg/mL" },
      { label := "Classificação", value := .str band.label },
      { label := "Contextos de ligação", value := .str (if reasonSummary.isEmpty then "nenhum informado" else reasonSummary) }
    ]
    interpretation := if freeNeeded then {
      severity := .moderate
      summary := (if coefficient.isSome then s!"Total normalizado estimado em {formatInputNumber corrected} mcg/mL."
        else s!"Fenitoína total medida de {formatInputNumber corrected} mcg/mL.") ++
        s!" Há {reasonSummary}; não classifique a exposição como terapêutica ou tóxica sem nível livre."
      recommendationLevel := .recommend
      recommendations := #[
        "Obtenha fenitoína livre e baseie a decisão de dose no nível livre, nos sintomas e no horário da coleta.",
        "Não ajuste a dose apenas pela estimativa do total normalizado."
      ]
      warnings := #[
        { level := .caution
          message := "Equações de correção estimam a exposição livre indiretamente e podem divergir de forma clinicamente relevante da fenitoína livre medida." },
        { level := .danger
          message := "Em alteração de ligação proteica, a concentração total estimada não deve receber classificação terapêutica ou tóxica isoladamente." },
        { level := .caution
          message := "Divergência brasileira: o material de monitorização do CFF exemplifica o coeficiente tradicional 0,2 para hipoalbuminemia, enquanto esta estimativa usa 0,275 (Cheng 2016) ou 0,2 com ClCr documentada <20 mL/min e albumina <3,2 g/dL. Não combine equações; quando a ligação está alterada, a fenitoína livre medida é a referência." }
      ] } else {
      severity := band.severity
      summary := s!"Fenitoína total medida {formatInputNumber corrected} mcg/mL, {band.label} de 10-20 mcg/mL."
      recommendationLevel := .notApplicable
      recommendations := #[
        "Interprete com horário da coleta, estado estacionário, dose, sintomas neurológicos e interações medicamentosas."
      ]
      warnings := #[] }
    extraFields := #[
      ("correctedLevelMcgMl", .num corrected),
      ("rawCorrectedLevelMcgMl", .num (toJsonNum raw)),
      ("albuminCoefficient", correctionValue),
      ("correctionApplied", .bool coefficient.isSome),
      ("requiresFreeLevel", .bool freeNeeded),
      ("levelBand", .str band.key)
    ] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "renal_coefficient_requires_low_albumin_and_confirmed_clearance_below_20",
      "nonrenal_correction_requires_albumin_strictly_below_3_2",
      "any_altered_binding_context_requires_free_level",
      "closed_measured_total_reference_interval_10_through_20",
      "normalized_total_never_classified_as_therapeutic"
    ]
    unverifiedScope := #[
      "The total-normalization surrogate uses the denominator of the Cheng 0.275 free-level equation, without its final 0.1 multiplier. The NHS protocol restricts correction to albumin <32 g/L and assigns 0.2 when clearance is <20 mL/min. The app requires explicit confirmation of this clearance for a renal estimate. Revised and traditional Winter–Tozer coefficients cannot be interchanged.",
      "Severe kidney dysfunction with low albumin and critical illness limit estimate accuracy. Measured free level, symptoms and sampling context are needed to guide treatment.",
      "The caller supplies the binding context. Binary64 denominator, raw result serialization, and display rounding are checked empirically. A small positive concentration can round to zero."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe dados de um adulto e responda explicitamente a todos os contextos de ligação proteica."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "DailyMed. Phenytoin chewable tablets prescribing information, §§2.3–2.7. https://www.dailymed.nlm.nih.gov/dailymed/getFile.cfm?setid=31e8a777-75b1-4f48-9682-0bcc3189ad26&type=pdf"
        url := "https://www.dailymed.nlm.nih.gov/dailymed/getFile.cfm?setid=31e8a777-75b1-4f48-9682-0bcc3189ad26&type=pdf"
        version := "Bula DailyMed, revisão de maio de 2026" },
      { id := "ref-2"
        citation := "Cheng W, et al. Can J Hosp Pharm. 2016;69(4):269–279. https://pmc.ncbi.nlm.nih.gov/articles/PMC5008422/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC5008422/"
        version := "2016" },
      { id := "ref-3"
        citation := "Montgomery MC, et al. Pharmacotherapy. 2019;39(7):756–766. https://pubmed.ncbi.nlm.nih.gov/31067355/"
        url := "https://pubmed.ncbi.nlm.nih.gov/31067355/"
        version := "2019" },
      { id := "ref-4"
        citation := "Soriano VV, et al. Ann Pharmacother. 2017;51(8):669–674. https://pubmed.ncbi.nlm.nih.gov/28470115/"
        url := "https://pubmed.ncbi.nlm.nih.gov/28470115/"
        version := "2017" },
      { id := "ref-5"
        citation := "Krasowski MD, Penrod LE. BMC Med Inform Decis Mak. 2012;12:7. https://pubmed.ncbi.nlm.nih.gov/22333264/"
        url := "https://pubmed.ncbi.nlm.nih.gov/22333264/"
        version := "2012" },
      { id := "ref-6"
        citation := "Conselho Federal de Farmácia. Monitorização, 2022. https://admin.cff.org.br/src/uploads/publicacao/arquivo/954b6b8068bbdb7fc685366d4d95c38d8058dc0b.pdf"
        url := "https://admin.cff.org.br/src/uploads/publicacao/arquivo/954b6b8068bbdb7fc685366d4d95c38d8058dc0b.pdf"
        version := "2022" },
      { id := "ref-7"
        citation := "NHS Dumfries and Galloway. Status Epilepticus Guidelines, July 2020, supplementary correction coefficients. https://www.nhsdghandbook.co.uk/wp-content/uploads/2020/11/Status-Epilepticus-Guidelines-July-2020.pdf"
        url := "https://www.nhsdghandbook.co.uk/wp-content/uploads/2020/11/Status-Epilepticus-Guidelines-July-2020.pdf"
        version := "2020" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Nível sérico total de fenitoína. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/nivel-serico-total-de-fenitoina.md", sha256 := "7a90b330afd9a545ee218972aa17728c720db23852c0ad4a36ab83523607bed0" } }
    ]
    claims := #[
      { id := "binding-correction"
        kind := .formula
        statement := "Com albumina <3,2 g/dL o total normalizado é total medido / (k × albumina + 0,1). O protocolo usa 0,275 no ramo não renal e 0,2 na ClCr documentada <20 mL/min."
        sources := #[{ sourceId := "ref-7", locator := "Status Epilepticus Guidelines, Phenytoin: Corrected phenytoin; albumin <32 g/L e creatinine clearance <20 mL/min" }, { sourceId := "ref-2", locator := "Cheng, Table 1, equation W, e Discussion" }]
        declarations := #["MedCalc.Calculators.PhenytoinLevel.albuminCoefficient", "MedCalc.Calculators.PhenytoinLevel.calculate"]
        theorems := #["MedCalc.Calculators.PhenytoinLevel.renal_coefficient_requires_both_cutoffs", "MedCalc.Calculators.PhenytoinLevel.nonrenal_correction_requires_albumin_below_3_2"]
        support := .sourceVerified
        notes := "As equações e unidades foram cotejadas diretamente em 21/11/2026. O NHS expressa a albumina em g/L com fator 0,1. Em g/dL, o mesmo denominador é coeficiente × albumina + 0,1. A estimativa de total normalizado é distinta da estimativa de fração livre do estudo de Cheng." },
      { id := "measured-total-range"
        kind := .classification
        statement := "Somente a concentração total medida, sem preocupação com ligação proteica, recebe a faixa contextual inclusiva de 10–20; qualquer correção suprime a classificação terapêutica."
        sources := #[{ sourceId := "ref-1", locator := "Dose adjustments, §§2.3–2.7, faixa total usual de 10–20 mcg/mL" }, { sourceId := "documentation-1", locator := "Safety behavior e comparação do valor medido" }]
        declarations := #["MedCalc.Calculators.PhenytoinLevel.classifyMeasuredTotal", "MedCalc.Calculators.PhenytoinLevel.classify", "MedCalc.Calculators.PhenytoinLevel.requiresFree"]
        theorems := #["MedCalc.Calculators.PhenytoinLevel.measured_total_reference_interval_is_closed", "MedCalc.Calculators.PhenytoinLevel.altered_binding_suppresses_measured_total_classification", "MedCalc.Calculators.PhenytoinLevel.any_albumin_correction_suppresses_therapeutic_classification"]
        support := .projectDecision
        notes := "A bula sustenta a faixa usual e as ressalvas sobre ligação proteica. O produto aplica a classe apenas ao valor medido, com limites inclusivos, e mantém a indicação de dosagem livre com albumina exatamente 3,2 g/dL ou outro fator de ligação." },
      { id := "free-concentration"
        kind := .recommendation
        statement := "A bula recomenda basear a monitorização na fração livre em doença renal ou hepática, hipoalbuminemia e gestação. A disfunção renal combinada à hipoalbuminemia reduz a confiabilidade das estimativas."
        sources := #[{ sourceId := "ref-1", locator := "DailyMed, §§2.6 e 2.7, monitorização na doença renal/hepática, hipoalbuminemia e gestação" }, { sourceId := "ref-3", locator := "Montgomery, Conclusions, desempenho das equações nos subgrupos de albumina e função renal" }]
        declarations := #["MedCalc.Calculators.PhenytoinLevel.freeReasons", "MedCalc.Calculators.PhenytoinLevel.requiresFree", "MedCalc.Calculators.PhenytoinLevel.calculate"]
        theorems := #["MedCalc.Calculators.PhenytoinLevel.free_level_required_for_any_binding_concern"]
        support := .sourceVerified
        notes := "Bula e resumo primário conferidos em 21/11/2026. A recomendação clínica refere-se à medição da fração livre nas condições descritas. O escore não calcula dose." }
    ]
    publicDocs := #[
      { method := "Monitorização adulta de fenitoína total medida, com estimativa normalizada por albumina/uremia apenas como apoio e triagem explícita para exigir fenitoína livre quando a ligação proteica pode estar alterada."
        population := "Adultos. O módulo coleta hipoalbuminemia, falência renal/uremia, doença hepática, gestação, doença crítica e outros deslocadores de ligação; esses contextos impedem classificar a estimativa como terapêutica/tóxica."
        variant := "Protocolo NHS Dumfries and Galloway de 2020 para o cálculo do total normalizado. O produto preserva a cautela em albumina exatamente 3,2 g/dL, quando exibe o total medido e pede o nível livre."
        calculation := "Com albumina <3,2 g/dL, a estimativa de total normalizado é o total medido dividido por (k × albumina + 0,1). Usa k=0,275 sem contexto renal e k=0,2 com ClCr documentada <20 mL/min. Com albumina ≥3,2 ou doença renal sem confirmação desse limite, exibe o total medido."
        thresholds := "Somente total medido sem contexto de ligação alterada é comparado à faixa usual 10–20 mcg/mL. Qualquer contexto de ligação alterada recebe `free-level-required`, independentemente da estimativa normalizada."
        interpretation := "DailyMed recomenda basear monitorização na fração não ligada em doença renal/hepática ou hipoalbuminemia. O runtime amplia a cautela a gestação, doença crítica e deslocadores de ligação e nunca usa o total corrigido como autorização de ajuste de dose."
        limitations := "Equações Winter/Sheiner-Tozer têm precisão limitada, especialmente em doença crítica e disfunção renal. O coeficiente 0,275 é uma variante revisada; material brasileiro tradicional usa 0,2 para hipoalbuminemia. Fenitoína livre medida, sintomas, horário da coleta, steady state e interações permanecem referenciais."
        inputs := #[
          { label := "Idade", unit := "anos" },
          { label := "Fenitoína total medida", unit := "mcg/mL" },
          { label := "Albumina", unit := "g/dL" },
          { label := "Contextos de ligação alterada", unit := "Sim/Não explícito" }
        ]
        sources := #[
          { id := "phenytoinLabel2026"
            reference := .publicContext "DailyMed. Phenytoin chewable tablets prescribing information. Revised May 2026." (some "https://www.dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=31e8a777-75b1-4f48-9682-0bcc3189ad26")
            role := "context"
            supports := #["population", "thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Bula atual conferida: total usual 10–20 mcg/mL e livre 1–2 mcg/mL; em doença renal/hepática ou hipoalbuminemia o monitoramento deve se basear na fração não ligada." },
          { id := "phenytoinCheng2016"
            reference := .publicContext "Cheng W, et al. Predictive Performance of the Winter-Tozer and Derivative Equations for Estimating Free Phenytoin Concentration. Can J Hosp Pharm. 2016;69:269–279. DOI: 10.4212/cjhp.v69i4.1573." (some "https://pubmed.ncbi.nlm.nih.gov/27621486/")
            role := "definition"
            supports := #["calculation", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Estudo identificado para o coeficiente revisado 0,275 em hipoalbuminemia; desempenho limitado em subgrupos reforça que a estimativa não substitui fenitoína livre medida." },
          { id := "phenytoinNhs2020"
            reference := .evidence "ref-7" (some "NHS Dumfries and Galloway. Status Epilepticus Guidelines, Phenytoin. Julho de 2020.") none
            role := "definition"
            supports := #["inputs", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "O protocolo limita a correção a albumina <32 g/L. O coeficiente é 0,275 ou 0,2 para ClCr <20 mL/min." }
        ]
        correspondence :=
          { status := "partial"
            summary := "A faixa total e a preferência por nível livre em ligação alterada correspondem à bula; o coeficiente 0,275 é uma variante publicada e o produto deliberadamente não transforma a estimativa em classificação quando a ligação está alterada." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let displayedSchema := (NumberRange.fromNats 0 500).schema
  let positiveSchema := fun (max : Nat) =>
    Value.obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0), ("maximum", Value.ofNat max)]
  { id := calculatorId
    name := "Nível sérico total de fenitoína"
    category := "pharmacology-dosing-conversions"
    description := "Estimativa adulta do total normalizado com triagem para dosagem obrigatória de fenitoína livre"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "DailyMed. Phenytoin chewable tablets prescribing information, §§2.3–2.7. https://www.dailymed.nlm.nih.gov/dailymed/getFile.cfm?setid=31e8a777-75b1-4f48-9682-0bcc3189ad26&type=pdf",
      "Cheng W, et al. Can J Hosp Pharm. 2016;69(4):269–279. https://pmc.ncbi.nlm.nih.gov/articles/PMC5008422/",
      "Montgomery MC, et al. Pharmacotherapy. 2019;39(7):756–766. https://pubmed.ncbi.nlm.nih.gov/31067355/",
      "Soriano VV, et al. Ann Pharmacother. 2017;51(8):669–674. https://pubmed.ncbi.nlm.nih.gov/28470115/",
      "Krasowski MD, Penrod LE. BMC Med Inform Decis Mak. 2012;12:7. https://pubmed.ncbi.nlm.nih.gov/22333264/",
      "Conselho Federal de Farmácia. Monitorização, 2022. https://admin.cff.org.br/src/uploads/publicacao/arquivo/954b6b8068bbdb7fc685366d4d95c38d8058dc0b.pdf",
      "NHS Dumfries and Galloway. Status Epilepticus Guidelines, July 2020, supplementary correction coefficients. https://www.nhsdghandbook.co.uk/wp-content/uploads/2020/11/Status-Epilepticus-Guidelines-July-2020.pdf"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true),
      ("measuredTotalLevelMcgMl", positiveSchema 100),
      ("albuminGdl", albuminRange.schema),
      ("renalFailureOrUremia", Schema.boolean),
      ("hasHepaticDisease", Schema.boolean),
      ("isPregnant", Schema.boolean),
      ("isCriticallyIll", Schema.boolean),
      ("hasProteinBindingDisplacerOrAlteration", Schema.boolean)
    ] #[("creatinineClearanceBelow20", Schema.boolean)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("correctedLevelMcgMl", displayedSchema),
      ("rawCorrectedLevelMcgMl", positiveSchema 500),
      ("albuminCoefficient", .obj #[("enum", .arr #[.null, Value.ofScaled 2 1, Value.ofScaled 275 3])]),
      ("correctionApplied", Schema.boolean),
      ("requiresFreeLevel", Schema.boolean),
      ("levelBand", Schema.stringEnum (#[Band.below, .therapeutic, .above, .freeRequired].map Band.key))
    ] displayedSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.PhenytoinLevel
