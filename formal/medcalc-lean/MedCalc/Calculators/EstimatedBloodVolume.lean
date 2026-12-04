module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.EstimatedBloodVolume

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "volemia-estimada"
def clinicalVersion := "1.3.0"

private def ageRange := NumberRange.fromNats 18 130
private def heightRange := NumberRange.fromNats 100 260

inductive Sex where
  | female | male

structure Input where
  heightCm : JsonNum
  weightKg : JsonNum
  sex : Sex

def validWeight (weight : JsonNum) : Bool :=
  let kg := ExactRat.ofJsonNum weight
  (ExactRat.ofNat 0).lt kg && kg.le (ExactRat.ofNat 500)

theorem valid_weight_interval (weight : JsonNum) : validWeight weight = true ↔
    (ExactRat.ofNat 0).ltProp (ExactRat.ofJsonNum weight) ∧
    (ExactRat.ofJsonNum weight).leProp (ExactRat.ofNat 500) := by
  simp [validWeight, ExactRat.lt, ExactRat.le, ExactRat.ltProp, ExactRat.leProp]

def parseInput (json : Value) : Option Input := do
  let _ ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let height ← heightRange.read json "heightCm"
  let weight ← json.getNum? "weightKg"
  if validWeight weight then
    let sex ← match json.getStr? "sex" with
      | some "female" => some Sex.female
      | some "male" => some Sex.male
      | _ => none
    return ⟨height, weight, sex⟩
  else none

structure Coefficients where
  heightCubedTenThousandths : Nat
  weightHundredThousandths : Nat
  interceptTenThousandths : Nat

def coefficients : Sex → Coefficients
  | .female => ⟨3561, 3308, 1833⟩
  | .male => ⟨3669, 3219, 6041⟩

theorem source_coefficients :
    (coefficients .female).heightCubedTenThousandths = 3561 ∧
    (coefficients .female).weightHundredThousandths = 3308 ∧
    (coefficients .female).interceptTenThousandths = 1833 ∧
    (coefficients .male).heightCubedTenThousandths = 3669 ∧
    (coefficients .male).weightHundredThousandths = 3219 ∧
    (coefficients .male).interceptTenThousandths = 6041 := by decide

def litres (sex : Sex) (metres kilograms : ExactRat) : ExactRat :=
  let factor := coefficients sex
  let heightTerm := (((metres.mul metres).mul metres).mul (ExactRat.ofNat factor.heightCubedTenThousandths)).divPosNat 10000 (by decide)
  let weightTerm := (kilograms.mul (ExactRat.ofNat factor.weightHundredThousandths)).divPosNat 100000 (by decide)
  let intercept := (ExactRat.ofNat factor.interceptTenThousandths).divPosNat 10000 (by decide)
  (heightTerm.add weightTerm).add intercept

def metresOf (input : Input) : ExactRat :=
  (ExactRat.ofJsonNum input.heightCm).divPosNat 100 (by decide)

def inputLitres (input : Input) : ExactRat :=
  litres input.sex (metresOf input) (ExactRat.ofJsonNum input.weightKg)

theorem volume_increment_for_weight (sex : Sex) (metres kilograms extraKg : ExactRat) :
    ((litres sex metres (kilograms.add extraKg)).sub (litres sex metres kilograms)).eqVal
      ((extraKg.mul (ExactRat.ofNat (coefficients sex).weightHundredThousandths)).divPosNat 100000 (by decide)) := by
  simp only [litres, ExactRat.eqVal, ExactRat.sub, ExactRat.add, ExactRat.mul,
    ExactRat.ofNat, ExactRat.divPosNat, Int.natCast_mul]
  grind

theorem volume_increment_for_height (sex : Sex) (startHeight endHeight kilograms : ExactRat) :
    ((litres sex endHeight kilograms).sub (litres sex startHeight kilograms)).eqVal
      (((((endHeight.mul endHeight).mul endHeight).sub ((startHeight.mul startHeight).mul startHeight)).mul
        (ExactRat.ofNat (coefficients sex).heightCubedTenThousandths)).divPosNat 10000 (by decide)) := by
  simp only [litres, ExactRat.eqVal, ExactRat.sub, ExactRat.add, ExactRat.mul,
    ExactRat.ofNat, ExactRat.divPosNat, Int.natCast_mul]
  grind

inductive Habitus where
  | below | typical | obesity
  deriving DecidableEq

def underweightCutoff : ExactRat := (ExactRat.ofNat 185).divPosNat 10 (by decide)

def habitus (bmi : ExactRat) : Habitus :=
  if bmi.lt underweightCutoff then .below
  else if (ExactRat.ofNat 30).le bmi then .obesity
  else .typical

theorem habitus_warning_boundaries (bmi : ExactRat) :
    (habitus bmi = .below ↔ bmi.ltProp underweightCutoff) ∧
    (habitus bmi = .obesity ↔ ¬bmi.ltProp underweightCutoff ∧ (ExactRat.ofNat 30).leProp bmi) := by
  simp only [habitus, ExactRat.lt, ExactRat.le, ExactRat.ltProp, ExactRat.leProp,
    decide_eq_true_eq]
  split <;> rename_i h <;> simp_all
  split <;> simp_all

private def habitusWarnings (raw : ExactRat) (shown : JsonNum) : Array ClinicalWarning :=
  match habitus raw with
  | .below => #[{
      level := .caution
      message := s!"IMC {formatInputNumber shown} kg/m² está abaixo de 18,5. Confirme o peso corporal medido e considere a aplicabilidade da estimativa neste perfil." }]
  | .obesity => #[{
      level := .caution
      message := s!"IMC {formatInputNumber shown} kg/m²: a acurácia da equação de Nadler pode ser limitada na obesidade. Lemmens–Bernstein–Brodsky foi proposta para pesos/IMC altos; este módulo não troca de equação automaticamente." }]
  | .typical => #[]

def interpretation (sex : Sex) (shownMl shownL shownBmi : JsonNum) (rawBmi : ExactRat) : ClinicalInterpretation :=
  let sexWarnings : Array ClinicalWarning := match sex with
    | .female => #[{
        level := .info
        message := "O ramo feminino é o coeficiente histórico do modelo; a equação não incorpora aumento fisiológico de volemia na gestação nem outros ajustes hormonais." }]
    | .male => #[]
  { severity := .none
    summary := s!"Volemia estimada por Nadler: {formatInputNumber shownMl} mL ({formatInputNumber shownL} L); não é uma medição direta."
    recommendationLevel := .notApplicable
    recommendations := #[
      "Use apenas como estimativa adulta para apoiar o raciocínio; decisões transfusionais, de sangramento ou de reposição devem seguir avaliação clínica, monitorização e protocolo institucional."
    ]
    warnings := #[
      { level := .info
        message := "A equação de Nadler foi derivada em 155 participantes de 17 a 90 anos considerados normais pelos autores, com volume medido por albumina marcada com I-131. Os coeficientes são apenas os ramos feminino e masculino do estudo original; não foi identificada recalibração brasileira nem ramo independente por raça, composição corporal ou identidade de gênero nas fontes consultadas." },
      { level := .info
        message := "O Ministério da Saúde usa uma regra simplificada de 70 mL/kg em cálculos específicos de hemocomponentes. Esse atalho e a equação de Nadler não são intercambiáveis; siga o protocolo do procedimento e não use nenhum deles isoladamente para indicar transfusão." },
      { level := .caution
        message := "Não use esta estimativa como medição de volemia ou como dose. Gestação, edema/ascite, desidratação, amputação, doença crítica, extremos de altura/peso e alterações importantes da composição corporal podem produzir erro clinicamente relevante." }
    ] ++ habitusWarnings rawBmi shownBmi ++ sexWarnings }

theorem estimate_does_not_indicate_transfusion (sex : Sex) (shownMl shownL shownBmi : JsonNum) (raw : ExactRat) :
    (interpretation sex shownMl shownL shownBmi raw).recommendationLevel = .notApplicable := by
  simp [interpretation]

def calculate (input : Input) : Option SimpleClinicalResult := do
  let metres := metresOf input
  let kilograms := ExactRat.ofJsonNum input.weightKg
  let volume := inputLitres input
  let rawMl := volume.mul (ExactRat.ofNat 1000)
  let perWeight ← rawMl.div? kilograms
  let perKg := perWeight.roundToJsonNum 1
  if !perKg.toFloat.isFinite then none else
    let ml := rawMl.roundToJsonNum 0
    let l := volume.roundToJsonNum 2
    let rawBmi ← kilograms.div? (metres.mul metres)
    let bmi := rawBmi.roundToJsonNum 1
    return {
      title := "Volemia estimada"
      value := .num ml
      unit := some "mL"
      tone := .info
      metrics := some #[
        { label := "Volemia", value := .num l, unit := some "L" },
        { label := "Volemia por peso", value := .num perKg, unit := some "mL/kg" },
        { label := "IMC para contexto", value := .num bmi, unit := some "kg/m²" }
      ]
      interpretation := interpretation input.sex ml l bmi rawBmi
      extraFields := #[
        ("bloodVolumeMl", .num ml), ("bloodVolumeL", .num l), ("mlPerKg", .num perKg), ("bodyMassIndex", .num bmi)
      ] }

theorem calculated_volume_uses_cubic_metres (input : Input) (result : SimpleClinicalResult)
    (computed : calculate input = some result) :
    let v := litres input.sex ((ExactRat.ofJsonNum input.heightCm).divPosNat 100 (by decide))
      (ExactRat.ofJsonNum input.weightKg)
    result.value = .num ((v.mul (ExactRat.ofNat 1000)).roundToJsonNum 0) ∧
    result.extraFields[1]? = some ("bloodVolumeL", .num (v.roundToJsonNum 2)) := by
  cases w : ((inputLitres input).mul (ExactRat.ofNat 1000)).div? (ExactRat.ofJsonNum input.weightKg) with
  | none => simp [calculate, w] at computed
  | some ratio =>
    cases finite : (ratio.roundToJsonNum 1).toFloat.isFinite with
    | false => simp [calculate, w, finite] at computed
    | true =>
      cases b : (ExactRat.ofJsonNum input.weightKg).div? ((metresOf input).mul (metresOf input)) with
      | none => simp [calculate, w, b] at computed
      | some bmi =>
        simp [calculate, w, finite, b] at computed
        subst result
        exact ⟨rfl, rfl⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "valid_weight_interval",
      "sex_specific_nadler_coefficients",
      "volume_increment_for_weight",
      "volume_increment_for_height",
      "calculated_volume_uses_cubic_metres",
      "raw_bmi_warning_boundaries_18_5_and_30",
      "estimate_has_no_transfusion_recommendation"
    ]
    unverifiedScope := #[
      "The 155 participants were aged 17–90 and considered normal by the authors. The product is restricted to adults aged 18 years and older. Pregnancy, acute volume changes, body habitus extremes and obesity can affect accuracy. The instrument keeps the Nadler equation and does not infer suitability for transfusion.",
      "The 70 mL/kg rule in specific Brazilian hemocomponent calculations and the Lemmens equation are separate estimates.",
      "The volume polynomial, unit conversions and decimal rounding use rational arithmetic. Rounded mL/kg must fit the numeric output format. The contextual BMI and warning thresholds are likewise calculated before decimal display rounding."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade >=18 anos, altura, peso e sexo plausíveis para a estimativa adulta."
  | some input => match calculate input with
    | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
        "O peso informado excede o intervalo numérico da estimativa em mL/kg."
    | some result => okEnvelope calculatorId clinicalVersion verification result.toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Nadler SB, Hidalgo JU, Bloch T. Prediction of blood volume in normal human adults. Surgery. 1962;51:224–232. PMID: 21936146."
        url := "https://ptacts.uspto.gov/ptacts/public-informations/petitions/1558360/download-documents?artifactId=MAPpQIVE54fmbtsyitT2SfoPYvhpU11Tg7I1TXHsEFy4UyANJVHqHzs"
        version := "Nadler, Hidalgo e Bloch, Surgery. 1962;51:224–232, fac-símile do periódico" },
      { id := "reference-2"
        citation := "Lemmens HJ, Bernstein DP, Brodsky JB. Obes Surg. 2006;16(6):773–776. https://pubmed.ncbi.nlm.nih.gov/16756741/"
        url := "https://pubmed.ncbi.nlm.nih.gov/16756741/"
        version := "2006" },
      { id := "reference-3"
        citation := "Raymond C, Sinaii N, West-Mitchell K. J Clin Apher. 2025;40(3):e70038. https://pubmed.ncbi.nlm.nih.gov/40511638/"
        url := "https://pubmed.ncbi.nlm.nih.gov/40511638/"
        version := "J Clin Apher 2025;40(3):e70038 (PMC12163972)" },
      { id := "reference-4"
        citation := "WHO Nutrition Landscape Information System, adult BMI criteria. https://apps.who.int/nutrition/landscape/help.aspx?helpid=420"
        url := "https://apps.who.int/nutrition/landscape/help.aspx?helpid=420"
        version := "WHO NLIS Interpretation Guide, 2010 (helpid=420)" },
      { id := "reference-5"
        citation := "Ministério da Saúde. Guia para o uso de hemocomponentes, 2ª ed., 2015. https://bvsms.saude.gov.br/bvs/publicacoes/guia_uso_hemocomponentes_2ed.pdf"
        url := "https://bvsms.saude.gov.br/bvs/publicacoes/guia_uso_hemocomponentes_2ed.pdf"
        version := "2ª ed., 1ª reimpressão, 2015" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Nadler em litros: masculino 0,3669h³+0,03219p+0,6041; feminino 0,3561h³+0,03308p+0,1833, com altura em metros e peso em kg."
        sources := #[{ sourceId := "reference-1", locator := "Nadler et al., p. 227, equações 3 e 4 após regressão com H em metros e W em kg; Tabelas III e IV, volumes previstos por sexo" }]
        declarations := #["MedCalc.Calculators.EstimatedBloodVolume.coefficients", "MedCalc.Calculators.EstimatedBloodVolume.litres", "MedCalc.Calculators.EstimatedBloodVolume.metresOf", "MedCalc.Calculators.EstimatedBloodVolume.inputLitres", "MedCalc.Calculators.EstimatedBloodVolume.calculate"]
        theorems := #["MedCalc.Calculators.EstimatedBloodVolume.source_coefficients", "MedCalc.Calculators.EstimatedBloodVolume.volume_increment_for_weight", "MedCalc.Calculators.EstimatedBloodVolume.volume_increment_for_height", "MedCalc.Calculators.EstimatedBloodVolume.calculated_volume_uses_cubic_metres"]
        support := .sourceVerified
        notes := "Conferidos os seis coeficientes diretamente nas equações 3 e 4 reproduzidas a partir do periódico. O artigo relata 92 homens e 63 mulheres de 17 a 90 anos. Para 60 polegadas e 100 libras, a Tabela III traz 3.365 mL. A equação masculina com as conversões métricas exatas dá 3.363 mL após arredondamento. O núcleo calcula o polinômio métrico e arredonda a saída uma única vez em cada unidade." },
      { id := "domain-1"
        kind := .domain
        statement := "O IMC <18,5 caracteriza baixo peso e ≥30 caracteriza obesidade na referência adulta da OMS. Os algoritmos de volemia podem divergir na obesidade. A equação de Nadler estima volume sanguíneo total."
        sources := #[
          { sourceId := "reference-2", locator := "Resumo: volume indexado médio de 70 mL/kg em adultos eutróficos e redução não linear na obesidade" },
          { sourceId := "reference-3", locator := "PMC12163972, Tabela 1 e Resultados (155 adultos com IMC > 30,0): discrepância entre algoritmos na obesidade" },
          { sourceId := "reference-4", locator := "Adult BMI cut-off values: IMC < 18,5 (baixo peso) e IMC ≥ 30,0 (obesidade)" },
          { sourceId := "reference-5", locator := "Cap. 5, p. 49: regra operacional Peso (kg) × 70 mL/kg em cálculo específico de crioprecipitado e decisão transfusional clínica" }
        ]
        declarations := #["MedCalc.Calculators.EstimatedBloodVolume.habitus", "MedCalc.Calculators.EstimatedBloodVolume.interpretation", "MedCalc.Calculators.EstimatedBloodVolume.parseInput", "MedCalc.Calculators.EstimatedBloodVolume.calculate"]
        theorems := #["MedCalc.Calculators.EstimatedBloodVolume.habitus_warning_boundaries", "MedCalc.Calculators.EstimatedBloodVolume.estimate_does_not_indicate_transfusion"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 nas fontes recuperadas: limites de IMC <18,5 e ≥30,0 na guia NLIS/OMS, limitação da estimativa na obesidade em Lemmens 2006 e Raymond 2025 (PMC12163972) e uso específico do atalho de 70 mL/kg no Guia para o uso de hemocomponentes do Ministério da Saúde (p. 49)." },
      { id := "domain-2"
        kind := .domain
        statement := "O aplicativo aceita idade inteira de 18 a 130 anos, altura de 100 a 260 cm e peso em kg maior que zero até 500. Os alertas de IMC mantêm a fórmula selecionada."
        sources := #[{ sourceId := "reference-1", locator := "p. 225, Methods, idade, peso e altura observados na amostra" }]
        declarations := #["MedCalc.Calculators.EstimatedBloodVolume.parseInput", "MedCalc.Calculators.EstimatedBloodVolume.validWeight", "MedCalc.Calculators.EstimatedBloodVolume.interpretation"]
        theorems := #["MedCalc.Calculators.EstimatedBloodVolume.valid_weight_interval", "MedCalc.Calculators.EstimatedBloodVolume.calculated_volume_uses_cubic_metres"]
        support := .projectDecision
        notes := "O estudo incluiu participantes de 17–90 anos, 58–76 polegadas e 80–390 libras. A idade mínima de 18 anos delimita o uso adulto no aplicativo. Os limites de entrada e a decisão de avisar pelos cortes de IMC são escolhas do produto, sem atribuição desses critérios aos autores." }
    ]
    publicDocs := #[
      { method := "Estimativa antropométrica adulta do volume sanguíneo total pela equação de Nadler, com dois ramos publicados por sexo."
        population := "Uso no aplicativo a partir de 18 anos. Nadler estudou 155 participantes de 17 a 90 anos, com 58 a 76 polegadas de altura e 80 a 390 libras de peso."
        variant := "Nadler 1962 adulto com dois ramos sexuais originais; sem ajuste automático por IMC/peso ideal."
        calculation := "Homem: 0,3669×H(m)^3 + 0,03219×W(kg) + 0,6041 L. Mulher: 0,3561×H³ + 0,03308×W + 0,1833 L. O runtime calcula mL, mL/kg e IMC contextual a partir do valor bruto. Se o cálculo de mL/kg exceder o limite numérico, retorna um erro explícito."
        thresholds := "Sem cutoff clínico. O app só restringe a adultos ≥18 e usa IMC <18,5 ou ≥30 para avisar habitus extremo sem trocar de equação."
        interpretation := "É aproximação de volemia total; não determina transfusão, reposição volêmica, sangramento tolerável ou velocidade de infusão."
        limitations := "Obesidade, gestação, edema/ascite, desidratação, amputações, doença crítica e extremos corporais reduzem precisão. Literatura propõe alternativas para obesidade; o runtime não muda automaticamente de fórmula."
        inputs := #[
          { label := "Idade", unit := "anos inteiros", notes := some "Define a elegibilidade adulta do aplicativo" },
          { label := "Altura", unit := "cm" },
          { label := "Peso", unit := "kg" },
          { label := "Sexo do ramo da equação", unit := "female/male" }
        ]
        sources := #[
          { id := "nadler1962"
            reference := .evidence "reference-1" none none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Fac-símile original, pp. 224–227 e Tabelas III–IV. As equações 3–4 informam para cada sexo o coeficiente de altura em metros ao cubo, o coeficiente por quilograma de peso corporal e o intercepto em litros." },
          { id := "bloodVolumeReview"
            reference := .publicContext "Sharma R, Sharma S. Physiology, Blood Volume. StatPearls/NCBI Bookshelf. PMID: 30252333." (some "https://pubmed.ncbi.nlm.nih.gov/30252333/")
            role := "context"
            supports := #["calculation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo oficial do capítulo recuperado via NCBI EFetch (PMID 30252333 / NBK526077): confirma as equações de Nadler em litros (homens 0,3669×H³ + 0,03219×W + 0,6041; mulheres 0,3561×H³ + 0,03308×W + 0,1833), o aumento fisiológico na gestação (~50%) e a alternativa de Lemmens–Bernstein–Brodsky para IMC elevado." },
          { id := "raymond2025"
            reference := .evidence "reference-3" (some "Raymond C, Sinaii N, West-Mitchell K. Performance of Total Blood Volume Algorithms in Obesity and Severe Obesity. J Clin Apher. 2025;40(3):e70038.") (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC12163972/")
            role := "context"
            supports := #["population", "calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral PMC12163972 (Tabela 1 e Resultados em 155 adultos com IMC > 30) conferido: documenta divergência clinicamente significativa entre algoritmos de volemia na obesidade e reproduz Nadler em mL e cm³ com coeficientes arredondados." },
          { id := "brazilHemocomponents2015"
            reference := .evidence "reference-5" (some "Ministério da Saúde. Guia para o uso de hemocomponentes, 2ª ed., 1ª reimpressão, 2015, p. 49.") none
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PDF oficial conferido (Cap. 5, p. 49): documenta o atalho operacional Peso (kg) × 70 mL/kg = volume sanguíneo (mL) em cálculo específico de crioprecipitado e orienta decisão transfusional clínica individualizada." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os seis coeficientes e as unidades conferem com as equações 3 e 4 de Nadler. A fórmula masculina para 60 polegadas e 100 libras, convertidas exatamente, resulta em 3.363 mL. A Tabela III do artigo informa 3.365 mL para essa combinação. O aplicativo usa a equação métrica." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let positive := Value.obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]
  let positiveMl := Value.obj #[("type", .str "integer"), ("exclusiveMinimum", Value.ofNat 0)]
  { id := calculatorId
    name := "Volemia estimada"
    category := "endocrine-metabolic-nutrition"
    description := "Estimativa antropométrica adulta de volume sanguíneo pela equação de Nadler; não é medição direta"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Nadler SB, Hidalgo JU, Bloch T. Prediction of blood volume in normal human adults. Surgery. 1962;51:224–232. PMID: 21936146.",
      "Lemmens HJ, Bernstein DP, Brodsky JB. Obes Surg. 2006;16(6):773–776. https://pubmed.ncbi.nlm.nih.gov/16756741/",
      "Raymond C, Sinaii N, West-Mitchell K. J Clin Apher. 2025;40(3):e70038. https://pubmed.ncbi.nlm.nih.gov/40511638/",
      "WHO Nutrition Landscape Information System, adult BMI criteria. https://apps.who.int/nutrition/landscape/help.aspx?helpid=420",
      "Ministério da Saúde. Guia para o uso de hemocomponentes, 2ª ed., 2015. https://bvsms.saude.gov.br/bvs/publicacoes/guia_uso_hemocomponentes_2ed.pdf"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true),
      ("heightCm", heightRange.schema),
      ("weightKg", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0),
        ("maximum", Value.ofNat 500)]),
      ("sex", Schema.stringEnum #["female", "male"])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("bloodVolumeMl", positiveMl), ("bloodVolumeL", positive), ("mlPerKg", positive),
      ("bodyMassIndex", .obj #[("type", .str "number"), ("minimum", Value.ofNat 0)])
    ] positiveMl
    evaluate := evaluateJson }

end MedCalc.Calculators.EstimatedBloodVolume
