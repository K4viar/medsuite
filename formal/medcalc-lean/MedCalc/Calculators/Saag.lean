module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Saag

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "gradiente-de-abumina-soro-ascite-gasa"
def clinicalVersion := "1.2.0"

def minimumSerumAlbumin := JsonNum.ofScaled 1 1
def maximumAlbumin := JsonNum.ofNat 8

def portalHypertensionCutoffGdl := ExactRat.ofJsonNum (JsonNum.ofScaled 11 1)

structure SaagInput where
  serumAlbuminGdl : ExactRat
  ascitesAlbuminGdl : ExactRat

def validateInput (serum ascites : ExactRat) : Option SaagInput :=
  if (ExactRat.ofJsonNum minimumSerumAlbumin).le serum && serum.le (.ofJsonNum maximumAlbumin) &&
      (ExactRat.ofNat 0).le ascites && ascites.le (.ofJsonNum maximumAlbumin) then
    some ⟨serum, ascites⟩
  else none

def parseInput (input : Value) : Option SaagInput := do
  let serum ← input.getNum? "serumAlbuminGdl"
  let ascites ← input.getNum? "ascitesAlbuminGdl"
  validateInput (.ofJsonNum serum) (.ofJsonNum ascites)

def albuminGradient (input : SaagInput) : ExactRat :=
  input.serumAlbuminGdl.sub input.ascitesAlbuminGdl

def portalHypertensionPattern (gradient : ExactRat) : Bool :=
  portalHypertensionCutoffGdl.le gradient

def calculate (input : SaagInput) : SimpleClinicalResult :=
  let gradient := albuminGradient input
  let displayed := gradient.roundToJsonNum 2
  let high := portalHypertensionPattern gradient
  let pattern := if high then
      "gradiente alto (≥1,1 g/dL), sugere ascite associada à hipertensão portal"
    else
      "gradiente baixo (<1,1 g/dL), sugere investigar etiologias sem hipertensão portal"
  { title := "GASA"
    value := .num displayed
    unit := some "g/dL"
    tone := .info
    metrics := some #[
      { label := "Padrão pelo ponto de corte"
        value := .str (if high then "alto gradiente" else "baixo gradiente") }
    ]
    interpretation :=
      { severity := .none
        summary := s!"GASA {displayed.toString} g/dL: {pattern}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Integre o gradiente com proteína total do líquido, citologia, cultura, contexto clínico e hipótese etiológica."
        ]
        warnings := #[
          { level := .caution
            message := "Calcule com albumina sérica e ascítica colhidas no mesmo período; coletas não pareadas podem distorcer o gradiente." },
          { level := .info
            message := "O GASA classifica o mecanismo da ascite, mas não determina sozinho a etiologia nem a gravidade do paciente." }
        ] }
    extraFields := #[
      ("saagGdl", .num displayed),
      ("portalHypertensionPattern", .bool high)
    ] }

theorem validated_input_within_bounds (serum ascites : ExactRat) (input : SaagInput)
    (h : validateInput serum ascites = some input) :
    (ExactRat.ofJsonNum minimumSerumAlbumin).leProp input.serumAlbuminGdl ∧
    input.serumAlbuminGdl.leProp (.ofJsonNum maximumAlbumin) ∧
    (ExactRat.ofNat 0).leProp input.ascitesAlbuminGdl ∧ input.ascitesAlbuminGdl.leProp (.ofJsonNum maximumAlbumin) := by
  unfold validateInput at h
  split at h
  · rename_i bounds
    injection h with sameInput
    subst input
    simpa [Bool.and_eq_true, ExactRat.le_iff_leProp, and_assoc] using bounds
  · contradiction

theorem negative_gradient_iff (input : SaagInput) :
    (albuminGradient input).num < 0 ↔ input.serumAlbuminGdl.ltProp input.ascitesAlbuminGdl := by
  simp only [albuminGradient, ExactRat.sub, ExactRat.ltProp]
  omega

theorem result_classifies_exact_gradient (input : SaagInput) :
    (calculate input).extraFields[1]? = some ("portalHypertensionPattern", Value.bool true) ↔
      portalHypertensionCutoffGdl.leProp (albuminGradient input) := by
  simp [calculate, portalHypertensionPattern, ExactRat.le_iff_leProp]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "accepted_albumins_within_input_bounds",
      "exact_gradient_is_negative_iff_ascitic_albumin_exceeds_serum",
      "result_classifies_exact_gradient_before_display_rounding"
    ]
    unverifiedScope := #[
      "Individual diagnosis and applicability require clinical evaluation."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe albumina sérica e albumina do líquido ascítico em g/dL."
  | some parsed => okEnvelope calculatorId clinicalVersion verification (calculate parsed).toJson

private def albuminSchema (minimum : JsonNum) : Value :=
  .obj #[("type", .str "number"), ("minimum", .num minimum), ("maximum", .num maximumAlbumin)]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Runyon BA, et al. Ann Intern Med. 1992;117(3):215-220. DOI:10.7326/0003-4819-117-3-215."
        url := "https://doi.org/10.7326/0003-4819-117-3-215"
        version := "1992" },
      { id := "ref-2"
        citation := "Hoefs JC. J Lab Clin Med. 1983;102(2):260-273. https://pubmed.ncbi.nlm.nih.gov/6864073/"
        url := "https://pubmed.ncbi.nlm.nih.gov/6864073/"
        version := "1983" },
      { id := "ref-3"
        citation := "AASLD Liver Fellow Network. Why Timing Matters: Paracentesis on Admission for Cirrhosis with Ascites. 2025. https://www.aasld.org/liver-fellow-network/core-series/why-series/why-timing-matters-paracentesis-admission-cirrhosis"
        url := "https://www.aasld.org/liver-fellow-network/core-series/why-series/why-timing-matters-paracentesis-admission-cirrhosis"
        version := "2025" },
      { id := "ref-4"
        citation := "EBSERH/HC-UFTM. Protocolo: Manejo de ascite e suas complicações. Versão 2, 2023."
        url := "https://www.gov.br/ebserh-e-covid-19-confira-a-situacao-nos-hospitais-universitarios-federais-em-29-de-maio/pt-br/hospitais-universitarios/regiao-sudeste/hc-uftm/documentos/protocolos-assistenciais/PRT.CPAM.027ManejodeasciteesuascomplicaesDescompensaodocirrticoemascitenaSaladeUrgnciaverso2.pdf"
        version := "2023" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Gradiente de albumina soro-ascite (GASA/SAAG). Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/gradiente-de-abumina-soro-ascite-gasa.md", sha256 := "559ae3a2b86a339ab2888b1da83f34f9f43fd38e5e157187c330be9fe6b6da92" } }
    ]
    claims := #[
      { id := "albumin-gradient"
        kind := .formula
        statement := "SAAG é albumina sérica menos albumina ascítica na mesma unidade g/dL; um resultado negativo é preservado."
        sources := #[{ sourceId := "ref-3", locator := "AASLD, Etiology of Ascites: subtração da albumina ascítica da sérica" }, { sourceId := "ref-1", locator := "Runyon 1992, métodos e resultados, pares de amostras" }]
        declarations := #["MedCalc.Calculators.Saag.albuminGradient", "MedCalc.Calculators.Saag.calculate"]
        theorems := #["MedCalc.Calculators.Saag.negative_gradient_iff"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: ordem da subtração e unidade g/dL. Um resultado negativo é consequência aritmética possível quando a albumina ascítica supera a sérica." },
      { id := "portal-pattern"
        kind := .classification
        statement := "Gradiente ≥1,1 g/dL sugere padrão associado à hipertensão portal; o resultado não estabelece a etiologia da ascite sozinho."
        sources := #[{ sourceId := "ref-3", locator := "AASLD, Etiology of Ascites: SAAG ≥1.1 g/dL" }, { sourceId := "ref-4", locator := "Protocolo HC-UFTM, versão 2, agosto 2023, p. 4/10, GASA ≥1,1 g/dL" }]
        declarations := #["MedCalc.Calculators.Saag.portalHypertensionPattern", "MedCalc.Calculators.Saag.calculate"]
        theorems := #["MedCalc.Calculators.Saag.result_classifies_exact_gradient"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: as duas fontes incluem 1,1 no padrão de hipertensão portal. O resultado não distingue sozinho causas como cirrose e insuficiência cardíaca." },
      { id := "sample-domain"
        kind := .domain
        statement := "A entrada requer albumina sérica de 0,1–8 e ascítica de 0–8 g/dL; esses limites são guardas, e coleta/contexto devem ser confirmados fora da fórmula."
        sources := #[{ sourceId := "documentation-1", locator := "Cálculo e interpretação" }]
        declarations := #["MedCalc.Calculators.Saag.validateInput", "MedCalc.Calculators.Saag.parseInput"]
        theorems := #["MedCalc.Calculators.Saag.validated_input_within_bounds"]
        support := .projectDecision
        notes := "Os limites de albumina foram escolhidos como guardas de entrada para reduzir erros de unidade e valores extremos. Não representam intervalos de normalidade nem limites de validação publicados; o módulo não confirma sincronismo da coleta, método laboratorial ou etiologia da ascite." }
    ]
    publicDocs := #[
      { toolId := some "gradiente-de-abumina-soro-ascite-gasa"
        method := "Gradiente de albumina soro-ascite."
        population := "Avaliação de mecanismo fisiopatológico da ascite."
        variant := "GASA/SAAG com limite inclusivo ≥1,1. O identificador histórico contém erro ortográfico preservado."
        calculation := "GASA = albumina sérica − albumina ascítica. A classificação usa a diferença decimal exata e o resultado é exibido com duas casas. Gradiente negativo é preservado."
        thresholds := "≥1,1 g/dL sugere hipertensão portal; <1,1 g/dL sugere outras causas."
        interpretation := "Não determina sozinho causa específica ou gravidade."
        limitations := "Integrar proteínas, celularidade/cultura, citologia e quadro clínico; amostras não pareadas distorcem resultado."
        inputs := #[
          { label := "Albumina sérica e ascítica", unit := "g/dL", notes := some "Mesmo período; sérica 0,1–8 e ascítica 0–8" }
        ]
        sources := #[
          { id := "runyon1992"
            reference := .publicContext "Runyon BA, et al. Ann Intern Med. 1992;117:215–220." (some "https://pubmed.ncbi.nlm.nih.gov/1616215/")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário sobre comparação do gradiente com conceito exsudato/transudato consultado; definição operacional complementada por página oficial AASLD." },
          { id := "aasld-saag2025"
            reference := .evidence "ref-3" (some "AASLD Liver Fellow Network. Why Timing Matters: Paracentesis on Admission for Cirrhosis with Ascites. 2025.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Fórmula albumina sérica menos ascítica e limiar inclusivo ≥1,1 g/dL conferidos na página oficial." },
          { id := "hc-uftm"
            reference := .evidence "ref-4" (some "EBSERH/HC-UFTM. PRT.CPAM.027, versão 2, agosto de 2023, p. 4.") none
            role := "definition"
            supports := #["thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "GASA ≥1,1 g/dL indica hipertensão portal na avaliação inicial da ascite." }
        ]
        correspondence :=
          { status := "matched"
            summary := "A subtração e o limite inclusivo de 1,1 g/dL coincidem com a AASLD e o protocolo do HC-UFTM. A classificação sugere um mecanismo fisiopatológico." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "GASA"
    category := "gastro-hepatology"
    description := "Calcula o gradiente de albumina soro-ascite e classifica o padrão de hipertensão portal em 1,1 g/dL"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Runyon BA, et al. Ann Intern Med. 1992;117(3):215-220. DOI:10.7326/0003-4819-117-3-215.",
      "Hoefs JC. J Lab Clin Med. 1983;102(2):260-273. https://pubmed.ncbi.nlm.nih.gov/6864073/",
      "AASLD Liver Fellow Network. Why Timing Matters: Paracentesis on Admission for Cirrhosis with Ascites. 2025. https://www.aasld.org/liver-fellow-network/core-series/why-series/why-timing-matters-paracentesis-admission-cirrhosis",
      "EBSERH/HC-UFTM. Protocolo: Manejo de ascite e suas complicações. Versão 2, 2023."
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("required", .arr #[.str "serumAlbuminGdl", .str "ascitesAlbuminGdl"]),
      ("properties", .obj #[
        ("serumAlbuminGdl", albuminSchema minimumSerumAlbumin),
        ("ascitesAlbuminGdl", albuminSchema (JsonNum.ofNat 0))
      ])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
     ("saagGdl", Schema.number),
     ("portalHypertensionPattern", Schema.boolean)
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Saag
