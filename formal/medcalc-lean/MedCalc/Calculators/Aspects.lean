module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Aspects

open MedCalc.Json MedCalc.Types

def calculatorId := "tc-precoce-aspects"
def clinicalVersion := "1.1.0"

structure Region where
  key : String
  label : String

def regions : Vector Region 10 := #v[
  ⟨"hasCaudateChange", "Caudado"⟩,
  ⟨"hasLentiformChange", "Núcleo lentiforme"⟩,
  ⟨"hasInternalCapsuleChange", "Cápsula interna"⟩,
  ⟨"hasInsulaChange", "Ínsula"⟩,
  ⟨"hasM1Change", "M1"⟩,
  ⟨"hasM2Change", "M2"⟩,
  ⟨"hasM3Change", "M3"⟩,
  ⟨"hasM4Change", "M4"⟩,
  ⟨"hasM5Change", "M5"⟩,
  ⟨"hasM6Change", "M6"⟩
]

abbrev Input := Vector Bool 10

def parseInput (json : Value) : Option Input :=
  regions.mapM fun region => json.getBool? region.key

def affectedRegions (input : Input) : Nat := input.count true

def score (input : Input) : Nat := 10 - affectedRegions input

theorem affected_regions_bounded (input : Input) : affectedRegions input ≤ 10 :=
  Vector.count_le_size

theorem score_and_affected_regions_sum_to_ten (input : Input) :
    score input + affectedRegions input = 10 := by
  exact Nat.sub_add_cancel (affected_regions_bounded input)

theorem score_bounded (input : Input) : score input ≤ 10 :=
  Nat.sub_le 10 (affectedRegions input)

theorem one_point_lost_per_newly_affected_region
    (input : Input) (index : Nat) (inRange : index < 10) (notAffected : input[index] = false) :
    score (input.set index true) + 1 = score input := by
  have changed : affectedRegions (input.set index true) = affectedRegions input + 1 := by
    simp [affectedRegions, Vector.count_set inRange, notAffected]
  have before := score_and_affected_regions_sum_to_ten input
  have after := score_and_affected_regions_sum_to_ten (input.set index true)
  omega

inductive ExtentBand where
  | limited | intermediate | extensive
  deriving DecidableEq

def classify (points : Nat) : ExtentBand :=
  if 8 ≤ points then .limited
  else if 6 ≤ points then .intermediate
  else .extensive

def ExtentBand.key : ExtentBand → String
  | .limited => "limited"
  | .intermediate => "intermediate"
  | .extensive => "extensive"

def ExtentBand.label : ExtentBand → String
  | .limited => "alterações limitadas"
  | .intermediate => "alterações intermediárias"
  | .extensive => "alterações extensas"

def ExtentBand.severity : ExtentBand → Severity
  | .limited => .low
  | .intermediate => .moderate
  | .extensive => .high

def ExtentBand.tone : ExtentBand → Tone
  | .limited => .success
  | .intermediate => .warning
  | .extensive => .danger

theorem presentation_band_thresholds (points : Nat) :
    (classify points = .limited ↔ 8 ≤ points) ∧
    (classify points = .intermediate ↔ 6 ≤ points ∧ points < 8) ∧
    (classify points = .extensive ↔ points < 6) := by
  by_cases limited : 8 ≤ points
  · have atLeastSix : 6 ≤ points := by omega
    simp [classify, limited, atLeastSix, Nat.not_lt_of_ge]
  · by_cases intermediate : 6 ≤ points
    · simp [classify, limited, intermediate, Nat.not_lt_of_ge, Nat.lt_of_not_ge]
    · simp [classify, limited, intermediate, Nat.lt_of_not_ge]

def breakdownItem (region : Region) (affected : Bool) : BreakdownItem :=
  { label := region.label
    value := .str (if affected then "sim" else "não")
    points := some (JsonNum.ofInt (if affected then -1 else 0)) }

def calculate (input : Input) : SimpleClinicalResult :=
  let affected := affectedRegions input
  let points := score input
  let band := classify points
  { title := "ASPECTS"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Regiões com alteração precoce", value := .num (JsonNum.ofNat affected), unit := some "/10" }
    ]
    breakdown := some (regions.zipWith breakdownItem input).toArray
    interpretation :=
      { severity := band.severity
        summary := s!"ASPECTS {points}/10: {band.label} no território da ACM."
        recommendationLevel := .consider
        recommendations := #[
          "Use junto com tempo de início, NIHSS, oclusão vascular, perfusão, contraindicações e protocolo local de reperfusão."
        ]
        warnings := #[
          { level := .caution
            message := "ASPECTS clássico depende de TC sem contraste de boa qualidade e da interpretação do hemisfério sintomático por avaliador treinado; não se aplica diretamente à circulação posterior (pc-ASPECTS), CTA ou perfusão." },
          { level := .info
            message := "O escore é descritivo e não define trombólise ou trombectomia isoladamente. O PCDT brasileiro usa ASPECTS <6 como exclusão para trombectomia até 8 horas, enquanto a diretriz AHA/ASA 2026 ampliou a elegibilidade de pacientes selecionados com ASPECTS 3–5; siga o protocolo vigente do serviço." }
        ] }
    extraFields := #[
      ("score", Value.ofNat points),
      ("affectedRegions", Value.ofNat affected),
      ("extentBand", .str band.key)
    ] }

theorem no_band_determines_treatment (input : Input) :
    (calculate input).interpretation.recommendationLevel = .consider := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "affected_regions_and_score_bounded_by_ten",
      "score_equals_ten_minus_the_affected_region_count",
      "one_point_lost_per_newly_affected_region",
      "descriptive_band_thresholds_at_six_and_eight",
      "all_bands_require_clinical_context"
    ]
    unverifiedScope := #[
      "Interpretation of early changes on noncontrast CT and selection for reperfusion are outside the proofs.",
      "The 0–5, 6–7 and 8–10 bands describe extent in the interface. They are distinct from the Brazilian PCDT and AHA/ASA treatment pathways."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe presença ou ausência de alteração em todas as 10 regiões ASPECTS."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Barber PA, et al. Lancet. 2000;355(9216):1670-1674. DOI: 10.1016/S0140-6736(00)02237-6"
        url := "https://doi.org/10.1016/S0140-6736(00)02237-6"
        version := "2000" },
      { id := "reference-2"
        citation := "Ministério da Saúde (Brasil). PCDT do AVC isquêmico agudo, Portaria Conjunta SAES/SECTICS nº 29/2023, seção 5. https://www.gov.br/saude/pt-br/assuntos/pcdt/a/acidente-vascular-cerebral-isquemico-agudo/view"
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/a/acidente-vascular-cerebral-isquemico-agudo/view"
        version := "2023" },
      { id := "reference-3"
        citation := "Prabhakaran S, et al. Stroke. 2026;57:e316–e436, seção 4.7.2. DOI: 10.1161/STR.0000000000000513"
        url := "https://doi.org/10.1161/STR.0000000000000513"
        version := "2026" },
      { id := "aspects-technique"
        citation := "Pexman JHW, Barber PA, et al. Use of the Alberta Stroke Program Early CT Score (ASPECTS) for assessing CT scans in patients with acute stroke. AJNR. 2001;22:1534–1542. PMID 11559501."
        url := "https://www.ajnr.org/content/22/8/1534"
        version := "2001" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: docs/clinical-references/medcalc/references/tc-precoce-aspects.md. Interpretação documentada; não é a publicação científica original."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/tc-precoce-aspects.md", sha256 := "7700e3923b92f849c21714843ebcdfed984f455c96f014bf6b576049c8b365d7" } }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "ASPECTS começa em 10 e subtrai 1 por cada região afetada entre dez territórios definidos; total 0–10."
        sources := #[{ sourceId := "aspects-technique", locator := "p. 1535, Figure 1A–B e Methods, ASPECTS calculation" }]
        declarations := #["MedCalc.Calculators.Aspects.regions", "MedCalc.Calculators.Aspects.affectedRegions", "MedCalc.Calculators.Aspects.score"]
        theorems := #["MedCalc.Calculators.Aspects.affected_regions_bounded", "MedCalc.Calculators.Aspects.score_and_affected_regions_sum_to_ten", "MedCalc.Calculators.Aspects.score_bounded", "MedCalc.Calculators.Aspects.one_point_lost_per_newly_affected_region"]
        support := .sourceVerified
        notes := "O grupo criador descreve o desconto de um ponto para cada região da ACM com alteração precoce na TC sem contraste. A figura identifica cabeça do caudado, lentiforme, cápsula interna, ínsula e M1–M6." },
      { id := "classification-1"
        kind := .classification
        statement := "O app apresenta extensão limitada em 8–10, intermediária em 6–7 e extensa em 0–5; essas faixas visuais não decidem reperfusão."
        sources := #[{ sourceId := "documentation-1", locator := "Faixas de apresentação" }]
        declarations := #["MedCalc.Calculators.Aspects.classify", "MedCalc.Calculators.Aspects.calculate"]
        theorems := #["MedCalc.Calculators.Aspects.presentation_band_thresholds", "MedCalc.Calculators.Aspects.no_band_determines_treatment"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente. Elegibilidade para trombólise ou trombectomia depende do protocolo, imagem e contexto; não é validada pela classificação visual." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "A interpretação conserva contexto do PCDT brasileiro e da diretriz AHA/ASA, sem usar ASPECTS isoladamente para decidir tratamento."
        sources := #[{ sourceId := "reference-2", locator := "Seção 5.2: critérios de exclusão para trombectomia mecânica, janela de até oito horas" }, { sourceId := "reference-3", locator := "Seção 4.7.2, recomendações de trombectomia em adultos, ASPECTS 3–5, janela de 6–24 h" }]
        declarations := #["MedCalc.Calculators.Aspects.calculate"]
        theorems := #["MedCalc.Calculators.Aspects.no_band_determines_treatment"]
        support := .sourceVerified
        notes := "O PCDT usa ASPECTS <6 em TC na janela de até oito horas. A AHA/ASA recomenda trombectomia em candidatos selecionados com ASPECTS 3–5, oclusão proximal e outros critérios clínicos e de imagem. Nenhuma regra de elegibilidade é calculada pelo app." }
    ]
    publicDocs := #[
      { method := "ASPECTS clássico em TC sem contraste do hemisfério sintomático."
        population := "AVC isquêmico anterior no território da artéria cerebral média."
        variant := "ASPECTS clássico de dez regiões, sem automatização de imagem."
        calculation := "10 menos o número de regiões com alteração isquêmica precoce; total 0–10."
        thresholds := "Runtime: 8–10 limitado, 6–7 intermediário, 0–5 extenso. Essas bandas são descritivas e não o critério original de tratamento."
        interpretation := "Interpretar com tempo, oclusão, função prévia e protocolo de reperfusão; não calcula elegibilidade."
        limitations := "Depende de técnica e examinador; não pc-ASPECTS, CTA ou perfusão. Diretrizes contemporâneas admitem cenários selecionados de núcleo grande, portanto não excluir tratamento só por escore baixo."
        inputs := #[
          { label := "Caudado, lentiforme, cápsula interna, ínsula, M1–M6", unit := "dez respostas explícitas" }
        ]
        sources := #[
          { id := "barber2000"
            reference := .publicContext "Barber et al. Lancet. 2000;355:1670–1674." (some "https://pubmed.ncbi.nlm.nih.gov/10905241/")
            role := "definition"
            supports := #["method", "population", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Coorte original de AVC isquêmico submetida a TC precoce." },
          { id := "pexman2001"
            reference := .evidence "aspects-technique" (some "Pexman et al. AJNR. 2001;22:1534–1542.") none
            role := "definition"
            supports := #["inputs", "calculation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Método e figura 1, p. 1535. Conta uma vez cada território alterado entre caudado, lentiforme, cápsula interna, ínsula e M1–M6." },
          { id := "aha2026"
            reference := .evidence "reference-3" (some "Prabhakaran et al. AHA/ASA Guideline for the Early Management of Patients With Acute Ischemic Stroke. 2026.") none
            role := "context"
            supports := #["interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A seção 4.7.2 abrange trombectomia em pacientes selecionados com ASPECTS 3–5, conforme oclusão, tempo e contexto clínico." }
        ]
        correspondence :=
          { status := "matched"
            summary := "As dez regiões e o desconto de um ponto foram conferidos na publicação técnica dos autores. As faixas descritivas exibidas são agrupamentos do aplicativo." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore de TC Precoce (ASPECTS)"
    category := "neurology-stroke-coma"
    description := "Calcula o ASPECTS clássico em TC sem contraste do território da ACM; não substitui seleção de reperfusão"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Barber PA, et al. Lancet. 2000;355(9216):1670-1674. DOI: 10.1016/S0140-6736(00)02237-6",
      "Ministério da Saúde (Brasil). PCDT do AVC isquêmico agudo, Portaria Conjunta SAES/SECTICS nº 29/2023, seção 5. https://www.gov.br/saude/pt-br/assuntos/pcdt/a/acidente-vascular-cerebral-isquemico-agudo/view",
      "Prabhakaran S, et al. Stroke. 2026;57:e316–e436, seção 4.7.2. DOI: 10.1161/STR.0000000000000513",
      "Pexman JHW, Barber PA, et al. Use of the Alberta Stroke Program Early CT Score (ASPECTS) for assessing CT scans in patients with acute stroke. AJNR. 2001;22:1534–1542. PMID 11559501."
    ]
    inputSchemaJson := Schema.object (regions.toArray.map fun region => (region.key, Schema.boolean))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", Schema.integer),
      ("affectedRegions", Schema.integer),
      ("extentBand", Schema.stringEnum #["limited", "intermediate", "extensive"])
    ]
    scoreBands := #[
      { key := ExtentBand.extensive.key, label := ExtentBand.extensive.label,
        shortLabel := some "Extensas", min := 0, max := 5, tone := ExtentBand.extensive.tone },
      { key := ExtentBand.intermediate.key, label := ExtentBand.intermediate.label,
        shortLabel := some "Interm.", min := 6, max := 7, tone := ExtentBand.intermediate.tone },
      { key := ExtentBand.limited.key, label := ExtentBand.limited.label,
        shortLabel := some "Limitadas", min := 8, max := 10, tone := ExtentBand.limited.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Aspects
