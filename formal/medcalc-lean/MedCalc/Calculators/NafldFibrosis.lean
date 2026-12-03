module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.NafldFibrosis

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "fibrose-da-doenca-hepatica-gordurosa-nao-alcoolica"
def clinicalVersion := "2.1.0"

private def ageRange := NumberRange.fromNats 18 120
private def bmiRange := NumberRange.fromNats 10 80
private def enzymeRange := NumberRange.fromNats 1 5000
private def plateletsRange := NumberRange.fromNats 1 2000
private def albuminRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 8⟩

inductive GlycemicStatus where
  | normal | impairedFastingGlucose | type2Diabetes
  deriving DecidableEq

def GlycemicStatus.key : GlycemicStatus → String
  | .normal => "normal"
  | .impairedFastingGlucose => "impaired-fasting-glucose"
  | .type2Diabetes => "type2-diabetes"

private def GlycemicStatus.label : GlycemicStatus → String
  | .normal => "sem alteração glicêmica"
  | .impairedFastingGlucose => "glicemia de jejum alterada/pré-diabetes"
  | .type2Diabetes => "diabetes tipo 2"

def GlycemicStatus.factor : GlycemicStatus → Nat
  | .normal => 0
  | .impairedFastingGlucose | .type2Diabetes => 1

theorem angulo_hyperglycemia_factor :
    GlycemicStatus.normal.factor = 0 ∧ GlycemicStatus.impairedFastingGlucose.factor = 1 ∧
      GlycemicStatus.type2Diabetes.factor = 1 := by decide

structure Input where
  compatibleContext : Bool
  ageYears : Nat
  bmi : JsonNum
  glycemicStatus : GlycemicStatus
  astAltRatio : ExactRat
  platelets : JsonNum
  albumin : JsonNum

def parseInput (json : Value) : Option Input := do
  let context ← json.getBool? "hasCompatibleMasldContext"
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let bmi ← bmiRange.read json "bmiKgM2"
  let glycemic ← match json.getStr? "glycemicStatus" with
    | some "normal" => some GlycemicStatus.normal
    | some "impaired-fasting-glucose" => some GlycemicStatus.impairedFastingGlucose
    | some "type2-diabetes" => some GlycemicStatus.type2Diabetes
    | _ => none
  let ast ← enzymeRange.read json "astUL"
  let alt ← enzymeRange.read json "altUL"
  let astAltRatio ← (ExactRat.ofJsonNum ast).div? (ExactRat.ofJsonNum alt)
  let platelets ← plateletsRange.read json "platelets10e9L"
  let albumin ← albuminRange.read json "albuminGdl"
  return ⟨context, age.toNat, bmi, glycemic, astAltRatio, platelets, albumin⟩

inductive Band where
  | low | indeterminate | high
  deriving DecidableEq

def lowerCutoff := ExactRat.ofJsonNum (JsonNum.ofScaled (-1455) 3)
def upperCutoff := ExactRat.ofJsonNum (JsonNum.ofScaled 676 3)

def classify (score : ExactRat) : Band :=
  if score.lt lowerCutoff then .low
  else if score.le upperCutoff then .indeterminate else .high

theorem original_closed_gray_zone (score : ExactRat) :
    classify score = .indeterminate ↔ lowerCutoff.leProp score ∧ score.leProp upperCutoff := by
  by_cases low : score.ltProp lowerCutoff <;> by_cases middle : score.leProp upperCutoff <;>
    simp [classify, ExactRat.lt_iff_ltProp, ExactRat.le_iff_leProp, low, middle] <;>
    simp_all [ExactRat.ltProp, ExactRat.leProp, Int.not_lt]

private def Band.key : Band → String
  | .low => "low"
  | .indeterminate => "indeterminate"
  | .high => "high"

private def Band.label : Band → String
  | .low => "baixa probabilidade de fibrose avançada (<-1,455)"
  | .indeterminate => "zona cinzenta (-1,455 a 0,676)"
  | .high => "alta probabilidade de fibrose avançada (>0,676)"

private def Band.severity : Band → Severity
  | .low => .low
  | .indeterminate => .moderate
  | .high => .high

def accuracyWarnings (input : Input) : Array ClinicalWarning :=
  (if input.ageYears < 35 then #[{
    level := .caution
    message := "FIB-4 e NFS têm baixo desempenho em MASLD antes dos 35 anos; não use um resultado baixo para excluir fibrose avançada." }]
  else #[]) ++
  (if 30 ≤ input.bmi.toFloat then #[{
    level := .caution
    message := "A AASLD considera o NFS pouco acurado em pessoas com obesidade (IMC ≥30 kg/m²); não use a categoria isoladamente." }]
  else #[]) ++
  (if input.glycemicStatus = .type2Diabetes then #[{
    level := .caution
    message := "A AASLD considera o NFS pouco acurado em diabetes tipo 2; prefira a via contemporânea baseada em FIB-4 e avaliação secundária." }]
  else #[])

def limitedAccuracy (input : Input) : Bool := !(accuracyWarnings input).isEmpty

theorem any_accuracy_limitation_flags_the_result (input : Input) :
    limitedAccuracy input = true ↔
      input.ageYears < 35 ∨ 30 ≤ input.bmi.toFloat ∨ input.glycemicStatus = .type2Diabetes := by
  by_cases young : input.ageYears < 35 <;> by_cases obese : 30 ≤ input.bmi.toFloat <;>
    by_cases diabetes : input.glycemicStatus = .type2Diabetes <;>
    simp [limitedAccuracy, accuracyWarnings, young, obese, diabetes]

def presentationTone (band : Band) (limited : Bool) : Tone :=
  match band with
  | .low => if limited then .warning else .success
  | .indeterminate => .warning
  | .high => .danger

theorem limited_accuracy_never_uses_a_reassuring_tone (band : Band) :
    presentationTone band true ≠ .success := by cases band <;> decide

private def recommendation (band : Band) (limited : Bool) : String :=
  if limited then
    "Não confirme nem exclua fibrose avançada com o NFS isolado; aplique a via atual com FIB-4 e elastografia ou outro teste de segunda linha quando indicado."
  else if band = .low then
    "O cutoff original apoia baixa probabilidade de fibrose avançada, mas o seguimento deve usar a estratégia contemporânea de risco para MASLD."
  else
    "Resultado original indeterminado ou alto: prossiga com a estratégia contemporânea em etapas, preferencialmente FIB-4 e elastografia/ELF conforme o contexto."

private def metabolicWarning (status : GlycemicStatus) : Array ClinicalWarning :=
  if status = .normal then #[] else #[{
    level := .info
    message := "Para pré-diabetes ou DM2, a SBD 2025 recomenda rastrear fibrose avançada com FIB-4 e realizar elastografia transitória quando FIB-4 ≥1,3." }]

def fibrosisScore (input : Input) : ExactRat :=
  let age := ExactRat.ofNat (37 * input.ageYears)
  let bmi := (ExactRat.ofNat 94).mul (ExactRat.ofJsonNum input.bmi)
  let glucose := ExactRat.ofNat (1130 * input.glycemicStatus.factor)
  let ratio := (ExactRat.ofNat 990).mul input.astAltRatio
  let platelets := (ExactRat.ofNat 13).mul (ExactRat.ofJsonNum input.platelets)
  let albumin := (ExactRat.ofNat 660).mul (ExactRat.ofJsonNum input.albumin)
  let sum := ((((((ExactRat.ofInt (-1675)).add age).add bmi).add glucose).add ratio).sub platelets).sub albumin
  sum.divPosNat 1000 (by decide)

def calculate (input : Input) : SimpleClinicalResult :=
  let rawScore := fibrosisScore input
  let score := rawScore.roundToJsonNum 3
  let band := classify rawScore
  let limited := limitedAccuracy input
  { title := "NAFLD Fibrosis Score (NFS)"
    value := .num score
    tone := presentationTone band limited
    metrics := some #[
      { label := "Categoria original", value := .str band.label },
      { label := "Acurácia neste perfil", value := .str (if limited then "limitada" else "sem limitação específica identificada") }
    ]
    breakdown := some #[
      { label := "Idade", value := .num (JsonNum.ofNat input.ageYears), unit := some "anos" },
      { label := "IMC", value := .num input.bmi, unit := some "kg/m²" },
      { label := "Estado glicêmico", value := .str input.glycemicStatus.label },
      { label := "AST/ALT", value := .num (input.astAltRatio.roundToJsonNum 3) },
      { label := "Plaquetas", value := .num input.platelets, unit := some "× 10⁹/L" },
      { label := "Albumina", value := .num input.albumin, unit := some "g/dL" }
    ]
    interpretation := {
      severity := band.severity
      summary := s!"NFS {formatInputNumber score}: {band.label}."
      recommendationLevel := if band = .low ∧ limited = false then .consider else .recommend
      recommendations := #[recommendation band limited]
      warnings := #[
        { level := .info
          message := "“NAFLD Fibrosis Score” é o nome histórico do instrumento. A nomenclatura atual é MASLD/DHEM e MASH substitui NASH; o NFS não diagnostica MASH." },
        { level := .caution
          message := "O NFS foi derivado em adultos com NAFLD confirmada por biópsia. A EASL 2024 mantém a fórmula como teste disponível, mas recomenda um escore estabelecido como FIB-4 na primeira etapa." },
        { level := .caution
          message := "Não interprete o NFS durante doença aguda ou antes da recuperação clínica: AST, ALT, plaquetas e albumina podem variar transitoriamente; repita o escore em estabilidade." }
      ] ++ accuracyWarnings input ++ metabolicWarning input.glycemicStatus }
    extraFields := #[("score", .num score), ("riskBand", .str band.key), ("isAccuracyLimited", .bool limited)] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "angulo_binary_hyperglycemia_factor", "exact_closed_gray_zone",
      "all_three_accuracy_limitations_are_flagged", "low_band_with_limited_accuracy_is_not_reassuring",
      "compatible_context_required"
    ]
    unverifiedScope := #[
      "Original Angulo cohort used biopsy-defined NAFLD. Contemporary MASLD guidelines prefer FIB-4 followed by secondary assessment. NFS is not a standalone MASH diagnosis or fibrosis staging tool.",
      "Decimal coefficients and AST/ALT use exact rationals. The interval from −1.455 to 0.676 includes both endpoints before display rounding.",
      "The caller confirms compatible MASLD or historical NAFLD. Acute illness is a warning in this calculator. Age, obesity and diabetes limits do not switch the formula or remove the original category."
    ] }

def incompatibleContextMessage :=
  "NFS não aplicável sem diagnóstico ou contexto clínico compatível com MASLD/DHEM (ou NAFLD histórica)."

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Confirme o contexto e informe variáveis válidas para o NFS."
  | some input =>
    if input.compatibleContext then okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
    else errorEnvelope calculatorId clinicalVersion "INAPPLICABLE" incompatibleContextMessage

theorem compatible_context_required (json : Value) (input : Input)
    (parsed : parseInput json = some input) (context : input.compatibleContext = false) :
    evaluateJson json = errorEnvelope calculatorId clinicalVersion "INAPPLICABLE" incompatibleContextMessage := by
  simp [evaluateJson, parsed, context]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Angulo P, et al. Hepatology. 2007;45:846–854. https://pubmed.ncbi.nlm.nih.gov/17393509/?dopt=Abstract"
      url := "https://pubmed.ncbi.nlm.nih.gov/17393509/?dopt=Abstract"
      version := "Ano(s) explicitado(s) na referência: 2007" },
    { id := "reference-2"
      citation := "EASL–EASD–EASO clinical practice guidelines on MASLD, 2024, Table 6 and Fig. 2. https://easlcampus.eu/sites/default/files/2024-06/EASL_CPGs_on_MASLD.pdf"
      url := "https://easlcampus.eu/sites/default/files/2024-06/EASL_CPGs_on_MASLD.pdf"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-3"
      citation := "AASLD practice guidance on the clinical assessment and management of NAFLD, 2023, Table 5. https://pmc.ncbi.nlm.nih.gov/articles/PMC10735173/"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC10735173/"
      version := "Ano(s) explicitado(s) na referência: 2023" },
    { id := "reference-4"
      citation := "Rinella ME, et al. Multisociety Delphi consensus on SLD nomenclature. J Hepatol. 2023. https://doi.org/10.1016/j.jhep.2023.06.003"
      url := "https://doi.org/10.1016/j.jhep.2023.06.003"
      version := "Ano(s) explicitado(s) na referência: 2023" },
    { id := "reference-5"
      citation := "Sociedade Brasileira de Diabetes, DHEM no diabetes tipo 2 e pré-diabetes, R1–R2. https://diretriz.diabetes.org.br/doenca-hepatica-esteatotica-metabolica-dhem/"
      url := "https://diretriz.diabetes.org.br/doenca-hepatica-esteatotica-metabolica-dhem/"
      version := "Edição não explicitada na bibliografia preservada; confirmação pendente" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "NFS usa idade, IMC, hiperglicemia/diabetes, AST/ALT, plaquetas e albumina; glicemia de jejum alterada e DM2 compartilham o coeficiente original 1,13."
      sources := #[{ sourceId := "reference-1", locator := "Angulo 2007, derivação e seis preditores" }, { sourceId := "reference-2", locator := "EASL 2024, seção Blood-based tests: fórmula NFS e unidades" }]
      declarations := #["MedCalc.Calculators.NafldFibrosis.GlycemicStatus.factor", "MedCalc.Calculators.NafldFibrosis.fibrosisScore", "MedCalc.Calculators.NafldFibrosis.calculate"]
      theorems := #["MedCalc.Calculators.NafldFibrosis.angulo_hyperglycemia_factor"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: os sete coeficientes incluindo o intercepto, a razão AST/ALT e as unidades conferem com a fórmula impressa na diretriz. O marcador hiperglicêmico é binário." },
    { id := "classification-2"
      kind := .classification
      statement := "Os cortes originais são <−1,455 e >0,676; os limites pertencem à zona cinzenta. O módulo compara o valor racional exato antes da exibição arredondada."
      sources := #[{ sourceId := "reference-1", locator := "Angulo 2007, Results e dois cutoff scores para excluir e identificar fibrose avançada" }, { sourceId := "reference-2", locator := "EASL 2024, Table 6, limites F3 para NFS" }]
      declarations := #["MedCalc.Calculators.NafldFibrosis.classify"]
      theorems := #["MedCalc.Calculators.NafldFibrosis.original_closed_gray_zone"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: limites −1,455 e 0,676, com faixa indeterminada entre eles. O avaliador aplica a convenção estrita inferior/superior sobre a expressão racional sem tolerância numérica." },
    { id := "domain-3"
      kind := .domain
      statement := "Idade <35, obesidade ou DM2 acionam limitação de acurácia; é exigido contexto MASLD/DHEM compatível e um resultado baixo limitado não recebe apresentação tranquilizadora."
      sources := #[{ sourceId := "reference-3", locator := "AASLD 2023, Table 5, linha NFS" }, { sourceId := "reference-2", locator := "EASL 2024, Blood-based tests, desempenho do NFS em pessoas com menos de 35 anos" }]
      declarations := #["MedCalc.Calculators.NafldFibrosis.accuracyWarnings", "MedCalc.Calculators.NafldFibrosis.limitedAccuracy", "MedCalc.Calculators.NafldFibrosis.presentationTone", "MedCalc.Calculators.NafldFibrosis.evaluateJson"]
      theorems := #["MedCalc.Calculators.NafldFibrosis.any_accuracy_limitation_flags_the_result", "MedCalc.Calculators.NafldFibrosis.limited_accuracy_never_uses_a_reassuring_tone", "MedCalc.Calculators.NafldFibrosis.compatible_context_required"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: a AASLD lista idade <35, obesidade e diabetes tipo 2 como limitações de acurácia. Exigir confirmação do contexto e a apresentação cautelosa são decisões do aplicativo." }
  ]
  publicDocs := #[
    { toolId := some "fibrose-da-doenca-hepatica-gordurosa-nao-alcoolica"
      method := "NAFLD Fibrosis Score histórico para probabilidade de fibrose avançada."
      population := "Adultos com contexto MASLD/DHEM ou diagnóstico histórico de NAFLD confirmado; derivação original em população com biópsia."
      variant := "NFS original com nome histórico e avisos de aplicabilidade, sem recalibrar coeficientes."
      calculation := "NFS = −1,675 + 0,037 × idade + 0,094 × IMC + 1,13 × hiperglicemia + 0,99 × AST/ALT − 0,013 × plaquetas − 0,66 × albumina. Pré-DM e DM2 valem 1 na equação. O cálculo racional classifica o valor exato antes de exibir três casas decimais."
      thresholds := "<−1,455 baixo; −1,455 a 0,676 inclusive indeterminado; >0,676 alto. Idade <35, IMC ≥30 ou DM2 acionam limitação de acurácia."
      interpretation := "Não substitui a via atual em etapas com FIB-4 e teste secundário."
      limitations := "Não interpretar durante doença aguda. Acurácia é limitada nos perfis sinalizados; não diagnostica esteatose, MASH ou estágio histológico isoladamente."
      inputs := #[
        { label := "Idade, IMC e estado glicêmico", unit := "anos; kg/m²; normal/pré-DM/DM2" },
        { label := "AST, ALT, plaquetas e albumina", unit := "U/L; U/L; 10⁹/L; g/dL" },
        { label := "Contexto compatível", unit := "sim/não" }
      ]
      sources := #[
        { id := "angulo2007"
          reference := .evidence "reference-1" (some "Angulo P, et al. Hepatology. 2007;45:846–854.") (some "https://pubmed.ncbi.nlm.nih.gov/17393509/")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Resumo primário indexado conferido: 733 adultos com biópsia, seis preditores, cortes −1,455 e 0,676. Equação conferida na EASL, não no integral original." },
        { id := "easl2024"
          reference := .evidence "reference-2" (some "EASL-EASD-EASO. Clinical Practice Guidelines on MASLD. 2024.") none
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "PDF oficial: fórmulas FIB-4/NFS na página 10, algoritmo FIB-4 por idade e tabela de limites de NFS conferidos." },
        { id := "sbd-dhem2026"
          reference := .evidence "reference-5" (some "Sociedade Brasileira de Diabetes. Manejo da DHEM no DM2 e pré-diabetes, página atual edição 2026.") none
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "R1/R2 e discussão dos cortes consultadas: rastreio em adultos com pré-DM/DM2, elastografia para FIB-4 ≥1,3, limite superior ≥2,67. O cabeçalho atual é edição 2026." },
        { id := "aasld-nfs"
          reference := .evidence "reference-3" (some "Rinella ME, et al. AASLD Practice Guidance, 2023, tabela 5.") none
          role := "definition"
          supports := #["population", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "A tabela identifica menor acurácia antes dos 35 anos, em obesidade e em diabetes tipo 2." }
      ]
      correspondence :=
        { status := "matched"
          summary := "A equação e os limiares −1,455 e 0,676 correspondem aos valores publicados para o NFS. A classificação utiliza o valor exato antes do arredondamento." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let glycemicSchema := Schema.stringEnum (#[GlycemicStatus.normal, .impairedFastingGlucose, .type2Diabetes].map GlycemicStatus.key)
  let bandSchema := Schema.stringEnum (#[Band.low, .indeterminate, .high].map Band.key)
  { id := calculatorId
    name := "NAFLD Fibrosis Score (NFS) para MASLD/DHEM"
    category := "gastro-hepatology"
    description := "Instrumento histórico NFS para probabilidade de fibrose avançada em MASLD/DHEM"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Angulo P, et al. Hepatology. 2007;45:846–854. https://pubmed.ncbi.nlm.nih.gov/17393509/?dopt=Abstract",
      "EASL–EASD–EASO clinical practice guidelines on MASLD, 2024, Table 6 and Fig. 2. https://easlcampus.eu/sites/default/files/2024-06/EASL_CPGs_on_MASLD.pdf",
      "AASLD practice guidance on the clinical assessment and management of NAFLD, 2023, Table 5. https://pmc.ncbi.nlm.nih.gov/articles/PMC10735173/",
      "Rinella ME, et al. Multisociety Delphi consensus on SLD nomenclature. J Hepatol. 2023. https://doi.org/10.1016/j.jhep.2023.06.003",
      "Sociedade Brasileira de Diabetes, DHEM no diabetes tipo 2 e pré-diabetes, R1–R2. https://diretriz.diabetes.org.br/doenca-hepatica-esteatotica-metabolica-dhem/"
    ]
    inputSchemaJson := Schema.object #[
      ("hasCompatibleMasldContext", Schema.boolean), ("ageYears", ageRange.schema true), ("bmiKgM2", bmiRange.schema),
      ("glycemicStatus", glycemicSchema), ("astUL", enzymeRange.schema), ("altUL", enzymeRange.schema),
      ("platelets10e9L", plateletsRange.schema), ("albuminGdl", albuminRange.schema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.number), ("riskBand", bandSchema),
      ("isAccuracyLimited", Schema.boolean)] Schema.number
    evaluate := evaluateJson }

end MedCalc.Calculators.NafldFibrosis
