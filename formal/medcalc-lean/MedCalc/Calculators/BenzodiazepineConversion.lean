module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.BenzodiazepineConversion

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "conversao-de-benzodiazepinicos"
def clinicalVersion : String := "1.1.1"

inductive Drug where
  | diazepam | alprazolam | chlordiazepoxide | clobazam | clonazepam | lorazepam | nitrazepam | oxazepam | temazepam
  deriving DecidableEq

def drugs : Array Drug := #[.diazepam, .alprazolam, .chlordiazepoxide, .clobazam, .clonazepam, .lorazepam, .nitrazepam, .oxazepam, .temazepam]

structure DrugDetails where
  code : String
  label : String
  hundredthsMg : Nat

def Drug.details : Drug → DrugDetails
  | .diazepam => ⟨"diazepam", "Diazepam", 500⟩
  | .alprazolam => ⟨"alprazolam", "Alprazolam", 25⟩
  | .chlordiazepoxide => ⟨"chlordiazepoxide", "Clordiazepóxido", 1250⟩
  | .clobazam => ⟨"clobazam", "Clobazam", 1000⟩
  | .clonazepam => ⟨"clonazepam", "Clonazepam", 25⟩
  | .lorazepam => ⟨"lorazepam", "Lorazepam", 50⟩
  | .nitrazepam => ⟨"nitrazepam", "Nitrazepam", 500⟩
  | .oxazepam => ⟨"oxazepam", "Oxazepam", 1000⟩
  | .temazepam => ⟨"temazepam", "Temazepam", 1000⟩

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
  let fromDrug ← readDrug json "fromBenzodiazepine"
  let toDrug ← readDrug json "toBenzodiazepine"
  let dose ← (NumberRange.fromNats 0 maximumDoseMg).read json "doseMg"
  if 0 < dose.toFloat then some { fromDrug, toDrug, dose } else none

structure Doses where
  referenceEquivalent : Float
  converted : Float

def convert (fromDrug toDrug : Drug) (dose : Float) : Doses :=
  let referenceMg := (dose / fromDrug.equivalentMg) * Drug.diazepam.equivalentMg
  { referenceEquivalent := referenceMg
    converted := if fromDrug = toDrug then dose else (referenceMg / Drug.diazepam.equivalentMg) * toDrug.equivalentMg }

def Doses.positive (doses : Doses) : Bool :=
  decide (0 < doses.referenceEquivalent ∧ 0 < doses.converted)

def calculate (input : Input) (doses : Doses) : SimpleClinicalResult :=
  let origin := input.fromDrug.details.label
  let destination := input.toDrug.details.label
  let doseText := FloatDecimal.formatInputNumber input.dose
  let referenceText := FloatDecimal.formatCalculatedValue doses.referenceEquivalent 2
  let resultText := FloatDecimal.formatCalculatedValue doses.converted 2
  { title := "Equivalente aproximado"
    value := .str resultText
    unit := some "mg"
    tone := .warning
    metrics := some #[
      { label := "Origem", value := .str s!"{doseText} mg de {origin}" },
      { label := "Equivalente em diazepam", value := .str referenceText, unit := some "mg" },
      { label := "Destino", value := .str destination } ]
    interpretation :=
      { severity := .low
        summary := s!"{doseText} mg de {origin} ≈ {resultText} mg de {destination}."
        recommendationLevel := .notApplicable
        recommendations := #["Use somente como apoio educativo para revisão/troca gradual; confirme via, formulação e intervalo e ajuste por idade, fragilidade, função hepática, tolerância cruzada e indicação."]
        warnings := #[
          { level := .caution
            message := "Equivalências de benzodiazepínicos são aproximadas, variam entre fontes e representam doses orais; não são dose automática nem prescrição para sedação, abstinência aguda, epilepsia/status ou intoxicação." },
          { level := .caution
            message := "Tolerância cruzada e resposta clínica podem não coincidir; não aplique sem avaliação especializada a crianças, gestação/lactação, idosos frágeis ou doença hepática/renal relevante." },
          { level := .caution
            message := "Divergência entre fontes: a ASAM 2025 publica mais de uma tabela de equivalência, e o protocolo brasileiro do INC usa equivalências pediátricas e específicas de sedação/rota. Esta calculadora segue a tabela oral escocesa, complementada pelo valor Ashton/ASAM para alprazolam, sem misturar os caminhos." } ] }
    extraFields := #[
      ("diazepamEquivalentMg", .num (FloatDecimal.toJsonNum doses.referenceEquivalent)),
      ("convertedDoseMg", .num (FloatDecimal.toJsonNum doses.converted)) ] }

theorem source_table_positive (drug : Drug) : 0 < drug.details.hundredthsMg := by
  cases drug <;> decide

theorem scottish_oral_equivalents :
    [Drug.diazepam, .chlordiazepoxide, .clobazam, .clonazepam, .lorazepam, .nitrazepam,
      .oxazepam, .temazepam].map (fun d => d.details.hundredthsMg) =
    [500, 1250, 1000, 25, 50, 500, 1000, 1000] := by decide

theorem reference_dose_five_mg : Drug.diazepam.details.hundredthsMg = 500 := by decide

theorem same_drug_identity (drug : Drug) (dose : Float) : (convert drug drug dose).converted = dose := by
  simp [convert]

theorem alprazolam_uses_ashton_equivalent : Drug.alprazolam.details.hundredthsMg = 25 := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["source_table_strictly_positive", "reference_dose_five_mg", "same_drug_identity", "alprazolam_uses_ashton_equivalent"]
    unverifiedScope := #[
      "The Scottish oral tapering equivalence table supplies the entries apart from alprazolam. Alprazolam 0.25 mg per 5 mg diazepam is obtained from the Ashton column of the ASAM 2025 appendix; the VA/DoD column uses a different value.",
      "Approximate oral equivalences assume the same administration interval. They do not model IV/IM or intranasal use, pediatric or procedural sedation, acute withdrawal, seizures, pregnancy/lactation, fragile older adults, or impaired hepatic/renal function. No factor represents an individualized prescribing decision.",
      "The estimates use binary64 in the historical order of operations. If either numeric estimate underflows to zero, the result is invalid. The clinical equivalence and floating-point error are not formally verified."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe benzodiazepínicos de origem/destino e dose positiva em mg."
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
        citation := "Scottish Government. Quality prescribing for benzodiazepines and z-drugs 2024–2027, Section 5, Table 2."
        url := "https://www.gov.scot/publications/quality-prescribing-benzodiazepines-z-drugs-guide-improvement-2024-2027/pages/9/"
        version := "Scottish Government, edição 2024–2027, publicada em 2024-08-14" },
      { id := "reference-2"
        citation := "ASAM. Joint Clinical Practice Guideline on Benzodiazepine Tapering 2025, dose equivalents appendix, Ashton column for alprazolam."
        url := "https://downloads.asam.org/sitefinity-production-blobs/docs/default-source/guidelines/benzodiazepine-tapering-2025/benzodiazepine-dose-equivalents.pdf"
        version := "ASAM Joint Clinical Practice Guideline, apêndice de equivalências, 2025" },
      { id := "reference-3"
        citation := "Instituto Nacional de Cardiologia. Analgesia e sedação no pós-operatório de cirurgias cardiopediátricas. PTC.INC.012, Tabela 4."
        url := "https://dspace.inc.saude.gov.br/server/api/core/bitstreams/749a6e22-852b-443e-9cd8-8e66f568840a/content"
        version := "INC, PTC.INC.012, 2022" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Âncora diazepam 5 mg: clordiazepóxido 12,5, clobazam 10, clonazepam 0,25, lorazepam 0,5, oxazepam 10, nitrazepam 5 e temazepam 10 mg; equivalências são aproximadas."
        sources := #[{ sourceId := "reference-1", locator := "Seção 5, Table 2: Approximate equivalent doses" }]
        declarations := #["MedCalc.Calculators.BenzodiazepineConversion.Drug.details", "MedCalc.Calculators.BenzodiazepineConversion.Drug.equivalentMg", "MedCalc.Calculators.BenzodiazepineConversion.convert"]
        theorems := #["MedCalc.Calculators.BenzodiazepineConversion.scottish_oral_equivalents", "MedCalc.Calculators.BenzodiazepineConversion.source_table_positive", "MedCalc.Calculators.BenzodiazepineConversion.same_drug_identity"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferida a tabela do Scottish Government, edição 2024–2027, e ressalvas de variabilidade. Alprazolam não está nessa tabela e é tratado separadamente." },
      { id := "formula-2"
        kind := .formula
        statement := "Alprazolam 0,25 mg usa a coluna Ashton do apêndice ASAM como equivalente aproximado a diazepam 5 mg."
        sources := #[{ sourceId := "reference-2", locator := "Dose equivalents appendix, linha Alprazolam, coluna Ashton 2002, equivalente a 10 mg de diazepam" }]
        declarations := #["MedCalc.Calculators.BenzodiazepineConversion.Drug.details", "MedCalc.Calculators.BenzodiazepineConversion.Drug.equivalentMg"]
        theorems := #["MedCalc.Calculators.BenzodiazepineConversion.alprazolam_uses_ashton_equivalent"]
        support := .sourceVerified
        notes := "A coluna Ashton informa 0,5 mg por 10 mg de diazepam; a coluna VA/DoD informa 1 mg. O equivalente de 0,25 mg à âncora de 5 mg descreve exclusivamente a primeira coluna." },
      { id := "implementation-1"
        kind := .implementation
        statement := "Conversão conserva a razão entre doses de referência positivas e a identidade para o mesmo fármaco; não produz esquema de troca ou desmame."
        sources := #[]
        declarations := #["MedCalc.Calculators.BenzodiazepineConversion.convert", "MedCalc.Calculators.BenzodiazepineConversion.parseInput", "MedCalc.Calculators.BenzodiazepineConversion.calculate"]
        theorems := #["MedCalc.Calculators.BenzodiazepineConversion.source_table_positive", "MedCalc.Calculators.BenzodiazepineConversion.reference_dose_five_mg", "MedCalc.Calculators.BenzodiazepineConversion.same_drug_identity"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente. O teto de dose é limite operacional, não dose máxima terapêutica." }
    ]
    publicDocs := #[
      { toolId := some "conversao-de-benzodiazepinicos"
        method := "Conversão aproximada de dose oral entre benzodiazepínicos usando diazepam 5 mg como âncora comum."
        population := "Adultos em contexto de revisão/troca gradual de benzodiazepínicos orais. Não é cálculo de sedação procedimental, status epiléptico, intoxicação ou abstinência aguda."
        variant := "Tabela oral escocesa 2024 ancorada em diazepam 5 mg, complementada apenas para alprazolam por Ashton/ASAM 2025."
        calculation := "Equivalentes a diazepam 5 mg: diazepam 5; alprazolam 0,25; clordiazepóxido 12,5; clobazam 10; clonazepam 0,25; lorazepam 0,5; nitrazepam 5; oxazepam 10; temazepam 10. Converte origem→diazepam→destino sem arredondar a matemática interna."
        thresholds := "Não há faixa terapêutica ou cutoff de segurança; equivalências são aproximadas."
        interpretation := "A estimativa serve para revisão/tapering e precisa ser ajustada por meia-vida, idade, fragilidade, função hepática, indicação, resposta individual e tolerância cruzada."
        limitations := "A Scottish Government não lista alprazolam; o runtime usa o valor Ashton apresentado pela ASAM 2025. A própria ASAM mostra tabelas alternativas com valores diferentes, portanto o conjunto é uma variante híbrida declarada e não uma equivalência universal."
        inputs := #[
          { label := "Benzodiazepínico de origem", unit := "fármaco" },
          { label := "Dose", unit := "mg" },
          { label := "Benzodiazepínico de destino", unit := "fármaco" }
        ]
        sources := #[
          { id := "scottishBzd2024"
            reference := .evidence "reference-1" (some "Scottish Government. Quality prescribing for Benzodiazepines and z-drugs: guide for improvement 2024–2027.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Tabela oral aproximada conferida para diazepam 5 mg, clordiazepóxido 12,5, clobazam 10, clonazepam 0,25, lorazepam 0,5, nitrazepam 5, oxazepam 10 e temazepam 10; a própria fonte ressalta variabilidade individual." },
          { id := "asamBzd2025"
            reference := .evidence "reference-2" (some "ASAM et al. Joint Clinical Practice Guideline on Benzodiazepine Tapering: dose equivalents appendix. 2025.") none
            role := "context"
            supports := #["calculation", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Apêndice conferido: tabela Ashton usa alprazolam 0,5 mg ≈ diazepam 10 mg, equivalente a 0,25 mg por 5 mg de diazepam; tabelas alternativas da própria diretriz diferem." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Oito âncoras correspondem à tabela escocesa e alprazolam ao ramo Ashton/ASAM declarado; por combinar duas fontes e por haver tabelas ASAM divergentes, não se declara correspondência a uma única escala universal." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Conversão de benzodiazepínicos"
    category := "pharmacology-dosing-conversions"
    description := "Estimativa de dose equivalente entre benzodiazepínicos usando diazepam como referência"
    clinicalVersion
    references := #[
      "Scottish Government. Quality prescribing for benzodiazepines and z-drugs 2024–2027, Section 5, Table 2.",
      "ASAM. Joint Clinical Practice Guideline on Benzodiazepine Tapering 2025, dose equivalents appendix, Ashton column for alprazolam.",
      "Instituto Nacional de Cardiologia. Analgesia e sedação no pós-operatório de cirurgias cardiopediátricas. PTC.INC.012, Tabela 4."
    ]
    verification
    inputSchemaJson := Schema.object #[
      ("fromBenzodiazepine", drugSchema),
      ("toBenzodiazepine", drugSchema),
      ("doseMg", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0),
        ("maximum", Value.ofNat maximumDoseMg), ("description", .str "Dose em mg")]) ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("diazepamEquivalentMg", positiveDoseSchema),
      ("convertedDoseMg", positiveDoseSchema) ] Schema.string
    evaluate := evaluateJson }

end MedCalc.Calculators.BenzodiazepineConversion
