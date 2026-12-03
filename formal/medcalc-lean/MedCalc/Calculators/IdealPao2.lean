module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.IdealPao2

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "pao2-ideal-pela-idade"
def clinicalVersion := "1.1.1"
def minimumAgeYears : Nat := 18
def maximumAgeYears : Nat := 120
def crapoMaximumStudyAgeYears : Nat := 81

def isAcceptedAge (value : Float) : Bool :=
  decide (Float.ofNat minimumAgeYears ≤ value ∧ value ≤ Float.ofNat maximumAgeYears)

def parseInput (input : Value) : Option JsonNum :=
  (input.getNum? "ageYears").filter fun value => isAcceptedAge value.toFloat

def rawExpectedPao2 (ageYears : ExactRat) : ExactRat :=
  (.ofNat 109 : ExactRat).sub ((⟨43, 100, by decide⟩ : ExactRat).mul ageYears)

theorem regression_on_decimal_age (age : ExactRat) :
    (rawExpectedPao2 age).num = 10900 * (age.den : Int) - 43 * age.num ∧
    (rawExpectedPao2 age).den = 100 * age.den := by
  simp [rawExpectedPao2, ExactRat.sub, ExactRat.mul, ExactRat.ofNat, Int.mul_left_comm]
  omega

def extrapolationWarning : ClinicalWarning :=
  { level := .caution
    message := "Idade acima de 81 anos: o resultado é uma extrapolação matemática além da faixa etária do estudo de referência posterior de Crapo; estudos em muito idosos não sustentam declínio linear contínuo." }

def warningsFor (ageYears : Float) : Array ClinicalWarning :=
  let warnings := #[
    { level := .info
      message := "A regressão de 1968 estima a média e não define o limite inferior de normalidade. Estudos posteriores encontraram declínio etário menor; não aplique a oxigênio suplementar, ventilação mecânica, altitude relevante ou gasometrias instáveis." }
  ]
  if Float.ofNat crapoMaximumStudyAgeYears < ageYears then warnings.push extrapolationWarning else warnings

def calculate (age : JsonNum) : SimpleClinicalResult :=
  let ageYears := age.toFloat
  let pao2 := (rawExpectedPao2 (.ofJsonNum age)).roundToJsonNum 1
  { title := "PaO2 esperada pela idade (Sorbini)"
    value := .num pao2
    unit := some "mmHg"
    tone := .info
    metrics := some #[
      { label := "Idade", value := .num age, unit := some "anos" },
      { label := "Fórmula", value := .str "109 - 0,43 x idade" }
    ]
    breakdown := some #[{ label := "PaO2 esperada", value := .num pao2, unit := some "mmHg" }]
    interpretation :=
      { severity := .none
        summary := s!"PaO2 esperada em ar ambiente ao nível do mar, em referência de decúbito supino: {pao2.toString} mmHg."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use apenas como média fisiológica aproximada em adulto saudável, em decúbito, respirando ar ambiente ao nível do mar.",
          "Para hipoxemia, interprete em conjunto com FiO2, PaCO2, gradiente A-a, altitude, hemoglobina, saturação e contexto clínico."
        ]
        warnings := warningsFor ageYears }
    extraFields := #[("expectedPao2MmHg", .num pao2)] }

theorem parseInput_iff (input : Value) (age : JsonNum) :
    parseInput input = some age ↔
      input.getNum? "ageYears" = some age ∧
        Float.ofNat 18 ≤ age.toFloat ∧ age.toFloat ≤ Float.ofNat 120 := by
  rw [parseInput, Option.filter_eq_some_iff]
  exact and_congr_right fun _ => decide_eq_true_iff

theorem warns_above_crapo_study_age (age : JsonNum) :
    (calculate age).interpretation.warnings.size = 2 ↔ 81.0 < age.toFloat := by
  by_cases older : Float.ofNat crapoMaximumStudyAgeYears < age.toFloat
  · simp [calculate, warningsFor, older]
    exact older
  · simp [calculate, warningsFor, older]
    exact older

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["exact_historical_regression_on_decimal_age", "age_required_and_in_18_to_120_years", "extrapolation_warning_iff_age_above_81"]
    unverifiedScope := #[
      "The regression operates on exact decimal age. Age eligibility and the extrapolation warning use binary64.",
      "The historical regression estimates a mean under the reference conditions. Its clinical applicability and Portuguese guidance are outside the formal proof."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe idade adulta entre 18 e 120 anos."
  | some age => okEnvelope calculatorId clinicalVersion verification (calculate age).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Sorbini CA, et al. Respiration. 1968;25(1):3-13. DOI: 10.1159/000192549."
      url := "https://doi.org/10.1159/000192549"
      version := "Ano(s) explicitado(s) na referência: 1968" },
    { id := "reference-2"
      citation := "MIT HST.542J Problem Set 9 Solutions, p. 4. https://ocw.mit.edu/courses/hst-542j-quantitative-physiology-organ-transport-systems-spring-2004/413a46842b7ff6b85a29d5f6ac06164a_ps9_solutions.pdf"
      url := "https://ocw.mit.edu/courses/hst-542j-quantitative-physiology-organ-transport-systems-spring-2004/413a46842b7ff6b85a29d5f6ac06164a_ps9_solutions.pdf"
      version := "MIT HST.542J, Problem Set 9 Solutions, 23 de abril de 2004" },
    { id := "reference-3"
      citation := "Crapo RO, et al. Am J Respir Crit Care Med. 1999;160(5 Pt 1):1525-1531. DOI: 10.1164/ajrccm.160.5.9806006."
      url := "https://doi.org/10.1164/ajrccm.160.5.9806006"
      version := "Ano(s) explicitado(s) na referência: 1999" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "A regressão reproduzida pelo MIT é PaO₂ = 109 − 0,43×idade, em mmHg, para a referência ao nível do mar e ar ambiente."
      sources := #[{ sourceId := "reference-2", locator := "Problem 2, Figure 1 e legenda, p. 4" }]
      declarations := #["MedCalc.Calculators.IdealPao2.rawExpectedPao2", "MedCalc.Calculators.IdealPao2.calculate"]
      theorems := #["MedCalc.Calculators.IdealPao2.regression_on_decimal_age"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferida a equação no material oficial MIT HST.542J, que atribui a regressão a Sorbini. Isso confirma a reprodução nessa fonte didática, não a validade clínica individual ou um alvo terapêutico." },
    { id := "domain-2"
      kind := .domain
      statement := "O app aceita apenas o intervalo etário explicitado e acrescenta alerta acima da idade máxima do estudo de Crapo, sem transformar extrapolação em validação."
      sources := #[]
      declarations := #["MedCalc.Calculators.IdealPao2.isAcceptedAge", "MedCalc.Calculators.IdealPao2.parseInput", "MedCalc.Calculators.IdealPao2.warningsFor"]
      theorems := #["MedCalc.Calculators.IdealPao2.parseInput_iff", "MedCalc.Calculators.IdealPao2.warns_above_crapo_study_age"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. Limites operacionais e aviso de extrapolação permanecem distintos da população efetivamente estudada." }
  ]
  publicDocs := #[
    { toolId := some "pao2-ideal-pela-idade"
      method := "Estimativa da média histórica de PaO₂ esperada pela idade usando a regressão atribuída a Sorbini para indivíduo saudável em ar ambiente, em decúbito, ao nível do mar."
      population := "Adultos de 18 a 120 anos no schema. A referência fisiológica pressupõe condições comparáveis às do estudo histórico; acima de 81 anos a interface declara extrapolação matemática à luz da amostra do estudo posterior de Crapo."
      variant := "Regressão Sorbini 109 − 0,43 × idade, pressão barométrica de referência 760 mmHg; extensão técnica do formulário até 120 anos com aviso após 81."
      calculation := "PaO₂ esperada = 109 − 0,43 × idade em anos; resultado em mmHg com uma casa decimal."
      thresholds := "Não há limiar diagnóstico de hipoxemia. O resultado é a média estimada pela regressão; não é limite inferior de normalidade. Idade >81 anos gera aviso de extrapolação, mas continua calculável até 120 pelo schema."
      interpretation := "Serve como referência fisiológica aproximada e deve ser contextualizada com FiO₂, PaCO₂, gradiente A–a, altitude e condição clínica. Não substitui uma referência local nem define necessidade de oxigênio."
      limitations := "Equações de PaO₂ por idade variam entre estudos. O original de Sorbini foi localizado bibliograficamente, mas a fórmula foi tecnicamente conferida em fonte secundária explícita; Crapo encontrou equações próprias em adultos de 18–81 anos. O algoritmo não corrige altitude, postura diferente, oxigênio suplementar ou ventilação mecânica."
      inputs := #[
        { label := "Idade", unit := "anos", notes := some "Schema 18–120" }
      ]
      sources := #[
        { id := "sorbini1968"
          reference := .evidence "reference-1" (some "Sorbini CA, Grassi V, Solinas E, Muiesan G. Arterial Oxygen Tension in Relation to Age in Healthy Subjects. Respiration. 1968;25:3–13. DOI: 10.1159/000192549.") (some "https://pubmed.ncbi.nlm.nih.gov/5644025/")
          role := "context"
          supports := #["method", "population", "variant"]
          checkStatus := "metadata-checked"
          checkedOn := "2026-10-01"
          checkNote := "Registro bibliográfico original conferido; o texto integral e a regressão no artigo original não ficaram disponíveis nesta consulta." },
        { id := "mitSorbini"
          reference := .evidence "reference-2" (some "MIT OpenCourseWare HST.542J. Problem Set 9 Solutions: alveolar-arterial oxygen pressure difference.") none
          role := "definition"
          supports := #["calculation", "inputs", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Material secundário confere explicitamente PaO2 = 109 − 0,43 × idade, atribui a Sorbini e informa pressão barométrica de 760 mmHg." },
        { id := "clinicalMethodsPao2"
          reference := .publicContext "Clinical Methods. Arterial Blood Gases. NCBI Bookshelf." (some "https://www.ncbi.nlm.nih.gov/books/NBK371/")
          role := "context"
          supports := #["population", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Capítulo confere que a regressão de Sorbini é uma orientação para indivíduos em decúbito ao nível do mar, que PaO2 varia com idade/altitude e que equações publicadas apresentam disparidade." },
        { id := "crapo1999"
          reference := .evidence "reference-3" (some "Crapo RO, Jensen RL, Hegewald M, Tashkin DP. Arterial blood gas reference values for sea level and an altitude of 1,400 meters. Am J Respir Crit Care Med. 1999;160:1525–1531. DOI: 10.1164/ajrccm.160.5.9806006.") (some "https://pubmed.ncbi.nlm.nih.gov/10556115/")
          role := "limitation"
          supports := #["population", "interpretation", "limitations"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-01"
          checkNote := "Resumo original conferido: adultos saudáveis de 18–81 anos, valores em nível do mar e 1.400 m e equações próprias com efeito de idade e pressão barométrica." }
      ]
      correspondence :=
        { status := "partial"
          summary := "A fórmula e as condições de referência foram corroboradas por fontes secundárias explícitas e o original foi identificado. A conferência direta da equação no texto original e a validade da extrapolação até 120 anos permanecem não confirmadas." }
      discrepancies := #[
        { claim := "A regressão histórica está validada por toda a faixa de 18–120 anos aceita pela interface."
          observed := "O código calcula até 120; o estudo posterior de referência localizado incluiu 18–81 anos e a interface só acrescenta aviso acima de 81."
          sources := #["sorbini1968", "crapo1999", "clinicalMethodsPao2"]
          nature := "Extrapolação matemática além de faixa etária confirmada em referência posterior e sem validação direta desta UI."
          humanDecision := "Revisar a faixa máxima de uso e a linguagem de referência antes de tratar o valor como norma clínica." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "PaO2 ideal pela idade"
    category := "renal-electrolytes-acid-base"
    description := "Média histórica de PaO2 esperada pela idade em ar ambiente ao nível do mar"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Sorbini CA, et al. Respiration. 1968;25(1):3-13. DOI: 10.1159/000192549.",
      "MIT HST.542J Problem Set 9 Solutions, p. 4. https://ocw.mit.edu/courses/hst-542j-quantitative-physiology-organ-transport-systems-spring-2004/413a46842b7ff6b85a29d5f6ac06164a_ps9_solutions.pdf",
      "Crapo RO, et al. Am J Respir Crit Care Med. 1999;160(5 Pt 1):1525-1531. DOI: 10.1164/ajrccm.160.5.9806006."
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("required", .arr #[.str "ageYears"]),
      ("properties", .obj #[("ageYears", .obj #[
        ("type", .str "number"),
        ("minimum", Value.ofNat minimumAgeYears),
        ("maximum", Value.ofNat maximumAgeYears)
      ])])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("expectedPao2MmHg", Schema.number)]
    evaluate := evaluateJson }

end MedCalc.Calculators.IdealPao2
