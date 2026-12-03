module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Ecog

open MedCalc.Json MedCalc.Types

def calculatorId := "performance-ecog"
def clinicalVersion := "1.1.0"

inductive Grade where
  | fullyActive | lightWork | selfCare | limitedSelfCare | completelyDisabled | deceased
  deriving DecidableEq

def Grade.number : Grade → Nat
  | .fullyActive => 0
  | .lightWork => 1
  | .selfCare => 2
  | .limitedSelfCare => 3
  | .completelyDisabled => 4
  | .deceased => 5

def gradeCodes : Array (String × Grade) :=
  #[("0", .fullyActive), ("1", .lightWork), ("2", .selfCare),
    ("3", .limitedSelfCare), ("4", .completelyDisabled), ("5", .deceased)]

def parseGrade (code : String) : Option Grade :=
  ((gradeCodes.find? (·.1 == code)).map Prod.snd)

def deceasedContext : String :=
  "ECOG 5 representa óbito; não use este valor como escore funcional de uma pessoa viva."

def calculate (grade : Grade) : SimpleClinicalResult :=
  let score := JsonNum.ofNat grade.number
  let (summary, severity, tone) : String × Severity × Tone := match grade with
    | .fullyActive =>
      ("Totalmente ativo, capaz de manter as atividades pré-doença sem restrição.", .none, .success)
    | .lightWork =>
      ("Restrito para atividade física extenuante, mas deambulando e capaz de trabalho leve ou sedentário.", .low, .info)
    | .selfCare =>
      ("Ambulatorial e capaz de todo autocuidado, mas incapaz de qualquer atividade laboral; fora do leito mais da metade do período de vigília.",
        .moderate, .warning)
    | .limitedSelfCare =>
      ("Capaz apenas de autocuidado limitado; confinado ao leito ou cadeira mais da metade do período de vigília.",
        .high, .danger)
    | .completelyDisabled =>
      ("Completamente incapacitado; não realiza autocuidado e está totalmente confinado ao leito ou cadeira.",
        .critical, .danger)
    | .deceased => ("Óbito.", .critical, .danger)
  { title := "ECOG"
    value := .num score
    tone := tone
    metrics := some #[{ label := "Performance status", value := .str ("ECOG " ++ toString grade.number) }]
    interpretation :=
      { severity := severity
        summary := summary
        recommendationLevel := .notApplicable
        recommendations := #[
          if grade = .deceased then deceasedContext
          else "Use performance status para comunicar funcionalidade e apoiar elegibilidade terapêutica junto ao contexto clínico."
        ]
        warnings := #[
          { level := .info
            message := "A classificação deve refletir o estado atual e pode variar conforme observador e intercorrências agudas." },
          { level := .caution
            message := "O ECOG-PS foi desenvolvido para performance status em oncologia. ECOG e Karnofsky são instrumentos distintos e não intercambiáveis; equivalências publicadas são apenas aproximadas. Não use o escore isoladamente para definir elegibilidade terapêutica ou prognóstico." }
        ] }
    extraFields := #[("score", .num score)] }

theorem source_grade_mapping :
    Grade.fullyActive.number = 0 ∧ Grade.lightWork.number = 1 ∧ Grade.selfCare.number = 2 ∧
    Grade.limitedSelfCare.number = 3 ∧ Grade.completelyDisabled.number = 4 ∧
    Grade.deceased.number = 5 := by decide

theorem input_codes_match_grades :
    parseGrade "0" = some .fullyActive ∧ parseGrade "1" = some .lightWork ∧ parseGrade "2" = some .selfCare ∧
    parseGrade "3" = some .limitedSelfCare ∧ parseGrade "4" = some .completelyDisabled ∧
    parseGrade "5" = some .deceased := by decide

theorem deceased_iff_not_in_living_range (grade : Grade) :
    grade = .deceased ↔ ¬ grade.number ≤ 4 := by
  cases grade <;> decide

theorem grade_five_has_deceased_context (grade : Grade) :
    (calculate grade).interpretation.recommendations = #[deceasedContext] ↔ grade.number = 5 := by
  cases grade <;> decide

theorem grade_alone_has_no_treatment_recommendation (grade : Grade) :
    (calculate grade).interpretation.recommendationLevel = .notApplicable := by
  cases grade <;> rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "ecog_acrin_status_to_grade_mapping_0_through_5",
      "input_codes_match_source_grades",
      "living_grade_range_0_through_4",
      "deceased_context_iff_grade_5",
      "no_grade_alone_determines_management"
    ]
    unverifiedScope := #[
      "The clinician selects the functional status. The Portuguese descriptions and clinical guidance are outside the formal proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match (input.getStr? "score").bind parseGrade with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Selecione um ECOG válido."
  | some grade => okEnvelope calculatorId clinicalVersion verification (calculate grade).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "ECOG-ACRIN Cancer Research Group. ECOG Performance Status Scale. https://ecog-acrin.org/resources/ecog-performance-status/"
        url := "https://ecog-acrin.org/resources/ecog-performance-status/"
        version := "ECOG-ACRIN, escala publicada em 1982; página consultada em 2026-11-21" },
      { id := "reference-2"
        citation := "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro, 2022. Cuidados paliativos na prática clínica, v. 1, Quadro 3, p. 40."
        url := "https://ninho.inca.gov.br/jspui/handle/123456789/11605"
        version := "INCA, 2022, volume 1, Quadro 3, p. 40" },
      { id := "reference-3"
        citation := "Oken MM, et al. Am J Clin Oncol. 1982;5(6):649-655. DOI: 10.1097/00000421-198212000-00014"
        url := "https://doi.org/10.1097/00000421-198212000-00014"
        version := "1982" }
    ]
    claims := #[
      { id := "classification-1"
        kind := .classification
        statement := "ECOG 0–5 representa atividade plena, restrição a esforço, autocuidado com limitação laboral, autocuidado limitado, incapacidade completa e óbito; graus 2/3 distinguem tempo fora versus no leito/cadeira acima de 50%."
        sources := #[{ sourceId := "reference-1", locator := "ECOG Performance Status Scale, tabela de graus 0–5" }, { sourceId := "reference-2", locator := "Quadro 3, p. 40, versão brasileira da Eastern Cooperative Oncology Group Performance Status" }]
        declarations := #["MedCalc.Calculators.Ecog.Grade.number", "MedCalc.Calculators.Ecog.gradeCodes", "MedCalc.Calculators.Ecog.parseGrade", "MedCalc.Calculators.Ecog.calculate"]
        theorems := #["MedCalc.Calculators.Ecog.source_grade_mapping", "MedCalc.Calculators.Ecog.input_codes_match_grades", "MedCalc.Calculators.Ecog.deceased_iff_not_in_living_range"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Tabela mantida pelo grupo criador ECOG-ACRIN conferida. A escala descreve função e não decide tratamento isoladamente." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "Grau 5 conserva contexto de óbito; nenhum grau isolado gera recomendação terapêutica no resultado."
        sources := #[]
        declarations := #["MedCalc.Calculators.Ecog.deceasedContext", "MedCalc.Calculators.Ecog.calculate"]
        theorems := #["MedCalc.Calculators.Ecog.grade_five_has_deceased_context", "MedCalc.Calculators.Ecog.grade_alone_has_no_treatment_recommendation"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente." }
    ]
    publicDocs := #[
      { toolId := some "performance-ecog"
        method := "ECOG Performance Status original de 0 a 5 para descrever impacto da doença sobre atividade, autocuidado, deambulação e trabalho."
        population := "Desenvolvido para adultos com câncer e amplamente usado em oncologia. O grau deve refletir o estado funcional atual; não é uma escala geral de AVD/AIVD."
        variant := "Escala ECOG-ACRIN/WHO-Zubrod de 0–5, com descritores em português equivalentes à tabela oficial."
        calculation := "Não há soma: a pessoa é classificada no descritor que melhor corresponde ao estado funcional. 0 totalmente ativo; 1 restrição para esforço intenso, mas trabalho leve; 2 autocuidado completo e fora do leito >50% da vigília sem capacidade laboral; 3 autocuidado limitado e leito/cadeira >50%; 4 sem autocuidado, totalmente em leito/cadeira; 5 óbito."
        thresholds := "Graus discretos 0–5, sem bandas prognósticas adicionais. O runtime não converte ECOG para KPS."
        interpretation := "Use como linguagem padronizada de performance status e como uma variável dentro de decisões clínicas/protocolos apropriados. O número isolado não define tratamento, elegibilidade, prognóstico ou intensidade de cuidado."
        limitations := "Há variabilidade entre observadores e influência de intercorrências agudas. Grau 5 é óbito e não deve ser aplicado a uma pessoa viva. O módulo não afirma validação formal de uma tradução brasileira independente."
        inputs := #[
          { label := "Grau ECOG", unit := "seleção ordinal 0, 1, 2, 3, 4 ou 5" }
        ]
        sources := #[
          { id := "ecogOfficial"
            reference := .evidence "reference-1" (some "ECOG-ACRIN Cancer Research Group. ECOG Performance Status Scale.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela oficial conferida: graus 0–5 e descritores funcionais, incluindo atividade leve no grau 1, >50% da vigília fora do leito no grau 2, >50% em leito/cadeira no grau 3, ausência de autocuidado no grau 4 e óbito no grau 5." },
          { id := "oken1982"
            reference := .publicContext "Oken MM, Creech RH, Tormey DC, et al. Toxicity and response criteria of the Eastern Cooperative Oncology Group. Am J Clin Oncol. 1982;5:649–655. PMID: 7165009." (some "https://pubmed.ncbi.nlm.nih.gov/7165009/")
            role := "definition"
            supports := #["method", "population", "variant"]
            checkStatus := "metadata-checked"
            checkedOn := "2026-11-21"
            checkNote := "Publicação de 1982 identificada como fonte do ECOG PS pela página oficial ECOG-ACRIN." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os seis graus e critérios discriminantes do runtime correspondem à tabela oficial ECOG-ACRIN." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Performance ECOG"
    category := "functional-palliative"
    description := "Performance status ECOG de 0 a 5 para adultos em oncologia, com descritores ECOG-ACRIN/INCA"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "ECOG-ACRIN Cancer Research Group. ECOG Performance Status Scale. https://ecog-acrin.org/resources/ecog-performance-status/",
      "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro, 2022. Cuidados paliativos na prática clínica, v. 1, Quadro 3, p. 40.",
      "Oken MM, et al. Am J Clin Oncol. 1982;5(6):649-655. DOI: 10.1097/00000421-198212000-00014"
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("required", .arr #[.str "score"]),
      ("properties", .obj #[("score", .obj #[
        ("type", .str "string"), ("enum", .arr (gradeCodes.map fun (code, _) => .str code))
      ])])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.integer)]
    evaluate := evaluateJson }

end MedCalc.Calculators.Ecog
