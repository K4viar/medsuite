module

public import MedCalc.Calculators.CkdEpi

public section

namespace MedCalc.Calculators.Mdrd

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "clearance-de-creatinina-mdrd"
def clinicalVersion := "2.0.1"

structure Input where
  patient : CkdEpi.Input
  isHistoricalReportComparison : Bool

def parseInput (json : Value) : Option Input := do
  let patient ← CkdEpi.parseInput json
  let historical ← json.getBool? "isHistoricalReportComparison"
  return ⟨patient, historical⟩

def scopeError (input : Input) : Option String :=
  if input.patient.isPregnant then some
    "Não use MDRD na gestação: avalie a função renal por creatinina sérica e seguimento obstétrico-nefrólogico."
  else if input.patient.hasUnstableCreatinine then some
    "A MDRD pressupõe creatinina em estado estável e não deve ser usada durante AKI ou mudança rápida."
  else if !input.isHistoricalReportComparison then some
    "A MDRD permanece disponível somente para comparação de relatório histórico; use CKD-EPI para avaliação atual."
  else none

theorem requires_historical_stable_nonpregnant_context (input : Input) :
    scopeError input = none ↔ input.patient.isPregnant = false ∧
      input.patient.hasUnstableCreatinine = false ∧ input.isHistoricalReportComparison = true := by
  cases input with
  | mk patient historical =>
    cases patient with
    | mk age creatinine sex pregnant unstable =>
      cases pregnant <;> cases unstable <;> cases historical <;> simp [scopeError]

def sexMultiplier : CkdEpi.Sex → JsonNum
  | .female => JsonNum.ofScaled 742 3
  | .male => JsonNum.ofNat 1

theorem sex_multiplier_matches_idms_historical_branch :
    (sexMultiplier .female).mantissa = 742 ∧ (sexMultiplier .female).exp = -3 ∧
    (sexMultiplier .male).mantissa = 1 ∧ (sexMultiplier .male).exp = 0 := by decide

def rawEgfr (input : CkdEpi.Input) : Float :=
  175 * input.serumCreatinineMgDl.toFloat.pow (-1.154) *
    (Float.ofNat input.ageYears).pow (-0.203) * (sexMultiplier input.sex).toFloat

def poweredEstimate (input : CkdEpi.Input) : Nat × Nat :=
  let creatinine := ExactRat.ofJsonNum input.serumCreatinineMgDl
  let sex := ExactRat.ofJsonNum (sexMultiplier input.sex)
  ((175 * sex.num.natAbs) ^ 1000 * creatinine.den ^ 1154,
    sex.den ^ 1000 * creatinine.num.natAbs ^ 1154 * input.ageYears ^ 203)

def atLeastBoundary (input : CkdEpi.Input) (cutoff : Nat) : Bool :=
  let (numerator, denominator) := poweredEstimate input
  decide (denominator * cutoff ^ 1000 ≤ numerator)

theorem acceptance_at_higher_cutoff_implies_at_lower (input : CkdEpi.Input)
    (lower higher : Nat) (ordered : lower ≤ higher)
    (meetsHigher : atLeastBoundary input higher = true) : atLeastBoundary input lower = true := by
  simp only [atLeastBoundary, decide_eq_true_eq] at meetsHigher ⊢
  exact Nat.le_trans (Nat.mul_le_mul_left _ (Nat.pow_le_pow_left ordered 1000)) meetsHigher

def severityCategory (input : CkdEpi.Input) (raw : Float) : CkdEpi.Category :=
  if (raw - 15).abs ≤ 0.0000000001 then
    if atLeastBoundary input 15 then .g4 else .g5
  else if (raw - 30).abs ≤ 0.0000000001 then
    if atLeastBoundary input 30 then .g3b else .g4
  else if (raw - 60).abs ≤ 0.0000000001 then
    if atLeastBoundary input 60 then .g2 else .g3a
  else CkdEpi.classify raw

def calculate (input : Input) : SimpleClinicalResult :=
  let raw := rawEgfr input.patient
  let egfr := toJsonNum (roundFloatTo raw 1)
  let category := severityCategory input.patient raw
  { title := "MDRD histórica sem multiplicador 1,212"
    value := .num egfr
    unit := some CkdEpi.egfrUnit
    tone := category.tone
    metrics := some #[
      { label := "Equação", value := .str "MDRD IDMS histórica — ramo sem ×1,212" },
      { label := "Finalidade", value := .str "Comparação de relatório histórico" }
    ]
    interpretation := {
      severity := category.severity
      summary := s!"Resultado MDRD histórico sem o multiplicador 1,212: {formatInputNumber egfr} {CkdEpi.egfrUnit}."
      recommendationLevel := .notApplicable
      recommendations := #[
        "Não use este resultado para uma decisão clínica atual; prefira CKD-EPI 2021 sem raça ou a equação definida pelo protocolo vigente.",
        "Use apenas para interpretar ou comparar um relatório histórico que empregou este mesmo ramo da MDRD."
      ]
      warnings := #[
        { level := .danger
          message := "Não existe MDRD validada como uma nova equação “sem raça”: este cálculo reproduz somente o ramo histórico original sem o multiplicador 1,212." },
        { level := .caution
          message := "O PCDT brasileiro de DRC (2024) recomenda CKD-EPI para avaliação da TFG, e o KDIGO 2024 orienta evitar raça no cálculo da eTFG." },
        { level := .info
          message := "A MDRD exige creatinina IDMS em estado estável e perde acurácia em TFG mais alta ou com determinantes não renais da creatinina." }
      ] }
    extraFields := #[("egfrMlMin173m2", .num egfr)] }

theorem historical_result_does_not_recommend_care (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by simp [calculate]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "historical_comparison_confirmation_required",
      "pregnancy_and_non_steady_state_excluded",
      "historical_idms_sex_multiplier",
      "historical_result_has_no_care_recommendation",
      "powered_severity_comparison_is_monotone_in_cutoff"
    ]
    unverifiedScope := #[
      "The original IDMS study included a 1.212 multiplier for Black patients. This reproduces only the historical branch without it, for comparison with reports using that same branch.",
      "Age 18–120 and serum creatinine 0.1–20 mg/dL are operational guardrails. The caller establishes assay traceability to IDMS and steady state.",
      "Within 1e-10 mL/min/1.73 m² of 15, 30, or 60, severity uses an exact decimal comparison of the published equation after raising both sides to the 1000th power. This resolves measured native/WebAssembly libm disagreement without moving the severity cutoffs.",
      "The binary64 powers and one-decimal display rounding are checked empirically. No formal error bound for the binary64 fast path has been proved."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade adulta, sexo, creatinina sérica plausível e a finalidade histórica do cálculo."
  | some input => match scopeError input with
    | some reason => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason
    | none => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Levey AS, et al. Ann Intern Med. 2006;145(4):247–254. https://pubmed.ncbi.nlm.nih.gov/16908915/"
      url := "https://pubmed.ncbi.nlm.nih.gov/16908915/"
      version := "Ano(s) explicitado(s) na referência: 2006" },
    { id := "reference-2"
      citation := "Levey AS, et al. Clin Chem. 2007;53(4):766–772, standardized MDRD equation. https://pubmed.ncbi.nlm.nih.gov/17332152/"
      url := "https://pubmed.ncbi.nlm.nih.gov/17332152/"
      version := "Ano(s) explicitado(s) na referência: 2007" },
    { id := "reference-3"
      citation := "NIDDK. Previous eGFR Equations for Reference. https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/glomerular-filtration-rate-equations/adults/previous"
      url := "https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/glomerular-filtration-rate-equations/adults/previous"
      version := "NIDDK Previous eGFR Equations for Reference; revisão maio de 2025" },
    { id := "reference-4"
      citation := "KDIGO 2024 Clinical Practice Guideline for CKD. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf"
      url := "https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-5"
      citation := "Wiles K, et al. BMC Nephrol. 2019;20:401, recommendation 4.1.1. https://link.springer.com/article/10.1186/s12882-019-1560-2"
      url := "https://link.springer.com/article/10.1186/s12882-019-1560-2"
      version := "Ano(s) explicitado(s) na referência: 2019" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "A equação IDMS histórica é 175×creatinina^−1,154×idade^−0,203×0,742 se mulher, com multiplicador racial histórico 1,212. O app reproduz apenas o ramo ×1,0 para comparação histórica."
      sources := #[{ sourceId := "reference-3", locator := "MDRD Study Equation, Conventional Units" }]
      declarations := #["MedCalc.Calculators.Mdrd.sexMultiplier", "MedCalc.Calculators.Mdrd.rawEgfr"]
      theorems := #["MedCalc.Calculators.Mdrd.sex_multiplier_matches_idms_historical_branch"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Equação e unidades conferidas na página NIDDK, revisão maio de 2025. Omitir o multiplicador no ramo histórico não cria uma nova MDRD sem raça validada." },
    { id := "domain-2"
      kind := .domain
      statement := "As equações antigas ficam disponíveis para referência histórica; acompanhamento deve considerar a mudança de equação e não interpretar toda diferença como mudança biológica."
      sources := #[{ sourceId := "reference-3", locator := "Introdução, referência às equações antigas e acompanhamento longitudinal" }]
      declarations := #["MedCalc.Calculators.Mdrd.scopeError", "MedCalc.Calculators.Mdrd.calculate"]
      theorems := #["MedCalc.Calculators.Mdrd.requires_historical_stable_nonpregnant_context", "MedCalc.Calculators.Mdrd.historical_result_does_not_recommend_care"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferido o propósito histórico explicitado pelo NIDDK; a revisão não valida os limites técnicos de entrada." },
    { id := "domain-3"
      kind := .domain
      statement := "O app exige contexto histórico, creatinina estável e ausência de gravidez; o resultado não emite recomendação de cuidado pela MDRD."
      sources := #[]
      declarations := #["MedCalc.Calculators.Mdrd.scopeError", "MedCalc.Calculators.Mdrd.calculate"]
      theorems := #["MedCalc.Calculators.Mdrd.requires_historical_stable_nonpregnant_context", "MedCalc.Calculators.Mdrd.historical_result_does_not_recommend_care"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. Os limites numéricos do formulário são controles operacionais, não intervalos de referência fisiológica." }
  ]
  publicDocs := #[
    { toolId := some "clearance-de-creatinina-mdrd"
      method := "TFGe histórica pela MDRD IDMS reexpressa com constante 175, reproduzindo somente o ramo sem o multiplicador racial 1,212."
      population := "Adultos de 18 a 120 anos, sem gestação, com creatinina estável e com confirmação explícita de que a finalidade é comparar um relatório histórico que usou o mesmo ramo. A derivação MDRD utilizou população com DRC; não se presume a mesma precisão em pessoas com filtração normal ou alta."
      variant := "MDRD IDMS histórica com constante 175 e fator feminino 0,742, fixada no ramo ×1,0. O destino existe para comparação histórica e não substitui CKD-EPI 2021."
      calculation := "TFGe = 175 × SCr^−1,154 × idade^−0,203 × 0,742 se feminino. SCr em mg/dL. O código não aplica o multiplicador histórico 1,212. A saída é mL/min/1,73 m² com uma casa decimal."
      thresholds := "O schema aceita idade 18–120 anos e creatinina 0,1–20 mg/dL. Gestação, creatinina instável ou finalidade diferente de comparação histórica bloqueiam o resultado. Não há categoria G automática. O tom usa o valor bruto antes do arredondamento: <60 sinaliza atenção e <15 sinaliza perigo; isso não transforma a MDRD histórica em recomendação de uso atual."
      interpretation := "Número estimado e indexado destinado somente a interpretar ou comparar um relatório histórico que empregou este mesmo ramo. A própria interface orienta não usar o resultado para decisão clínica atual."
      limitations := "Não usa cistatina C, albuminúria, confirmação longitudinal ou ajuste de massa muscular. A constante 175 pressupõe creatinina padronizada; o ramo sem 1,212 não é uma nova equação MDRD “sem raça” validada. Não reconstrói relatórios que aplicaram o multiplicador histórico."
      inputs := #[
        { label := "Creatinina sérica", unit := "mg/dL", notes := some "O formulário não converte µmol/L" },
        { label := "Idade", unit := "anos inteiros" },
        { label := "Sexo da equação", unit := "masculino ou feminino" },
        { label := "Gestação", unit := "Sim/Não explícito" },
        { label := "Creatinina em mudança rápida ou suspeita de AKI", unit := "Sim/Não explícito" },
        { label := "Finalidade exclusiva de comparação histórica MDRD", unit := "Sim/Não explícito" }
      ]
      sources := #[
        { id := "levey2006"
          reference := .evidence "reference-1" (some "Levey AS, et al. Using standardized serum creatinine values in the Modification of Diet in Renal Disease study equation for estimating glomerular filtration rate. Ann Intern Med. 2006;145:247–254. DOI:10.7326/0003-4819-145-4-200608150-00004.") none
          role := "definition"
          supports := #["method", "population", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-01"
          checkNote := "Resumo original, padronização e população conferidos; derivação integral e todos os coeficientes não inspecionados diretamente." },
        { id := "niddkPrevious"
          reference := .evidence "reference-3" (some "NIDDK. Previous eGFR Equations for Reference: MDRD Study equation.") none
          role := "context"
          supports := #["method", "population", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Página oficial conferida: MDRD é apresentada como equação anterior para referência e os resultados históricos dependem da variante usada." },
        { id := "niddkDosing"
          reference := .publicContext "NIDDK. Determining Drug Dosing in Adults with Chronic Kidney Disease." (some "https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/ckd-drug-dosing-providers")
          role := "context"
          supports := #["method", "inputs", "calculation", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Distinção de unidades e desindexação por área corporal conferidas; não é uma tabela de doses para os fármacos do aplicativo." }
      ]
      correspondence :=
        { status := "partial"
          summary := "A expressão 175, o fator feminino, a unidade e o uso histórico foram confrontados ao código e às fontes. A implementação reproduz apenas o ramo sem 1,212; por isso não é apresentada como uma nova equação validada nem como reprodução de todas as variantes históricas." }
      discrepancies := #[
        { claim := "O ramo sem 1,212 pode ser tratado como uma nova MDRD atual “sem raça”."
          observed := "O código fixa a expressão IDMS com constante 175 e omite 1,212; exige ainda confirmação de comparação histórica e bloqueia uso atual."
          sources := #["levey2006", "niddkPrevious"]
          nature := "Omissão deliberada de um componente histórico não cria uma nova equação validada. A rota é explicitamente de referência histórica."
          humanDecision := "Manter o uso restrito a comparação de resultados históricos e definir qual equação contemporânea rege decisões atuais." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "MDRD histórica"
    category := "renal-electrolytes-acid-base"
    description := "Comparação histórica pela MDRD IDMS no ramo sem multiplicador racial; não indicada para eTFG atual"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Levey AS, et al. Ann Intern Med. 2006;145(4):247–254. https://pubmed.ncbi.nlm.nih.gov/16908915/",
      "Levey AS, et al. Clin Chem. 2007;53(4):766–772, standardized MDRD equation. https://pubmed.ncbi.nlm.nih.gov/17332152/",
      "NIDDK. Previous eGFR Equations for Reference. https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/glomerular-filtration-rate-equations/adults/previous",
      "KDIGO 2024 Clinical Practice Guideline for CKD. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf",
      "Wiles K, et al. BMC Nephrol. 2019;20:401, recommendation 4.1.1. https://link.springer.com/article/10.1186/s12882-019-1560-2"
    ]
    inputSchemaJson := Schema.object (CkdEpi.inputFields.push ("isHistoricalReportComparison", Schema.boolean))
    resultSchemaJson := SimpleClinicalResult.schema #[("egfrMlMin173m2", CkdEpi.egfrSchema)] CkdEpi.egfrSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Mdrd
