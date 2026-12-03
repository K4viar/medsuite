module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Sic

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "sic-sepsis-induced-coagulopathy"
def clinicalVersion : String := "1.2.0"

structure Input where
  plateletCount10e9L : JsonNum
  inr : JsonNum
  sofaScore : Nat

def plateletRange : NumberRange := NumberRange.fromNats 0 2000
def inrRange : NumberRange := ⟨JsonNum.ofScaled 5 1, JsonNum.ofNat 20⟩
def sofaRange : NumberRange := NumberRange.fromNats 0 16

def parseInput (json : Value) : Option Input := do
  return {
    plateletCount10e9L := ← plateletRange.read json "plateletCount10e9L"
    inr := ← inrRange.read json "inr"
    sofaScore := Int.toNat (← (← sofaRange.read json "sofaScore").toInt?) }

def inrLower : ExactRat := ExactRat.ofJsonNum (JsonNum.ofScaled 12 1)
def inrUpper : ExactRat := ExactRat.ofJsonNum (JsonNum.ofScaled 14 1)

def plateletPoints (platelets : ExactRat) : Nat :=
  if platelets.lt (ExactRat.ofNat 100) then 2
  else if platelets.lt (ExactRat.ofNat 150) then 1
  else 0

def inrPoints (inr : ExactRat) : Nat :=
  if inr.gt inrUpper then 2
  else if inr.gt inrLower then 1
  else 0

def sofaPoints (subtotal : Nat) : Nat := min subtotal 2

def isSic (coagulation sofa : Nat) : Bool := 4 ≤ coagulation + sofa ∧ 2 < coagulation

def calculate (input : Input) : SimpleClinicalResult :=
  let platelets := plateletPoints (ExactRat.ofJsonNum input.plateletCount10e9L)
  let inr := inrPoints (ExactRat.ofJsonNum input.inr)
  let sofa := sofaPoints input.sofaScore
  let coagulation := platelets + inr
  let scoreValue := JsonNum.ofNat (coagulation + sofa)
  let positive := isSic coagulation sofa
  { title := "SIC"
    value := .num scoreValue
    unit := some "pontos"
    tone := if positive then .danger else .info
    metrics := some #[
      { label := "Coagulação", value := .num (JsonNum.ofNat coagulation) },
      { label := "Classificação", value := .str (if positive then "compatível com SIC" else "abaixo do critério SIC") }
    ]
    breakdown := some #[
      { label := "Plaquetas", value := .str s!"{FloatDecimal.formatInputNumber input.plateletCount10e9L} x10^9/L",
        points := some (JsonNum.ofNat platelets) },
      { label := "PT-INR", value := .num input.inr, points := some (JsonNum.ofNat inr) },
      { label := "SOFA 4 itens", value := .num (JsonNum.ofNat input.sofaScore), points := some (JsonNum.ofNat sofa) }
    ]
    interpretation :=
      { severity := if positive then .high else .none
        summary := if positive then "SIC presente pelo escore: prossiga para a avaliação de DIC manifesta pelo escore ISTH."
          else "Critério de SIC não atingido nesta avaliação."
        recommendationLevel := if positive then .recommend else .consider
        recommendations := if positive then #[
          "Avalie DIC manifesta pelo escore ISTH com plaquetas, marcador relacionado à fibrina (D-dímero ou FDP), prolongamento do PT e fibrinogênio.",
          "Repita a avaliação diariamente enquanto persistirem sepse e risco de progressão da coagulopatia.",
          "Correlacione com tendência laboratorial, sangramento, trombose e protocolo institucional."
        ] else #[
          "O resultado negativo não exclui coagulopatia subsequente; repita a avaliação clínica e laboratorial enquanto persistirem sepse e suspeita de progressão."
        ]
        warnings := #[
          { level := .caution
            message := "Use este critério apenas em adultos com sepse. A coorte original excluiu menores de 18 anos e não valida o escore para uso pediátrico." },
          { level := .caution
            message := "O SOFA informado deve somar apenas os componentes respiratório, cardiovascular, hepático e renal; não inclua coagulação nem neurologia." },
          { level := .caution
            message := "Cirrose ou disfunção hepática grave, trombocitopenia induzida por heparina e microangiopatia trombótica podem simular SIC; investigue causas alternativas ou concomitantes." },
          { level := .caution
            message := "O escore SIC identifica coagulopatia precoce e não estabelece, isoladamente, indicação de anticoagulante específico. Diretrizes japonesas admitem terapias dirigidas à DIC, enquanto a eficácia dessa estratégia permanece não estabelecida internacionalmente." }
        ] }
    extraFields := #[("score", .num scoreValue), ("coagulationSubscore", Value.ofNat coagulation),
      ("isSic", .bool positive)] }

theorem platelet_bands (platelets : ExactRat) :
    (plateletPoints platelets = 2 ↔ platelets.ltProp (ExactRat.ofNat 100)) ∧
    (plateletPoints platelets = 1 ↔ ¬ platelets.ltProp (ExactRat.ofNat 100) ∧
      platelets.ltProp (ExactRat.ofNat 150)) := by
  by_cases below100 : platelets.ltProp (ExactRat.ofNat 100) <;>
    by_cases below150 : platelets.ltProp (ExactRat.ofNat 150) <;>
    simp [plateletPoints, ExactRat.lt_iff_ltProp, below100, below150]

theorem inr_bands (inr : ExactRat) :
    (inrPoints inr = 2 ↔ inrUpper.ltProp inr) ∧
    (inrPoints inr = 1 ↔ ¬ inrUpper.ltProp inr ∧ inrLower.ltProp inr) := by
  by_cases aboveUpper : inrUpper.ltProp inr <;> by_cases aboveLower : inrLower.ltProp inr <;>
    simp [inrPoints, ExactRat.gt_iff_ltProp, aboveUpper, aboveLower]

theorem sofa_caps_at_two (subtotal : Nat) (h : 2 ≤ subtotal) : sofaPoints subtotal = 2 := by
  exact Nat.min_eq_right h

theorem score_bounds (input : Input) :
    let coagulation := plateletPoints (ExactRat.ofJsonNum input.plateletCount10e9L) +
      inrPoints (ExactRat.ofJsonNum input.inr)
    coagulation ≤ 4 ∧ coagulation + sofaPoints input.sofaScore ≤ 6 := by
  have platelets : plateletPoints (ExactRat.ofJsonNum input.plateletCount10e9L) ≤ 2 := by
    unfold plateletPoints
    split <;> (try split) <;> decide
  have inr : inrPoints (ExactRat.ofJsonNum input.inr) ≤ 2 := by
    unfold inrPoints
    split <;> (try split) <;> decide
  have organDysfunction : sofaPoints input.sofaScore ≤ 2 := Nat.min_le_right _ _
  dsimp only
  omega

theorem sic_requires_independent_coagulation_and_total (coagulation sofa : Nat) :
    isSic coagulation sofa = true ↔ 3 ≤ coagulation ∧ 4 ≤ coagulation + sofa := by
  unfold isSic
  rw [decide_eq_true_iff]
  omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["strict_platelet_and_inr_boundaries", "sofa_subscore_clamps_at_two",
      "coagulation_at_most_four_and_total_at_most_six", "sic_requires_coagulation_at_least_three_and_total_at_least_four"]
    unverifiedScope := #[
      "Adult sepsis and the four-domain classic SOFA subtotal must be established independently by the clinician.",
      "Uses coagulation-only subtotal >2 per the 2017 original Table 3 and 2025 ISTH SSC Table 1.",
      "This is SIC screening only. It does not calculate the separate 2025 overt-DIC score, adjudicate competing causes or determine anticoagulant treatment."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe plaquetas, INR e SOFA para calcular SIC."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Iba T, et al. BMJ Open. 2017;7:e017046. DOI: 10.1136/bmjopen-2017-017046. Tabela 3."
        url := "https://doi.org/10.1136/bmjopen-2017-017046"
        version := "2017" },
      { id := "ref-2"
        citation := "ISTH SSC. Updated definition and scoring of disseminated intravascular coagulation in 2025. J Thromb Haemost. 2025. Tabela 1."
        url := "https://pure.amsterdamumc.nl/ws/files/149072767/Updated-definition-and-scoring-of-disseminated-intravascular-coagulation-in-2025.pdf"
        version := "2025" }
    ]
    claims := #[
      { id := "three-components"
        kind := .formula
        statement := "SIC pontua plaquetas, INR e SOFA de quatro sistemas: respiratório, cardiovascular, hepático e renal. Cada componente contribui com 0–2 pontos."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 3, critérios SIC e nota dos quatro componentes de SOFA" }, { sourceId := "ref-2", locator := "Tabela 1, coluna SIC e nota de rodapé, p. 2358" }]
        declarations := #["MedCalc.Calculators.Sic.plateletPoints", "MedCalc.Calculators.Sic.inrPoints", "MedCalc.Calculators.Sic.sofaPoints", "MedCalc.Calculators.Sic.calculate"]
        theorems := #["MedCalc.Calculators.Sic.platelet_bands", "MedCalc.Calculators.Sic.inr_bands", "MedCalc.Calculators.Sic.sofa_caps_at_two", "MedCalc.Calculators.Sic.score_bounds"]
        support := .sourceVerified
        notes := "A grade de 2017 coincide com a coluna SIC publicada em 2025. Plaquetas abaixo de 100 e INR acima de 1,4 recebem 2; as fronteiras de 100, 150, 1,2 e 1,4 foram comparadas com as desigualdades impressas." },
      { id := "sic-positive"
        kind := .classification
        statement := "SIC requer simultaneamente total ≥4 e soma dos componentes de coagulação >2; a soma global sozinha é insuficiente."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 3, parágrafo de definição de SIC" }, { sourceId := "ref-2", locator := "Tabela 1, coluna SIC e nota de rodapé, p. 2358" }]
        declarations := #["MedCalc.Calculators.Sic.isSic"]
        theorems := #["MedCalc.Calculators.Sic.sic_requires_independent_coagulation_and_total"]
        support := .sourceVerified
        notes := "A nota exige que plaquetas + INR exceda 2, além do total de ao menos 4. Um total de 4 com subtotal de coagulação 2 fica fora do critério." },
      { id := "sepsis-domain"
        kind := .domain
        statement := "A proposta se aplica ao contexto de sepse adulta; não é equivalente ao escore de CID manifesta nem prescreve anticoagulação."
        sources := #[{ sourceId := "ref-1", locator := "Métodos, Study population, e discussão das limitações" }, { sourceId := "ref-2", locator := "Tabela 1, coluna SIC e nota de rodapé, p. 2358" }]
        declarations := #["MedCalc.Calculators.Sic.parseInput", "MedCalc.Calculators.Sic.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "A derivação ocorreu em adultos com sepse. A atualização ISTH distingue SIC e CID manifesta, com componentes e totais próprios. A pontuação isolada não determina tratamento." }
    ]
    publicDocs := #[
      { method := "Triagem de coagulopatia da sepse com plaquetas, INR e SOFA de quatro sistemas."
        population := "Adultos com sepse; não implementa adaptação pediátrica."
        variant := "Critério adulto Iba/ISTH 2017, triagem em duas etapas; não é o escore ISTH de DIC manifesta."
        calculation := "Plaquetas ≥150=0, 100–<150=1, <100=2; INR ≤1,2=0, >1,2–1,4=1, >1,4=2; SOFA 0/1/≥2 dá 0/1/2."
        thresholds := "SIC: total ≥4 E soma plaquetas+INR >2. Máximo 6."
        interpretation := "Compatibilidade com SIC leva à avaliação de DIC manifesta e evolução laboratorial; resultado negativo não exclui progressão."
        limitations := "Não incluir coagulação/neurologia no SOFA informado. Cirrose, HIT e microangiopatia podem confundir. Não é gatilho isolado de anticoagulante."
        inputs := #[
          { label := "Plaquetas", unit := "10⁹/L" },
          { label := "PT-INR", unit := "razão" },
          { label := "SOFA respiratório+cardiovascular+hepático+renal", unit := "0–16" }
        ]
        sources := #[
          { id := "isth-2025"
            reference := .evidence "ref-2" (some "Iba et al., ISTH SSC. Updated definition and scoring of disseminated intravascular coagulation in 2025. J Thromb Haemost. 2025.") none
            role := "definition"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A Tabela 1, p. 2358, distingue CID manifesta e SIC. Os cortes, os quatro componentes de SOFA e os dois requisitos de positividade foram comparados com o núcleo." },
          { id := "sic2017"
            reference := .evidence "ref-1" (some "Iba T, et al. New criteria for sepsis-induced coagulopathy. BMJ Open. 2017;7:e017046. DOI: 10.1136/bmjopen-2017-017046.") (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC5623518/")
            role := "definition"
            supports := #["method", "population", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 3 e nota de definição conferidas, incluindo a soma de plaquetas e INR estritamente maior que dois." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os três componentes e a dupla condição de positividade coincidem nas tabelas de 2017 e 2025." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 6).schema true
  { id := calculatorId
    name := "Escore SIC"
    category := "critical-care-sepsis"
    description := "Triagem de coagulopatia induzida por sepse em adultos por plaquetas, PT-INR e SOFA de 4 sistemas"
    clinicalVersion := clinicalVersion
    references := #[
      "Iba T, et al. BMJ Open. 2017;7:e017046. DOI: 10.1136/bmjopen-2017-017046. Tabela 3.",
      "ISTH SSC. Updated definition and scoring of disseminated intravascular coagulation in 2025. J Thromb Haemost. 2025. Tabela 1."
    ]
    verification := verification
    inputSchemaJson := Schema.object #[("plateletCount10e9L", plateletRange.schema), ("inr", inrRange.schema),
      ("sofaScore", sofaRange.schema true)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("coagulationSubscore", (NumberRange.fromNats 0 4).schema true),
      ("isSic", Schema.boolean)] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Sic
