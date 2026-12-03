module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.SanFranciscoSyncope

open MedCalc.Json
open MedCalc.Math
open MedCalc.Types

def outcomeHorizonDays : Nat := 7

def calculatorId : String := "san-francisco-sincope"
def clinicalVersion : String := "1.1.0"

private def minHematocrit : Nat := 5
private def maxHematocrit : Nat := 70
private def minSystolicBp : Nat := 40
private def maxSystolicBp : Nat := 300

structure Applicability where
  alteredMentalStatus : Bool
  alcoholOrDrugRelatedLossOfConsciousness : Bool
  definiteSeizure : Bool
  headTraumaRelatedLossOfConsciousness : Bool
  deriving DecidableEq

structure ChessInput where
  chfHistory : Bool
  hematocritPercent : JsonNum
  abnormalEcg : Bool
  shortnessOfBreath : Bool
  systolicBp : JsonNum
  deriving DecidableEq

structure Criteria where
  chfHistory : Bool
  lowHematocrit : Bool
  abnormalEcg : Bool
  shortnessOfBreath : Bool
  lowTriageSystolicBp : Bool

def exclusions (input : Applicability) : List String :=
  [ (input.alteredMentalStatus, "alteração do estado mental")
  , (input.alcoholOrDrugRelatedLossOfConsciousness, "perda de consciência relacionada a álcool ou drogas")
  , (input.definiteSeizure, "crise convulsiva definida")
  , (input.headTraumaRelatedLossOfConsciousness, "perda de consciência relacionada a trauma craniano")
  ].filterMap fun (present, label) => if present then some label else none

def criteria (input : ChessInput) : Criteria :=
  { chfHistory := input.chfHistory
  , lowHematocrit := (ExactRat.ofJsonNum input.hematocritPercent).lt (ExactRat.ofNat 30)
  , abnormalEcg := input.abnormalEcg
  , shortnessOfBreath := input.shortnessOfBreath
  , lowTriageSystolicBp := (ExactRat.ofJsonNum input.systolicBp).lt (ExactRat.ofNat 90) }

def points (flag : Bool) : Nat := if flag then 1 else 0

def Criteria.count (c : Criteria) : Nat :=
  points c.chfHistory + points c.lowHematocrit + points c.abnormalEcg +
    points c.shortnessOfBreath + points c.lowTriageSystolicBp

def Criteria.isHighRisk (c : Criteria) : Bool := decide (0 < c.count)

def interpret (highRisk : Bool) : ClinicalInterpretation :=
  { severity := if highRisk then .high else .low
  , summary := if highRisk then
      s!"Ao menos um critério CHESS: maior risco de desfecho grave em até {outcomeHorizonDays} dias após síncope."
    else s!"Nenhum critério CHESS para desfecho grave em até {outcomeHorizonDays} dias."
  , recommendationLevel := .notApplicable
  , recommendations := #[
      "Use somente após a avaliação clínica inicial (história detalhada, exame físico e ECG de 12 derivações); investigue causas cardíacas, hemorrágicas, neurológicas e tromboembólicas conforme a apresentação."
    ]
  , warnings := #[
      { level := .caution
      , message := "Validações externas tiveram desempenho variável. A validação prospectiva de 2006 usou desfechos em 30 dias, enquanto este cartão reproduz a janela de 7 dias da derivação original; não use isoladamente para decidir alta da emergência." },
      { level := .info
      , message := "O protocolo brasileiro de síncope considera dispneia, hipotensão, ECG de risco e cardiopatia motivos para avaliação urgente; CHESS não substitui esses critérios nem o julgamento clínico." }
    ] }

def calculate (input : ChessInput) : SimpleClinicalResult :=
  let c := criteria input
  let score := JsonNum.ofNat c.count
  let highRisk := c.isHighRisk
  let row (label value : String) (flag : Bool) : BreakdownItem :=
    { label, value := .str value, points := some (JsonNum.ofNat (points flag)) }
  let yesNo (flag : Bool) : String := if flag then "sim" else "não"
  { title := "San Francisco Syncope"
  , value := .num score
  , unit := some "critérios"
  , tone := if highRisk then .danger else .info
  , interpretation := interpret highRisk
  , metrics := some #[
      { label := "Estrato", value := .str (if highRisk then "alto risco" else "sem critérios CHESS") },
      { label := "Horizonte do desfecho", value := .str s!"{outcomeHorizonDays} dias" }
    ]
  , breakdown := some #[
      row "História de insuficiência cardíaca" (yesNo c.chfHistory) c.chfHistory,
      row "Hematócrito <30%" (input.hematocritPercent.toString ++ "%") c.lowHematocrit,
      row "ECG anormal (ritmo não sinusal ou alteração nova)" (yesNo c.abnormalEcg) c.abnormalEcg,
      row "Queixa de falta de ar" (yesNo c.shortnessOfBreath) c.shortnessOfBreath,
      row "PAS <90 mmHg" (input.systolicBp.toString ++ " mmHg") c.lowTriageSystolicBp
    ]
  , extraFields := #[
      ("score", .num score),
      ("isHighRisk", .bool highRisk),
      ("outcomeHorizonDays", Value.ofNat outcomeHorizonDays)
    ] }

private def boundedNumber (json : Value) (key : String) (lower upper : Nat) : Option JsonNum := do
  let number ← json.getNum? key
  let value := ExactRat.ofJsonNum number
  if (ExactRat.ofNat lower).le value && value.le (ExactRat.ofNat upper) then some number else none

def parseInput (json : Value) : Option (Applicability × ChessInput) := do
  let alteredMentalStatus ← json.getBool? "alteredMentalStatus"
  let alcoholOrDrugRelatedLossOfConsciousness ← json.getBool? "alcoholOrDrugRelatedLossOfConsciousness"
  let definiteSeizure ← json.getBool? "definiteSeizure"
  let headTraumaRelatedLossOfConsciousness ← json.getBool? "headTraumaRelatedLossOfConsciousness"
  let chfHistory ← json.getBool? "chfHistory"
  let hematocritPercent ← boundedNumber json "hematocritPercent" minHematocrit maxHematocrit
  let abnormalEcg ← json.getBool? "abnormalEcg"
  let shortnessOfBreath ← json.getBool? "shortnessOfBreath"
  let systolicBp ← boundedNumber json "systolicBp" minSystolicBp maxSystolicBp
  return ({ alteredMentalStatus, alcoholOrDrugRelatedLossOfConsciousness, definiteSeizure,
            headTraumaRelatedLossOfConsciousness },
          { chfHistory, hematocritPercent, abnormalEcg, shortnessOfBreath, systolicBp })

theorem count_le_five (c : Criteria) : c.count ≤ 5 := by
  cases c with
  | mk chf hct ecg breath bp =>
    cases chf <;> cases hct <;> cases ecg <;> cases breath <;> cases bp <;> decide

theorem highRisk_iff_any_criterion (c : Criteria) :
    c.isHighRisk = true ↔ c.chfHistory = true ∨ c.lowHematocrit = true ∨ c.abnormalEcg = true ∨
      c.shortnessOfBreath = true ∨ c.lowTriageSystolicBp = true := by
  cases c with
  | mk chf hct ecg breath bp =>
    cases chf <;> cases hct <;> cases ecg <;> cases breath <;> cases bp <;> decide

theorem highRisk_iff_quinn_criteria (input : ChessInput) :
    (criteria input).isHighRisk = true ↔
      input.chfHistory = true ∨ (ExactRat.ofJsonNum input.hematocritPercent).ltProp (ExactRat.ofNat 30) ∨
      input.abnormalEcg = true ∨ input.shortnessOfBreath = true ∨
      (ExactRat.ofJsonNum input.systolicBp).ltProp (ExactRat.ofNat 90) := by
  rw [highRisk_iff_any_criterion]
  simp only [criteria, ExactRat.lt_iff_ltProp]

theorem exclusions_empty_iff (input : Applicability) :
    exclusions input = [] ↔
      input.alteredMentalStatus = false ∧ input.alcoholOrDrugRelatedLossOfConsciousness = false ∧
      input.definiteSeizure = false ∧ input.headTraumaRelatedLossOfConsciousness = false := by
  cases input with
  | mk mental alcohol seizure trauma =>
    cases mental <;> cases alcohol <;> cases seizure <;> cases trauma <;> decide

theorem horizon_is_seven_days (input : ChessInput) :
    outcomeHorizonDays = 7 ∧ (calculate input).extraFields[2]? = some ("outcomeHorizonDays", Value.ofNat 7) :=
  ⟨rfl, rfl⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
  , provenProperties := #["chess_count_at_most_five", "high_risk_iff_any_quinn_criterion_with_strict_thresholds",
      "all_four_exclusion_flags_must_be_false", "derivation_seven_day_horizon_preserved"]
  , unverifiedScope := #[
      "Clinical applicability, external predictive performance, clinical prose and disposition require human review.",
      "The numeric input bounds are MedCalc entry guards outside the published rule."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Responda às quatro condições de aplicabilidade e informe os cinco critérios CHESS."
  | some (applicability, input) =>
    match exclusions applicability with
    | [] => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
    | reasons => errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE"
        ("SFSR não aplicável: " ++ String.intercalate "; " reasons ++
          ". Não interprete a ausência de critérios CHESS como baixo risco.")

private def boolSchema (description : String) : Value :=
  .obj #[("type", .str "boolean"), ("description", .str description)]

private def numberSchema (description : String) (lower upper : Nat) : Value :=
  .obj #[("type", .str "number"), ("description", .str description),
    ("minimum", Value.ofNat lower), ("maximum", Value.ofNat upper)]

def inputSchemaJson : Value :=
  let fields := #[
    ("alteredMentalStatus", boolSchema "Alteração do estado mental na avaliação"),
    ("alcoholOrDrugRelatedLossOfConsciousness", boolSchema "Perda de consciência relacionada a álcool ou drogas"),
    ("definiteSeizure", boolSchema "Crise convulsiva definida"),
    ("headTraumaRelatedLossOfConsciousness", boolSchema "Perda de consciência relacionada a trauma craniano"),
    ("chfHistory", boolSchema "História de insuficiência cardíaca congestiva"),
    ("hematocritPercent", numberSchema "Hematócrito do hemograma em %" minHematocrit maxHematocrit),
    ("abnormalEcg", boolSchema "ECG anormal: ritmo não sinusal ou alteração nova"),
    ("shortnessOfBreath", boolSchema "Queixa de falta de ar"),
    ("systolicBp", numberSchema "Pressão arterial sistólica na triagem em mmHg" minSystolicBp maxSystolicBp)
  ]
  .obj #[("type", .str "object"), ("required", .arr (fields.map (fun (key, _) => .str key))),
    ("properties", .obj fields)]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Quinn JV, et al. Ann Emerg Med. 2004;43(2):224-232. DOI: 10.1016/S0196-0644(03)00823-0"
        url := "https://pubmed.ncbi.nlm.nih.gov/14747812/"
        version := "2004; PMID 14747812" },
      { id := "ref-2"
        citation := "Quinn J, et al. Ann Emerg Med. 2006;47(5):448-454. DOI: 10.1016/j.annemergmed.2005.11.019"
        url := "https://pubmed.ncbi.nlm.nih.gov/16631985/"
        version := "2006; PMID 16631985" },
      { id := "ref-3"
        citation := "Sun BC, et al. Ann Emerg Med. 2007;49(4):420-427. DOI: 10.1016/j.annemergmed.2006.11.012"
        url := "https://pubmed.ncbi.nlm.nih.gov/17210201/"
        version := "2007; PMID 17210201" },
      { id := "ref-4"
        citation := "Saccilotto RT, et al. CMAJ. 2011;183(15):E1116-E1126. DOI: 10.1503/cmaj.101326"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC3193123/"
        version := "2011; PMC3193123" }
    ]
    claims := #[
      { id := "chess-criteria"
        kind := .formula
        statement := "A regra CHESS é positiva com qualquer um de cinco achados: insuficiência cardíaca, hematócrito <30%, ECG anormal (ritmo não sinusal ou alteração nova), dispneia ou PAS <90 mmHg na triagem."
        sources := #[
          { sourceId := "ref-1", locator := "Resumo PubMed (PMID 14747812), Results: cinco preditores CHESS e cortes estritos <30% e <90 mmHg" },
          { sourceId := "ref-2", locator := "Resumo PubMed (PMID 16631985): definição de ECG anormal (new changes or non-sinus rhythm) e PAS na triagem" },
          { sourceId := "ref-4", locator := "Box 1 (PMC3193123), Clinical decision rule: mnemônico CHESS completo" }
        ]
        declarations := #["MedCalc.Calculators.SanFranciscoSyncope.criteria", "MedCalc.Calculators.SanFranciscoSyncope.Criteria.count", "MedCalc.Calculators.SanFranciscoSyncope.Criteria.isHighRisk"]
        theorems := #["MedCalc.Calculators.SanFranciscoSyncope.count_le_five", "MedCalc.Calculators.SanFranciscoSyncope.highRisk_iff_any_criterion", "MedCalc.Calculators.SanFranciscoSyncope.highRisk_iff_quinn_criteria"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 nos resumos PubMed de Quinn 2004 e 2006 e no texto integral aberto de Saccilotto 2011 (Box 1). Os textos integrais da Elsevier de 2004 e 2006 estão sob paywall; a contagem descritiva 0–5 é representação local da regra binária." },
      { id := "syncope-domain"
        kind := .domain
        statement := "A regra é para avaliação de síncope/pré-síncope com retorno ao basal; alteração persistente do estado mental, perda de consciência relacionada a álcool/drogas, convulsão definida e trauma craniano causal excluem a aplicação."
        sources := #[
          { sourceId := "ref-2", locator := "Resumo PubMed (PMID 16631985): exclusão de perda de consciência associada a trauma, álcool/drogas e convulsões definidas" },
          { sourceId := "ref-4", locator := "Box 1 (PMC3193123), Definitions: retorno ao basal e todas as quatro exclusões (trauma, álcool/drogas, convulsão definida e estado mental alterado)" }
        ]
        declarations := #["MedCalc.Calculators.SanFranciscoSyncope.exclusions", "MedCalc.Calculators.SanFranciscoSyncope.parseInput", "MedCalc.Calculators.SanFranciscoSyncope.evaluateJson"]
        theorems := #["MedCalc.Calculators.SanFranciscoSyncope.exclusions_empty_iff"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 no resumo de Quinn 2006 e no Box 1 de Saccilotto 2011 (PMC3193123). O texto integral de Quinn 2004 permanece inacessível; os limites numéricos de entrada (hematócrito 5–70% e PAS 40–300 mmHg) são guardas operacionais do aplicativo." },
      { id := "horizon-and-limits"
        kind := .recommendation
        statement := "O desfecho original é evento grave em sete dias. O sinal positivo não fornece probabilidade individual nem determina internação automaticamente, e validações externas tiveram desempenho inferior e heterogêneo."
        sources := #[
          { sourceId := "ref-1", locator := "Resumo PubMed (PMID 14747812), Methods e Results: 684 atendimentos, desfecho grave em 7 dias, sensibilidade 96% e especificidade 62%" },
          { sourceId := "ref-2", locator := "Resumo PubMed (PMID 16631985): validação prospectiva (n=791) com desfecho em 30 dias, sensibilidade 98% e especificidade 56%" },
          { sourceId := "ref-3", locator := "Resumo PubMed (PMID 17210201): validação externa (7 dias), sensibilidade 89% (69% para eventos não identificados no PS inicial) e especificidade 42%" },
          { sourceId := "ref-4", locator := "Resumo e resultados (PMC3193123): 12 estudos (5.316 pacientes) com heterogeneidade e sensibilidade/especificidade agrupadas menores" }
        ]
        declarations := #["MedCalc.Calculators.SanFranciscoSyncope.outcomeHorizonDays", "MedCalc.Calculators.SanFranciscoSyncope.interpret", "MedCalc.Calculators.SanFranciscoSyncope.calculate"]
        theorems := #["MedCalc.Calculators.SanFranciscoSyncope.horizon_is_seven_days"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 nos resumos primários de Quinn 2004, Quinn 2006 e Sun 2007 e no texto integral de Saccilotto 2011 (PMC3193123). A diferença entre o horizonte de 7 dias (2004) e 30 dias (2006) está preservada explicitamente." }
    ]
    publicDocs := #[
      { method := "RegraCHESS para eventos graves após síncope/pré-síncope em emergência."
        population := "Avaliação inicial com retorno ao basal; exclui alteração mental persistente, intoxicação causal, convulsão definida e trauma craniano causal."
        variant := "SFSR2004; não misturar horizonte 30 dias de validações posteriores."
        calculation := "Um por ICC, Hct<30, ECG anormal, dispneia, PAS<90; soma 0–5."
        thresholds := "Qualquer critério positivo sinaliza risco. Exatamente 30% ou 90 mmHg não pontua o respectivo item."
        interpretation := "Horizonte original 7 dias; contagem não é probabilidade nem regra de alta."
        limitations := "ECG deve ser ritmo não sinusal/alteração nova; não presumir desempenho igual em toda idade. Negativo não exclui arritmia/hemorragia/TEP."
        inputs := #[
          { label := "ICC, dispneia, ECG anormal", unit := "Sim/Não" },
          { label := "Hematócrito", unit := "%" },
          { label := "PAS triagem", unit := "mmHg" },
          { label := "Quatro exclusões", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "sfsr2004"
            reference := .evidence "ref-1" (some "Quinn JV, et al. Derivation of the San Francisco Syncope Rule. Ann Emerg Med. 2004;43(2):224–232. DOI: 10.1016/S0196-0644(03)00823-0.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 14747812) conferido: cinco critérios CHESS (<30% e <90 mmHg estritos), 684 atendimentos e horizonte 7 dias. Texto integral Elsevier sob paywall." },
          { id := "sfsr2006"
            reference := .evidence "ref-2" (some "Quinn J, et al. Prospective validation of the San Francisco Syncope Rule. Ann Emerg Med. 2006;47(5):448–454. DOI: 10.1016/j.annemergmed.2005.11.019.") none
            role := "context"
            supports := #["population", "inputs", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 16631985) conferido: definição de ECG anormal (alteração nova ou ritmo não sinusal), PAS na triagem, exclusões trauma/álcool/drogas/convulsão definida e horizonte distinto de 30 dias." },
          { id := "saccilotto2011"
            reference := .evidence "ref-4" (some "Saccilotto RT, et al. San Francisco Syncope Rule to predict short-term serious outcomes: a systematic review. CMAJ. 2011;183(15):E1116–E1126. DOI: 10.1503/cmaj.101326.") none
            role := "limitation"
            supports := #["population", "calculation", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral (PMC3193123, Box 1 e resultados) conferido: cinco critérios CHESS, retorno ao basal, todas as quatro exclusões (incluindo alteração do estado mental) e heterogeneidade em 12 estudos (5.316 pacientes)." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Cinco preditores, horizonte de 7 dias e quatro exclusões confirmados entre Quinn 2004/2006 (resumos) e Saccilotto 2011 (Box 1 integral). Textos integrais de 2004 e 2006 permanecem sob paywall." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
  , name := "Escore de San Francisco (Síncope)"
  , category := "emergency-trauma"
  , description := "Critérios CHESS para risco de desfecho grave em 7 dias após síncope"
  , clinicalVersion := clinicalVersion
  , verification := verification
  , references := #[
      "Quinn JV, et al. Ann Emerg Med. 2004;43(2):224-232. DOI: 10.1016/S0196-0644(03)00823-0",
      "Quinn J, et al. Ann Emerg Med. 2006;47(5):448-454. DOI: 10.1016/j.annemergmed.2005.11.019",
      "Sun BC, et al. Ann Emerg Med. 2007;49(4):420-427. DOI: 10.1016/j.annemergmed.2006.11.012",
      "Saccilotto RT, et al. CMAJ. 2011;183(15):E1116-E1126. DOI: 10.1503/cmaj.101326"
    ]
  , inputSchemaJson := inputSchemaJson
  , resultSchemaJson := SimpleClinicalResult.schema #[
     ("score", Schema.integer),
     ("isHighRisk", Schema.boolean),
     ("outcomeHorizonDays", Schema.integer)
    ]
  , evaluate := evaluateJson }

end MedCalc.Calculators.SanFranciscoSyncope
