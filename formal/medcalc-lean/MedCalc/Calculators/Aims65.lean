module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Aims65

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "aims65"
def clinicalVersion := "1.1.1"

private def albuminRange : NumberRange := ⟨JsonNum.ofScaled 5 1, JsonNum.ofNat 8⟩
private def inrRange : NumberRange := ⟨JsonNum.ofScaled 5 1, JsonNum.ofNat 20⟩
private def pressureRange := NumberRange.fromNats 40 300
private def ageRange := NumberRange.fromNats 18 120

structure Input where
  albuminGdl : JsonNum
  inr : JsonNum
  alteredMentalStatus : Bool
  systolicBp : JsonNum
  ageYears : Nat

structure Criteria where
  lowAlbumin : Bool
  elevatedInr : Bool
  alteredMentalStatus : Bool
  lowSystolicBp : Bool
  olderAge : Bool

def parseInput (json : Value) : Option Input := do
  let albuminGdl ← albuminRange.read json "albuminGdl"
  let inr ← inrRange.read json "inr"
  let alteredMentalStatus ← json.getBool? "alteredMentalStatus"
  let systolicBp ← pressureRange.read json "systolicBp"
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  return ⟨albuminGdl, inr, alteredMentalStatus, systolicBp, age.toNat⟩

def flags (input : Input) : Criteria :=
  { lowAlbumin := (ExactRat.ofJsonNum input.albuminGdl).lt (ExactRat.ofNat 3)
    elevatedInr := (ExactRat.ofJsonNum input.inr).gt (ExactRat.ofJsonNum (JsonNum.ofScaled 15 1))
    alteredMentalStatus := input.alteredMentalStatus
    lowSystolicBp := (ExactRat.ofJsonNum input.systolicBp).le (ExactRat.ofNat 90)
    olderAge := decide (input.ageYears > 65) }

def Criteria.score (criteria : Criteria) : Nat :=
  criteria.lowAlbumin.toNat + criteria.elevatedInr.toNat + criteria.alteredMentalStatus.toNat +
  criteria.lowSystolicBp.toNat + criteria.olderAge.toNat

def isElevated (score : Nat) : Bool :=
  decide (2 ≤ score)

private def row (label : String) (value : DisplayValue) (isPresent : Bool) : BreakdownItem :=
  { label, value, points := some (JsonNum.ofNat isPresent.toNat) }

def calculate (input : Input) : SimpleClinicalResult :=
  let criteria := flags input
  let score := criteria.score
  let elevated := isElevated score
  { title := "AIMS65"
    value := .num (JsonNum.ofNat score)
    unit := some "pontos"
    tone := if elevated then .danger else .info
    metrics := some #[{ label := "Leitura prognóstica"
                        value := .str (if elevated then "mortalidade aumentada (≥2)" else "menor carga de fatores (<2)") }]
    breakdown := some #[
      row "Albumina <3,0 g/dL" (.str s!"{input.albuminGdl.toString} g/dL") criteria.lowAlbumin,
      row "INR >1,5" (.num input.inr) criteria.elevatedInr,
      row "Estado mental alterado" (.str (if input.alteredMentalStatus then "sim" else "não")) criteria.alteredMentalStatus,
      row "PAS ≤90 mmHg" (.str s!"{input.systolicBp.toString} mmHg") criteria.lowSystolicBp,
      row "Idade >65 anos" (.str s!"{input.ageYears} anos") criteria.olderAge
    ]
    interpretation :=
      { severity := if elevated then .high else .low
        summary :=
          if elevated then s!"AIMS65 {score}/5: faixa associada a maior mortalidade em 30 dias na validação de Stanley et al."
          else s!"AIMS65 {score}/5: menor carga de fatores prognósticos; não identifica sozinho alta segura."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use o Glasgow-Blatchford para selecionar pacientes de muito baixo risco e integre ambos à avaliação hemodinâmica e endoscópica."
        ]
        warnings := #[
          { level := .info
            message := "O AIMS65 foi derivado para mortalidade intra-hospitalar, tempo de internação e custo; não para prever necessidade de intervenção." },
          { level := .caution
            message := "Consenso internacional recomenda não usar o AIMS65 para selecionar alta de pacientes de muito baixo risco; para essa finalidade, prefira o Glasgow-Blatchford." }
        ] }
    extraFields := #[("score", Value.ofNat score), ("hasElevatedMortalityRisk", .bool elevated)] }

theorem score_le_five (criteria : Criteria) : criteria.score ≤ 5 := by
  cases criteria with
  | mk a i m p y => cases a <;> cases i <;> cases m <;> cases p <;> cases y <;> decide

theorem source_cutoffs (input : Input) :
    ((flags input).lowAlbumin = true ↔ (ExactRat.ofJsonNum input.albuminGdl).ltProp (ExactRat.ofNat 3)) ∧
    ((flags input).elevatedInr = true ↔ (ExactRat.ofJsonNum (JsonNum.ofScaled 15 1)).ltProp (ExactRat.ofJsonNum input.inr)) ∧
    ((flags input).lowSystolicBp = true ↔ (ExactRat.ofJsonNum input.systolicBp).leProp (ExactRat.ofNat 90)) ∧
    ((flags input).olderAge = true ↔ 65 < input.ageYears) := by
  simp [flags, ExactRat.lt_iff_ltProp, ExactRat.gt_iff_ltProp, ExactRat.le_iff_leProp]

theorem elevated_iff (score : Nat) : isElevated score = true ↔ 2 ≤ score := by
  simp [isElevated]

theorem never_assigns_disposition (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_five", "saltzman_input_cutoffs", "app_prognostic_band_from_two",
      "no_disposition_from_score_alone"]
    unverifiedScope := #["Measurement of clinical variables, prognostic calibration, and clinical wording are outside these proofs."] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe albumina, INR, estado mental, PAS e idade para calcular."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Saltzman JR, et al. Gastrointest Endosc. 2011;74(6):1215-1224. DOI: 10.1016/j.gie.2011.06.024"
        url := "https://doi.org/10.1016/j.gie.2011.06.024"
        version := "2011" },
      { id := "reference-2"
        citation := "Barkun AN, et al. Ann Intern Med. 2019;171(11):805-822. DOI: 10.7326/M19-1795"
        url := "https://doi.org/10.7326/M19-1795"
        version := "2019" },
      { id := "stanley-2017"
        citation := "Stanley AJ, et al. BMJ. 2017;356:i6432. DOI: 10.1136/bmj.i6432"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC5217768/"
        version := "2017" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Um ponto por albumina <3 g/dL, INR >1,5, alteração mental, PAS ≤90 mmHg e idade >65 anos; soma 0–5."
        sources := #[{ sourceId := "reference-1", locator := "Saltzman 2011, resumo e Methods" }]
        declarations := #["MedCalc.Calculators.Aims65.flags", "MedCalc.Calculators.Aims65.Criteria.score"]
        theorems := #["MedCalc.Calculators.Aims65.score_le_five", "MedCalc.Calculators.Aims65.source_cutoffs"]
        support := .sourceVerified
        notes := "Resumo oficial e seção Simplified risk score and validation da cópia integral de Saltzman conferidos. Os cinco fatores recebem um ponto cada. O estudo definiu alteração mental por Glasgow <14 ou manifestação documentada pelo médico. O aplicativo recebe essa avaliação como resposta explícita." },
      { id := "classification-1"
        kind := .classification
        statement := "O indicador prognóstico elevado começa em AIMS65 ≥2; o escore não decide alta, internação, transfusão ou endoscopia."
        sources := #[{ sourceId := "stanley-2017", locator := "Tabela 5, mortalidade em 30 dias" }, { sourceId := "reference-2", locator := "A2a e A2b" }]
        declarations := #["MedCalc.Calculators.Aims65.isElevated", "MedCalc.Calculators.Aims65.calculate"]
        theorems := #["MedCalc.Calculators.Aims65.elevated_iff", "MedCalc.Calculators.Aims65.never_assigns_disposition"]
        support := .sourceVerified
        notes := "Stanley, tabela 5, avaliou ≥2 para mortalidade em 30 dias. Barkun A2a e A2b sugerem GBS ≤1 para triagem de muito baixo risco e desaconselham AIMS65 para essa finalidade." }
    ]
    publicDocs := #[
      { toolId := some "aims65"
        method := "Escore pré-endoscópico AIMS65 de cinco fatores."
        population := "Adultos com HDA aguda; prognóstico de mortalidade intra-hospitalar, permanência e custo."
        variant := "AIMS65 original, com idade >65 e PAS ≤90 preservados."
        calculation := "Um ponto para albumina <3, INR >1,5, alteração mental, PAS ≤90 e idade >65. Total 0–5."
        thresholds := "≥2 corresponde a maior mortalidade em 30 dias na validação de Stanley; <2 como menor carga de fatores, sem regra de alta."
        interpretation := "Complementa avaliação hemodinâmica e endoscópica; GBS é preferível para seleção de muito baixo risco."
        limitations := "Não prevê isoladamente intervenção nem decide UTI, transfusão, endoscopia ou alta. Stanley avaliou a mortalidade em 30 dias, e Saltzman avaliou a mortalidade intra-hospitalar."
        inputs := #[
          { label := "Albumina", unit := "g/dL" },
          { label := "INR", unit := "razão" },
          { label := "PAS", unit := "mmHg" },
          { label := "Idade", unit := "anos", notes := some "Inteira, 18–120" },
          { label := "Estado mental alterado", unit := "sim/não" }
        ]
        sources := #[
          { id := "saltzman2011"
            reference := .publicContext "Saltzman JR, et al. Gastrointest Endosc. 2011;74:1215–1224." (some "https://pubmed.ncbi.nlm.nih.gov/21907980/")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário conferido: cinco critérios com cortes exatos, coortes 29222/32504, mortalidade/permanência/custo; não fornece regra de alta." },
          { id := "stanley2017"
            reference := .evidence "stanley-2017" (some "Stanley AJ et al. Comparison of risk scoring systems for patients presenting with upper gastrointestinal bleeding. BMJ 2017;356:i6432.") none
            role := "context"
            supports := #["thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A Tabela 5 identifica ≥2 como o limiar do AIMS65 para mortalidade em 30 dias na coorte prospectiva multicêntrica." },
          { id := "barkun2019"
            reference := .publicContext "Barkun AN, et al. International Consensus Group. Ann Intern Med. 2019;171:805–822." (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC7233308/")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Trechos primários indexados da Tabela 1, recomendaçõesA2 a/A2 b, conferidos: GBS≤1 para muito baixo risco e recomendação contra AIMS65 para seleção de alta." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Leitura direta do código; comparação externa limitada aos trechos e tabelas explicitamente descritos nas fontes." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore AIMS65"
    category := "thrombosis-bleeding"
    description := "Prognóstico de mortalidade intra-hospitalar em adultos com sangramento digestivo alto"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Saltzman JR, et al. Gastrointest Endosc. 2011;74(6):1215-1224. DOI: 10.1016/j.gie.2011.06.024",
      "Barkun AN, et al. Ann Intern Med. 2019;171(11):805-822. DOI: 10.7326/M19-1795",
      "Stanley AJ, et al. BMJ. 2017;356:i6432. DOI: 10.1136/bmj.i6432"
    ]
    inputSchemaJson := Schema.object #[
      ("albuminGdl", albuminRange.schema),
      ("inr", inrRange.schema),
      ("alteredMentalStatus", Schema.boolean),
      ("systolicBp", pressureRange.schema),
      ("ageYears", ageRange.schema true)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.integer), ("hasElevatedMortalityRisk", Schema.boolean)]
    scoreBands := #[
      { key := "lower", label := "Menor carga de fatores",
        shortLabel := some "Menor carga", min := 0, max := 1, tone := .info },
      { key := "elevated", label := "Mortalidade aumentada",
        shortLabel := some "Aumentada", min := 2, max := 5, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Aims65
