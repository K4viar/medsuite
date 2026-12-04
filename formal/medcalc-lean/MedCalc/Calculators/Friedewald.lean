module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Friedewald

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "friedewald-ldl-colesterol"
def clinicalVersion := "1.2.0"

private def totalRange := NumberRange.fromNats 0 1500
private def hdlRange := NumberRange.fromNats 0 300
private def tgRange := NumberRange.fromNats 0 5000

structure Input where
  totalCholesterolMgDl : JsonNum
  hdlMgDl : JsonNum
  triglyceridesMgDl : JsonNum

def parseInput (input : Value) : Option Input := do
  let total ← totalRange.read input "totalCholesterolMgDl"
  let hdl ← hdlRange.read input "hdlMgDl"
  let tg ← tgRange.read input "triglyceridesMgDl"
  if total.mantissa == 0 || hdl.mantissa == 0
  then none else some ⟨total, hdl, tg⟩

def nonHdl (input : Input) : ExactRat :=
  (ExactRat.ofJsonNum input.totalCholesterolMgDl).sub (ExactRat.ofJsonNum input.hdlMgDl)

def vldl (input : Input) : ExactRat :=
  (ExactRat.ofJsonNum input.triglyceridesMgDl).divPosNat 5 (by decide)

def rawEstimate (input : Input) : ExactRat := (nonHdl input).sub (vldl input)

theorem cholesterol_mass_balance (input : Input) :
    ((rawEstimate input).add ((ExactRat.ofJsonNum input.hdlMgDl).add (vldl input))).eqVal
      (ExactRat.ofJsonNum input.totalCholesterolMgDl) := by
  simp only [rawEstimate, nonHdl, ExactRat.eqVal, ExactRat.sub, ExactRat.add, Int.natCast_mul]
  grind

theorem five_times_vldl_is_triglycerides (input : Input) :
    ((vldl input).mul (ExactRat.ofNat 5)).eqVal (ExactRat.ofJsonNum input.triglyceridesMgDl) := by
  simp only [vldl, ExactRat.eqVal, ExactRat.mul, ExactRat.divPosNat, ExactRat.ofNat, Int.natCast_mul]
  grind

def validByTriglycerides (input : Input) : Bool :=
  (ExactRat.ofJsonNum input.triglyceridesMgDl).lt (ExactRat.ofNat 400)

def estimate (input : Input) : Option JsonNum :=
  if validByTriglycerides input && decide ((rawEstimate input).num ≥ 0)
  then some ((rawEstimate input).roundToJsonNum 1) else none

def calculate (input : Input) : SimpleClinicalResult :=
  let valid := validByTriglycerides input
  let ldl := estimate input
  let other := (nonHdl input).roundToJsonNum 1
  let vldlValue := if valid then some ((vldl input).roundToJsonNum 1) else none
  let estimated := ldl.isSome
  let warnings : Array ClinicalWarning :=
    (if !valid then #[
      { level := .caution
        message := "Triglicerídeos ≥400 mg/dL impedem o uso clínico da fórmula de Friedewald; use Martin/Hopkins, colesterol não-HDL ou mensuração de LDL-C conforme o protocolo aplicável." }
    ] else if !estimated then #[
      { level := .caution
        message := "A equação produziria LDL-C negativo; o resultado não foi emitido. Revise unidades, amostra e método laboratorial." }
    ] else #[]) ++ #[
      { level := .info
        message := "A equação original foi derivada de plasma em jejum e perde acurácia com triglicerídeos elevados ou LDL-C baixo. A SBC 2025 recomenda Martin/Hopkins para todos os indivíduos; a ACC/AHA 2026 também prefere equações mais modernas quando disponíveis." }
    ]
  { title := "LDL-C Friedewald"
    value := (ldl.map DisplayValue.num).getD (.str "Não calculável")
    unit := if estimated then some "mg/dL" else none
    tone := if estimated then .info else .warning
    metrics := some ((vldlValue.map fun value => #[{ label := "VLDL estimado", value := .num value, unit := some "mg/dL" }]).getD #[] ++ #[
      { label := "Colesterol não-HDL", value := .num other, unit := some "mg/dL" },
      { label := "TG <400 mg/dL", value := .str (if valid then "sim" else "não") }
    ])
    interpretation :=
      { severity := .none
        summary := match ldl with
          | some value => s!"LDL-C calculado por Friedewald: {value.toString} mg/dL."
          | none => if valid then "LDL-C não calculável por Friedewald porque a equação produziria valor negativo."
            else "LDL-C não calculável por Friedewald com triglicerídeos ≥400 mg/dL."
        recommendationLevel := .notApplicable
        recommendations := #[
          if estimated then
            "Não interprete este número como meta isolada; prefira o método recomendado pelo protocolo e estratifique o risco global."
          else
            "Use Martin/Hopkins, colesterol não-HDL ou mensuração de LDL-C conforme o protocolo; o colesterol não-HDL permanece disponível neste resultado."
        ]
        warnings }
    extraFields := #[
      ("ldlMgDl", (ldl.map Value.num).getD .null),
      ("vldlEstimateMgDl", (vldlValue.map Value.num).getD .null),
      ("nonHdlMgDl", .num other),
      ("validByTriglycerides", .bool valid)
    ] }

theorem triglyceride_cutoff (input : Input) :
    validByTriglycerides input = true ↔
      (ExactRat.ofJsonNum input.triglyceridesMgDl).ltProp (ExactRat.ofNat 400) := by
  simp [validByTriglycerides, ExactRat.lt_iff_ltProp]

theorem estimated_iff_eligible (input : Input) :
    (estimate input).isSome = true ↔ validByTriglycerides input = true ∧ 0 ≤ (rawEstimate input).num := by
  by_cases tg : validByTriglycerides input = true <;> by_cases raw : 0 ≤ (rawEstimate input).num <;>
    simp [estimate, tg, raw]

theorem non_hdl_available_without_ldl (input : Input) :
    (calculate input).extraFields[2]? = some ("nonHdlMgDl", .num ((nonHdl input).roundToJsonNum 1)) := by
  rfl

theorem no_treatment_target (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by
  rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "exact_cholesterol_mass_balance", "vldl_equals_one_fifth_of_triglycerides", "strict_triglyceride_cutoff", "estimate_requires_valid_triglycerides_and_nonnegative_raw_value",
      "non_hdl_always_returned", "no_treatment_target"
    ]
    unverifiedScope := #[
      "The exact decimal estimate determines eligibility and is rounded once for display. Laboratory measurement quality and biological accuracy of the triglyceride-to-VLDL assumption are outside these proofs.",
      "The original fasting cohort supported estimation in a limited range. The app excludes 400 mg/dL and above, and clinical guidelines favor newer methods."
    ] }

def evaluateJson (input : Value) : Value :=
  let reason := "Informe colesterol total ≥ HDL e triglicerídeos plausíveis em mg/dL."
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason
  | some data =>
    if (ExactRat.ofJsonNum data.totalCholesterolMgDl).lt (ExactRat.ofJsonNum data.hdlMgDl) then
      errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason #[
        ("totalCholesterolMgDl", "Colesterol total deve ser maior ou igual ao HDL informado.") ]
    else okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

private def positiveSchema (range : NumberRange) : Value :=
  .obj #[("type", .str "number"), ("exclusiveMinimum", .num range.minimum), ("maximum", .num range.maximum)]

private def nullableNumber : Value :=
  .obj #[("type", .arr #[.str "number", .str "null"])]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Friedewald WT, et al. Clin Chem. 1972;18(6):499-502. DOI: 10.1093/clinchem/18.6.499"
      url := "https://doi.org/10.1093/clinchem/18.6.499"
      version := "Ano(s) explicitado(s) na referência: 1972" },
    { id := "reference-2"
      citation := "SBC. Diretriz Brasileira de Dislipidemias e Prevenção da Aterosclerose — 2025. DOI: 10.36660/abc.20250640"
      url := "https://doi.org/10.36660/abc.20250640"
      version := "Ano(s) explicitado(s) na referência: 2025" },
    { id := "reference-3"
      citation := "ACC/AHA Guideline on the Management of Dyslipidemia 2026. DOI: 10.1161/CIR.0000000000001423"
      url := "https://doi.org/10.1161/CIR.0000000000001423"
      version := "Ano(s) explicitado(s) na referência: 2026" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Em mg/dL, não HDL = colesterol total − HDL, VLDL = TG/5 e LDL estimado = colesterol total − HDL − TG/5."
      sources := #[{ sourceId := "reference-1", locator := "Friedewald, Levy e Fredrickson, 1972, pp. 499–500, estimativa de VLDL e equação de LDL em plasma em jejum" }, { sourceId := "reference-2", locator := "SBC 2025, seções 3.1.1.2.2.3–4, cálculo do LDL-c e medida do colesterol não HDL" }]
      declarations := #["MedCalc.Calculators.Friedewald.nonHdl", "MedCalc.Calculators.Friedewald.vldl", "MedCalc.Calculators.Friedewald.rawEstimate", "MedCalc.Calculators.Friedewald.estimate"]
      theorems := #["MedCalc.Calculators.Friedewald.cholesterol_mass_balance", "MedCalc.Calculators.Friedewald.five_times_vldl_is_triglycerides"]
      support := .sourceVerified
      notes := "Conferida a relação em mg/dL. O núcleo utiliza decimais exatos e prova que colesterol total = LDL estimado + HDL + TG/5; arredonda uma única vez para exibir." },
    { id := "domain-2"
      kind := .domain
      statement := "TG ≥400 mg/dL impede a estimativa Friedewald; o colesterol não HDL permanece disponível. O resultado não estabelece alvo terapêutico."
      sources := #[{ sourceId := "reference-1", locator := "Friedewald et al., 1972, Tabela 2 e discussão, análise restrita a TG inferiores a 400 mg/dL" }, { sourceId := "reference-2", locator := "SBC 2025, métodos de estimação do LDL-c e recomendação da equação de Martin/Hopkins" }]
      declarations := #["MedCalc.Calculators.Friedewald.validByTriglycerides", "MedCalc.Calculators.Friedewald.estimate", "MedCalc.Calculators.Friedewald.calculate"]
      theorems := #["MedCalc.Calculators.Friedewald.triglyceride_cutoff", "MedCalc.Calculators.Friedewald.estimated_iff_eligible", "MedCalc.Calculators.Friedewald.non_hdl_available_without_ldl", "MedCalc.Calculators.Friedewald.no_treatment_target"]
      support := .sourceVerified
      notes := "Os dados da tabela original restringem-se a TG <400 mg/dL; a estimativa perde acurácia em hipertrigliceridemia e não é indicada em disbetalipoproteinemia. O não HDL é a diferença entre total e HDL independentemente desse corte." }
  ]
  publicDocs := #[
    { toolId := some "friedewald-ldl-colesterol"
      method := "Estimativa aritmética do LDL-C por Friedewald."
      population := "Lipidograma com valores nas mesmas unidades; contexto original de plasma em jejum."
      variant := "Friedewald histórico em mg/dL, sem Martin/Hopkins ou Sampson."
      calculation := "LDL = CT − HDL − TG/5; VLDL = TG/5; não-HDL = CT − HDL. Exibição com uma casa decimal."
      thresholds := "TG ≥400 mg/dL bloqueia LDL/VLDL; LDL matemático <0 também não é emitido. Não-HDL permanece disponível."
      interpretation := "Estimativa laboratorial, sem meta terapêutica isolada."
      limitations := "Perde acurácia com TG altos e LDL baixo; métodos atuais podem ser preferíveis. A fonte de 1972 foi apenas localizada; a fórmula foi conferida no resumo do estudo comparativo primário de 1990."
      inputs := #[
        { label := "Colesterol total, HDL-C e triglicerídeos", unit := "mg/dL", notes := some "CT≥HDL; valores explícitos" }
      ]
      sources := #[
        { id := "friedewald1972"
          reference := .publicContext "Friedewald WT, Levy RI, Fredrickson DS. Clin Chem. 1972;18:499–502." (some "https://pubmed.ncbi.nlm.nih.gov/4337382/")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Equação de LDL em mg/dL e restrição a TG <400 mg/dL nas tabelas; comparados aos cálculos exatos do núcleo." },
        { id := "warnick1990"
          reference := .publicContext "Warnick GR, et al. Clin Chem. 1990;36:15–19." (some "https://pubmed.ncbi.nlm.nih.gov/2297909/")
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Resumo de estudo comparativo primário conferido: fórmula CT−HDL−TG/5 e queda de acurácia com TG maiores." }
      ]
      correspondence :=
        { status := "matched"
          summary := "O cálculo usa decimais exatos antes de arredondar. Conserva a identidade CT = HDL + VLDL + LDL e o corte clássico de TG." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "LDL-C pela equação de Friedewald"
    category := "cardiovascular"
    description := "Estima LDL-C em mg/dL quando triglicerídeos são menores que 400 mg/dL"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Friedewald WT, et al. Clin Chem. 1972;18(6):499-502. DOI: 10.1093/clinchem/18.6.499",
      "SBC. Diretriz Brasileira de Dislipidemias e Prevenção da Aterosclerose — 2025. DOI: 10.36660/abc.20250640",
      "ACC/AHA Guideline on the Management of Dyslipidemia 2026. DOI: 10.1161/CIR.0000000000001423"
    ]
    inputSchemaJson := Schema.object #[
      ("totalCholesterolMgDl", positiveSchema totalRange), ("hdlMgDl", positiveSchema hdlRange),
      ("triglyceridesMgDl", tgRange.schema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("ldlMgDl", nullableNumber), ("vldlEstimateMgDl", nullableNumber),
      ("nonHdlMgDl", Schema.number), ("validByTriglycerides", Schema.boolean)
    ] (valueSchema := .obj #[("type", .arr #[.str "number", .str "string"])])
    evaluate := evaluateJson }

end MedCalc.Calculators.Friedewald
