module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.EstimatedAverageGlucose

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "glicemia-media-estimada-pela-hba1c"
def clinicalVersion := "1.3.0"
def minimumHba1cPercent : Nat := 3
def maximumHba1cPercent : Nat := 20

def isAcceptedHba1c (value : Float) : Bool :=
  decide (Float.ofNat minimumHba1cPercent ≤ value ∧ value ≤ Float.ofNat maximumHba1cPercent)

def parseInput (input : Value) : Option JsonNum :=
  (input.getNum? "hba1cPercent").filter fun value => isAcceptedHba1c value.toFloat

def rawEstimatedAverageGlucose (hba1cPercent : Float) : Float :=
  28.7 * hba1cPercent - 46.7

def displayMgDl (value : Float) : JsonNum :=
  floatRoundedToJsonNum (value + 1e-10) 0

def displayMmolL (value : Float) : JsonNum :=
  floatRoundedToJsonNum (value / 18.0182) 1

def calculate (hba1c : JsonNum) : SimpleClinicalResult :=
  let raw := rawEstimatedAverageGlucose hba1c.toFloat
  let mgDl := displayMgDl raw
  let mmolL := displayMmolL raw
  { title := "Glicemia média estimada"
    value := .num mgDl
    unit := some "mg/dL"
    tone := .info
    metrics := some #[
      { label := "Glicemia média estimada", value := .num mmolL, unit := some "mmol/L" }
    ]
    interpretation :=
      { severity := .none
        summary := s!"HbA1c {hba1c.toString}% corresponde a glicemia média estimada de {mgDl.toString} mg/dL."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Interprete a HbA1c junto com contexto clínico, anemia, hemoglobinopatias, doença renal e perfil de automonitorização."
        ]
        warnings := #[
          { level := .info
            message := "A equação ADAG estima média populacional e pode divergir da glicose medida em indivíduos específicos." },
          { level := .info
            message := "Este cálculo não classifica controle glicêmico nem define uma meta individual de HbA1c." }
        ] }
    extraFields := #[("eAGMgDl", .num mgDl), ("eAGMmolL", .num mmolL)] }

theorem adag_linear_equation (hba1cPercent : Float) :
    rawEstimatedAverageGlucose hba1cPercent = 28.7 * hba1cPercent - 46.7 := by
  rfl

theorem parseInput_iff (input : Value) (hba1c : JsonNum) :
    parseInput input = some hba1c ↔
      input.getNum? "hba1cPercent" = some hba1c ∧
        Float.ofNat 3 ≤ hba1c.toFloat ∧ hba1c.toFloat ≤ Float.ofNat 20 := by
  rw [parseInput, Option.filter_eq_some_iff]
  exact and_congr_right fun _ => decide_eq_true_iff

theorem estimate_has_no_treatment_recommendation (hba1c : JsonNum) :
    (calculate hba1c).interpretation.recommendationLevel = .notApplicable := by
  rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "adag_linear_regression_equation",
      "hba1c_input_required_and_in_3_to_20_percent",
      "estimate_does_not_assign_a_treatment_recommendation"
    ]
    unverifiedScope := #[
      "The binary64 arithmetic and decimal conversion are outside the formal proof.",
      "The mmol/L display converts the raw mg/dL value. The study's separately rounded SI regression and published table can differ by 0.1 mmol/L.",
      "Individual applicability and the Portuguese clinical guidance are outside the formal proof."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none =>
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe HbA1c plausível em porcentagem."
  | some hba1c =>
    okEnvelope calculatorId clinicalVersion verification (calculate hba1c).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Nathan DM, et al. Diabetes Care. 2008;31(8):1473-1478. DOI: 10.2337/dc08-0545."
        url := "https://doi.org/10.2337/dc08-0545"
        version := "Diabetes Care 2008;31(8):1473–1478 (PMC2742903)" },
      { id := "reference-2"
        citation := "American Diabetes Association. eAG/A1C Conversion Calculator. https://professional.diabetes.org/glucose_calc"
        url := "https://professional.diabetes.org/glucose_calc"
        version := "ADA eAG/A1C Calculator, relação ADAG 2008; consultada em 2026-11-21" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Glicemia média estimada em mg/dL = 28,7×HbA1c (%)−46,7, segundo a relação linear ADAG derivada em 507 participantes (R²=0,84)."
        sources := #[
          { sourceId := "reference-1", locator := "Resumo, Resultados, Figura 1 e Tabela 2 (*): AGmg/dl = 28,7 × A1C − 46,7 (R² = 0,84; n = 507)" },
          { sourceId := "reference-2", locator := "eAG/A1C Conversion Calculator, parágrafo da equação e tabela 6%–10%" }
        ]
        declarations := #["MedCalc.Calculators.EstimatedAverageGlucose.rawEstimatedAverageGlucose", "MedCalc.Calculators.EstimatedAverageGlucose.calculate"]
        theorems := #["MedCalc.Calculators.EstimatedAverageGlucose.adag_linear_equation"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 no texto integral PMC2742903 (Nathan et al., 2008) e na página oficial da ADA: equação em mg/dL e exemplo HbA1c 7% → 154 mg/dL (8,6 mmol/L). A regressão SI separada da Tabela 2 (†: 1,5944×A1C−2,594) pode diferir em 0,1 mmol/L da conversão direta do valor bruto em mg/dL." },
      { id := "implementation-1"
        kind := .implementation
        statement := "O app converte o resultado bruto por 18,0182 mg/dL por mmol/L e arredonda cada unidade separadamente; HbA1c 3–20% é faixa técnica, sem classificar controle por alvo universal."
        sources := #[]
        declarations := #["MedCalc.Calculators.EstimatedAverageGlucose.isAcceptedHba1c", "MedCalc.Calculators.EstimatedAverageGlucose.parseInput", "MedCalc.Calculators.EstimatedAverageGlucose.displayMgDl", "MedCalc.Calculators.EstimatedAverageGlucose.displayMmolL", "MedCalc.Calculators.EstimatedAverageGlucose.calculate"]
        theorems := #["MedCalc.Calculators.EstimatedAverageGlucose.parseInput_iff", "MedCalc.Calculators.EstimatedAverageGlucose.estimate_has_no_treatment_recommendation"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente. O fator de conversão e os limites operacionais estão documentados no registro interno; esta revisão não declara validação da regressão nos extremos." }
    ]
    publicDocs := #[
      { toolId := some "glicemia-media-estimada-pela-hba1c"
        method := "Conversão ADAG de HbA1c NGSP/DCCT (%) para glicemia média estimada (eAG)."
        population := "A regressão ADAG foi derivada em pessoas com diabetes tipo 1/tipo 2 e controles; não é um alvo individual nem substitui medições de glicose."
        variant := "Equação linear ADAG 2008 em mg/dL; mmol/L derivado por conversão de unidade do valor bruto."
        calculation := "eAG(mg/dL) = 28,7 × HbA1c(%) − 46,7. A apresentação mmol/L divide o mesmo valor bruto por 18,0182; ambos são arredondados independentemente."
        thresholds := "Não classifica controle glicêmico. O schema 3–20% é envelope de plausibilidade, não domínio validado da regressão nem meta clínica."
        interpretation := "Tradução matemática de HbA1c para uma média estimada; anemia, hemoglobinopatias, DRC, transfusão, gestação e alteração do turnover eritrocitário podem produzir discrepância."
        limitations := "R² da regressão original foi 0,84; há variação individual relevante. Não aceitar IFCC mmol/mol sem conversão apropriada e não inferir meta a partir de 7%."
        inputs := #[
          { label := "HbA1c", unit := "% NGSP/DCCT" }
        ]
        sources := #[
          { id := "adag2008"
            reference := .evidence "reference-1" (some "Nathan DM, et al. Translating the A1C Assay Into Estimated Average Glucose Values. Diabetes Care. 2008;31:1473–1478.") (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC2742903/")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral PMC2742903 (Resumo, Resultados, Figura 1 e Tabela 2) conferido: eAG mg/dL = 28,7×A1c − 46,7 (R²=0,84; DP do erro 15,7 mg/dL; n=507) e exemplo 7% → 154 mg/dL (8,6 mmol/L); a Tabela 2 também documenta regressão SI própria 1,5944×A1c − 2,594." },
          { id := "adaGlucoseCalc"
            reference := .evidence "reference-2" (some "American Diabetes Association. eAG/A1C Conversion Calculator.") none
            role := "context"
            supports := #["calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Página oficial conferida: fórmula 28.7 × A1C − 46.7 = eAG e tabela de conversão de 6% a 10%." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Coeficientes ADAG em mg/dL correspondem exatamente à regressão publicada em Nathan et al. 2008 (PMC2742903) e na página oficial da ADA; a apresentação em mmol/L deriva do valor bruto em mg/dL por 18,0182." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Glicemia média estimada pela HbA1c"
    category := "endocrine-metabolic-nutrition"
    description := "Equação ADAG para estimar glicemia média a partir da HbA1c"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Nathan DM, et al. Diabetes Care. 2008;31(8):1473-1478. DOI: 10.2337/dc08-0545.",
      "American Diabetes Association. eAG/A1C Conversion Calculator. https://professional.diabetes.org/glucose_calc"
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("required", .arr #[.str "hba1cPercent"]),
      ("properties", .obj #[("hba1cPercent", .obj #[
        ("type", .str "number"),
        ("minimum", Value.ofNat minimumHba1cPercent),
        ("maximum", Value.ofNat maximumHba1cPercent)
      ])])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
     ("eAGMgDl", Schema.integer),
     ("eAGMmolL", Schema.number)
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.EstimatedAverageGlucose
