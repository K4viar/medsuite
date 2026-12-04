module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.CkdEpi

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "clearance-de-creatinina-ckd-epi"
def clinicalVersion := "2.0.0"

private def ageRange := NumberRange.fromNats 18 120
private def creatinineRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 20⟩

inductive Sex where
  | female | male

structure Input where
  ageYears : Nat
  serumCreatinineMgDl : JsonNum
  sex : Sex
  isPregnant : Bool
  hasUnstableCreatinine : Bool

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let creatinine ← creatinineRange.read json "serumCreatinineMgDl"
  let sex ← match json.getStr? "sex" with
    | some "female" => some Sex.female
    | some "male" => some Sex.male
    | _ => none
  let pregnant ← json.getBool? "isPregnant"
  let unstable ← json.getBool? "hasUnstableCreatinine"
  return ⟨age.toNat, creatinine, sex, pregnant, unstable⟩

def inputFields : Array (String × Value) := #[
  ("ageYears", ageRange.schema true),
  ("serumCreatinineMgDl", creatinineRange.schema),
  ("sex", Schema.stringEnum #["female", "male"]),
  ("isPregnant", Schema.boolean),
  ("hasUnstableCreatinine", Schema.boolean)
]

def scopeError (input : Input) : Option String :=
  if input.isPregnant then some
    "Não use CKD-EPI na gestação: avalie a função renal por creatinina sérica e seguimento obstétrico-nefrólogico."
  else if input.hasUnstableCreatinine then some
    "A CKD-EPI pressupõe creatinina em estado estável e não deve orientar decisões durante AKI ou mudança rápida."
  else none

theorem excludes_pregnancy_and_unstable_creatinine (input : Input) :
    scopeError input = none ↔ input.isPregnant = false ∧ input.hasUnstableCreatinine = false := by
  cases input with
  | mk age creatinine sex pregnant unstable =>
    cases pregnant <;> cases unstable <;> simp [scopeError]

structure Coefficients where
  knot : JsonNum
  lowerExponent : JsonNum
  sexMultiplier : JsonNum

def coefficients : Sex → Coefficients
  | .female => ⟨JsonNum.ofScaled 7 1, JsonNum.ofScaled (-241) 3, JsonNum.ofScaled 1012 3⟩
  | .male => ⟨JsonNum.ofScaled 9 1, JsonNum.ofScaled (-302) 3, JsonNum.ofNat 1⟩

theorem source_sex_specific_parameters :
    (coefficients .female).knot.mantissa = 7 ∧ (coefficients .female).knot.exp = -1 ∧
    (coefficients .female).lowerExponent.mantissa = 241 ∧
    (coefficients .female).lowerExponent.neg = true ∧ (coefficients .female).lowerExponent.exp = -3 ∧
    (coefficients .female).sexMultiplier.mantissa = 1012 ∧
    (coefficients .female).sexMultiplier.exp = -3 ∧
    (coefficients .male).knot.mantissa = 9 ∧ (coefficients .male).knot.exp = -1 ∧
    (coefficients .male).lowerExponent.mantissa = 302 ∧
    (coefficients .male).lowerExponent.neg = true ∧ (coefficients .male).lowerExponent.exp = -3 ∧
    (coefficients .male).sexMultiplier.mantissa = 1 := by decide

def lowerBranchBase (ratio : Float) : Float := if ratio < 1 then ratio else 1
def upperBranchBase (ratio : Float) : Float := if ratio < 1 then 1 else ratio

theorem exactly_one_creatinine_branch_on_each_side (ratio : Float) :
    (ratio < 1 → lowerBranchBase ratio = ratio ∧ upperBranchBase ratio = 1) ∧
    (¬ratio < 1 → lowerBranchBase ratio = 1 ∧ upperBranchBase ratio = ratio) := by
  by_cases lower : ratio < 1 <;> simp [lowerBranchBase, upperBranchBase, lower]

def rawEgfr (input : Input) : Float :=
  let params := coefficients input.sex
  let ratio := input.serumCreatinineMgDl.toFloat / params.knot.toFloat
  142 * (lowerBranchBase ratio).pow params.lowerExponent.toFloat *
    (upperBranchBase ratio).pow (-1.2) *
    (0.9938 : Float).pow (Float.ofNat input.ageYears) * params.sexMultiplier.toFloat

inductive Category where
  | g1 | g2 | g3a | g3b | g4 | g5
  deriving DecidableEq

def classify (raw : Float) : Category :=
  if 90 ≤ raw then .g1
  else if 60 ≤ raw then .g2
  else if 45 ≤ raw then .g3a
  else if 30 ≤ raw then .g3b
  else if 15 ≤ raw then .g4
  else .g5

theorem category_selection (raw : Float) :
    (classify raw = .g1 ↔ 90 ≤ raw) ∧
    (classify raw = .g2 ↔ ¬90 ≤ raw ∧ 60 ≤ raw) ∧
    (classify raw = .g3a ↔ ¬90 ≤ raw ∧ ¬60 ≤ raw ∧ 45 ≤ raw) ∧
    (classify raw = .g3b ↔ ¬90 ≤ raw ∧ ¬60 ≤ raw ∧ ¬45 ≤ raw ∧ 30 ≤ raw) ∧
    (classify raw = .g4 ↔ ¬90 ≤ raw ∧ ¬60 ≤ raw ∧ ¬45 ≤ raw ∧ ¬30 ≤ raw ∧ 15 ≤ raw) ∧
    (classify raw = .g5 ↔ ¬90 ≤ raw ∧ ¬60 ≤ raw ∧ ¬45 ≤ raw ∧ ¬30 ≤ raw ∧ ¬15 ≤ raw) := by
  by_cases g1 : 90 ≤ raw <;> by_cases g2 : 60 ≤ raw <;> by_cases g3a : 45 ≤ raw <;>
    by_cases g3b : 30 ≤ raw <;> by_cases g4 : 15 ≤ raw <;>
    simp [classify, g1, g2, g3a, g3b, g4]

def Category.key : Category → String
  | .g1 => "G1"
  | .g2 => "G2"
  | .g3a => "G3a"
  | .g3b => "G3b"
  | .g4 => "G4"
  | .g5 => "G5"

private def Category.description : Category → String
  | .g1 => "G1 se houver marcador de DRC"
  | .g2 => "G2 se houver marcador de DRC"
  | category => category.key

def Category.severity : Category → Severity
  | .g1 | .g2 => .none
  | .g3a | .g3b => .low
  | .g4 => .moderate
  | .g5 => .high

def Category.tone : Category → Tone
  | .g1 | .g2 => .info
  | .g3a | .g3b | .g4 => .warning
  | .g5 => .danger

def egfrUnit := "mL/min/1,73 m²"

def egfrSchema : Value := .obj #[
  ("type", .str "number"),
  ("exclusiveMinimum", Value.ofNat 0)
]

def calculate (input : Input) : SimpleClinicalResult :=
  let raw := rawEgfr input
  let egfr := toJsonNum (roundFloatTo raw 1)
  let category := classify raw
  { title := "eTFG CKD-EPI 2021"
    value := .num egfr
    unit := some egfrUnit
    tone := category.tone
    metrics := some #[
      { label := "Categoria G por eTFG", value := .str category.description }
    ]
    interpretation := {
      severity := category.severity
      summary := s!"eTFG CKD-EPI 2021: {formatInputNumber egfr} {egfrUnit} ({category.description})."
      recommendationLevel := .notApplicable
      recommendations := #[
        "Classifique DRC com persistência por pelo menos 3 meses, albuminúria e contexto clínico, não por uma medida isolada.",
        "Se a estimativa estiver próxima de um ponto crítico de decisão, considere CKD-EPI creatinina-cistatina C ou TFG medida.",
        "Para tendências, compare resultados obtidos com a mesma equação."
      ]
      warnings := #[
        { level := .info
          message := "Equação adulta baseada apenas em creatinina calibrada ao padrão IDMS; confirme a padronização e considere extremos de massa muscular ou dieta que podem reduzir a acurácia." },
        { level := .caution
          message := "Divergência vigente: o PCDT brasileiro de DRC (2024) ainda apresenta a CKD-EPI 2009; esta calculadora implementa a CKD-EPI 2021 sem raça, em linha com o KDIGO 2024. Os resultados não são intercambiáveis." }
      ] }
    extraFields := #[("egfrMlMin173m2", .num egfr), ("gfrCategory", .str category.key)] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "pregnancy_and_non_steady_state_excluded",
      "sex_specific_creatinine_knots_exponents_and_multiplier",
      "normalized_creatinine_uses_one_branch_on_either_side_of_knot",
      "six_ordered_gfr_category_rules_on_raw_egfr"
    ]
    unverifiedScope := #[
      "Age 18–120 and serum creatinine 0.1–20 mg/dL are operational guardrails. The caller establishes assay traceability to IDMS and steady state.",
      "The binary64 powers and rounding have no formal error bound. Compiled native and Chromium WebAssembly matched in the measured cases, including one-ULP probes. The earlier JavaScriptCore runtime used a different integer-age exponentiation that can alter category or display at these synthetic boundaries.",
      "GFR category alone does not establish CKD. The 2024 Brazilian PCDT displays a 2009-style CKD-EPI table, while this implementation follows the 2021 creatinine-only refit."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade adulta, sexo, creatinina sérica plausível em mg/dL e os limites de aplicabilidade."
  | some input => match scopeError input with
    | some reason => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason
    | none => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Inker LA, et al. N Engl J Med. 2021;385(19):1737–1749. https://pubmed.ncbi.nlm.nih.gov/34554658/"
        url := "https://pubmed.ncbi.nlm.nih.gov/34554658/"
        version := "2021" },
      { id := "reference-2"
        citation := "NIDDK. eGFR Equations for Adults. https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/glomerular-filtration-rate-equations/adults"
        url := "https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/glomerular-filtration-rate-equations/adults"
        version := "NIDDK, equação CKD-EPI creatinina 2021; consultada em 2026-11-21" },
      { id := "reference-3"
        citation := "KDIGO 2024 Clinical Practice Guideline for CKD. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf"
        url := "https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf"
        version := "2024" },
      { id := "reference-4"
        citation := "Ministério da Saúde. PCDT da DRC, 2024, Quadro 1. https://www.gov.br/saude/pt-br/assuntos/pcdt/e/estrategias-para-atenuar-a-progressao-da-doenca-renal-cronica"
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/e/estrategias-para-atenuar-a-progressao-da-doenca-renal-cronica"
        version := "2024" },
      { id := "reference-5"
        citation := "Wiles K, et al. BMC Nephrol. 2019;20:401, recommendation 4.1.1. https://link.springer.com/article/10.1186/s12882-019-1560-2"
        url := "https://link.springer.com/article/10.1186/s12882-019-1560-2"
        version := "2019" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "CKD-EPI creatinina 2021: 142×min(SCr/κ,1)^α×max(SCr/κ,1)^−1,2×0,9938^idade×1,012 se feminino; κ=0,7/0,9 e α=−0,241/−0,302 para feminino/masculino, sem raça."
        sources := #[{ sourceId := "reference-2", locator := "2021 CKD-EPI Creatinine Equation, equação única e Table 1" }]
        declarations := #["MedCalc.Calculators.CkdEpi.coefficients", "MedCalc.Calculators.CkdEpi.lowerBranchBase", "MedCalc.Calculators.CkdEpi.upperBranchBase", "MedCalc.Calculators.CkdEpi.rawEgfr"]
        theorems := #["MedCalc.Calculators.CkdEpi.source_sex_specific_parameters", "MedCalc.Calculators.CkdEpi.exactly_one_creatinine_branch_on_each_side"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferidos coeficientes, ramos e unidade mg/dL na página oficial NIDDK; equação para adultos ≥18 anos. A conferência não valida todos os extremos técnicos aceitos pelo app." },
      { id := "domain-1"
        kind := .domain
        statement := "O módulo exclui gestação e creatinina instável; categoriza G1–G5 pelo resultado bruto, e G1/G2 isolados não estabelecem DRC."
        sources := #[{ sourceId := "reference-2", locator := "eGFR equations for adults: creatinine 2021, limitações da estimativa" }, { sourceId := "reference-3", locator := "Tabela 1, critérios de DRC, e Tabela 2, categorias G1–G5 e nota G1/G2; seção 1.2.1, fontes de erro na estimativa pela creatinina em estado não estacionário" }, { sourceId := "reference-5", locator := "Guideline 4.1.1, estimativa de função renal na gravidez" }]
        declarations := #["MedCalc.Calculators.CkdEpi.scopeError", "MedCalc.Calculators.CkdEpi.classify", "MedCalc.Calculators.CkdEpi.calculate"]
        theorems := #["MedCalc.Calculators.CkdEpi.excludes_pregnancy_and_unstable_creatinine", "MedCalc.Calculators.CkdEpi.category_selection"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: As tabelas KDIGO delimitam as categorias em 90, 60, 45, 30 e 15. G1/G2 sem marcador de lesão renal não constituem DRC. A diretriz de gravidez recomenda creatinina sérica e declara que eGFR não é válida nessa população." },
      { id := "implementation-1"
        kind := .implementation
        statement := "A variante executada é CKD-EPI 2021 sem raça; o PCDT brasileiro 2024 reproduz tabela da equação 2009, diferença mantida visível."
        sources := #[{ sourceId := "reference-1", locator := "Resultados, equação creatinina sem raça de 2021" }, { sourceId := "reference-2", locator := "2021 CKD-EPI creatinina, coeficientes por sexo" }, { sourceId := "reference-4", locator := "Seção Avaliação da Taxa de Filtração Glomerular, Quadro 1 e referências 23/24" }]
        declarations := #["MedCalc.Calculators.CkdEpi.rawEgfr", "MedCalc.Calculators.CkdEpi.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: A equação implementada usa 142, expoente alto −1,2 e fator etário 0,9938. O quadro brasileiro apresenta coeficientes 141/144/163/166 e expoente −1,209 do modelo anterior. Não se usa o quadro do PCDT para validar a fórmula de 2021." }
    ]
    publicDocs := #[
      { toolId := some "clearance-de-creatinina-ckd-epi"
        method := "TFGe pela equação CKD-EPI 2021 somente com creatinina, sem coeficiente racial."
        population := "Adultos de 18 a 120 anos com creatinina sérica estável e sem gestação em curso. O avaliador bloqueia idade pediátrica, gestação e creatinina em mudança rápida ou suspeita de AKI."
        variant := "CKD-EPI 2021 creatinina, sem raça. Apesar do identificador histórico “clearance”, a saída é TFGe indexada em mL/min/1,73 m², não Cockcroft–Gault."
        calculation := "TFGe = 142 × min(SCr/κ,1)^α × max(SCr/κ,1)^−1,200 × 0,9938^idade × 1,012 se feminino. SCr em mg/dL; κ=0,7 e α=−0,241 no feminino, κ=0,9 e α=−0,302 no masculino. O resultado é indexado a 1,73 m² e exibido com uma casa decimal."
        thresholds := "O schema aceita idade 18–120 anos e creatinina 0,1–20 mg/dL; são guardrails técnicos, não uma faixa de validação clínica. A categoria G é calculada com o valor bruto antes do arredondamento: G1 ≥90; G2 60–<90; G3a 45–<60; G3b 30–<45; G4 15–<30; G5 <15 mL/min/1,73 m². G1 e G2 são rotulados como categoria de DRC somente se houver marcador de dano renal."
        interpretation := "Estimativa da filtração glomerular e respectiva categoria G. A categoria não confirma DRC sem cronicidade e outros marcadores; o valor isolado não é uma medida direta da TFG."
        limitations := "Não inclui cistatina C, albuminúria, tendência temporal ou confirmação de cronicidade. Creatinina pode ser menos acurada com massa muscular, dieta ou composição corporal atípicas. Para decisões próximas de um corte crítico, a fonte oficial recomenda considerar uma estimativa creatinina-cistatina C ou TFG medida. A unidade indexada não é automaticamente a unidade adequada para toda posologia."
        inputs := #[
          { label := "Creatinina sérica", unit := "mg/dL", notes := some "O formulário não recebe µmol/L; faça a conversão antes de inserir" },
          { label := "Idade", unit := "anos inteiros" },
          { label := "Sexo da equação", unit := "masculino ou feminino" },
          { label := "Gestação", unit := "Sim/Não explícito" },
          { label := "Creatinina em mudança rápida ou suspeita de AKI", unit := "Sim/Não explícito" }
        ]
        sources := #[
          { id := "niddk2021"
            reference := .evidence "reference-2" (some "NIDDK. eGFR Equations for Adults: 2021 CKD-EPI creatinine equation.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Equação e unidades conferidas na documentação oficial; isso não é validação clínica da interface." },
          { id := "inker2021"
            reference := .evidence "reference-1" (some "Inker LA, et al. New Creatinine- and Cystatin C-Based Equations to Estimate GFR without Race. N Engl J Med. 2021;385:1737–1749. DOI:10.1056/NEJMoa2102953.") none
            role := "definition"
            supports := #["method", "population", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original identificado; a fórmula foi confrontada separadamente à publicação oficial NIDDK." },
          { id := "niddkDosing"
            reference := .publicContext "NIDDK. Determining Drug Dosing in Adults with Chronic Kidney Disease." (some "https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/ckd-drug-dosing-providers")
            role := "context"
            supports := #["method", "inputs", "calculation", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Distinção de unidades e desindexação por área corporal conferidas; não é uma tabela de doses para os fármacos do aplicativo." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Coeficientes, unidade indexada e população adulta foram confrontados à página oficial do NIDDK e ao código. As categorias G e os bloqueios de gestação/instabilidade foram conferidos no avaliador; isso não certifica toda a faixa aceita pelo schema." }
        discrepancies := #[
          { claim := "A faixa técnica de entrada 18–120 anos e creatinina 0,1–20 mg/dL corresponde ao domínio de validação clínica da equação."
            observed := "O schema usa esses limites como guardrails e o cálculo é bloqueado para gestação e creatinina instável."
            sources := #["niddk2021", "inker2021"]
            nature := "A fonte oficial descreve a equação para adultos e suas limitações, mas os extremos exatos do formulário não devem ser interpretados como validação clínica."
            humanDecision := "Confirmar os limites institucionais de aplicabilidade e quando exigir método confirmatório, sem alterar silenciosamente a equação." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "CKD-EPI 2021"
    category := "renal-electrolytes-acid-base"
    description := "eTFG adulta pela equação CKD-EPI 2021 baseada em creatinina, sem raça"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Inker LA, et al. N Engl J Med. 2021;385(19):1737–1749. https://pubmed.ncbi.nlm.nih.gov/34554658/",
      "NIDDK. eGFR Equations for Adults. https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/glomerular-filtration-rate-equations/adults",
      "KDIGO 2024 Clinical Practice Guideline for CKD. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf",
      "Ministério da Saúde. PCDT da DRC, 2024, Quadro 1. https://www.gov.br/saude/pt-br/assuntos/pcdt/e/estrategias-para-atenuar-a-progressao-da-doenca-renal-cronica",
      "Wiles K, et al. BMC Nephrol. 2019;20:401, recommendation 4.1.1. https://link.springer.com/article/10.1186/s12882-019-1560-2"
    ]
    inputSchemaJson := Schema.object inputFields
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("egfrMlMin173m2", egfrSchema),
      ("gfrCategory", Schema.stringEnum (#[Category.g1, .g2, .g3a, .g3b, .g4, .g5].map Category.key))
    ] egfrSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.CkdEpi
