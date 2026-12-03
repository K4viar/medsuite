module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.CcsAngina

open MedCalc.Json MedCalc.Types

def calculatorId := "graduacao-na-angina-de-peito-ccs"
def clinicalVersion := "1.1.0"

inductive AnginaClass where
  | i | ii | iii | iv
  deriving DecidableEq

def AnginaClass.code : AnginaClass → String
  | .i => "I"
  | .ii => "II"
  | .iii => "III"
  | .iv => "IV"

def AnginaClass.number : AnginaClass → Nat
  | .i => 1
  | .ii => 2
  | .iii => 3
  | .iv => 4

def AnginaClass.summary : AnginaClass → String
  | .i => "Angina apenas com esforço físico intenso, rápido ou prolongado; atividade comum não provoca sintomas."
  | .ii => "Limitação leve: angina com esforço moderado, como subir escadas ou andar rápido."
  | .iii => "Limitação importante: angina com esforço leve, como caminhar um quarteirão em ritmo habitual."
  | .iv => "Angina em repouso ou com qualquer nível de atividade física."

def classes : Array AnginaClass := #[.i, .ii, .iii, .iv]

def parseClass (code : String) : Option AnginaClass :=
  classes.find? (·.code == code)

def calculate (anginaClass : AnginaClass) : SimpleClinicalResult :=
  let number := JsonNum.ofNat anginaClass.number
  let (severity, tone) : Severity × Tone := match anginaClass with
    | .i | .ii => (.low, .info)
    | .iii => (.moderate, .warning)
    | .iv => (.high, .danger)
  { title := "CCS angina"
    value := .str ("Classe " ++ anginaClass.code)
    tone := tone
    metrics := some #[{ label := "Classe CCS", value := .num number }]
    interpretation :=
      { severity := severity
        summary := anginaClass.summary
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use a classe CCS junto com estabilidade dos sintomas, ECG/troponina quando indicados e risco cardiovascular global."
        ]
        warnings := #[
          { level := .caution
            message := "Dor torácica nova, progressiva, prolongada ou em repouso exige avaliação clínica urgente." },
          { level := .info
            message := "A classe CCS descreve limitação funcional por angina; não confirma doença coronariana e não distingue síndrome crônica de síndrome coronariana aguda." }
        ] }
    extraFields := #[("anginaClass", .str anginaClass.code), ("classNumber", .num number)] }

theorem source_class_order :
    AnginaClass.i.number = 1 ∧ AnginaClass.ii.number = 2 ∧
    AnginaClass.iii.number = 3 ∧ AnginaClass.iv.number = 4 := by decide

theorem parse_class_code (c : AnginaClass) : parseClass c.code = some c := by
  cases c <;> decide

theorem class_alone_has_no_recommendation (c : AnginaClass) :
    (calculate c).interpretation.recommendationLevel = .notApplicable := by
  cases c <;> rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["ccs_class_order_i_through_iv", "all_class_codes_round_trip", "no_class_alone_determines_management"]
    unverifiedScope := #["The clinician selects the class from symptoms. The Portuguese descriptions and clinical guidance are outside the formal proofs."] }

def evaluateJson (input : Value) : Value :=
  match (input.getStr? "anginaClass").bind parseClass with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Selecione uma classe CCS válida."
  | some c => okEnvelope calculatorId clinicalVersion verification (calculate c).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "chest-pain-2025"
        citation := "Barros e Silva PGM, et al. Diretriz Brasileira de Atendimento à Dor Torácica na Unidade de Emergência. Arq Bras Cardiol. 2025;122:e20250620."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC12981354/"
        version := "SBC, 2025" },
      { id := "reference-1"
        citation := "Canadian Cardiovascular Society. Grading of angina pectoris. Quadro da CCS baseado em Campeau L, Circulation 1976;54:522–523. https://ccs.ca/wp-content/uploads/2020/12/Ang_Gui_1976.pdf"
        url := "https://ccs.ca/wp-content/uploads/2020/12/Ang_Gui_1976.pdf"
        version := "Reprodução institucional dos quatro graus da classificação de 1976" },
      { id := "reference-2"
        citation := "Diretriz de Síndrome Coronariana Crônica – 2025, quadro 3. DOI: 10.36660/abc.20250619"
        url := "https://doi.org/10.36660/abc.20250619"
        version := "2025" },
      { id := "reference-3"
        citation := "2024 ESC Guidelines for the management of chronic coronary syndromes, table 5. DOI: 10.1093/eurheartj/ehae177"
        url := "https://doi.org/10.1093/eurheartj/ehae177"
        version := "2024" },
      { id := "reference-4"
        citation := "2023 AHA/ACC Guideline for Chronic Coronary Disease. DOI: 10.1016/j.jacc.2023.04.003"
        url := "https://doi.org/10.1016/j.jacc.2023.04.003"
        version := "2023" }
    ]
    claims := #[
      { id := "classification-1"
        kind := .classification
        statement := "CCS I–IV representa limitação funcional progressiva por angina: esforço intenso, limitação leve, importante e sintomas em repouso ou com qualquer atividade."
        sources := #[{ sourceId := "reference-1", locator := "Canadian Cardiovascular Society, Grading of angina pectoris, quatro linhas Grade I–IV" }]
        declarations := #["MedCalc.Calculators.CcsAngina.AnginaClass.number", "MedCalc.Calculators.CcsAngina.AnginaClass.summary", "MedCalc.Calculators.CcsAngina.classes"]
        theorems := #["MedCalc.Calculators.CcsAngina.source_class_order"]
        support := .sourceVerified
        notes := "A tabela da CCS descreve esforço extenuante no grau I, limitação leve no II, limitação acentuada no III e incapacidade de realizar atividade sem desconforto no IV. Angina em repouso pode ocorrer no grau IV." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "A classe não diagnostica doença coronariana nem distingue quadro estável de agudo; sintomas novos, progressivos, prolongados ou em repouso exigem avaliação própria."
        sources := #[{ sourceId := "reference-1", locator := "CCS, Grade IV, sintomas em repouso podem estar presentes" }, { sourceId := "chest-pain-2025", locator := "SBC 2025, seções 2–4, sintomas e abordagem de dor torácica aguda na emergência" }]
        declarations := #["MedCalc.Calculators.CcsAngina.calculate"]
        theorems := #["MedCalc.Calculators.CcsAngina.class_alone_has_no_recommendation"]
        support := .sourceVerified
        notes := "A escala descreve limitação funcional. A diretriz de dor torácica usa evolução dos sintomas, ECG, troponina e contexto clínico para avaliar apresentações agudas." }
    ]
    publicDocs := #[
      { method := "Classificação funcional CCS da angina em quatro níveis."
        population := "Pessoas com sintomas anginosos em avaliação funcional; não diagnostica DAC."
        variant := "CCS/Campeau 1976 com descrições abreviadas em português."
        calculation := "Retorna a classe escolhida: I esforço intenso; II limitação leve; III limitação importante; IV sintomas com qualquer atividade ou em repouso. Não soma componentes."
        thresholds := "Classes I–IV; a implementação não oferece classe 0."
        interpretation := "Descreve impacto dos sintomas; integra estabilidade e investigação indicada."
        limitations := "Dor nova, progressiva, prolongada ou em repouso exige avaliação urgente. A UI resume as descrições de distâncias e escadas da tabela oficial."
        inputs := #[
          { label := "Classe CCS", unit := "I–IV", notes := some "Seleção clínica explícita" }
        ]
        sources := #[
          { id := "ccs1976"
            reference := .evidence "reference-1" (some "Canadian Cardiovascular Society. Grading of angina pectoris, após Campeau1976.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela oficial CCS, Grade I–IV: esforço extenuante, limitação leve, acentuada e incapacidade para atividade, com possibilidade de sintomas em repouso." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Graus I a IV conferidos na tabela oficial da CCS. A avaliação de sintomas agudos é uma questão clínica distinta da classe funcional." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Graduação CCS da angina"
    category := "cardiovascular"
    description := "Classificação funcional da angina pela Canadian Cardiovascular Society, com contexto clínico atual"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Barros e Silva PGM, et al. Diretriz Brasileira de Atendimento à Dor Torácica na Unidade de Emergência. Arq Bras Cardiol. 2025;122:e20250620.",
      "Canadian Cardiovascular Society. Grading of angina pectoris. Quadro da CCS baseado em Campeau L, Circulation 1976;54:522–523. https://ccs.ca/wp-content/uploads/2020/12/Ang_Gui_1976.pdf",
      "Diretriz de Síndrome Coronariana Crônica – 2025, quadro 3. DOI: 10.36660/abc.20250619",
      "2024 ESC Guidelines for the management of chronic coronary syndromes, table 5. DOI: 10.1093/eurheartj/ehae177",
      "2023 AHA/ACC Guideline for Chronic Coronary Disease. DOI: 10.1016/j.jacc.2023.04.003"
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("required", .arr #[.str "anginaClass"]),
      ("properties", .obj #[("anginaClass", .obj #[
        ("type", .str "string"), ("enum", .arr (classes.map fun c => .str c.code))
      ])])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
     ("anginaClass", Schema.stringEnum (classes.map AnginaClass.code)),
     ("classNumber", Schema.integer)
    ] (valueSchema := Schema.string)
    evaluate := evaluateJson }

end MedCalc.Calculators.CcsAngina
