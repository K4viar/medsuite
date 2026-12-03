module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.AdultBodySize

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "imc-e-superficie-corporal"
def clinicalVersion := "1.3.0"

def ageRange := NumberRange.fromNats 20 130
def heightRange := NumberRange.fromNats 50 260
def weightRange := NumberRange.fromNats 2 500

structure Input where
  age : Nat
  height : JsonNum
  weight : JsonNum

def parseInput (input : Value) : Option Input := do
  let age ← (← ageRange.read input "ageYears").toInt?
  let height ← heightRange.read input "heightCm"
  let weight ← weightRange.read input "weightKg"
  pure {age := age.toNat, height, weight}

inductive Band where
  | underweight | normal | overweight | obesity
  deriving DecidableEq

def Band.code : Band → String
  | .underweight => "underweight"
  | .normal => "normal"
  | .overweight => "overweight"
  | .obesity => "obesity"

def Band.label (older : Bool) : Band → String
  | .underweight => if older then "baixo peso para pessoa idosa" else "baixo peso"
  | .normal => if older then "peso adequado para pessoa idosa" else "faixa usual adulta"
  | .overweight => if older then "sobrepeso para pessoa idosa" else "sobrepeso"
  | .obesity => "obesidade"

def Band.tone : Band → Tone
  | .normal => .success
  | .overweight => .warning
  | _ => .info

def olderReference (age : Nat) : Bool := decide (60 ≤ age)

def classify (older : Bool) (weightTimes10000 heightSquared : ExactRat) : Band :=
  if older then
    if weightTimes10000.le (heightSquared.mul (ExactRat.ofNat 22)) then .underweight
    else if weightTimes10000.lt (heightSquared.mul (ExactRat.ofNat 27)) then .normal
    else .overweight
  else
    if weightTimes10000.lt (heightSquared.mul ((ExactRat.ofNat 185).divPosNat 10 (by decide))) then .underweight
    else if weightTimes10000.lt (heightSquared.mul (ExactRat.ofNat 25)) then .normal
    else if weightTimes10000.lt (heightSquared.mul (ExactRat.ofNat 30)) then .overweight
    else .obesity

def bmiTerms (input : Input) : ExactRat × ExactRat :=
  let height := ExactRat.ofJsonNum input.height
  ((ExactRat.ofJsonNum input.weight).mul (ExactRat.ofNat 10000), height.mul height)

def bodyMassIndex (input : Input) : Option ExactRat :=
  let (weight, heightSquared) := bmiTerms input
  weight.div? heightSquared

theorem bmi_times_squared_height_is_scaled_weight (input : Input) (value : ExactRat)
    (positive : 0 < (bmiTerms input).2.num) (computed : bodyMassIndex input = some value) :
    (value.mul (bmiTerms input).2).eqVal ((ExactRat.ofJsonNum input.weight).mul (ExactRat.ofNat 10000)) :=
  ExactRat.div?_mul_of_pos _ _ _ positive computed

def surfaceAreas (input : Input) : Float × Float :=
  let height := input.height.toFloat
  let weight := input.weight.toFloat
  ((height * weight / 3600).sqrt, duBoisBodySurfaceArea height weight)

theorem surface_areas_use_published_equations (input : Input) :
    (surfaceAreas input).1 = Float.sqrt (input.height.toFloat * input.weight.toFloat / 3600) ∧
    (surfaceAreas input).2 = 0.007184 * input.height.toFloat.pow 0.725 * input.weight.toFloat.pow 0.425 := by
  simp [surfaceAreas, duBoisBodySurfaceArea]

def calculate (input : Input) : Option SimpleClinicalResult := do
  let rawBmi ← bodyMassIndex input
  let bmi := rawBmi.roundToJsonNum 1
  let areas := surfaceAreas input
  let mosteller := floatRoundedToJsonNum areas.1 2
  let duBois := floatRoundedToJsonNum areas.2 2
  let older := olderReference input.age
  let (weight, heightSquared) := bmiTerms input
  let band := classify older weight heightSquared
  let label := band.label older
  let reference := if older then "sisvan-older-adult" else "who-adult"
  let referenceLabel := if older then "SISVAN/Lipschitz (≥60 anos)" else "OMS/WHO (20–59 anos)"
  return {
    title := "IMC adulto"
    value := .num bmi
    unit := some "kg/m²"
    tone := band.tone
    metrics := some #[
      { label := "Superfície corporal Mosteller", value := .num mosteller, unit := some "m²" },
      { label := "Superfície corporal Du Bois", value := .num duBois, unit := some "m²" },
      { label := "Classificação IMC", value := .str label },
      { label := "Referência IMC", value := .str referenceLabel }]
    interpretation :=
      { severity := if band = .normal then .none else .low
        summary := s!"IMC {bmi.toString} kg/m²: {label}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use o IMC como triagem antropométrica; decisões clínicas exigem contexto, composição corporal e objetivo do cálculo.",
          "Não use a superfície corporal isoladamente para definir dose: confirme a fórmula e o arredondamento na bula ou no protocolo."]
        warnings := #[
          { level := .caution
            message := "IMC não mede composição corporal nem diagnostica adiposidade: atletas, edema/ascite, amputações, alterações importantes de hidratação e extremos corporais exigem avaliação específica." },
          { level := .caution
            message := "Mosteller e Du Bois são estimativas que podem divergir; quando uma bula ou protocolo exigir uma equação, use exatamente a fórmula indicada e não misture resultados." },
          { level := .info
            message := if older then
              "Classificação do SISVAN/Lipschitz aplicada a pessoas com 60 anos ou mais; faixas internacionais de adulto não são intercambiáveis."
            else "Classificação OMS/WHO aplicada neste módulo a adultos de 20 a 59 anos; menores de 20 anos precisam de IMC por idade e sexo." },
          { level := .info
            message := "Gestação, doença aguda com mudança rápida de peso e medidas não aferidas por técnica padronizada podem tornar a estimativa inadequada; siga o protocolo populacional ou clínico específico."}] }
    extraFields := #[("bmi", .num bmi), ("bmiCategory", .str band.code), ("bmiReference", .str reference),
      ("bsaMostellerM2", .num mosteller), ("bsaDuBoisM2", .num duBois)] }

theorem calculated_bmi_and_areas (input : Input) (result : SimpleClinicalResult)
    (computed : calculate input = some result) :
    ∃ rawBmi, bodyMassIndex input = some rawBmi ∧ result.value = .num (rawBmi.roundToJsonNum 1) ∧
      (result.extraFields[3]? = some ("bsaMostellerM2", .num (floatRoundedToJsonNum (surfaceAreas input).1 2))) ∧
      (result.extraFields[4]? = some ("bsaDuBoisM2", .num (floatRoundedToJsonNum (surfaceAreas input).2 2))) := by
  cases h : bodyMassIndex input with
  | none => simp [calculate, h] at computed
  | some value =>
    simp [calculate, h] at computed
    subst result
    exact ⟨value, rfl, rfl, rfl, rfl⟩

theorem sisvan_from_60 (age : Nat) : olderReference age = true ↔ 60 ≤ age := by
  simp [olderReference]

theorem adult_who_underweight_cutoff (scaledWeight heightSquared : ExactRat) :
    classify false scaledWeight heightSquared = .underweight ↔
      scaledWeight.ltProp (heightSquared.mul ((ExactRat.ofNat 185).divPosNat 10 (by decide))) := by
  cases below : scaledWeight.lt (heightSquared.mul ((ExactRat.ofNat 185).divPosNat 10 (by decide)))
  · cases normal : scaledWeight.lt (heightSquared.mul (ExactRat.ofNat 25)) <;>
      cases over : scaledWeight.lt (heightSquared.mul (ExactRat.ofNat 30)) <;>
      simp [classify, below, normal, over] <;>
      simpa [ExactRat.lt, ExactRat.ltProp] using below
  · simp [classify, below]
    simpa [ExactRat.lt, ExactRat.ltProp] using below

theorem sisvan_includes_exactly_22_in_low_weight (scaledWeight heightSquared : ExactRat) :
    classify true scaledWeight heightSquared = .underweight ↔
      scaledWeight.leProp (heightSquared.mul (ExactRat.ofNat 22)) := by
  cases below : scaledWeight.le (heightSquared.mul (ExactRat.ofNat 22))
  · cases normal : scaledWeight.lt (heightSquared.mul (ExactRat.ofNat 27)) <;>
      simp [classify, below, normal] <;>
      simpa [ExactRat.le, ExactRat.leProp] using below
  · simp [classify, below]
    simpa [ExactRat.le, ExactRat.leProp] using below

theorem sisvan_has_no_obesity_band (scaledWeight heightSquared : ExactRat) :
    classify true scaledWeight heightSquared ≠ .obesity := by
  cases below : scaledWeight.le (heightSquared.mul (ExactRat.ofNat 22)) <;>
    cases normal : scaledWeight.lt (heightSquared.mul (ExactRat.ofNat 27)) <;>
    simp [classify, below, normal]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "bmi_times_squared_height_is_scaled_weight",
      "surface_areas_use_published_equations",
      "calculated_bmi_and_areas",
      "who_adult_underweight_cutoff_18_5",
      "sisvan_from_60",
      "sisvan_inclusive_low_weight_cutoff",
      "sisvan_has_three_bands"
    ]
    unverifiedScope := #[
      "BMI classification and decimal display use the exact weight-to-height-squared ratio. For BSA the formulas and displayed fields are verified. No global error bound for the binary64 square root or powers is proved.",
      "The estimates are not validated for pregnancy, major hydration changes or atypical composition. BSA formula selection is left to the applicable protocol."] }

def evaluate (input : Value) : Value :=
  match (parseInput input).bind calculate with
  | some result => okEnvelope calculatorId clinicalVersion verification result.toJson
  | none =>
    let underAge := ((input.getNum? "ageYears").filter (fun number => number.toFloat.isFinite)).any fun number =>
      (ExactRat.ofJsonNum number).lt (ExactRat.ofNat 20)
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      (if underAge then
        "Para menores de 20 anos, use IMC por idade e sexo em curvas pediátricas/adolescentes; não aplicar esta classificação adulta."
      else "Informe idade adulta, altura e peso plausíveis.")

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html"
        url := "https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html"
        version := "CDC Adult BMI Categories, 2024-03-19" },
      { id := "reference-2"
        citation := "https://tabnet.datasus.gov.br/cgi/SISVAN/CNV/notas_sisvan.html"
        url := "https://tabnet.datasus.gov.br/cgi/SISVAN/CNV/notas_sisvan.html"
        version := "Notas Técnicas SISVAN/DATASUS, Estado nutricional de adultos (20–<60 anos) e idosos (≥60 anos; Lipschitz 1994)" },
      { id := "reference-3"
        citation := "Mosteller RD. Simplified calculation of body-surface area. N Engl J Med. 1987;317:1098. DOI: 10.1056/NEJM198710223171717."
        url := "https://ptacts.uspto.gov/ptacts/public-informations/petitions/1549469/download-documents?artifactId=oBR3onjyLk34xOE6wzcf0cvQ9Rl6jCx8aiWdUx2asiIKshSr6nURZbY"
        version := "Mosteller, N Engl J Med. 1987;317:1098, fac-símile da carta original" },
      { id := "reference-4"
        citation := "Du Bois D, Du Bois EF. Clinical calorimetry, tenth paper. Arch Intern Med. 1916;17:863–871. DOI: 10.1001/archinte.1916.00080130010002."
        url := "https://zenodo.org/records/1423319/files/article.pdf?download=1"
        version := "Du Bois e Du Bois, Arch Intern Med. 1916;17:863–871, fac-símile do periódico" }
    ]
    claims := #[
      { id := "classification-1"
        kind := .classification
        statement := "Na referência adulta padrão (20–59 anos), IMC é peso em kg dividido pela altura em m ao quadrado; categorias: <18,5, 18,5–<25, 25–<30 e ≥30 kg/m²."
        sources := #[{ sourceId := "reference-1", locator := "BMI categories for adults 20 and older, fórmula e tabela de quatro categorias" }, { sourceId := "reference-2", locator := "§4 Estado nutricional de adultos (20 anos ou mais e menores de 60 anos): fórmula Peso (Kg)/Altura (m)² e pontos de corte 18,5; 25,0 e 30,0" }]
        declarations := #["MedCalc.Calculators.AdultBodySize.bmiTerms", "MedCalc.Calculators.AdultBodySize.bodyMassIndex", "MedCalc.Calculators.AdultBodySize.calculate", "MedCalc.Calculators.AdultBodySize.classify"]
        theorems := #["MedCalc.Calculators.AdultBodySize.bmi_times_squared_height_is_scaled_weight", "MedCalc.Calculators.AdultBodySize.calculated_bmi_and_areas", "MedCalc.Calculators.AdultBodySize.adult_who_underweight_cutoff"]
        support := .sourceVerified
        notes := "O CDC explicita a fórmula e as quatro faixas para adultos de 20 anos ou mais. O SISVAN/DATASUS delimita o ramo de 20 a <60 anos, também na Norma Técnica SISVAN/MS 2011, Quadro 16, p. 22: fórmula IMC = Peso(kg)/Altura(m)², recorte adulto de 20 a <60 anos e faixas <18,5; ≥18,5 e <25,0; ≥25,0 e <30,0; ≥30,0." },
      { id := "classification-2"
        kind := .classification
        statement := "A partir de 60 anos o módulo seleciona SISVAN: IMC ≤22 baixo peso, >22 e <27 adequado, ≥27 sobrepeso; não cria faixa de obesidade para idosos."
        sources := #[{ sourceId := "reference-2", locator := "§4 Estado nutricional de idosos (idade igual ou superior a 60 anos; referência Lipschitz, 1994): pontos de corte 22,0 e 27,0" }]
        declarations := #["MedCalc.Calculators.AdultBodySize.olderReference", "MedCalc.Calculators.AdultBodySize.classify"]
        theorems := #["MedCalc.Calculators.AdultBodySize.sisvan_from_60", "MedCalc.Calculators.AdultBodySize.sisvan_includes_exactly_22_in_low_weight", "MedCalc.Calculators.AdultBodySize.sisvan_has_no_obesity_band"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 nas Notas Técnicas do SISVAN/DATASUS (e corroborado no Quadro 18, p. 23 da Norma Técnica SISVAN/MS 2011): para pessoas com 60 anos ou mais, IMC ≤22,0 classifica baixo peso, >22,0 e <27,0 peso adequado (eutrófico) e ≥27,0 sobrepeso." },
      { id := "formula-1"
        kind := .formula
        statement := "Mosteller: SC (m²) = √(altura_cm × peso_kg / 3600). Du Bois: SC (m²) = 0,007184 × altura_cm^0,725 × peso_kg^0,425."
        sources := #[{ sourceId := "reference-3", locator := "Mosteller, p. 1098, equação métrica após “or, in metric”; exemplo publicado com 73 polegadas e 175 libras" }, { sourceId := "reference-4", locator := "Du Bois e Du Bois, pp. 869–871, Height-Weight Formula e Summary and Conclusions, área em cm², altura em cm, peso em kg e C = 71,84" }]
        declarations := #["MedCalc.Calculators.AdultBodySize.surfaceAreas", "MedCalc.Calculators.AdultBodySize.calculate"]
        theorems := #["MedCalc.Calculators.AdultBodySize.surface_areas_use_published_equations", "MedCalc.Calculators.AdultBodySize.calculated_bmi_and_areas"]
        support := .sourceVerified
        notes := "Os fac-símiles originais foram lidos. Em Du Bois a conversão de cm² para m² divide a constante por 10.000. Mosteller coloca o produto e o divisor dentro da raiz. As provas vinculam as fórmulas aos campos exibidos. Não se afirma um limite global de erro para raiz e potência em binary64." }
    ]
    publicDocs := #[
      { method := "IMC adulto mais duas estimativas de superfície corporal: Mosteller e Du Bois; a referência de classificação do IMC muda aos 60 anos."
        population := "Adultos ≥20 anos. De 20–59 usa referência adulta OMS; ≥60 usa SISVAN/Lipschitz. Menores de 20 são rejeitados e devem usar IMC por idade/sexo."
        variant := "IMC OMS/SISVAN com recorte ≥20; aos ≥60 muda para SISVAN/Lipschitz. BSA simultânea Mosteller e Du Bois."
        calculation := "IMC = kg/m²; BSA Mosteller = √[(altura cm×peso kg)/3600]; BSA Du Bois = 0,007184×altura_cm^0,725×peso_kg^0,425. A classificação compara os valores decimais exatos contra os pontos de corte."
        thresholds := "20–59: <18,5 baixo peso; 18,5–<25 usual; 25–<30 sobrepeso; ≥30 obesidade. ≥60: ≤22 baixo peso; >22–<27 adequado; ≥27 sobrepeso."
        interpretation := "IMC é triagem antropométrica, não composição corporal. Superfície corporal é estimativa matemática; uso para dose/índices deve seguir a fórmula exigida pelo protocolo ou bula."
        limitations := "Gestação, edema/ascite, amputações, sarcopenia e extremos de musculatura/composição podem invalidar interpretação. Mosteller e Du Bois podem divergir nos extremos; guardrails da UI não são validação clínica."
        inputs := #[
          { label := "Idade", unit := "anos inteiros" },
          { label := "Altura", unit := "cm" },
          { label := "Peso", unit := "kg" }
        ]
        sources := #[
          { id := "whoBmi"
            reference := .publicContext "World Health Organization. Obesity and overweight / NLIS adult BMI criteria." (some "https://apps.who.int/nutrition/landscape/help.aspx?helpid=420")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Guia NLIS/OMS (helpid=420) e ficha OMS conferidas: IMC = peso(kg)/altura(m)² e cortes adultos <18,5 baixo peso, 18,5–24,9 normal, ≥25,0 sobrepeso e ≥30,0 obesidade." },
          { id := "sisvanBmi"
            reference := .evidence "reference-2" (some "Ministério da Saúde / DATASUS. Notas Técnicas do SISVAN e Norma Técnica SISVAN 2011 (Quadros 16 e 18).") none
            role := "context"
            supports := #["population", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Notas Técnicas do SISVAN/DATASUS (§4 Adultos e Idosos) e Norma Técnica SISVAN 2011 (pp. 22–23, Quadros 16 e 18) conferidas: adultos de 20 a <60 anos usam cortes 18,5/25,0/30,0; idosos ≥60 anos (Lipschitz 1994) usam ≤22,0 baixo peso, >22,0 e <27,0 adequado (eutrófico) e ≥27,0 sobrepeso." },
          { id := "mosteller1987"
            reference := .evidence "reference-3" (some "Mosteller RD. Simplified calculation of body-surface area. N Engl J Med. 1987;317:1098. PMID: 3657876.") none
            role := "definition"
            supports := #["calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Carta original, p. 1098. A equação métrica divide altura em cm × peso em kg por 3600 antes de extrair a raiz quadrada. O exemplo publicado retorna 2,02 m²." },
          { id := "duBois1916"
            reference := .evidence "reference-4" (some "Du Bois D, Du Bois EF. A formula to estimate the approximate surface area if height and weight be known. Arch Intern Med. 1916;17:863–871.") none
            role := "definition"
            supports := #["calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Fac-símile original, pp. 869–871. A constante 71,84 dá cm². Em m² a constante é 0,007184, com peso elevado a 0,425 e altura a 0,725." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Fórmula do IMC e pontos de corte adultos (20–59 anos) e geriátricos (≥60 anos, Lipschitz/SISVAN) conferidos nas Notas Técnicas do SISVAN/DATASUS e na Norma Técnica SISVAN 2011; as equações e unidades de Mosteller e Du Bois foram conferidas nos dois artigos originais." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "IMC e Superfície Corporal"
    category := "endocrine-metabolic-nutrition"
    description := "IMC por faixa etária adulta e superfície corporal por Mosteller e Du Bois."
    clinicalVersion
    verification
    references := #[
      "https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html",
      "https://tabnet.datasus.gov.br/cgi/SISVAN/CNV/notas_sisvan.html",
      "Mosteller RD. Simplified calculation of body-surface area. N Engl J Med. 1987;317:1098. DOI: 10.1056/NEJM198710223171717.",
      "Du Bois D, Du Bois EF. Clinical calorimetry, tenth paper. Arch Intern Med. 1916;17:863–871. DOI: 10.1001/archinte.1916.00080130010002."
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true), ("heightCm", heightRange.schema), ("weightKg", weightRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("bmi", Schema.number), ("bmiCategory", Schema.stringEnum #["underweight", "normal", "overweight", "obesity"]),
      ("bmiReference", Schema.stringEnum #["who-adult", "sisvan-older-adult"]),
      ("bsaMostellerM2", Schema.number), ("bsaDuBoisM2", Schema.number)]
    evaluate }

end MedCalc.Calculators.AdultBodySize
