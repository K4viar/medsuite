module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.CorticosteroidConversion

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "conversao-de-corticoides"
def clinicalVersion : String := "1.2.1"

inductive Drug where
  | hydrocortisone | prednisone | prednisolone | methylprednisolone | dexamethasone | betamethasone
  deriving DecidableEq

def drugs : Array Drug := #[.hydrocortisone, .prednisone, .prednisolone, .methylprednisolone, .dexamethasone, .betamethasone]

structure DrugDetails where
  code : String
  label : String
  hundredthsMg : Nat

def Drug.details : Drug → DrugDetails
  | .hydrocortisone => ⟨"hydrocortisone", "Hidrocortisona", 2000⟩
  | .prednisone => ⟨"prednisone", "Prednisona", 500⟩
  | .prednisolone => ⟨"prednisolone", "Prednisolona", 500⟩
  | .methylprednisolone => ⟨"methylprednisolone", "Metilprednisolona", 400⟩
  | .dexamethasone => ⟨"dexamethasone", "Dexametasona", 75⟩
  | .betamethasone => ⟨"betamethasone", "Betametasona", 75⟩

def Drug.equivalentMg (drug : Drug) : Float :=
  (JsonNum.ofScaled (.ofNat drug.details.hundredthsMg) 2).toFloat

def readDrug (json : Value) (key : String) : Option Drug := do
  let code ← json.getStr? key
  drugs.find? (fun drug => drug.details.code == code)

def maximumDoseMg : Nat := 10000

structure Input where
  fromDrug : Drug
  toDrug : Drug
  dose : JsonNum

def parseInput (json : Value) : Option Input := do
  let fromDrug ← readDrug json "fromSteroid"
  let toDrug ← readDrug json "toSteroid"
  let dose ← (NumberRange.fromNats 0 maximumDoseMg).read json "doseMg"
  if 0 < dose.toFloat then some { fromDrug, toDrug, dose } else none

structure Doses where
  referenceEquivalent : Float
  converted : Float

def convert (fromDrug toDrug : Drug) (dose : Float) : Doses :=
  let referenceMg := (dose / fromDrug.equivalentMg) * Drug.prednisone.equivalentMg
  { referenceEquivalent := referenceMg
    converted := if fromDrug = toDrug then dose else (referenceMg / Drug.prednisone.equivalentMg) * toDrug.equivalentMg }

def Doses.positive (doses : Doses) : Bool :=
  decide (0 < doses.referenceEquivalent ∧ 0 < doses.converted)

def calculate (input : Input) (doses : Doses) : SimpleClinicalResult :=
  let origin := input.fromDrug.details.label
  let destination := input.toDrug.details.label
  let doseText := FloatDecimal.formatInputNumber input.dose
  let referenceText := FloatDecimal.formatCalculatedValue doses.referenceEquivalent 2
  let resultText := FloatDecimal.formatCalculatedValue doses.converted 2
  { title := "Dose equivalente"
    value := .str resultText
    unit := some "mg"
    tone := .info
    metrics := some #[
      { label := "Origem", value := .str s!"{doseText} mg de {origin}" },
      { label := "Equivalente em prednisona", value := .str referenceText, unit := some "mg" },
      { label := "Destino", value := .str destination } ]
    interpretation :=
      { severity := .none
        summary := s!"{doseText} mg de {origin} ≈ {resultText} mg de {destination}."
        recommendationLevel := .notApplicable
        recommendations := #["Use somente como apoio educativo; ajuste dose, via, duração e redução gradual conforme indicação, potência mineralocorticoide e risco de supressão adrenal."]
        warnings := #[
          { level := .caution
            message := "Equivalências de glicocorticoides são aproximadas e não substituem julgamento clínico em pulsoterapia, choque, insuficiência adrenal ou dose pediátrica por peso." },
          { level := .caution
            message := "A tabela é anti-inflamatória para administração oral/IV; não aplique automaticamente a formulações IM, intra-articulares, epidurais, inaladas ou tópicas, nem a ésteres de depósito. Prednisona pode exigir ativação hepática." },
          { level := .caution
            message := "Divergência entre tabelas: a fonte brasileira e as bulas implementadas usam dexametasona e betametasona 0,75 mg para prednisona 5 mg; algumas tabelas internacionais publicam 0,8 mg ou betametasona 0,6 mg. Não misture os valores no mesmo cálculo." } ] }
    extraFields := #[
      ("prednisoneEquivalentMg", .num (FloatDecimal.toJsonNum doses.referenceEquivalent)),
      ("convertedDoseMg", .num (FloatDecimal.toJsonNum doses.converted)) ] }

theorem source_table_positive (drug : Drug) : 0 < drug.details.hundredthsMg := by
  cases drug <;> decide

theorem reference_dose_five_mg : Drug.prednisone.details.hundredthsMg = 500 := by decide

theorem same_drug_identity (drug : Drug) (dose : Float) : (convert drug drug dose).converted = dose := by
  simp [convert]

theorem selected_long_acting_equivalents :
    Drug.dexamethasone.details.hundredthsMg = 75 ∧ Drug.betamethasone.details.hundredthsMg = 75 := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["source_table_strictly_positive", "reference_dose_five_mg", "same_drug_identity", "selected_long_acting_equivalents"]
    unverifiedScope := #[
      "The systemic anti-inflammatory comparison follows the Brazilian table and oral/IV product labeling: dexamethasone and betamethasone each use 0.75 mg per 5 mg prednisone.",
      "Equivalence is limited to oral/IV anti-inflammatory activity. It does not estimate replacement, mineralocorticoid potency, tapering, pulse doses, pediatric dose by weight, formulations injected IM or into joints, or other local/depot preparations.",
      "The estimates use binary64 in the historical order of operations. If either numeric estimate underflows to zero, the result is invalid. The clinical equivalence and floating-point error are not formally verified."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe corticoides de origem/destino e dose positiva em mg."
  | some input =>
    let doses := convert input.fromDrug input.toDrug input.dose.toFloat
    if doses.positive then okEnvelope calculatorId clinicalVersion verification (calculate input doses).toJson
    else errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "A dose informada produz equivalente abaixo da resolução numérica disponível."

def drugSchema : Value :=
  .obj #[("type", .str "string"), ("oneOf", .arr (drugs.map fun drug =>
    Value.obj #[("const", .str drug.details.code), ("title", .str drug.details.label)]))]

def positiveDoseSchema : Value :=
  .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Ministério da Saúde. Amamentação e uso de drogas, p. 45, equivalência das doses anti-inflamatórias de glicocorticoides."
        url := "https://bvsms.saude.gov.br/bvs/publicacoes/amamentacao_drogas.pdf"
        version := "Ministério da Saúde, Brasília, 2000, p. 45, seção XVI.1" },
      { id := "reference-2"
        citation := "DailyMed. Prednisone delayed-release tablets, §2.4 Corticosteroid Comparison Chart."
        url := "https://dailymed.nlm.nih.gov/dailymed/lookup.cfm?setid=01bdc479-1f1f-af94-837c-12e7e861321a"
        version := "Prednisone delayed-release tablets, revisão 11/2025, setid 01bdc479-1f1f-af94-837c-12e7e861321a" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Equivalência anti-inflamatória aproximada: hidrocortisona 20, prednisona/prednisolona 5, metilprednisolona 4 e dexametasona/betametasona 0,75 mg. Conversão aplica a razão entre âncoras."
        sources := #[{ sourceId := "reference-2", locator := "Full prescribing information, §2.4 Corticosteroid Comparison Chart" }, { sourceId := "reference-1", locator := "p. 45 impressa, XVI.1, tabela de equivalência das doses anti-inflamatórias de glicocorticoides" }]
        declarations := #["MedCalc.Calculators.CorticosteroidConversion.Drug.details", "MedCalc.Calculators.CorticosteroidConversion.Drug.equivalentMg", "MedCalc.Calculators.CorticosteroidConversion.convert"]
        theorems := #["MedCalc.Calculators.CorticosteroidConversion.reference_dose_five_mg", "MedCalc.Calculators.CorticosteroidConversion.selected_long_acting_equivalents"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Tabela da bula prednisone delayed-release, revisão 11/2025: conferidos os seis fármacos usados pelo app, incluindo betametasona 0,75. Outras tabelas podem adotar âncoras distintas." },
      { id := "domain-1"
        kind := .domain
        statement := "A relação entre doses da tabela aplica-se à administração oral ou intravenosa; formulações IM e intra-articulares podem alterar as propriedades relativas."
        sources := #[{ sourceId := "reference-2", locator := "§2.4, parágrafo imediatamente após a tabela" }]
        declarations := #["MedCalc.Calculators.CorticosteroidConversion.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Ressalva de via conferida na bula DailyMed. Não comprova segurança de substituição, desmame, pulso ou dose individual." },
      { id := "implementation-1"
        kind := .implementation
        statement := "A conversão exige dose positiva e mantém a identidade para o mesmo corticoide; teto de entrada não é dose terapêutica máxima."
        sources := #[]
        declarations := #["MedCalc.Calculators.CorticosteroidConversion.convert", "MedCalc.Calculators.CorticosteroidConversion.Doses.positive", "MedCalc.Calculators.CorticosteroidConversion.parseInput"]
        theorems := #["MedCalc.Calculators.CorticosteroidConversion.source_table_positive", "MedCalc.Calculators.CorticosteroidConversion.same_drug_identity"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente." }
    ]
    publicDocs := #[
      { toolId := some "conversao-de-corticoides"
        method := "Conversão aproximada de doses anti-inflamatórias equivalentes de glicocorticoides sistêmicos usando prednisona 5 mg como âncora."
        population := "Comparação oral/IV sistêmica. Não é equivalente automático para depósito IM, intra-articular, epidural, inalatório, tópico, reposição fisiológica ou pulsoterapia."
        variant := "Tabela brasileira/DailyMed com dexametasona e betametasona 0,75 mg ≈ prednisona 5 mg."
        calculation := "Equivalentes: hidrocortisona 20 mg; prednisona 5; prednisolona 5; metilprednisolona 4; dexametasona 0,75; betametasona 0,75. Converte origem→prednisona→destino."
        thresholds := "Não há faixa de segurança ou regra de tapering embutida."
        interpretation := "Usar como comparação anti-inflamatória aproximada; dose final depende da indicação, via, duração, potência mineralocorticoide e risco de supressão adrenal."
        limitations := "DailyMed restringe as relações a oral/IV e alerta que IM/intra-articular altera propriedades. Outras tabelas usam 0,8 mg ou 0,6 mg para agentes de longa ação; não misturar variantes."
        inputs := #[
          { label := "Corticoide de origem", unit := "fármaco" },
          { label := "Dose", unit := "mg" },
          { label := "Corticoide de destino", unit := "fármaco" }
        ]
        sources := #[
          { id := "dailymedSteroid"
            reference := .publicContext "DailyMed. Dexamethasone tablets: equivalent milligram dosage table." (some "https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=bfaa71cb-e517-8d94-f64b-8cdbf7b8fbf2")
            role := "definition"
            supports := #["method", "inputs", "calculation", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Tabela conferida: hidrocortisona 20, prednisolona/prednisona 5, metilprednisolona 4, dexametasona/betametasona 0,75 mg. Relações declaradas apenas para administração oral ou IV." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os seis equivalentes e a limitação de via correspondem à tabela DailyMed selecionada." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Conversão de corticoides"
    category := "pharmacology-dosing-conversions"
    description := "Doses anti-inflamatórias equivalentes entre glicocorticoides sistêmicos"
    clinicalVersion
    references := #[
      "Ministério da Saúde. Amamentação e uso de drogas, p. 45, equivalência das doses anti-inflamatórias de glicocorticoides.",
      "DailyMed. Prednisone delayed-release tablets, §2.4 Corticosteroid Comparison Chart."
    ]
    verification
    inputSchemaJson := Schema.object #[
      ("fromSteroid", drugSchema),
      ("toSteroid", drugSchema),
      ("doseMg", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0),
        ("maximum", Value.ofNat maximumDoseMg), ("description", .str "Dose em mg")]) ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("prednisoneEquivalentMg", positiveDoseSchema),
      ("convertedDoseMg", positiveDoseSchema) ] Schema.string
    evaluate := evaluateJson }

end MedCalc.Calculators.CorticosteroidConversion
