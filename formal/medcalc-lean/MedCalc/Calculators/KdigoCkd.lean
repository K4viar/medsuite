module

public import MedCalc.Calculators.CkdEpi

public section

namespace MedCalc.Calculators.KdigoCkd

open MedCalc.Json MedCalc.Math MedCalc.Types MedCalc.FloatDecimal
open MedCalc.Calculators

def calculatorId := "kdigo-ckd"
def clinicalVersion := "1.2.0"

inductive Albuminuria where
  | a1 | a2 | a3
  deriving DecidableEq

inductive Risk where
  | low | moderate | high | veryHigh
  deriving DecidableEq

def gfrCategory (gfr : ExactRat) : CkdEpi.Category :=
  if gfr.ge (.ofNat 90) then .g1
  else if gfr.ge (.ofNat 60) then .g2
  else if gfr.ge (.ofNat 45) then .g3a
  else if gfr.ge (.ofNat 30) then .g3b
  else if gfr.ge (.ofNat 15) then .g4 else .g5

def albuminuria (acr : ExactRat) : Albuminuria :=
  if acr.lt (.ofNat 30) then .a1
  else if acr.le (.ofNat 300) then .a2 else .a3

def risk : CkdEpi.Category → Albuminuria → Risk
  | .g1, .a1 | .g2, .a1 => .low
  | .g1, .a2 | .g2, .a2 | .g3a, .a1 => .moderate
  | .g1, .a3 | .g2, .a3 | .g3a, .a2 | .g3b, .a1 => .high
  | _, _ => .veryHigh

theorem all_18_prognosis_cells :
    [risk .g1 .a1, risk .g1 .a2, risk .g1 .a3] = [.low, .moderate, .high] ∧
    [risk .g2 .a1, risk .g2 .a2, risk .g2 .a3] = [.low, .moderate, .high] ∧
    [risk .g3a .a1, risk .g3a .a2, risk .g3a .a3] = [.moderate, .high, .veryHigh] ∧
    [risk .g3b .a1, risk .g3b .a2, risk .g3b .a3] = [.high, .veryHigh, .veryHigh] ∧
    [risk .g4 .a1, risk .g4 .a2, risk .g4 .a3] = [.veryHigh, .veryHigh, .veryHigh] ∧
    [risk .g5 .a1, risk .g5 .a2, risk .g5 .a3] = [.veryHigh, .veryHigh, .veryHigh] := by decide

theorem albuminuria_a2_inclusive (acr : ExactRat) :
    albuminuria acr = .a2 ↔ (ExactRat.ofNat 30).leProp acr ∧ acr.leProp (.ofNat 300) := by
  unfold albuminuria
  by_cases lower : acr.lt (.ofNat 30) = true <;>
    by_cases upper : acr.le (.ofNat 300) = true <;>
    simp [lower, upper, ← ExactRat.le_iff_leProp] <;>
    simp [ExactRat.lt, ExactRat.le] at * <;> omega

def monitoring : CkdEpi.Category → Albuminuria → Nat
  | .g1, .a1 | .g1, .a2 | .g2, .a1 | .g2, .a2 | .g3a, .a1 => 1
  | .g3a, .a2 | .g3b, .a1 => 2
  | .g1, .a3 | .g2, .a3 | .g3a, .a3 | .g3b, .a2 | .g3b, .a3 | .g4, .a1 | .g4, .a2 => 3
  | _, _ => 4

private def Albuminuria.key : Albuminuria → String
  | .a1 => "A1" | .a2 => "A2" | .a3 => "A3"

def scoreBands : Array ScoreBand := #[
  ⟨"low", "Baixo", 0, 0, .success, none⟩,
  ⟨"moderate", "Moderadamente aumentado", 1, 1, .info, none⟩,
  ⟨"high", "Alto", 2, 2, .warning, none⟩,
  ⟨"very-high", "Muito alto", 3, 3, .danger, none⟩
]

private def Risk.band : Risk → ScoreBand
  | .low => scoreBands[0] | .moderate => scoreBands[1] | .high => scoreBands[2] | .veryHigh => scoreBands[3]

structure GfrReading where
  category : CkdEpi.Category
  displayed : JsonNum

structure Input where
  gfr : Option GfrReading
  acr : Option ExactRat
  age : Option Nat
  chronicity : Option Bool
  otherMarkers : Option Bool
  cause : Option String

def parseInput (json : Value) : Option Input := do
  let .obj _ := json | none
  let entered ← json.readOptional "indexedEgfr" fun v k => do
    let n ← v.getNum? k
    if (ExactRat.ofJsonNum n).num < 0 then none else some n
  let acr ← json.readOptional "acrMgG" readNonnegative
  let age ← json.readOptional "ageYears" Value.getNat?
  let chronicity ← json.readOptional "persistentAtLeastThreeMonths" Value.getBool?
  let otherMarkers ← json.readOptional "otherKidneyDamage" Value.getBool?
  let cause ← json.readOptional "cause" fun v k => do
    let text ← v.getStr? k
    let clean := text.trimAscii.toString
    if clean.isEmpty then none else some clean
  let estimated ← json.readOptional "ckdEpi" fun v k => (v.getField? k).bind CkdEpi.parseInput
  if estimated.isSome && (entered.isSome || age.isSome) then none
  else
    let direct := entered.map fun n => GfrReading.mk (gfrCategory (.ofJsonNum n)) n
    let derived := estimated.map fun profile =>
      let raw := CkdEpi.rawEgfr profile
      GfrReading.mk (CkdEpi.classify raw) (toJsonNum (roundFloatTo raw 1))
    return ⟨direct <|> derived, acr, age <|> estimated.map (·.ageYears), chronicity, otherMarkers, cause⟩

def laboratoryEvidence (g : Option CkdEpi.Category) (a : Option Albuminuria)
    (other : Option Bool) : Option Bool :=
  let reduced := g.map (fun grade => !(grade == .g1 || grade == .g2))
  let elevated := a.map (· != .a1)
  if reduced == some true || elevated == some true || other == some true then some true
  else if reduced == some false && elevated == some false && other == some false then some false
  else none

theorem g1_g2_a1_requires_other_marker (g : CkdEpi.Category) (h : g = .g1 ∨ g = .g2) :
    laboratoryEvidence (some g) (some .a1) (some false) = some false := by
  rcases h with rfl | rfl <;> rfl

def ckdStatus (lab chronicity : Option Bool) : String :=
  if lab == some false then "criteria-absent"
  else if lab.isNone then "criteria-incomplete"
  else if chronicity == some true then "criteria-met"
  else "chronicity-unconfirmed"

theorem positive_marker_requires_chronicity (lab chronicity : Option Bool) :
    ckdStatus lab chronicity = "criteria-met" ↔ lab = some true ∧ chronicity = some true := by
  cases lab with
  | none => simp [ckdStatus]
  | some l => cases l <;> cases chronicity <;> simp [ckdStatus]

def calculate (input : Input) : SimpleClinicalResult :=
  let underTwo := input.age.any (· < 2)
  let g := if underTwo then none else input.gfr.map (·.category)
  let a := input.acr.map albuminuria
  let combined := do risk (← g) <$> a
  let grade := combined.map Risk.band
  let status := if underTwo then "age-specific-reference" else
    ckdStatus (laboratoryEvidence g a input.otherMarkers) input.chronicity
  let gCode := g.map CkdEpi.Category.key
  let aCode := a.map Albuminuria.key
  let followUp : Option String := do
    if status != "criteria-met" then none else
      let visits := monitoring (← g) (← a)
      some (if visits == 4 then "4 ou mais vezes/ano" else s!"{visits} vez(es)/ano")
  let adult := input.age.any (· ≥ 18)
  let pediatric := input.age.any (· < 18)
  let lowPediatricGfr := pediatric && g.any (· != .g1)
  let hasAdultReferralGfr := adult && (g == some .g4 || g == some .g5)
  { title := "KDIGO 2024 · DRC"
    value := .str (if underTwo then "Referência etária necessária" else match gCode, aCode with
      | some g, some a => g ++ a
      | some g, none => g
      | none, some a => a
      | none, none => "Dados incompletos")
    tone := (grade.map (·.tone)).getD .info
    metrics := some (#[
      ⟨"Categoria G", .str (gCode.getD "Não avaliada"), none⟩,
      ⟨"Categoria A", .str (aCode.getD "Não avaliada"), none⟩,
      ⟨"Risco no mapa prognóstico", .str ((grade.map (·.label)).getD "Mapa incompleto"), none⟩,
      ⟨"Causa informada", .str (input.cause.getD "Indeterminada"), none⟩
    ] ++ (input.gfr.map fun reading => #[⟨"TFGe", .num reading.displayed, some CkdEpi.egfrUnit⟩]).getD #[] ++
      (followUp.map fun interval => #[⟨"Monitoramento orientativo", .str interval, none⟩]).getD #[])
    interpretation := {
      severity := match combined with
        | some .veryHigh => .high
        | some .high => .moderate
        | some .moderate => .low
        | _ => .none
      summary := match status with
        | "age-specific-reference" => "Em menores de dois anos, interprete a TFGe com referência etária."
        | "criteria-met" => "Há marcador de lesão renal ou TFGe reduzida com cronicidade estabelecida."
        | "criteria-absent" => "G1 ou G2 com A1 e sem outro marcador de lesão renal não preenche os critérios de DRC."
        | "chronicity-unconfirmed" => "Há alteração renal. A confirmação de DRC exige evidência de duração de pelo menos três meses."
        | _ => "Complete a avaliação laboratorial e os marcadores de lesão renal."
      recommendationLevel := .consider
      recommendations :=
        (if hasAdultReferralGfr then #["TFGe <30 mL/min/1,73 m² é um critério de encaminhamento à nefrologia em adultos com DRC. Avalie a urgência de causas agudas."]
          else #[]) ++
        (if pediatric then #["Em crianças e adolescentes, encaminhe à nefrologia se houver queda sustentada da TFGe."] else #[]) ++
        (if status == "criteria-met" then #["Ajuste o monitoramento à evolução, aos tratamentos e às comorbidades. Para encaminhamento, avalie também causa, tendência da TFGe, albuminúria, hematúria e risco de falência renal quando aplicável."] else #[])
      warnings := (if input.age.isNone then #[⟨.info, "Informe a idade para aplicar a orientação etária de TFGe e encaminhamento."⟩] else #[]) ++
        (if lowPediatricGfr then #[⟨.caution, "Em crianças e adolescentes com mais de dois anos, TFGe pela creatinina <90 mL/min/1,73 m² pode ser sinalizada como baixa."⟩] else #[]) ++
        (if input.acr.any (fun n => n.le (.ofNat 300) && n.ge (.ofNat 300)) then
          #[⟨.info, "RAC de 300 mg/g pertence a A2 pela Tabela 3 e pelo mapa prognóstico. A legenda da Figura 13 usa ≥300 em A3."⟩] else #[]) }
    extraFields := #[
      ("gfrCategory", (gCode.map Value.str).getD .null),
      ("albuminuriaCategory", (aCode.map Value.str).getD .null),
      ("risk", (grade.map fun band => Value.str band.key).getD .null),
      ("ckdStatus", .str status)
    ] }

def references : Array EvidenceSource := #[
  ⟨"kdigo", "KDIGO 2024 Clinical Practice Guideline for the Evaluation and Management of CKD. Kidney Int. 2024;105(Suppl 4S):S117–S314.", "https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf", "2024", none⟩,
  ⟨"pcdt", "Ministério da Saúde. PCDT de Estratégias para Atenuar a Progressão da Doença Renal Crônica. Portaria Conjunta SAES/SECTICS nº 11/2024.", "https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-estrategias-para-atenuar-a-progressao-da-doenca-renal-cronica", "2024", none⟩
]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "prognosis", kind := .classification
        statement := "A TFG e a RAC definem as categorias G e A e as 18 células do mapa prognóstico. A2 inclui RAC de exatamente 300 mg/g."
        sources := #[⟨"kdigo", "Tabelas 2–3 e mapa Prognosis of CKD by GFR and albuminuria categories"⟩]
        declarations := #["MedCalc.Calculators.KdigoCkd.gfrCategory", "MedCalc.Calculators.KdigoCkd.albuminuria", "MedCalc.Calculators.KdigoCkd.risk"]
        theorems := #["MedCalc.Calculators.KdigoCkd.all_18_prognosis_cells", "MedCalc.Calculators.KdigoCkd.albuminuria_a2_inclusive"]
        support := .sourceVerified
        notes := "Os intervalos, as 18 células e o limite inclusivo de A2 seguem o mapa prognóstico e a Tabela 3." },
      { id := "diagnosis", kind := .classification
        statement := "A DRC exige persistência por pelo menos três meses. G1/G2 e A1 exigem outro marcador; menores de dois anos exigem referência etária."
        sources := #[⟨"kdigo", "Tabelas 1–2, Figura 1 e PP 1.1.3.1"⟩]
        declarations := #["MedCalc.Calculators.KdigoCkd.laboratoryEvidence", "MedCalc.Calculators.KdigoCkd.ckdStatus", "MedCalc.Calculators.KdigoCkd.calculate"]
        theorems := #["MedCalc.Calculators.KdigoCkd.g1_g2_a1_requires_other_marker", "MedCalc.Calculators.KdigoCkd.positive_marker_requires_chronicity"]
        support := .sourceVerified
        notes := "A cronicidade requer evidência clínica, com medições anteriores, história, imagem, patologia ou repetição conforme o caso." },
      { id := "follow-up", kind := .recommendation
        statement := "A Figura 13 indica três avaliações por ano em G1A3 e G2A3. TFGe <30 é critério de encaminhamento em adultos com DRC. Na população pediátrica, TFGe pela creatinina <90 pode ser sinalizada como baixa após dois anos, e queda sustentada da TFGe indica encaminhamento."
        sources := #[⟨"kdigo", "Figura 13, Figura 48 e PP 1.2.3.5 e 5.1.2"⟩]
        declarations := #["MedCalc.Calculators.KdigoCkd.monitoring", "MedCalc.Calculators.KdigoCkd.calculate"]
        support := .sourceVerified
        notes := "A idade é informada em anos completos. Aos dois anos, a orientação de TFGe baixa é condicional à idade real ser superior a dois anos. O encaminhamento por queda sustentada da TFGe se aplica em toda a faixa pediátrica. A Figura 13 fornece frequências por categoria." },
      { id := "presentation", kind := .implementation
        statement := "Uma amostra isolada pode produzir categorias laboratoriais. A frequência segue a categoria do mapa também em 300 mg/g."
        sources := #[⟨"kdigo", "Tabela 3, mapa prognóstico e legenda da Figura 13"⟩]
        declarations := #["MedCalc.Calculators.KdigoCkd.calculate", "MedCalc.Calculators.KdigoCkd.parseInput"]
        support := .projectDecision
        notes := "A legenda da Figura 13 usa ≥300 para A3. A interface preserva A2 em 300, explicita a divergência e oferece TFGe informada ou CKD-EPI 2021 válida." }
    ]
    publicDocs := #[{
      toolId := some calculatorId
      claimIds := #["prognosis", "diagnosis", "follow-up", "presentation"]
      method := "Classificação da DRC por causa, categoria de TFG e categoria de albuminúria (CGA)."
      population := "Pessoas em avaliação de DRC. Antes dos dois anos, use referência etária de TFG."
      variant := "KDIGO 2024. A TFGe pode ser informada ou estimada pela CKD-EPI 2021 em população elegível."
      inputs := #[
        ⟨"TFGe indexada", "mL/min/1,73 m²", none⟩, ⟨"Relação albumina/creatinina urinária (RAC)", "mg/g", none⟩,
        ⟨"Idade", "anos completos", some "A idade de dois anos inclui crianças que já passaram do segundo aniversário. A orientação de TFGe baixa se aplica quando a idade real é superior a dois anos."⟩,
        ⟨"Persistência por três meses e outros marcadores", "sim/não", none⟩, ⟨"Causa", "descrição", some "Opcional; indeterminada se omitida."⟩]
      calculation := "Cruze a categoria G com a categoria A para obter uma das 18 células do mapa de risco."
      thresholds := "TFGe: G1 ≥90, G2 60 a <90, G3a 45 a <60, G3b 30 a <45, G4 15 a <30 e G5 <15. RAC: A1 <30, A2 30–300 inclusive e A3 >300."
      interpretation := "O risco é baixo, moderadamente aumentado, alto ou muito alto. DRC exige persistência da anormalidade. G1/G2 com A1 exige outro marcador de lesão."
      limitations := "Uma medida isolada não estabelece cronicidade. A Figura 13 orienta três avaliações anuais em G1A3 e G2A3. Em adultos com DRC, TFGe <30 é critério de encaminhamento. Em crianças e adolescentes com mais de dois anos, TFGe pela creatinina <90 pode ser sinalizada como baixa. Queda sustentada de TFGe em pacientes pediátricos indica encaminhamento. O PCDT brasileiro orienta o cuidado no SUS."
      sources := #[
        ⟨"kdigo", .evidence "kdigo" none none, "definition", #["method", "thresholds", "interpretation", "limitations"], "relevant-content-checked", "2026-11-22", "Tabelas 1–3, mapa prognóstico, Figuras 13 e 48 e PP 1.2.3.5 e 5.1.2."⟩,
        ⟨"pcdt", .evidence "pcdt" none none, "context", #["limitations"], "relevant-content-checked", "2026-11-22", "Publicação oficial do protocolo de DRC no SUS."⟩]
      correspondence := ⟨"matched", "O risco corresponde às 18 células do mapa prognóstico KDIGO 2024."⟩
      discrepancies := #[⟨"RAC de exatamente 300 mg/g", "A legenda da Figura 13 imprime ≥300 para A3, enquanto a Tabela 3 e o mapa usam >300.", #["kdigo"], "Limiar de apresentação", "Classificar 300 em A2 conforme Tabela 3 e mapa."⟩]
    }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["all-18-prognosis-cells", "inclusive-a2", "chronicity-required", "g1-g2-a1-requires-other-marker"],
    #["A ferramenta depende da cronicidade e dos marcadores informados pelo clínico."]⟩

def evaluateJson (json : Value) : Value :=
  let invalid reason := errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason
  match parseInput json with
  | none => invalid "Revise TFGe, RAC, idade e, se usada, a entrada da equação CKD-EPI."
  | some input =>
    let error := (json.getField? "ckdEpi").bind CkdEpi.parseInput |>.bind CkdEpi.scopeError
    match error with
    | some reason => invalid reason
    | none => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def descriptor : CalculatorDescriptor :=
  let nullableString choices := Value.obj #[("enum", .arr ((choices.map Value.str).push .null))]
  { id := calculatorId, name := "KDIGO 2024 · DRC", category := "renal-electrolytes-acid-base"
    description := "Classificação CGA e risco prognóstico pela TFGe e albuminúria."
    clinicalVersion := clinicalVersion, verification := verification
    references := references.map (·.citation)
    inputSchemaJson := Schema.object #[] #[
      ("indexedEgfr", Schema.nonnegative), ("acrMgG", Schema.nonnegative),
      ("ageYears", Schema.boundedNat 0 130),
      ("persistentAtLeastThreeMonths", Schema.boolean), ("otherKidneyDamage", Schema.boolean),
      ("cause", Schema.string), ("ckdEpi", Schema.object CkdEpi.inputFields)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("gfrCategory", nullableString #["G1", "G2", "G3a", "G3b", "G4", "G5"]),
      ("albuminuriaCategory", nullableString #["A1", "A2", "A3"]),
      ("risk", nullableString #["low", "moderate", "high", "very-high"]),
      ("ckdStatus", Schema.stringEnum #["criteria-met", "criteria-absent", "criteria-incomplete", "chronicity-unconfirmed", "age-specific-reference"])] Schema.string
    scoreBands := scoreBands
    evaluate := evaluateJson }

end MedCalc.Calculators.KdigoCkd
