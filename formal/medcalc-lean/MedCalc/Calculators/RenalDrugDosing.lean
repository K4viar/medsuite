module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.RenalDrugDosing

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "renal-drug-dosing"
def clinicalVersion := "2.0.0"

private def ageRange := NumberRange.fromNats 18 120
private def heightRange := NumberRange.fromNats 120 230
private def weightRange := NumberRange.fromNats 25 350
private def creatinineRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 30⟩
private def egfrRange := NumberRange.fromNats 1 200

structure Input where
  age : Nat
  female : Bool
  heightCm : JsonNum
  weightKg : JsonNum
  creatinineMgDl : JsonNum
  indexedEgfr : Option JsonNum
  isPregnant : Bool
  hasUnstableCreatinine : Bool
  isReceivingKidneyReplacementTherapy : Bool

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let female ← match json.getStr? "sex" with
    | some "female" => some true
    | some "male" => some false
    | _ => none
  let height ← heightRange.read json "heightCm"
  let weight ← weightRange.read json "weightKg"
  let creatinine ← creatinineRange.read json "serumCreatinineMgDl"
  let indexedEgfr ← match json.getField? "indexedEgfr" with
    | none => some none
    | some _ => (egfrRange.read json "indexedEgfr").map some
  let pregnant ← json.getBool? "isPregnant"
  let unstable ← json.getBool? "hasUnstableCreatinine"
  let replacement ← json.getBool? "isReceivingKidneyReplacementTherapy"
  return ⟨age.toNat, female, height, weight, creatinine, indexedEgfr, pregnant, unstable, replacement⟩

def scopeError (input : Input) : Option String :=
  if input.isPregnant then some
    "Não use eTFG ou Cockcroft–Gault para dose renal na gestação; siga farmacologia obstétrica e protocolo específico."
  else if input.hasUnstableCreatinine then some
    "Creatinina em mudança rápida invalida estimativas estáticas; adapte a dose por tendência, exposição e protocolo de AKI."
  else if input.isReceivingKidneyReplacementTherapy then some
    "Diálise e outras terapias renais substitutivas exigem dose por modalidade, fluxo e momento da sessão."
  else none

theorem no_estimate_during_pregnancy_aki_or_krt (input : Input) :
    scopeError input = none ↔ input.isPregnant = false ∧ input.hasUnstableCreatinine = false ∧
      input.isReceivingKidneyReplacementTherapy = false := by
  cases input with
  | mk age female height weight creatinine egfr pregnancy unstable replacement =>
    cases pregnancy <;> cases unstable <;> cases replacement <;> simp [scopeError]

def idealBodyWeight (input : Input) : Float :=
  let baseline : Float := if input.female then 45.5 else 50
  baseline + 2.3 * (input.heightCm.toFloat / 2.54 - 60)

def bodyMassIndex (input : Input) : Float :=
  let metres := input.heightCm.toFloat / 100
  input.weightKg.toFloat / (metres * metres)

def adjustedBodyWeight (bmi ideal actual : Float) : Option Float :=
  if 25 ≤ bmi then some (ideal + 0.4 * (actual - ideal)) else none

theorem adjusted_weight_requires_bmi_at_least_25 (bmi ideal actual : Float) :
    (adjustedBodyWeight bmi ideal actual).isSome = true ↔ 25 ≤ bmi := by
  by_cases h : 25 ≤ bmi <;> simp [adjustedBodyWeight, h]

def creatinineClearance (input : Input) (weight : Float) : Float :=
  let sexFactor : Float := if input.female then 0.85 else 1
  ((140 - Float.ofNat input.age) * weight * sexFactor) / (72 * input.creatinineMgDl.toFloat)

def bodySurfaceArea (input : Input) : Float :=
  duBoisBodySurfaceArea input.heightCm.toFloat input.weightKg.toFloat

def deindexed (egfr : Option JsonNum) (surface : Float) : Option Float :=
  egfr.map fun value => value.toFloat * (surface / 1.73)

theorem only_supplied_egfr_can_be_deindexed (egfr : Option JsonNum) (surface : Float) :
    (deindexed egfr surface).isSome = egfr.isSome := by
  cases egfr <;> simp [deindexed]

private def rounded (value : Float) : JsonNum := toJsonNum (roundFloatTo value 1)

private def numericOrNull (value : Option Float) : Value :=
  (value.map fun number => Value.num (rounded number)).getD .null

def interpretation (bmi bsa : JsonNum) (adjusted deindexedEgfr : Option Float) : ClinicalInterpretation :=
  { severity := .none
    summary := s!"Compare o método exigido pelo medicamento. IMC {formatInputNumber bmi} kg/m²; superfície corporal {formatInputNumber bsa} m²."
    recommendationLevel := .notApplicable
    recommendations := #[
      "Prefira uma equação de eTFG atual quando a bula ou o protocolo aceitá-la; use Cockcroft–Gault apenas quando a fonte de dose o exigir.",
      "Para uma bula baseada em Cockcroft–Gault, confirme também qual definição de peso ela ou o protocolo institucional especifica.",
      if adjusted.isNone then "AdjBW0,4 não é exibido abaixo de IMC 25 kg/m²; peso ajustado não é uma escolha universal."
        else "AdjBW0,4 é exibido como comparação em sobrepeso/obesidade, não como escolha automática para qualquer medicamento.",
      match deindexedEgfr with
        | none => "Informe a eTFG indexada se a decisão exigir conversão para mL/min pelo tamanho corporal."
        | some value => s!"eTFG não indexada estimada para dose: {formatInputNumber (rounded value)} mL/min.",
      "Perto de um corte de dose ou com índice terapêutico estreito, considere eTFG creatinina-cistatina C ou TFG medida."
    ]
    warnings := #[
      { level := .caution
        message := "Cockcroft–Gault foi derivada com creatinina não padronizada e apresenta variação importante conforme o peso empregado; os três resultados não são alternativas equivalentes." },
      { level := .caution
        message := "Divergência de fontes: rótulos antigos ainda podem exigir Cockcroft–Gault, enquanto KDIGO 2024, FDA 2024, NIDDK e NKF favorecem equações contemporâneas de eTFG para a maioria das decisões." },
      { level := .info
        message := "Este painel não faz estadiamento de DRC; extremos corporais, amputação, edema, baixa massa muscular e dieta podem exigir método confirmatório." }
    ] }

theorem estimates_do_not_recommend_a_dose (bmi bsa : JsonNum) (adjusted indexed : Option Float) :
    (interpretation bmi bsa adjusted indexed).recommendationLevel = .notApplicable := by simp [interpretation]

def calculate (input : Input) : Value :=
  let ideal := idealBodyWeight input
  let actual := input.weightKg.toFloat
  let bmi := bodyMassIndex input
  let adjusted := adjustedBodyWeight bmi ideal actual
  let bsa := bodySurfaceArea input
  let egfr := deindexed input.indexedEgfr bsa
  let shownBmi := rounded bmi
  let shownBsa := rounded bsa
  .obj #[
    ("idealBodyWeightKg", .num (rounded ideal)),
    ("adjustedBodyWeightKg", numericOrNull adjusted),
    ("bodyMassIndex", .num shownBmi),
    ("bodySurfaceAreaM2", .num shownBsa),
    ("cockcroftGault", .obj #[
      ("actualBodyWeight", .num (rounded (creatinineClearance input actual))),
      ("idealBodyWeight", .num (rounded (creatinineClearance input ideal))),
      ("adjustedBodyWeight", numericOrNull (adjusted.map (creatinineClearance input)))
    ]),
    ("nonIndexedEgfr", numericOrNull egfr),
    ("interpretation", (interpretation shownBmi shownBsa adjusted egfr).toJson)
  ]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "pregnancy_unstable_creatinine_and_kidney_replacement_excluded",
      "adjusted_weight_available_exactly_from_raw_bmi_25",
      "deindexed_egfr_available_only_with_external_indexed_egfr",
      "no_dose_recommendation"
    ]
    unverifiedScope := #[
      "Comparator weights do not select the weight required by a particular label. Devine is extrapolated below 60 inches within the supported height range. The BMI 25 display gate and 0.4 factor are the app's presentation convention for overweight and obesity.",
      "Cockcroft–Gault was derived from older creatinine assays. The caller chooses the medication-specific method and supplies a valid externally calculated indexed eGFR if deindexing is needed.",
      "Binary64 order, Du Bois powers, and one-decimal rounding are checked empirically. No precision bound is proved. Static kidney-function estimates cannot account for dialysis or non-steady state."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Revise idade, sexo, altura, peso, creatinina, eTFG opcional e limites de aplicabilidade."
  | some input => match scopeError input with
    | some reason => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason
    | none => okEnvelope calculatorId clinicalVersion verification (calculate input)

private def positiveBounded (maximum : Nat) (nullable : Bool := false) : Value :=
  .obj #[
    ("type", if nullable then .arr #[.str "number", .str "null"] else .str "number"),
    ("exclusiveMinimum", Value.ofNat 0),
    ("maximum", Value.ofNat maximum)
  ]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Cockcroft DW, Gault MH. Nephron. 1976;16(1):31–41. https://pubmed.ncbi.nlm.nih.gov/1244564/"
        url := "https://pubmed.ncbi.nlm.nih.gov/1244564/"
        version := "1976" },
      { id := "ref-2"
        citation := "Devine BJ. Drug Intell Clin Pharm. 1974;8:650–655. DOI: 10.1177/106002807400801104"
        url := "https://doi.org/10.1177/106002807400801104"
        version := "1974" },
      { id := "ref-3"
        citation := "Winter MA, et al. Pharmacotherapy. 2012;32:604–612. https://pubmed.ncbi.nlm.nih.gov/22576791/"
        url := "https://pubmed.ncbi.nlm.nih.gov/22576791/"
        version := "2012" },
      { id := "ref-4"
        citation := "Du Bois D, Du Bois EF. Arch Intern Med. 1916;17:863–871. https://zenodo.org/records/1423319"
        url := "https://zenodo.org/records/1423319"
        version := "1916" },
      { id := "ref-5"
        citation := "NIDDK. Determining Drug Dosing in Adults with CKD. https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/ckd-drug-dosing-providers"
        url := "https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/ckd-drug-dosing-providers"
        version := "Web guidance, reviewed October 2024; consulted 2026-11-21" },
      { id := "ref-6"
        citation := "FDA. Pharmacokinetics in Patients with Impaired Renal Function. 2024. https://www.fda.gov/media/78573/download"
        url := "https://www.fda.gov/media/78573/download"
        version := "2024" },
      { id := "ref-7"
        citation := "KDIGO. Evaluation and Management of Chronic Kidney Disease. 2024. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf"
        url := "https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf"
        version := "2024" },
      { id := "ref-8"
        citation := "Wiles K, et al. BMC Nephrol. 2019;20:401. https://pmc.ncbi.nlm.nih.gov/articles/PMC6822421/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC6822421/"
        version := "2019" },
      { id := "bmt-1502"
        citation := "Blood and Marrow Transplant Clinical Trials Network. Protocol 1502, Appendix D, Weight Calculations. NCT02918292."
        url := "https://cdn.clinicaltrials.gov/large-docs/92/NCT02918292/Prot_SAP_ICF_000.pdf"
        version := "Versão 4.0 de 13 de janeiro de 2020" }
    ]
    claims := #[
      { id := "legacy-estimates"
        kind := .formula
        statement := "Apresenta Cockcroft–Gault com peso atual, Devine ideal e, quando IMC ≥25, peso ajustado com fator 0,4; BSA usa Du Bois. São estimativas diferentes, não escolhas intercambiáveis por conveniência."
        sources := #[{ sourceId := "bmt-1502", locator := "Apêndice D, Weight Calculations, fórmula de Devine para adultos e exemplo de 64 polegadas" }, { sourceId := "ref-1", locator := "Resumo, derivação com idade, peso e creatinina sérica; cálculo por sexo" }, { sourceId := "ref-3", locator := "Resumo, grupos por IMC, comparação entre peso real, ideal e ajustado com fator 0,4" }, { sourceId := "ref-4", locator := "Artigo original, equação A = 71,84 × W⁰·⁴²⁵ × H⁰·⁷²⁵ em cm²" }]
        declarations := #["MedCalc.Calculators.RenalDrugDosing.idealBodyWeight", "MedCalc.Calculators.RenalDrugDosing.adjustedBodyWeight", "MedCalc.Calculators.RenalDrugDosing.creatinineClearance", "MedCalc.Calculators.RenalDrugDosing.bodySurfaceArea"]
        theorems := #["MedCalc.Calculators.RenalDrugDosing.adjusted_weight_requires_bmi_at_least_25"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Cockcroft–Gault estima depuração de creatinina. Winter avaliou as variantes de peso em grupos por IMC; a apresentação simultânea não seleciona tratamento nem valida todos os perfis para cada medicamento. O BMT CTN reproduz 50 kg para homens, 45,5 para mulheres e 2,3 kg por polegada relativa a 60. A fonte de oncologia é usada exclusivamente para a equação de peso ideal. A fórmula Du Bois usa cm e kg e, em m², coeficiente 0,007184." },
      { id := "deindexing"
        kind := .formula
        statement := "TFGe em mL/min é obtida multiplicando TFGe em mL/min/1,73 m² por BSA/1,73."
        sources := #[{ sourceId := "ref-5", locator := "Considerations for Body Surface Area, equação de eGFR para drug dosing" }]
        declarations := #["MedCalc.Calculators.RenalDrugDosing.deindexed", "MedCalc.Calculators.RenalDrugDosing.calculate"]
        theorems := #["MedCalc.Calculators.RenalDrugDosing.only_supplied_egfr_can_be_deindexed"]
        support := .sourceVerified
        notes := "Equação no texto oficial NIDDK conferida em 2026-11-21. NIDDK não foi usado para validar as demais fórmulas ou escolher o peso de Cockcroft–Gault." },
      { id := "excluded-states"
        kind := .domain
        statement := "O fluxo adulto rejeita gestação, função renal em mudança rápida e terapia renal substitutiva; uma TFGe opcional ausente não é inventada."
        sources := #[{ sourceId := "ref-8", locator := "Guideline 4.1.1, uso de creatinina sérica durante a gravidez" }, { sourceId := "ref-7", locator := "Seção 4.2, dosagem; estimativas em situação não estável" }]
        declarations := #["MedCalc.Calculators.RenalDrugDosing.parseInput", "MedCalc.Calculators.RenalDrugDosing.scopeError", "MedCalc.Calculators.RenalDrugDosing.deindexed"]
        theorems := #["MedCalc.Calculators.RenalDrugDosing.no_estimate_during_pregnancy_aki_or_krt", "MedCalc.Calculators.RenalDrugDosing.only_supplied_egfr_can_be_deindexed"]
        support := .projectDecision
        notes := "A exclusão simultânea de gestação, função instável e diálise e o campo opcional de TFGe são regras de escopo do aplicativo. A diretriz gestacional e a KDIGO fundamentam a cautela clínica, sem validar essa combinação como instrumento." },
      { id := "governing-drug-source"
        kind := .recommendation
        statement := "A escolha do método deve considerar a fonte do medicamento e a precisão necessária; resultado próximo de um corte pode exigir creatinina–cistatina C ou mensuração adicional."
        sources := #[{ sourceId := "ref-5", locator := "Determining Drug Dosing in Adults with CKD: assessing kidney function, patients close to a drug dosage cut off e FDA drug dosing labels" }, { sourceId := "ref-7", locator := "Seção 4.2, Drug dosing, especialmente Practice Point 4.2.3 sobre faixa terapêutica estreita" }]
        declarations := #["MedCalc.Calculators.RenalDrugDosing.interpretation", "MedCalc.Calculators.RenalDrugDosing.calculate"]
        theorems := #["MedCalc.Calculators.RenalDrugDosing.estimates_do_not_recommend_a_dose"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: O NIDDK identifica diferenças entre rótulos e equações, e recomenda considerar a combinação de cistatina C e creatinina perto de um limiar. A KDIGO contempla métodos mais precisos se o erro de estimativa mudar a decisão." }
    ]
    publicDocs := #[
      { toolId := some "renal-drug-dosing"
        method := "Painel de apoio à posologia renal que calcula Cockcroft–Gault com três definições de peso, peso ideal de Devine, peso ajustado AdjBW0,4, superfície corporal de Du Bois e desindexação opcional de uma TFGe informada. Não calcula a dose de um medicamento específico."
        population := "Adultos de 18 a 120 anos, sem gestação, com creatinina estável e sem diálise ou outra terapia renal substitutiva. O avaliador bloqueia explicitamente gestação, creatinina em mudança rápida/suspeita de AKI e terapia renal substitutiva."
        variant := "Cockcroft–Gault clássico com fator 0,85 no feminino, três pesos comparativos (atual, Devine e AdjBW0,4), superfície corporal de Du Bois e desindexação por SC/1,73. Tudo faz parte de um único destino, sem rota separada para Cockcroft–Gault."
        calculation := "Cockcroft–Gault = (140−idade)×peso×fator sexual/(72×SCr), com fator 0,85 no feminino. O painel mostra CG com peso atual, com peso ideal de Devine [50 kg homem ou 45,5 kg mulher + 2,3 kg por polegada acima de 60] e, quando IMC ≥25 kg/m², com AdjBW0,4 = IBW + 0,4×(peso atual−IBW). Superfície corporal = 0,007184×altura(cm)^0,725×peso(kg)^0,425 (Du Bois). TFGe não indexada = TFGe indexada×SC/1,73. Todos os valores exibidos são arredondados para uma casa decimal."
        thresholds := "Não há faixa de dose nem classificação de DRC. O schema aceita idade 18–120 anos, altura 120–230 cm, peso 25–350 kg, creatinina 0,1–30 mg/dL e TFGe indexada opcional 1–200 mL/min/1,73 m². AdjBW0,4 só é produzido quando IMC ≥25. Gestação, creatinina instável e terapia renal substitutiva bloqueiam o resultado."
        interpretation := "O painel existe para comparar a métrica exigida pela bula ou protocolo. Cockcroft–Gault com pesos diferentes, TFGe indexada e TFGe desindexada não são alternativas equivalentes nem uma recomendação automática de dose."
        limitations := "Não avalia concentrações, depuração medida, dose, intervalo ou modalidade dialítica. A creatinina e o Cockcroft–Gault podem ser inadequados em composição corporal atípica. O painel exibe diferentes pesos para demonstrar sensibilidade do método; não escolhe universalmente um deles para qualquer fármaco. Próximo de cortes críticos, a fonte oficial recomenda considerar estimativa mais acurada ou método confirmatório."
        inputs := #[
          { label := "Idade", unit := "anos inteiros" },
          { label := "Sexo", unit := "masculino ou feminino" },
          { label := "Altura", unit := "cm" },
          { label := "Peso atual", unit := "kg" },
          { label := "Creatinina sérica", unit := "mg/dL" },
          { label := "TFGe indexada atual", unit := "mL/min/1,73 m²", notes := some "Opcional; o painel não calcula essa TFGe" },
          { label := "Gestação", unit := "Sim/Não explícito" },
          { label := "Creatinina em mudança rápida ou suspeita de AKI", unit := "Sim/Não explícito" },
          { label := "Diálise ou outra terapia renal substitutiva", unit := "Sim/Não explícito" }
        ]
        sources := #[
          { id := "cockcroft1976"
            reference := .evidence "ref-1" (some "Cockcroft DW, Gault MH. Prediction of creatinine clearance from serum creatinine. Nephron. 1976;16:31–41. DOI:10.1159/000180580.") none
            role := "definition"
            supports := #["method", "population", "calculation", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original localizado na base primária; fórmula/variáveis e estimativa feminina descritas, sem conferência integral da população." },
          { id := "devineHistory"
            reference := .publicContext "Pai MP, Paloucek FP. The origin of the “ideal” body weight equations. Ann Pharmacother. 2000;34:1066–1069. PMID: 10981254." (some "https://pubmed.ncbi.nlm.nih.gov/10981254/")
            role := "context"
            supports := #["calculation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Revisão histórica conferida; identifica a origem das equações de Devine. Não valida o uso de IBW para todos os fármacos." },
          { id := "dubois1916"
            reference := .publicContext "Du Bois D, Du Bois EF. A formula to estimate the approximate surface area if height and weight be known. Arch Intern Med. 1916;17:863–871. DOI: 10.1001/archinte.1916.00080130010002." (some "https://jamanetwork.com/journals/jamainternalmedicine/article-abstract/654069")
            role := "definition"
            supports := #["method", "inputs", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Referência original e identificação bibliográfica conferidas no JAMA Network; a implementação usa a forma métrica convencional da equação de Du Bois." },
          { id := "winter2012"
            reference := .evidence "ref-3" (some "Winter MA, Guhr KN, Berg GM. Impact of various body weights and serum creatinine concentrations on the bias and accuracy of the Cockcroft-Gault equation. Pharmacotherapy. 2012;32:604–612. DOI: 10.1002/j.1875-9114.2012.01098.x.") none
            role := "context"
            supports := #["population", "calculation", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo conferido; compara definições de peso no Cockcroft–Gault. Não estabelece uma escolha universal de peso para todos os fármacos." },
          { id := "niddkDosing"
            reference := .evidence "ref-5" (some "NIDDK. Determining Drug Dosing in Adults with Chronic Kidney Disease.") none
            role := "context"
            supports := #["method", "inputs", "calculation", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Distinção de unidades e desindexação por área corporal conferidas; não é uma tabela de doses para os fármacos do aplicativo." }
        ]
        correspondence :=
          { status := "partial"
            summary := "As fórmulas, unidades, três pesos e bloqueios foram confrontados ao código. A desindexação coincide com a orientação oficial do NIDDK; Cockcroft–Gault, Devine e AdjBW0,4 permanecem dependentes da população e da fonte de dose, sem escolha universal validada pelo painel." }
        discrepancies := #[
          { claim := "Uma das três definições de peso do painel é automaticamente a correta para qualquer bula ou paciente."
            observed := "O painel calcula CG com peso atual, IBW e AdjBW0,4 lado a lado e instrui o usuário a seguir a definição exigida pela fonte de dose."
            sources := #["cockcroft1976", "winter2012", "niddkDosing"]
            nature := "A literatura mostra desempenho diferente por contexto corporal; não há uma regra única de peso válida para todos os fármacos."
            humanDecision := "Confirmar na bula ou protocolo qual estimador e qual peso foram usados para a recomendação de dose antes de aplicar o resultado." },
          { claim := "A faixa técnica do formulário comprova validade clínica em todo adulto aceito."
            observed := "O schema usa guardrails de idade, altura, peso e creatinina e bloqueia gestação, AKI/instabilidade e terapia renal substitutiva."
            sources := #["cockcroft1976", "niddkDosing"]
            nature := "Guardrails de software e exclusões não equivalem a uma validação prospectiva de todos os extremos corporais admitidos."
            humanDecision := "Definir quando a composição corporal ou o índice terapêutico exigem método confirmatório ou suporte farmacocinético." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Cockcroft–Gault e dose renal"
    category := "renal-electrolytes-acid-base"
    description := "eTFG não indexada, Cockcroft–Gault e pesos corporais para interpretar a fonte de ajuste renal"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Cockcroft DW, Gault MH. Nephron. 1976;16(1):31–41. https://pubmed.ncbi.nlm.nih.gov/1244564/",
      "Devine BJ. Drug Intell Clin Pharm. 1974;8:650–655. DOI: 10.1177/106002807400801104",
      "Winter MA, et al. Pharmacotherapy. 2012;32:604–612. https://pubmed.ncbi.nlm.nih.gov/22576791/",
      "Du Bois D, Du Bois EF. Arch Intern Med. 1916;17:863–871. https://zenodo.org/records/1423319",
      "NIDDK. Determining Drug Dosing in Adults with CKD. https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/ckd-drug-dosing-providers",
      "FDA. Pharmacokinetics in Patients with Impaired Renal Function. 2024. https://www.fda.gov/media/78573/download",
      "KDIGO. Evaluation and Management of Chronic Kidney Disease. 2024. https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf",
      "Wiles K, et al. BMC Nephrol. 2019;20:401. https://pmc.ncbi.nlm.nih.gov/articles/PMC6822421/",
      "Blood and Marrow Transplant Clinical Trials Network. Protocol 1502, Appendix D, Weight Calculations. NCT02918292."
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true),
      ("sex", Schema.stringEnum #["male", "female"]),
      ("heightCm", heightRange.schema),
      ("weightKg", weightRange.schema),
      ("serumCreatinineMgDl", creatinineRange.schema),
      ("isPregnant", Schema.boolean),
      ("hasUnstableCreatinine", Schema.boolean),
      ("isReceivingKidneyReplacementTherapy", Schema.boolean)
    ] #[("indexedEgfr", egfrRange.schema)]
    resultSchemaJson := Schema.object #[
      ("idealBodyWeightKg", positiveBounded 150),
      ("adjustedBodyWeightKg", positiveBounded 350 true),
      ("bodyMassIndex", positiveBounded 250),
      ("bodySurfaceAreaM2", positiveBounded 5),
      ("cockcroftGault", Schema.object #[
        ("actualBodyWeight", positiveBounded 6000),
        ("idealBodyWeight", positiveBounded 6000),
        ("adjustedBodyWeight", positiveBounded 6000 true)
      ]),
      ("nonIndexedEgfr", positiveBounded 1000 true),
      ("interpretation", ClinicalInterpretation.schema)
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.RenalDrugDosing
