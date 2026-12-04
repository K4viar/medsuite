module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Meld

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "meld-meld-na-cirrose"
def clinicalVersion := "2.1.0"

inductive Equation where
  | adolescent
  | adult (female : Bool)
  deriving DecidableEq

def Equation.code : Equation → String
  | .adolescent => "adolescent"
  | .adult _ => "adult"

def Equation.label : Equation → String
  | .adolescent => "adolescente (inscrição antes dos 18; constante 7,33; sem termo de sexo)"
  | .adult _ => "adulta (inscrição aos 18 anos ou mais)"

private def femaleCoefficient := JsonNum.ofScaled 133 2

def Equation.sexEffect : Equation → Option JsonNum
  | .adolescent => none
  | .adult female => some (if female then femaleCoefficient else JsonNum.ofNat 0)

def Equation.intercept : Equation → Float
  | .adolescent => 7.33
  | .adult _ => 6

structure Input where
  ageYears : Nat
  equation : Equation
  creatinineMgDl : JsonNum
  bilirubinMgDl : JsonNum
  inr : JsonNum
  sodiumMmolL : JsonNum
  albuminGdl : JsonNum
  dialysis : Bool

private def ageRange := NumberRange.fromNats 12 120
private def labRange (maximum : Nat) : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat maximum⟩
private def creatinineRange := labRange 20
private def bilirubinRange := labRange 80
private def inrRange := labRange 15
private def sodiumRange := NumberRange.fromNats 100 180
private def albuminRange := labRange 8

def decodeEquation (age : Nat) (beforeEighteen : Bool) (female : Option Bool) : Option Equation :=
  if beforeEighteen then some .adolescent
  else if age < 18 then none else female.map Equation.adult

def parseInput (input : Value) : Option Input := do
  let parsedAge ← (ageRange.read input "ageYears").bind JsonNum.toInt?
  let age := parsedAge.toNat
  let beforeEighteen ← input.getBool? "registeredBeforeAge18"
  let female ← match input.getField? "sex" with
    | none => some none
    | some (.str "female") => some (some true)
    | some (.str "male") => some (some false)
    | _ => none
  let equation ← decodeEquation age beforeEighteen female
  let creatinine ← creatinineRange.read input "creatinineMgDl"
  let bilirubin ← bilirubinRange.read input "bilirubinMgDl"
  let inr ← inrRange.read input "inr"
  let sodium ← sodiumRange.read input "sodiumMmolL"
  let albumin ← albuminRange.read input "albuminGdl"
  let dialysis ← input.getBool? "hasDialysisAtLeastTwiceOrCvvhd24Hours"
  return ⟨age, equation, creatinine, bilirubin, inr, sodium, albumin, dialysis⟩

private def clampNumber (value lower upper : JsonNum) : JsonNum :=
  let exact := ExactRat.ofJsonNum value
  if exact.lt (ExactRat.ofJsonNum lower) then lower
  else if exact.gt (ExactRat.ofJsonNum upper) then upper else value

def boundedScore (raw : Float) : Nat :=
  min (max (roundFloat raw).toUInt64.toNat 6) 40

def formulaCreatinine (input : Input) (upper : Float) : Float :=
  if input.dialysis then upper else min (max input.creatinineMgDl.toFloat 1) upper

def rawModern (input : Input) (creatinine bilirubin inr sodium albumin : Float) : Float :=
  let sodiumDifference := 137 - sodium
  let albuminDifference := 3.5 - albumin
  let sexCoefficient := (input.equation.sexEffect.map JsonNum.toFloat).getD 0
  sexCoefficient +
    4.56 * bilirubin.log +
    0.82 * sodiumDifference -
    0.24 * sodiumDifference * bilirubin.log +
    9.09 * inr.log +
    11.14 * creatinine.log +
    1.85 * albuminDifference -
    1.83 * albuminDifference * creatinine.log +
    input.equation.intercept

def legacyMeld (creatinine bilirubin inr : Float) : Nat :=
  boundedScore (10 * (0.957 * creatinine.log + 0.378 * bilirubin.log + 1.12 * inr.log + 0.643))

def legacyMeldNa (meldScore : Nat) (sodium : Float) : Nat :=
  if meldScore > 11 then
    let score := Float.ofNat meldScore
    let deficit := 137 - sodium
    boundedScore (score + 1.32 * deficit - 0.033 * score * deficit)
  else meldScore

def adjustedScore (age score : Nat) : Nat :=
  if age ≤ 18 then score * 2 else score

inductive LaboratoryBand where
  | belowListing | threeMonth | oneMonth | sevenDays
  deriving DecidableEq

def classifyLaboratory (score : Nat) : LaboratoryBand :=
  if score ≤ 10 then .belowListing else if score ≤ 18 then .threeMonth
  else if score ≤ 25 then .oneMonth else .sevenDays

def LaboratoryBand.details : LaboratoryBand → String × String × Tone × Severity
  | .belowListing => ("below-listing-minimum", "≤10 — abaixo do mínimo de inscrição", .info, .none)
  | .threeMonth => ("three-month", "11–18 — renovação em 3 meses", .info, .low)
  | .oneMonth => ("one-month", "19–25 — renovação em 1 mês", .warning, .moderate)
  | .sevenDays => ("seven-day", ">25 — renovação em 7 dias", .danger, .high)

def LaboratoryBand.guidance : LaboratoryBand → String
  | .belowListing => "MELD 3.0 bruto ≤10: o mínimo aceito para inscrição é 11; no SIGA, o candidato fica semiativo, ressalvadas as exceções da Portaria, incluindo sódio ≤130 mmol/L, situação especial e urgência máxima."
  | .threeMonth => "MELD 3.0 bruto de 11–18: no SNT, validade laboratorial de 3 meses, com exames colhidos nos últimos 14 dias."
  | .oneMonth => "MELD 3.0 bruto de 19–25: no SNT, validade laboratorial de 1 mês, com exames colhidos nos últimos 7 dias."
  | .sevenDays => "MELD 3.0 bruto >25: no SNT, validade laboratorial de 7 dias, com exames colhidos nas últimas 48 horas."

private def metric (label : String) (score : Nat) : ResultMetric :=
  { label, value := .num (JsonNum.ofNat score), unit := some "pontos" }

def calculate (input : Input) : SimpleClinicalResult :=
  let creatinine := formulaCreatinine input 3
  let legacyCreatinine := formulaCreatinine input 4
  let bilirubin := max input.bilirubinMgDl.toFloat 1
  let inr := max input.inr.toFloat 1
  let sodium := clampNumber input.sodiumMmolL (JsonNum.ofNat 125) (JsonNum.ofNat 137)
  let albumin := clampNumber input.albuminGdl (JsonNum.ofScaled 15 1) (JsonNum.ofScaled 35 1)

  let score := boundedScore (rawModern input creatinine bilirubin inr sodium.toFloat albumin.toFloat)
  let adjusted := adjustedScore input.ageYears score
  let ageAdjustment := input.ageYears ≤ 18
  let legacy := legacyMeld legacyCreatinine bilirubin inr
  let legacyNa := legacyMeldNa legacy sodium.toFloat
  let sodiumApplied := legacy > 11
  let labBand := classifyLaboratory score
  let (band, label, tone, severity) := labBand.details
  let summary := if ageAdjustment then
    s!"MELD 3.0 bruto {score}; MELD ajustado {adjusted} (×2 pelo SNT); MELD-Na 2016 legado {legacyNa}."
  else s!"MELD 3.0 {score}; MELD-Na 2016 legado {legacyNa}."

  { title := if ageAdjustment then "MELD ajustado (SNT Brasil)" else "MELD 3.0 (SNT Brasil)"
    value := .num (JsonNum.ofNat adjusted)
    unit := some "pontos"
    tone
    metrics := some #[
      metric "MELD 3.0 bruto" score, metric "MELD-Na 2016 (legado)" legacyNa,
      metric "MELD laboratorial (legado)" legacy, { label := "Faixa laboratorial SNT", value := .str label }
    ]
    breakdown := some #[
      { label := "Equação MELD 3.0", value := .str input.equation.label },
      { label := "Creatinina usada no MELD 3.0", value := .str s!"{(floatRoundedToJsonNum creatinine 2).toString} mg/dL" },
      { label := "Creatinina usada no MELD-Na", value := .str s!"{(floatRoundedToJsonNum legacyCreatinine 2).toString} mg/dL" },
      { label := "Bilirrubina usada", value := .str s!"{(floatRoundedToJsonNum bilirubin 2).toString} mg/dL" },
      { label := "INR usado", value := .num (floatRoundedToJsonNum inr 2) },
      { label := "Sódio usado", value := .str s!"{formatInputNumber sodium} mmol/L" },
      { label := "Albumina usada", value := .str s!"{formatInputNumber albumin} g/dL" },
      { label := "Termo de sexo", value := (input.equation.sexEffect.map DisplayValue.num).getD (.str "não se aplica") },
      { label := "Ajuste SNT para 12–18 anos", value := .str (if ageAdjustment then "aplicado (×2)" else "não aplicado") }
    ]
    interpretation :=
      { severity, summary, recommendationLevel := .notApplicable
        recommendations := #[
          labBand.guidance,
          "Use a pontuação oficial calculada pelo SIGA e a avaliação da equipe transplantadora para decisões de lista."
        ]
        warnings := #[
          { level := .caution
            message := "A Portaria GM/MS nº 8.041/2025, republicada em 2026, exige creatinina, bilirrubina, INR, sódio e albumina da mesma coleta." },
          { level := .info
            message := "A equação adolescente é definida por inscrição antes dos 18 anos e não usa sexo; separadamente, o ajuste brasileiro ×2 usa a idade atual de 12–18 anos." },
          { level := .info
            message := "MELD e MELD-Na 2016 são exibidos apenas para comparação histórica; o SNT brasileiro atual utiliza MELD 3.0." },
          { level := .info
            message := "As regras de alocação do OPTN/EUA não são intercambiáveis com o ajuste etário e as janelas administrativas do SNT brasileiro." },
          { level := .caution
            message := "Datas de validade e renovação, situações especiais, urgência máxima, tempo de lista e demais regras de alocação não são calculados aqui." }
        ] }
    extraFields := #[
      ("meld3Score", Value.ofNat score), ("meld3AdjustedScore", Value.ofNat adjusted),
      ("meld3FormulaVariant", .str input.equation.code), ("brazilianAgeAdjustmentApplied", .bool (decide ageAdjustment)),
      ("meldScore", Value.ofNat legacy), ("meldNaScore", Value.ofNat legacyNa), ("sntLaboratoryBand", .str band),
      ("sodiumApplied", .bool (decide sodiumApplied))
    ] }

theorem raw_score_between_six_and_forty (raw : Float) : 6 ≤ boundedScore raw ∧ boundedScore raw ≤ 40 := by
  unfold boundedScore
  omega

theorem registration_before_eighteen_has_no_sex_term (age : Nat) (female : Option Bool) :
    (decodeEquation age true female).bind Equation.sexEffect = none := by rfl

theorem adult_equation_requires_sex (age : Nat) : decodeEquation age false none = none := by
  simp [decodeEquation]

theorem adjustment_uses_current_age (age score : Nat) :
    (age ≤ 18 → adjustedScore age score = score * 2) ∧ (18 < age → adjustedScore age score = score) := by
  constructor <;> intro h
  · simp [adjustedScore, h]
  · have gr : ¬ age ≤ 18 := Nat.not_le_of_gt h
    simp [adjustedScore, gr]

theorem dialysis_substitution (input : Input) (onDialysis : input.dialysis = true) :
    formulaCreatinine input 3 = 3 ∧ formulaCreatinine input 4 = 4 := by
  simp [formulaCreatinine, onDialysis]

theorem legacy_sodium_only_above_eleven (score : Nat) (sodium : Float) (low : score ≤ 11) :
    legacyMeldNa score sodium = score := by
  simp [legacyMeldNa, Nat.not_lt.mpr low]

theorem snt_laboratory_bands (score : Nat) :
    (classifyLaboratory score = .belowListing ↔ score ≤ 10) ∧
    (classifyLaboratory score = .threeMonth ↔ 11 ≤ score ∧ score ≤ 18) ∧
    (classifyLaboratory score = .oneMonth ↔ 19 ≤ score ∧ score ≤ 25) ∧
    (classifyLaboratory score = .sevenDays ↔ 26 ≤ score) := by
  unfold classifyLaboratory
  split
  · simp
    omega
  · split
    · simp
      omega
    · split <;> (simp; omega)

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "unadjusted_score_between_six_and_forty", "adolescent_equation_omits_sex_and_adult_requires_it",
      "brazilian_current_age_adjustment", "separate_dialysis_substitutions", "legacy_sodium_only_above_eleven",
      "snt_laboratory_validity_bands"
    ]
    unverifiedScope := #[
      "The adult calculation uses Kim et al. and the adolescent intercept follows OPTN. Brazil's republished rule separately multiplies the score through age 18. The original September 2025 Portaria used an exclusive upper limit.",
      "Laboratory sample timing, exception points, official allocation, and quantitative error bounds of binary64 logarithms remain outside these proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade ≥12 anos, idade na inscrição, creatinina, bilirrubina, INR, sódio, albumina e status de diálise; sexo é obrigatório para inscrição aos 18 anos ou mais."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

private def sexSchema : Value := .obj #[("oneOf", .arr #[
  .obj #[("const", .str "female"), ("title", .str s!"Feminino (+{femaleCoefficient.toString.replace "." ","})")],
  .obj #[("const", .str "male"), ("title", .str "Masculino")]
])]

private def schemaWithRegistrationRule : Value :=
  let base := Schema.object #[
      ("ageYears", ageRange.schema true), ("registeredBeforeAge18", Schema.boolean),
      ("creatinineMgDl", creatinineRange.schema), ("bilirubinMgDl", bilirubinRange.schema), ("inr", inrRange.schema),
      ("sodiumMmolL", sodiumRange.schema), ("albuminGdl", albuminRange.schema),
      ("hasDialysisAtLeastTwiceOrCvvhd24Hours", Schema.boolean)
    ] #[("sex", sexSchema)]
  match base with
  | .obj fields => .obj (fields ++ #[
      ("if", Schema.object #[("registeredBeforeAge18", .obj #[("const", .bool false)])]),
      ("then", Schema.object #[("ageYears", (NumberRange.fromNats 18 120).schema true), ("sex", sexSchema)])
    ])
  | _ => base

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Kim WR, et al. Gastroenterology. 2021;161(6):1887–1895.e4. DOI: 10.1053/j.gastro.2021.08.050."
      url := "https://doi.org/10.1053/j.gastro.2021.08.050"
      version := "Ano(s) explicitado(s) na referência: 2021" },
    { id := "reference-2"
      citation := "OPTN Policy 9.1.D. MELD Score."
      url := "https://www.hrsa.gov/sites/default/files/hrsa/optn/optn_policies.pdf"
      version := "Edição não explicitada na bibliografia preservada; confirmação pendente" },
    { id := "reference-3"
      citation := "Portaria GM/MS nº 8.041/2025, republicada em 21 de janeiro de 2026, arts. 133 e 138."
      url := "https://bvsms.saude.gov.br/bvs/saudelegis/gm/2026/prt8041_21_01_2026_rep.html"
      version := "Ano(s) explicitado(s) na referência: 2025, 2026" },
    { id := "reference-4"
      citation := "Kim WR, et al. N Engl J Med. 2008;359:1018–1026. DOI: 10.1056/NEJMoa0801209."
      url := "https://doi.org/10.1056/NEJMoa0801209"
      version := "Ano(s) explicitado(s) na referência: 2008" },
    { id := "legacy-optn"
      citation := "OPTN. Including Serum Sodium in the MELD Score. Policy Notice, July 2014, Policy 9.1.D."
      url := "https://www.hrsa.gov/sites/default/files/hrsa/optn/optn_policy_notice_07-24-2014.pdf"
      version := "2014, implementação da política histórica em 2016" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "MELD 3.0 distingue inscrição antes dos 18 da equação adulta, mantém os termos laboratoriais e aplica pisos/tetos e substituição da creatinina por diálise; escore bruto 6–40."
      sources := #[{ sourceId := "reference-2", locator := "OPTN Policy 9.1.D, Calculation of the MELD Score, equações para candidatos com idade na inscrição ≥18 ou <18" }]
      declarations := #["MedCalc.Calculators.Meld.Equation.sexEffect", "MedCalc.Calculators.Meld.Equation.intercept", "MedCalc.Calculators.Meld.formulaCreatinine", "MedCalc.Calculators.Meld.rawModern", "MedCalc.Calculators.Meld.boundedScore"]
      theorems := #["MedCalc.Calculators.Meld.raw_score_between_six_and_forty", "MedCalc.Calculators.Meld.registration_before_eighteen_has_no_sex_term", "MedCalc.Calculators.Meld.adult_equation_requires_sex", "MedCalc.Calculators.Meld.dialysis_substitution"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: conferidos coeficientes, interceptos adulto 6 e adolescente 7,33, limites de exames, uso de creatinina 3 na diálise, arredondamento e intervalo 6–40. O cálculo oficial de alocação depende da jurisdição." },
    { id := "classification-2"
      kind := .classification
      statement := "O ajuste brasileiro por idade atual e as janelas de renovação laboratorial são regras administrativas separadas da escolha da equação e da política OPTN."
      sources := #[{ sourceId := "reference-3", locator := "Art. 133, §§ 3º, 4º, 7º e 9º, e art. 138, IV" }]
      declarations := #["MedCalc.Calculators.Meld.adjustedScore", "MedCalc.Calculators.Meld.classifyLaboratory", "MedCalc.Calculators.Meld.LaboratoryBand.details"]
      theorems := #["MedCalc.Calculators.Meld.adjustment_uses_current_age", "MedCalc.Calculators.Meld.snt_laboratory_bands"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: coleta única, faixas brutas de renovação 11–18, 19–25 e >25, mínimo 11 e exceções do status semiativo. O art. 138, IV multiplica por 2 o MELD de candidatos com idade atual de 12 a 18 anos, inclusive." },
    { id := "formula-3"
      kind := .formula
      statement := "MELD e MELD-Na 2016 permanecem comparações históricas; o termo de sódio legado só é aplicado acima de MELD 11."
      sources := #[{ sourceId := "legacy-optn", locator := "OPTN Policy Notice, pp. 67–68 do PDF, Policy 9.1.D, cálculo do MELD inicial e do ajuste de sódio" }]
      declarations := #["MedCalc.Calculators.Meld.legacyMeld", "MedCalc.Calculators.Meld.legacyMeldNa"]
      theorems := #["MedCalc.Calculators.Meld.legacy_sodium_only_above_eleven"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: o documento operacional histórico especifica MELD(i), sódio 125–137, coeficientes 1,32 e −0,033 e aplicação do ajuste apenas se o inicial superar 11. O artigo de 2008 dá o contexto da derivação." }
  ]
  publicDocs := #[
    { toolId := some "meld-meld-na-cirrose"
      method := "MELD 3.0 adulto/adolescente, com ajuste etário SNT e comparadores históricos."
      population := "Candidatos a transplante hepático com idade atual ≥12 anos; a variante depende da idade na inscrição."
      variant := "MELD 3.0 por idade na inscrição e ajuste brasileiro por idade atual; MELD-Na 2016 apenas histórico."
      calculation := "MELD 3 = 4,56 × ln(B) + 0,82 × (137−Na) − 0,24 × (137−Na) × ln(B) + 9,09 × ln(INR) + 11,14 × ln(Cr) + 1,85 × (3,5−Alb) − 1,83 × (3,5−Alb) × ln(Cr) + constante. Adulto: constante 6 e +1,33 para sexo feminino. Inscrito antes dos 18: constante 7,33, sem sexo. Pisos de B/INR/Cr =1; teto de Cr =3 ou diálise; Na limitado a 125–137; Alb a 1,5–3,5. Arredonda ao inteiro e limita 6–40. O SNT multiplica por dois quando a idade atual é de 12–18 anos."
      thresholds := "Bruto ≤10 abaixo do mínimo; 11–18 renovação em três meses; 19–25 em um mês; >25 em sete dias. Ajustado pode chegar a 80. Legados MELD/MELD-Na: faixa 6–40, Cr máxima 4 e sódio aplicado apenas com MELD >11."
      interpretation := "Comparação técnica; pontuação oficial SIGA e equipe transplantadora prevalecem."
      limitations := "Não calcula urgência, situações especiais, tempo de lista, validade calendarizada ou prioridade final. Regras OPTN não substituem o SNT; a fórmula adolescente não depende apenas da idade atual."
      inputs := #[
        { label := "Idade atual e inscrição antes dos 18 anos", unit := "anos inteiros; sim/não" },
        { label := "Sexo registrado", unit := "masculino/feminino", notes := some "Obrigatório apenas para a variante adulta" },
        { label := "Creatinina, bilirrubina, INR, sódio e albumina", unit := "mg/dL; mg/dL; razão; mmol/L; g/dL", notes := some "Mesma coleta" },
        { label := "Diálise ≥2 vezes ou CVVHD ≥24 horas nos últimos sete dias", unit := "sim/não" }
      ]
      sources := #[
        { id := "kim2021"
          reference := .publicContext "Kim WR, et al. MELD 3.0. Gastroenterology. 2021;161:1887–1895." (some "https://pubmed.ncbi.nlm.nih.gov/34481845/")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Resumo primário e identidade do modelo localizados. Texto integral PMC indisponível por verificação de navegador; coeficientes lidos do código, sem conferência integral independente." },
        { id := "kwong2023"
          reference := .publicContext "Kwong AJ, et al. MELD 3.0 for adolescent liver transplant candidates. Hepatology. 2023;78:540–546." (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC10363200/")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Conteúdo primário indexado sobre população adolescente e mortalidade em lista conferido; abertura integral encontrou verificação de navegador." },
        { id := "optn2025"
          reference := .publicContext "HRSA/OPTN. MELD Calculator, revisão dezembro de 2025." (some "https://www.hrsa.gov/optn/data-calculators/allocation-calculators/meld-calculator")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Página oficial confere idade ≥12, idade na inscrição, sexo só na equação adulta e creatinina 3 mg/dL em diálise/CVVHD; não apresenta toda a equação." },
        { id := "snt8041"
          reference := .evidence "reference-3" (some "Ministério da Saúde. Portaria GM/MS 8.041/2025, republicação de 21/01/2026.") none
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Conferidos art.129 (Maddrey ≥32, MELD 3.0 ≥21 e Lille ≥0,45), coleta única, faixas de renovação e ajuste ×2 entre 12 e 18 anos. Não determina elegibilidade individual." },
        { id := "optn-na-2016"
          reference := .publicContext "OPTN. Including Serum Sodium in the MELD Score. Policy 9.1.D, pp. 67–68." (some "https://www.hrsa.gov/sites/default/files/hrsa/optn/optn_policy_notice_07-24-2014.pdf#page=67")
          role := "definition"
          supports := #["calculation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidos ajuste de sódio 125–137 e aplicação apenas para MELD inicial >11." }
      ]
      correspondence :=
        { status := "matched"
          summary := "As equações seguem a política OPTN. As janelas laboratoriais e o ajuste de idade seguem respectivamente os arts. 133 e 138 da Portaria brasileira. O MELD-Na é a comparação histórica da política de 2016." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "MELD 3.0 / MELD-Na (Cirrose)"
    category := "gastro-hepatology"
    description := "Calcula MELD 3.0, ajuste etário brasileiro e as fórmulas históricas MELD e MELD-Na"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Kim WR, et al. Gastroenterology. 2021;161(6):1887–1895.e4. DOI: 10.1053/j.gastro.2021.08.050.",
      "OPTN Policy 9.1.D. MELD Score.",
      "Portaria GM/MS nº 8.041/2025, republicada em 21 de janeiro de 2026, arts. 133 e 138.",
      "Kim WR, et al. N Engl J Med. 2008;359:1018–1026. DOI: 10.1056/NEJMoa0801209.",
      "OPTN. Including Serum Sodium in the MELD Score. Policy Notice, July 2014, Policy 9.1.D."
    ]
    inputSchemaJson := schemaWithRegistrationRule
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("meld3Score", (NumberRange.fromNats 6 40).schema true),
      ("meld3AdjustedScore", (NumberRange.fromNats 6 80).schema true),
      ("meld3FormulaVariant", Schema.stringEnum #["adolescent", "adult"]),
      ("brazilianAgeAdjustmentApplied", Schema.boolean),
      ("meldScore", (NumberRange.fromNats 6 40).schema true),
      ("meldNaScore", (NumberRange.fromNats 6 40).schema true),
      ("sntLaboratoryBand", Schema.stringEnum #["below-listing-minimum", "three-month", "one-month", "seven-day"]),
      ("sodiumApplied", Schema.boolean)
    ] (valueSchema := Schema.integer)
    evaluate := evaluateJson }

end MedCalc.Calculators.Meld
