module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Maddrey

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "maddrey-hepatopatia-alcoolica"
def clinicalVersion : String := "1.1.0"

structure Input where
  patientPtSeconds : JsonNum
  controlPtSeconds : JsonNum
  bilirubinMgDl : JsonNum

def ptRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 200⟩
def bilirubinRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 100⟩

def parseInput (json : Value) : Option Input := do
  return {
    patientPtSeconds := ← ptRange.read json "patientPtSeconds"
    controlPtSeconds := ← ptRange.read json "controlPtSeconds"
    bilirubinMgDl := ← bilirubinRange.read json "bilirubinMgDl" }

def ptDifference (input : Input) : Float := input.patientPtSeconds.toFloat - input.controlPtSeconds.toFloat

def ptComponent (input : Input) : Float := 4.6 * ptDifference input

def rawScore (input : Input) : Float := ptComponent input + input.bilirubinMgDl.toFloat

def isSevere (score : Float) : Bool := decide ((32 : Float) ≤ score)

def severityBand (severe : Bool) : String := if severe then "severe" else "below-cutoff"

def classificationLabel (severe : Bool) : String :=
  if severe then "grave pelo mDF (≥ 32)" else "abaixo do corte do mDF (< 32)"

def interpret (displayScore : JsonNum) (severe : Bool) : ClinicalInterpretation :=
  { severity := if severe then .high else .moderate
    summary := s!"Função discriminante de Maddrey modificada {displayScore.toString}: {classificationLabel severe}."
    recommendationLevel := if severe then .recommend else .consider
    recommendations := #[if severe then
      "Confirme o diagnóstico, calcule o MELD e avalie infecção, sangramento, lesão renal e demais contraindicações antes de qualquer decisão sobre corticoide."
      else
      "Um mDF < 32 não exclui hepatite associada ao álcool grave por MELD, encefalopatia ou disfunção orgânica; mantenha avaliação clínica completa."]
    warnings := #[
      { level := .caution
        message := "Use o TP controle do mesmo laboratório e método da amostra do paciente. Diferenças entre controles alteram materialmente o mDF." },
      { level := .info
        message := "O mDF não confirma o diagnóstico nem deve decidir corticoide isoladamente; a diretriz ACG 2024 prioriza MELD > 20 para estratificar gravidade e orientar tratamento." }
    ] }

def calculate (input : Input) : SimpleClinicalResult :=
  let difference := ptDifference input
  let displayed := floatRoundedToJsonNum (rawScore input) 2
  let severe := isSevere (rawScore input)
  { title := "Maddrey DF"
    value := .num displayed
    tone := if severe then .danger else .info
    metrics := some #[
      { label := "Classificação", value := .str (classificationLabel severe) },
      { label := "Diferença de TP", value := .num (floatRoundedToJsonNum difference 2), unit := some "s" }
    ]
    breakdown := some #[
      { label := "TP paciente", value := .num input.patientPtSeconds, unit := some "s" },
      { label := "TP controle", value := .num input.controlPtSeconds, unit := some "s" },
      { label := "Componente 4,6 × ΔTP", value := .num (floatRoundedToJsonNum (ptComponent input) 2) },
      { label := "Bilirrubina", value := .num input.bilirubinMgDl, unit := some "mg/dL" }
    ]
    interpretation := interpret displayed severe
    extraFields := #[
      ("score", .num displayed),
      ("ptDifferenceSeconds", .num (FloatDecimal.toJsonNum difference)),
      ("severityBand", .str (severityBand severe))
    ] }

theorem result_uses_raw_severity (input : Input) :
    (calculate input).extraFields[2]? = some ("severityBand", Value.str "severe") ↔
      (32 : Float) ≤ rawScore input := by
  by_cases severe : (32 : Float) ≤ rawScore input <;>
    simp [calculate, isSevere, severityBand, severe]

theorem cutoff_includes_exactly_thirty_two :
    isSevere 31.999 = false ∧ isSevere 32 = true ∧ isSevere 32.001 = true := by decide

theorem result_encodes_signed_pt_difference (input : Input) :
    (calculate input).extraFields[1]? = some ("ptDifferenceSeconds",
      Value.num (FloatDecimal.toJsonNum (input.patientPtSeconds.toFloat - input.controlPtSeconds.toFloat))) := rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["severity_band_uses_unrounded_value", "inclusive_cutoff_at_32",
      "raw_signed_pt_difference_is_encoded_without_clamp"]
    unverifiedScope := #[
      "Binary64 evaluation order and decimal formatting require runtime verification across targets.",
      "Carithers 1989 reports enrollment above 32 or with spontaneous encephalopathy. This app uses the inclusive mDF cutoff documented by ACG 2024 and Brazilian transplant policy.",
      "Clinical diagnosis, laboratory comparability, treatment suitability and transplant eligibility are outside these proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe TP do paciente e controle entre 0,1 e 200 s e bilirrubina total entre 0,1 e 100 mg/dL."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Maddrey WC et al. Gastroenterology. 1978;75(2):193-199. DOI: 10.1016/0016-5085(78)90401-8."
      url := "https://doi.org/10.1016/0016-5085(78)90401-8"
      version := "Ano(s) explicitado(s) na referência: 1978" },
    { id := "reference-2"
      citation := "Carithers RL Jr et al. Ann Intern Med. 1989;110(9):685-690. DOI: 10.7326/0003-4819-110-9-685."
      url := "https://doi.org/10.7326/0003-4819-110-9-685"
      version := "Ano(s) explicitado(s) na referência: 1989" },
    { id := "reference-3"
      citation := "Portaria GM/MS nº 8.041/2025, republicada em 21 jan 2026, art. 129."
      url := "https://bvsms.saude.gov.br/bvs/saudelegis/gm/2026/prt8041_21_01_2026_rep.html"
      version := "Ano(s) explicitado(s) na referência: 2025, 2026" },
    { id := "reference-4"
      citation := "Jophlin LL, et al. Am J Gastroenterol. 2024;119(1):30-54. DOI: 10.14309/ajg.0000000000002572."
      url := "https://doi.org/10.14309/ajg.0000000000002572"
      version := "Ano(s) explicitado(s) na referência: 2024" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "mDF modificada = 4,6×(TP paciente − TP controle do mesmo laboratório, em segundos) + bilirrubina em mg/dL; diferenças negativas de TP são conservadas."
      sources := #[{ sourceId := "reference-2", locator := "Carithers 1989, resumo, Patients: equação modificada de inclusão" }]
      declarations := #["MedCalc.Calculators.Maddrey.ptDifference", "MedCalc.Calculators.Maddrey.ptComponent", "MedCalc.Calculators.Maddrey.rawScore"]
      theorems := #["MedCalc.Calculators.Maddrey.result_encodes_signed_pt_difference"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: a publicação explicita 4,6 × (TP do paciente − TP controle) + bilirrubina em µmol/L ÷ 17,1. O aplicativo pede bilirrubina em mg/dL. A expressão publicada não trunca diferenças negativas." },
    { id := "classification-2"
      kind := .classification
      statement := "mDF ≥32 marca a faixa grave usando o valor antes do arredondamento; diagnóstico, corticoide e transplante exigem critérios adicionais."
      sources := #[{ sourceId := "reference-3", locator := "Portaria, art. 129, incisos III–VIII" }, { sourceId := "reference-2", locator := "Carithers 1989, resumo, critério de entrada DF >32 ou encefalopatia" }]
      declarations := #["MedCalc.Calculators.Maddrey.isSevere", "MedCalc.Calculators.Maddrey.severityBand", "MedCalc.Calculators.Maddrey.interpret", "MedCalc.Calculators.Maddrey.calculate"]
      theorems := #["MedCalc.Calculators.Maddrey.result_uses_raw_severity", "MedCalc.Calculators.Maddrey.cutoff_includes_exactly_thirty_two"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: o documento brasileiro inclui 32. O ensaio histórico recrutou com valor >32 ou encefalopatia. Isoladamente a mDF não determina indicação de transplante ou de corticoide." }
  ]
  publicDocs := #[
    { toolId := some "maddrey-hepatopatia-alcoolica"
      method := "Função discriminante de Maddrey modificada, com TP controle."
      population := "Adultos com hepatite associada ao álcool suspeita ou diagnosticada."
      variant := "mDF modificada, não a forma histórica de 1978."
      calculation := "mDF = 4,6 × (TP paciente − TP controle) + bilirrubina. Diferença negativa não é truncada; classe usa valor bruto, exibição duas casas."
      thresholds := "<32 abaixo do corte; ≥32 grave pelo mDF."
      interpretation := "Apoia avaliação de gravidade, sem confirmar diagnóstico ou autorizar corticoide."
      limitations := "Controle de TP altera classificação; avaliar MELD, infecção, sangramento, função renal e contraindicações. O ensaio de 1989 descreve >32; regra brasileira consultada usa ≥32."
      inputs := #[
        { label := "TP do paciente e TP controle", unit := "segundos", notes := some "Mesmo laboratório/método; não inserir INR" },
        { label := "Bilirrubina total", unit := "mg/dL" }
      ]
      sources := #[
        { id := "carithers1989"
          reference := .publicContext "Carithers RL Jr, et al. Ann Intern Med. 1989;110:685–690." (some "https://pubmed.ncbi.nlm.nih.gov/2648927/")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Resumo primário conferido: fórmula modificada 4,6 × diferença de TP + bilirrubina, com unidade µmol/L dividida por 17,1; ensaio descreve DF >32 ou encefalopatia." },
        { id := "snt8041"
          reference := .evidence "reference-3" (some "Ministério da Saúde. Portaria GM/MS 8.041/2025, republicação de 21/01/2026.") none
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Conferidos art.129 (Maddrey ≥32, MELD 3.0 ≥21 e Lille ≥0,45), coleta única, faixas de renovação e ajuste ×2 entre 12 e 18 anos. Não determina elegibilidade individual." }
      ]
      correspondence :=
        { status := "matched"
          summary := "A fórmula corresponde à versão modificada de Carithers. O limite inclusivo de 32 segue a definição brasileira descrita na ficha." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore de Maddrey (Hepatopatia Alcoólica)"
    category := "gastro-hepatology"
    description := "Calcula a função discriminante de Maddrey modificada (mDF) com TP controle laboratorial"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Maddrey WC et al. Gastroenterology. 1978;75(2):193-199. DOI: 10.1016/0016-5085(78)90401-8.",
      "Carithers RL Jr et al. Ann Intern Med. 1989;110(9):685-690. DOI: 10.7326/0003-4819-110-9-685.",
      "Portaria GM/MS nº 8.041/2025, republicada em 21 jan 2026, art. 129.",
      "Jophlin LL, et al. Am J Gastroenterol. 2024;119(1):30-54. DOI: 10.14309/ajg.0000000000002572."
    ]
    inputSchemaJson := Schema.object #[
      ("patientPtSeconds", ptRange.schema), ("controlPtSeconds", ptRange.schema), ("bilirubinMgDl", bilirubinRange.schema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", Schema.number), ("ptDifferenceSeconds", Schema.number),
      ("severityBand", Schema.stringEnum (#[false, true].map severityBand))
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Maddrey
