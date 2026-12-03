module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Nyha

open MedCalc.Json MedCalc.Types

def calculatorId := "classificacao-funcional-nyha"
def clinicalVersion := "1.2.0"

inductive FunctionalClass where
  | noLimitation
  | ordinaryActivitySymptoms
  | lessThanOrdinaryActivitySymptoms
  | anyActivityLimitation
  deriving DecidableEq

def FunctionalClass.code : FunctionalClass → String
  | .noLimitation => "I"
  | .ordinaryActivitySymptoms => "II"
  | .lessThanOrdinaryActivitySymptoms => "III"
  | .anyActivityLimitation => "IV"

def FunctionalClass.number : FunctionalClass → Nat
  | .noLimitation => 1
  | .ordinaryActivitySymptoms => 2
  | .lessThanOrdinaryActivitySymptoms => 3
  | .anyActivityLimitation => 4

def FunctionalClass.summary : FunctionalClass → String
  | .noLimitation =>
    "Sem limitação para atividade física; atividades habituais não causam dispneia, cansaço ou palpitações."
  | .ordinaryActivitySymptoms =>
    "Discreta limitação: confortável em repouso, com dispneia, cansaço ou palpitações na atividade habitual."
  | .lessThanOrdinaryActivitySymptoms =>
    "Importante limitação: confortável em repouso, com sintomas em atividades menos intensas que as habituais."
  | .anyActivityLimitation =>
    "Limitação para qualquer atividade física; sintomas de insuficiência cardíaca podem ocorrer em repouso."

def classes : Array FunctionalClass :=
  #[.noLimitation, .ordinaryActivitySymptoms, .lessThanOrdinaryActivitySymptoms, .anyActivityLimitation]

def parseClass (code : String) : Option FunctionalClass :=
  classes.find? (·.code == code)

def calculate (functionalClass : FunctionalClass) : SimpleClinicalResult :=
  let number := JsonNum.ofNat functionalClass.number
  let (severity, tone) : Severity × Tone := match functionalClass with
    | .noLimitation | .ordinaryActivitySymptoms => (.low, .info)
    | .lessThanOrdinaryActivitySymptoms => (.moderate, .warning)
    | .anyActivityLimitation => (.high, .danger)
  let functionalWarning : ClinicalWarning :=
    { level := .info
      message := "A NYHA é subjetiva, descreve o estado funcional atual e não confirma o diagnóstico nem substitui os estágios A–D da insuficiência cardíaca." }
  let specialistWarning : ClinicalWarning :=
    { level := .caution
      message := "No PCDT brasileiro de 2024, NYHA III–IV persistente apesar de tratamento otimizado é motivo para avaliação especializada." }
  let emergencyWarning : ClinicalWarning :=
    { level := .danger
      message := "Síncope, hipoperfusão ou piora recente dos sintomas acompanhada de sinais de congestão exigem avaliação em serviço de emergência, independentemente da classe." }
  let warnings :=
    if functionalClass.number ≥ 3 then
      #[functionalWarning, specialistWarning, emergencyWarning]
    else
      #[functionalWarning, emergencyWarning]
  { title := "NYHA"
    value := .str ("Classe " ++ functionalClass.code)
    tone := tone
    metrics := some #[{ label := "Classe funcional", value := .num number }]
    interpretation :=
      { severity := severity
        summary := functionalClass.summary
        recommendationLevel := .notApplicable
        recommendations := #[
          "Reavalie a classe ao longo do tempo e combine-a com congestão, fração de ejeção, comorbidades e trajetória clínica."
        ]
        warnings := warnings }
    extraFields := #[("functionalClass", .str functionalClass.code), ("classNumber", .num number)] }

theorem source_class_mapping :
    (parseClass "I").map FunctionalClass.number = some 1 ∧
    (parseClass "II").map FunctionalClass.number = some 2 ∧
    (parseClass "III").map FunctionalClass.number = some 3 ∧
    (parseClass "IV").map FunctionalClass.number = some 4 := by decide

theorem class_code_round_trip (c : FunctionalClass) : parseClass c.code = some c := by
  cases c <;> decide

theorem specialist_warning_iff_class_three_or_four (c : FunctionalClass) :
    ((calculate c).interpretation.warnings.any (fun warning => decide (warning.level = .caution))) = true ↔
      c = .lessThanOrdinaryActivitySymptoms ∨ c = .anyActivityLimitation := by
  rw [← Array.any_toList]
  cases c <;> decide

theorem emergency_warning_is_class_independent (c : FunctionalClass) :
    ((calculate c).interpretation.warnings.any (fun warning => decide (warning.level = .danger))) = true := by
  rw [← Array.any_toList]
  cases c <;> decide

theorem class_alone_has_no_recommendation (c : FunctionalClass) :
    (calculate c).interpretation.recommendationLevel = .notApplicable := by
  cases c <;> rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "nyha_class_i_through_iv_mapping",
      "all_class_codes_round_trip",
      "specialist_warning_iff_class_iii_or_iv",
      "emergency_warning_is_class_independent",
      "no_class_alone_determines_management"
    ]
    unverifiedScope := #[
      "The clinician selects a class from symptoms and functional limitations. The Portuguese descriptions and clinical guidance are outside the formal proofs.",
      "O Quadro 6 do PCDT especifica síncope, hipoperfusão ou piora recente dos sintomas acompanhada de congestão. A identificação desses achados depende do exame clínico."
    ] }

def evaluateJson (input : Value) : Value :=
  match (input.getStr? "functionalClass").bind parseClass with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Selecione uma classe funcional NYHA válida."
  | some c => okEnvelope calculatorId clinicalVersion verification (calculate c).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024, Quadros 4 e 6. https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca/@@display-file/file"
      url := "https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca/@@display-file/file"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-2"
      citation := "American Heart Association. Classification of Functional Capacity and Objective Assessment. 1994. https://professional.heart.org/en/guidelines-and-statements/classification"
      url := "https://professional.heart.org/en/guidelines-and-statements/classification"
      version := "Ano(s) explicitado(s) na referência: 1994" },
    { id := "reference-3"
      citation := "AHA/ACC/ESC/WHF. Second Universal Definition of Heart Failure. 2026. DOI: 10.1016/j.jacc.2026.05.036"
      url := "https://doi.org/10.1016/j.jacc.2026.05.036"
      version := "Ano(s) explicitado(s) na referência: 2026" }
  ]
  claims := #[
    { id := "classification-1"
      kind := .classification
      statement := "NYHA I–IV descreve limitação funcional atual por sintomas: atividade habitual, atividade menor que a habitual e sintomas em repouso; não é diagnóstico nem estágio estrutural A–D."
      sources := #[{ sourceId := "reference-1", locator := "PCDT da ICFEr, Quadro 4, classes funcionais I–IV" }, { sourceId := "reference-2", locator := "AHA, Classification of Functional Capacity and Objective Assessment, Class I to IV" }]
      declarations := #["MedCalc.Calculators.Nyha.FunctionalClass.summary", "MedCalc.Calculators.Nyha.classes", "MedCalc.Calculators.Nyha.parseClass"]
      theorems := #["MedCalc.Calculators.Nyha.source_class_mapping", "MedCalc.Calculators.Nyha.class_code_round_trip"]
      support := .sourceVerified
      notes := "O nível de esforço desencadeante distingue atividade habitual, esforço menor que o habitual e sintomas em repouso. A classe clínica é atribuída pelo examinador." },
    { id := "recommendation-2"
      kind := .recommendation
      statement := "Persistência de III–IV apesar de tratamento otimizado motiva avaliação especializada; sintomas de emergência exigem atenção em qualquer classe."
      sources := #[{ sourceId := "reference-1", locator := "PCDT, Quadro 6, linhas Serviço especializado e Serviço de emergência" }]
      declarations := #["MedCalc.Calculators.Nyha.calculate"]
      theorems := #["MedCalc.Calculators.Nyha.specialist_warning_iff_class_three_or_four", "MedCalc.Calculators.Nyha.emergency_warning_is_class_independent", "MedCalc.Calculators.Nyha.class_alone_has_no_recommendation"]
      support := .sourceVerified
      notes := "No PCDT, classe III–IV com terapia otimizada indica atendimento especializado. Para emergência, as alternativas são hipoperfusão, síncope ou piora recente acompanhada de sinais de congestão. A recomendação depende desses achados clínicos." }
  ]
  publicDocs := #[
    { toolId := some "classificacao-funcional-nyha"
      method := "Classificação ordinal da limitação funcional atual, sem fórmula."
      population := "Doença cardíaca/insuficiência cardíaca, conforme sintomas ao esforço."
      variant := "Definições funcionais NYHA, sem classificação objetiva A–D."
      calculation := "Retorna a classe e o número 1–4: I sem limitação habitual; II sintomas em atividade habitual; III em atividade menor que habitual; IV incapacidade ao esforço, podendo haver sintomas em repouso."
      thresholds := "Classes I–IV, sem ponto de corte diagnóstico."
      interpretation := "Documenta estado sintomático atual e deve ser reavaliada."
      limitations := "É subjetiva, não confirma IC e não equivale aos estágios A–D. O PCDT, Quadro 6, indica serviço de emergência por hipoperfusão, síncope ou piora recente acompanhada de sinais de congestão."
      inputs := #[
        { label := "Classe funcional escolhida", unit := "I, II, III, IV", notes := some "Atribuição clínica, não soma de sintomas" }
      ]
      sources := #[
        { id := "aha-nyha1994"
          reference := .evidence "reference-2" (some "AHA/NYHA. Classification of Functional Capacity and Objective Assessment. 1994.") none
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Página oficial integral: definições I–IV e distinção entre sintomas subjetivos e avaliação objetiva conferidas." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Correspondência técnica dos componentes/cortes descritos conferida; não constitui validação clínica independente." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Classificação funcional NYHA"
    category := "cardiovascular"
    description := "Classes funcionais I–IV da NYHA para o estado sintomático atual na insuficiência cardíaca"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024, Quadros 4 e 6. https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca/@@display-file/file",
      "American Heart Association. Classification of Functional Capacity and Objective Assessment. 1994. https://professional.heart.org/en/guidelines-and-statements/classification",
      "AHA/ACC/ESC/WHF. Second Universal Definition of Heart Failure. 2026. DOI: 10.1016/j.jacc.2026.05.036"
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("required", .arr #[.str "functionalClass"]),
      ("properties", .obj #[("functionalClass", .obj #[
        ("type", .str "string"), ("enum", .arr (classes.map fun c => .str c.code))
      ])])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
     ("functionalClass", Schema.stringEnum (classes.map FunctionalClass.code)),
     ("classNumber", Schema.integer)
    ] (valueSchema := Schema.string)
    evaluate := evaluateJson }

end MedCalc.Calculators.Nyha
