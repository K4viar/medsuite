module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.TransferrinSaturation

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "saturacao-de-transferrina-ist"
def clinicalVersion : String := "1.3.0"

def rawSaturationPercent (serumIron tibc : ExactRat) : Option ExactRat := do
  let fraction ← serumIron.div? tibc
  return (ExactRat.ofNat 100).mul fraction

def validateInput (serumIron tibc : ExactRat) : Option ExactRat :=
  if (ExactRat.ofNat 0).le serumIron && serumIron.le (.ofNat 1000) &&
      (ExactRat.ofNat 1).le tibc && tibc.le (.ofNat 2000) then
    rawSaturationPercent serumIron tibc
  else none

def parseInput (json : Value) : Option ExactRat := do
  let serumIron ← json.getNum? "serumIronUgDl"
  let tibc ← json.getNum? "tibcUgDl"
  validateInput (.ofJsonNum serumIron) (.ofJsonNum tibc)

inductive SaturationBand where
  | low | borderline | usual | high
  deriving DecidableEq

def SaturationBand.label : SaturationBand → String
  | .low => "baixo"
  | .borderline => "limítrofe"
  | .usual => "faixa usual"
  | .high => "elevado"

def classify (raw : ExactRat) : SaturationBand :=
  if raw.num < 16 * (raw.den : Int) then .low
  else if raw.num < 20 * (raw.den : Int) then .borderline
  else if 45 * (raw.den : Int) ≤ raw.num then .high
  else .usual

def interpret (raw : ExactRat) (display : JsonNum) (band : SaturationBand) : ClinicalInterpretation :=
  let labWarnings : Array ClinicalWarning := #[
    { level := .info
      message := "Os cortes não são universais: <16% é um corte geral de rastreio de deficiência; 20% é usado sobretudo com inflamação/DRC; ≥45% é um corte de rastreio de sobrecarga em contextos de suspeita. O IST isolado não diagnostica deficiência, DRC ou sobrecarga." },
    { level := .info
      message := "Na DRC, a leitura exige ferritina, estágio e modalidade de diálise; as decisões do KDIGO 2026 e do PCDT brasileiro não são aplicadas por este cálculo." },
    { level := .info
      message := "O cálculo presume ferro sérico e capacidade total de ligação do ferro nas mesmas unidades laboratoriais; variação diurna, alimentação, ferro recente e transfusão podem alterar a amostra." }
  ]
  let warnings :=
    if 100 * (raw.den : Int) < raw.num then
      #[{ level := .caution
          message := "IST calculado acima de 100% não deve ser truncado: confirme unidades, método da CTLF/TIBC, integridade da amostra e exposição recente a ferro. O valor pode refletir relação laboratorial não fisiológica e exige revisão do laudo." }] ++ labWarnings
    else labWarnings
  { severity := if band = .usual then .none else .low
    summary := s!"IST {display.toString}%: {band.label}."
    recommendationLevel := .notApplicable
    recommendations := #[]
    warnings := warnings }

def calculate (raw : ExactRat) : SimpleClinicalResult :=
  let display := raw.roundToJsonNum 1
  let band := classify raw
  { title := "Índice de saturação de transferrina"
    value := .num display
    unit := some "%"
    tone := if band = .usual then .success else .warning
    interpretation := interpret raw display band
    metrics := some #[{ label := "Classificação prática", value := .str band.label }]
    extraFields := #[("transferrinSaturationPercent", .num display)] }

theorem validates_bounds (iron tibc result : ExactRat)
    (valid : validateInput iron tibc = some result) :
    (ExactRat.ofNat 0).leProp iron ∧ iron.leProp (.ofNat 1000) ∧
    (ExactRat.ofNat 1).leProp tibc ∧ tibc.leProp (.ofNat 2000) := by
  unfold validateInput at valid
  split at valid
  · rename_i bounds
    simpa [Bool.and_eq_true, ExactRat.le_iff_leProp, and_assoc] using bounds
  · contradiction

theorem percent_of_concentration_ratio (iron tibc result : ExactRat)
    (positive : 0 < tibc.num) (evaluation : rawSaturationPercent iron tibc = some result) :
    result.num = 100 * (iron.num * (tibc.den : Int)) ∧ result.den = iron.den * tibc.num.natAbs := by
  have nonzero : 0 < tibc.num.natAbs := Int.natAbs_pos.mpr (by omega)
  have nonnegative : ¬ tibc.num < 0 := by omega
  simp [rawSaturationPercent, ExactRat.div?, nonzero, nonnegative, ExactRat.mul, ExactRat.ofNat] at evaluation
  subst result
  simp

theorem reference_cutoffs (raw : ExactRat) :
    (classify raw = .low ↔ raw.num < 16 * (raw.den : Int)) ∧
    (classify raw = .borderline ↔ 16 * (raw.den : Int) ≤ raw.num ∧ raw.num < 20 * (raw.den : Int)) ∧
    (classify raw = .usual ↔ 20 * (raw.den : Int) ≤ raw.num ∧ raw.num < 45 * (raw.den : Int)) ∧
    (classify raw = .high ↔ 45 * (raw.den : Int) ≤ raw.num) := by
  have := raw.denPos
  unfold classify
  split <;> (try split) <;> (try split) <;> simp_all <;> omega

theorem additional_warning_iff_above_hundred (raw : ExactRat) (display : JsonNum) (band : SaturationBand) :
    (interpret raw display band).warnings.size = 4 ↔ 100 * (raw.den : Int) < raw.num := by
  unfold interpret
  split <;> simp_all

theorem no_treatment_recommendation (raw : ExactRat) :
    (calculate raw).interpretation.recommendationLevel = .notApplicable := by
  unfold calculate interpret
  rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "accepted_input_bounds_exclude_zero_denominator",
      "exact_ratio_and_all_four_screening_bands_before_display_rounding",
      "additional_sample_verification_warning_iff_raw_ist_exceeds_100",
      "no_treatment_recommendation"
    ]
    unverifiedScope := #[
      "The individual diagnosis and applicability of the screening thresholds require clinical evaluation.",
      "The bands are contextual screening signals and differ from laboratory reference ranges."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe ferro sérico ≥0 e CTLF/TIBC >0 em µg/dL, dentro dos limites do formulário."
  | some valid => okEnvelope calculatorId clinicalVersion verification (calculate valid).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Mayo Clinic Laboratories. Iron and Total Iron-Binding Capacity, Serum (SFEC). https://www.mayocliniclabs.com/test-catalog/overview/621385"
        url := "https://www.mayocliniclabs.com/test-catalog/overview/621385"
        version := "Catálogo Mayo, SFEC, consultado em 2026-11-21" },
      { id := "ref-2"
        citation := "ARUP Laboratories Test Directory. Iron and Iron Binding Capacity (0020420). https://ltd.aruplab.com/Tests/Pub/0020420"
        url := "https://ltd.aruplab.com/Tests/Pub/0020420"
        version := "Diretório ARUP, teste 0020420, consultado em 2026-11-21" },
      { id := "ref-3"
        citation := "Ministério da Saúde. PCDT Anemia na Doença Renal Crônica (Portaria SAS/MS nº 365/2017; anexo alterado em 2018)."
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/a/anemia-na-doenca-renal-cronica,pdf"
        version := "2018" },
      { id := "ref-4"
        citation := "KDIGO. 2026 Clinical Practice Guideline for the Management of Anemia in CKD. https://kdigo.org/wp-content/uploads/2026/04/KDIGO-2026-Anemia-in-CKD-Guideline.pdf"
        url := "https://kdigo.org/wp-content/uploads/2026/04/KDIGO-2026-Anemia-in-CKD-Guideline.pdf"
        version := "2026" },
      { id := "ref-5"
        citation := "Bacon BR, et al. AASLD Practice Guideline. Hepatology. 2011;54(1):328-343. DOI: 10.1002/hep.24330."
        url := "https://doi.org/10.1002/hep.24330"
        version := "2011" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Saturação de transferrina. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/saturacao-de-transferrina-ist.md", sha256 := "099d6cbbf5008f50d2f3aabf6ecb14834961253446d4c26d26cd672832ed91a3" } }
    ]
    claims := #[
      { id := "laboratory-ratio"
        kind := .formula
        statement := "IST = 100×ferro sérico/TIBC, exigindo a mesma unidade de concentração e denominador positivo."
        sources := #[{ sourceId := "ref-1", locator := "SFEC, Clinical Information e Method Description, cálculo de Percent saturation" }]
        declarations := #["MedCalc.Calculators.TransferrinSaturation.rawSaturationPercent", "MedCalc.Calculators.TransferrinSaturation.validateInput"]
        theorems := #["MedCalc.Calculators.TransferrinSaturation.validates_bounds", "MedCalc.Calculators.TransferrinSaturation.percent_of_concentration_ratio"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Ferro sérico dividido pela capacidade total de ligação do ferro, multiplicado por 100. O catálogo informa ambas as concentrações em µg/dL e o resultado em porcentagem." },
      { id := "contextual-bands"
        kind := .classification
        statement := "Os cortes exibidos <16%, 16–<20%, 20–<45% e ≥45% combinam contextos de deficiência/inflamação e rastreio de sobrecarga; não são um intervalo laboratorial universal."
        sources := #[{ sourceId := "ref-1", locator := "SFEC, Interpretation, cortes de 16% e 20% e intervalo de referência 14–50%" }, { sourceId := "ref-5", locator := "Recomendação 3 e Figura 3, TS ≥45% na suspeita de hemocromatose" }]
        declarations := #["MedCalc.Calculators.TransferrinSaturation.classify", "MedCalc.Calculators.TransferrinSaturation.interpret"]
        theorems := #["MedCalc.Calculators.TransferrinSaturation.reference_cutoffs"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Mayo distingue rastreio de deficiência e inflamação. AASLD usa ≥45% com suspeita clínica ou familiar e ferritina no contexto de hemocromatose. O aplicativo combina os cortes e nomeia as faixas; a faixa intermediária não substitui o intervalo do laboratório." },
      { id := "domain-and-extremes"
        kind := .domain
        statement := "O módulo não conhece idade, gestação, ferritina ou modalidade de DRC; não aplica critérios de ferro/DRC e não trunca o resultado matemático acima de 100%."
        sources := #[{ sourceId := "documentation-1", locator := "Escopo" }]
        declarations := #["MedCalc.Calculators.TransferrinSaturation.parseInput", "MedCalc.Calculators.TransferrinSaturation.calculate"]
        theorems := #["MedCalc.Calculators.TransferrinSaturation.additional_warning_iff_above_hundred", "MedCalc.Calculators.TransferrinSaturation.no_treatment_recommendation"]
        support := .projectDecision
        notes := "Os limites de entrada são guardas operacionais; repetir ou investigar um resultado depende do contexto e método laboratorial." }
    ]
    publicDocs := #[
      { method := "Cálculo do índice de saturação de transferrina (IST/TSAT) a partir de ferro sérico e CTLF/TIBC na mesma unidade."
        population := "Resultado laboratorial contextual. O cálculo em si não pressupõe diagnóstico; interpretação depende de idade, sexo, inflamação, ferritina, DRC/diálise, transfusão/ferro recente e método do laboratório."
        variant := "Relação ferro/TIBC ×100 com rótulos práticos compostos de diferentes contextos (deficiência geral, inflamação e sobrecarga), explicitamente não universais."
        calculation := "IST (%) = ferro sérico ÷ CTLF/TIBC ×100. A classificação usa o valor bruto; exibição arredonda para uma casa. Valores >100% não são truncados e geram aviso de conferência."
        thresholds := "Rótulos contextuais do runtime: <16% baixo; 16–<20% limítrofe; 20–<45% faixa usual; ≥45% elevado. Mayo publica <16% para rastreio geral, 20% em inflamação e >45% frequentemente em sobrecarga; esses cortes não compõem uma escala diagnóstica universal."
        interpretation := "Ler com intervalo do laboratório e painel de ferro. Na DRC, KDIGO usa TSAT junto com ferritina e modalidade de diálise; na suspeita de hemocromatose, ≥45% aciona investigação adicional com ferritina/genética conforme contexto."
        limitations := "Misturar unidades invalida o cálculo. Variação diurna/pós-prandial, inflamação, ferro recente, transfusão e método influenciam o resultado. O módulo não coleta ferritina, hemoglobina ou modalidade de diálise e não deve iniciar/interromper ferro nem diagnosticar sobrecarga isoladamente."
        inputs := #[
          { label := "Ferro sérico", unit := "µg/dL" },
          { label := "CTLF/TIBC", unit := "µg/dL" }
        ]
        sources := #[
          { id := "mayoIron"
            reference := .evidence "ref-1" (some "Mayo Clinic Laboratories. Iron and Total Iron-Binding Capacity, Serum (SFEC).") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Fórmula conferida: percent saturation = iron/TIBC ×100. Mayo publica intervalo 14–50%, <16% para rastreio geral de deficiência, 20% na presença de inflamação e >45% frequentemente em hemocromatose." },
          { id := "kdigo2026"
            reference := .publicContext "KDIGO 2026 Clinical Practice Guideline for the Management of Anemia in CKD." (some "https://kdigo.org/guidelines/anemia-in-ckd/")
            role := "context"
            supports := #["population", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Diretriz vigente confirmada para contexto de DRC; decisões de ferro usam TSAT junto com ferritina e modalidade de diálise e não são inferidas pelo cálculo isolado." },
          { id := "aasldIron"
            reference := .publicContext "AASLD. Diagnosis and Management of Hemochromatosis. Practice Guideline. 2011." (some "https://www.aasld.org/practice-guidelines/management-hemochromatosis")
            role := "context"
            supports := #["thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Algoritmo oficial conferido: TSAT ≥45% e/ou ferritina elevada aciona investigação adicional em população-alvo; não é diagnóstico isolado de hemocromatose." }
        ]
        correspondence :=
          { status := "partial"
            summary := "A fórmula é diretamente confirmada; os três pontos de corte individuais são fonte-dependentes e válidos em contextos distintos, de modo que a faixa 16–<20/20–<45 é uma apresentação contextual do produto, não uma classificação única validada." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Saturação de transferrina"
    category := "oncology-hematology"
    description := "Cálculo contextual do IST a partir de ferro sérico e CTLF/TIBC; não diagnóstico"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Mayo Clinic Laboratories. Iron and Total Iron-Binding Capacity, Serum (SFEC). https://www.mayocliniclabs.com/test-catalog/overview/621385",
      "ARUP Laboratories Test Directory. Iron and Iron Binding Capacity (0020420). https://ltd.aruplab.com/Tests/Pub/0020420",
      "Ministério da Saúde. PCDT Anemia na Doença Renal Crônica (Portaria SAS/MS nº 365/2017; anexo alterado em 2018).",
      "KDIGO. 2026 Clinical Practice Guideline for the Management of Anemia in CKD. https://kdigo.org/wp-content/uploads/2026/04/KDIGO-2026-Anemia-in-CKD-Guideline.pdf",
      "Bacon BR, et al. AASLD Practice Guideline. Hepatology. 2011;54(1):328-343. DOI: 10.1002/hep.24330."
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("required", .arr #[.str "serumIronUgDl", .str "tibcUgDl"]),
      ("properties", .obj #[
        ("serumIronUgDl", .obj #[("type", .str "number"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat 1000)]),
        ("tibcUgDl", .obj #[("type", .str "number"), ("minimum", Value.ofNat 1), ("maximum", Value.ofNat 2000)])
      ])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("transferrinSaturationPercent", Schema.number)]
    evaluate := evaluateJson }

end MedCalc.Calculators.TransferrinSaturation
