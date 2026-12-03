module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Ramsay

open MedCalc.Json MedCalc.Types

def calculatorId := "ramsay-sedacao"
def clinicalVersion := "1.1.1"

inductive Grade where
  | anxiousAgitatedOrRestless
  | cooperativeOrientedAndTranquil
  | respondsToCommandsOnly
  | briskResponseToStimulus
  | sluggishResponseToStimulus
  | noResponseToStimulus
  deriving DecidableEq

def Grade.number : Grade → Nat
  | .anxiousAgitatedOrRestless => 1
  | .cooperativeOrientedAndTranquil => 2
  | .respondsToCommandsOnly => 3
  | .briskResponseToStimulus => 4
  | .sluggishResponseToStimulus => 5
  | .noResponseToStimulus => 6

def Grade.code (grade : Grade) : String :=
  String.singleton (Char.ofNat ('0'.toNat + grade.number))

def Grade.summary : Grade → String
  | .anxiousAgitatedOrRestless => "Ansioso, agitado ou inquieto."
  | .cooperativeOrientedAndTranquil => "Cooperativo, orientado e tranquilo."
  | .respondsToCommandsOnly => "Responde apenas a comandos."
  | .briskResponseToStimulus => "Resposta rápida a toque glabelar leve ou estímulo sonoro forte."
  | .sluggishResponseToStimulus => "Resposta lenta a toque glabelar leve ou estímulo sonoro forte."
  | .noResponseToStimulus => "Sem resposta a toque glabelar leve ou estímulo sonoro forte."

def grades : Array Grade := #[
  .anxiousAgitatedOrRestless, .cooperativeOrientedAndTranquil, .respondsToCommandsOnly,
  .briskResponseToStimulus, .sluggishResponseToStimulus, .noResponseToStimulus
]

def parseGrade (input : Value) : Option Grade := do
  let code ← input.getStr? "score"
  grades.find? (fun grade => grade.code == code)

def calculate (grade : Grade) : SimpleClinicalResult :=
  let score := JsonNum.ofNat grade.number
  { title := "Ramsay"
    value := .num score
    tone := .neutral
    interpretation :=
      { severity := .none
        summary := grade.summary
        recommendationLevel := .notApplicable
        recommendations := #["Use junto com alvo de sedação, analgesia, ventilação, delirium e protocolo de UTI."]
        warnings := #[
          { level := .info
            message := "A escala descreve o nível observado; não define dose, prognóstico ou alvo universal. Não converta Ramsay e RASS numericamente." },
          { level := .info
            message := "Na COVID-19 sob ventilação mecânica invasiva, a diretriz do Ministério da Saúde recomenda RASS para monitorar a sedação. Use Ramsay quando for a escala padronizada pelo serviço." }
        ] }
    metrics := some #[{ label := "Sedação", value := .str s!"Ramsay {grade.number}" }]
    extraFields := #[("score", .num score)] }

theorem original_grading :
    Grade.anxiousAgitatedOrRestless.number = 1 ∧
    Grade.cooperativeOrientedAndTranquil.number = 2 ∧
    Grade.respondsToCommandsOnly.number = 3 ∧
    Grade.briskResponseToStimulus.number = 4 ∧
    Grade.sluggishResponseToStimulus.number = 5 ∧
    Grade.noResponseToStimulus.number = 6 := by decide

theorem valid_grades_round_trip (grade : Grade) :
    parseGrade (.obj #[("score", .str grade.code)]) = some grade := by
  cases grade <;> decide

theorem score_bounds (grade : Grade) : 1 ≤ grade.number ∧ grade.number ≤ 6 := by
  cases grade <;> decide

theorem grade_has_no_treatment_recommendation (grade : Grade) :
    (calculate grade).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "original_observations_map_to_the_six_grades",
      "all_six_wire_codes_round_trip",
      "grade_bounds_one_through_six",
      "the_grade_does_not_assign_a_treatment_recommendation"
    ]
    unverifiedScope := #[
      "The clinician selects a grade from bedside observation. The Portuguese descriptions and use under local protocols are outside the proofs.",
      "The cited Ministry of Health recommendation for RASS concerns hospitalized COVID-19 patients receiving invasive ventilation."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseGrade input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Selecione um escore Ramsay válido."
  | some grade => okEnvelope calculatorId clinicalVersion verification (calculate grade).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Ramsay MAE, Savege TM, Simpson BRJ, Goodwin R. Controlled sedation with alphaxalone-alphadolone. BMJ. 1974;2(5920):656-659. DOI: 10.1136/bmj.2.5920.656. https://pmc.ncbi.nlm.nih.gov/articles/PMC1613102/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC1613102/"
        version := "BMJ, 1974, 2(5920), pp. 656–659" },
      { id := "ref-2"
        citation := "MSD Manual Professional Edition. The Ramsay Sedation Scale. https://www.msdmanuals.com/professional/multimedia/table/the-ramsay-sedation-scale"
        url := "https://www.msdmanuals.com/professional/multimedia/table/the-ramsay-sedation-scale"
        version := "MSD Manual Professional, tabela on-line The Ramsay Sedation Scale, acesso 21 nov. 2026" },
      { id := "ref-3"
        citation := "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf"
        url := "https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf"
        version := "Relatório nº 672, outubro de 2021. Capítulo 3 acolhido no Despacho do Ministro da Saúde nº 78, de 13/04/2022, item i." },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Escala de Ramsay. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/ramsay-sedacao.md", sha256 := "38f918592a7dcf7ebc3a795fef01fc266dc32b5e17f9130259f7a32f80c537db" } }
    ]
    claims := #[
      { id := "six-observed-states"
        kind := .formula
        statement := "A escala Ramsay atribui um dos seis níveis de agitação e resposta a estímulos descritos no instrumento de 1974."
        sources := #[{ sourceId := "ref-1", locator := "p. 656, Method, seleção dos pacientes e definição dos seis níveis" }, { sourceId := "ref-2", locator := "Tabela The Ramsay Sedation Scale, níveis 1–6" }]
        declarations := #["MedCalc.Calculators.Ramsay.grades", "MedCalc.Calculators.Ramsay.Grade.summary", "MedCalc.Calculators.Ramsay.Grade.number", "MedCalc.Calculators.Ramsay.calculate"]
        theorems := #["MedCalc.Calculators.Ramsay.original_grading", "MedCalc.Calculators.Ramsay.valid_grades_round_trip", "MedCalc.Calculators.Ramsay.score_bounds"]
        support := .sourceVerified
        notes := "A cópia integral confirma os graus 1–3 em vigília e 4–6 durante o sono, com resposta a toque glabelar leve ou estímulo sonoro forte. Os descritores também correspondem à tabela MSD." },
      { id := "sedation-context"
        kind := .domain
        statement := "O resultado descreve o estado observado de sedação; não é convertido em RASS nem presume um alvo universal."
        sources := #[{ sourceId := "ref-1", locator := "pp. 656–657, Method e Tabela I" }, { sourceId := "ref-3", locator := "Relatório nº 672, seção 5.1.2, pp. 14–15, avaliação da sedação e Figura 2. Deliberação e decisões, pp. 7–9." }]
        declarations := #["MedCalc.Calculators.Ramsay.parseGrade", "MedCalc.Calculators.Ramsay.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "O ensaio histórico acompanhou 30 pacientes de terapia intensiva, incluindo uma criança de oito anos. A orientação brasileira estabelece metas RASS no contexto específico de ventilação mecânica por COVID-19. A escala Ramsay é apresentada como observação clínica." },
      { id := "neutral-result"
        kind := .recommendation
        statement := "Um nível Ramsay isolado não emite conduta terapêutica ou dose; sua interpretação depende da meta clínica prescrita."
        sources := #[{ sourceId := "documentation-1", locator := "Papel atual e gap brasileiro" }]
        declarations := #["MedCalc.Calculators.Ramsay.calculate"]
        theorems := #["MedCalc.Calculators.Ramsay.grade_has_no_treatment_recommendation"]
        support := .projectDecision
        notes := "O produto não dispõe de uma meta individual prescrita nem de uma relação universal validada entre cada grau e uma conduta. Por isso conserva o estado observado sem converter o número em dose, prognóstico ou recomendação terapêutica automática." }
    ]
    publicDocs := #[
      { toolId := some "ramsay-sedacao"
        method := "Classificação histórica da responsividade pela escala Ramsay."
        population := "Pacientes em terapia intensiva sob sedação controlada; o estudo original incluiu uma criança."
        variant := "Escala original preservada, sem categorias locais de gravidade."
        calculation := "Seleção de um estado observacional; não soma critérios."
        thresholds := "1 inquieto; 2 cooperativo; 3 responde a comandos; 4 resposta rápida; 5 lenta; 6 ausente a estímulo."
        interpretation := "O resultado não calcula dose, prognóstico ou conduta; comparar com objetivo de sedação individual."
        limitations := "As categorias descrevem o exame de Ramsay. Para pacientes com COVID-19 sob ventilação mecânica invasiva, a diretriz brasileira recomenda RASS. A meta de sedação depende do contexto clínico."
        inputs := #[
          { label := "Estado observado", unit := "categoria da escala" }
        ]
        sources := #[
          { id := "ramsay1974"
            reference := .evidence "ref-1" (some "Ramsay MAE, et al. Controlled sedation with alphaxalone-alphadolone. BMJ. 1974;2:656–659. DOI: 10.1136/bmj.2.5920.656.") (some "https://www.academia.edu/143931647/Controlled_Sedation_with_Alphaxalone_Alphadolone")
            role := "definition"
            supports := #["method", "population", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Métodos na p. 656 e população na Tabela I conferidos na cópia integral." },
          { id := "conitec-sedacao-covid-672"
            reference := .evidence "ref-3" (some "Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19, capítulo 3. Relatório de Recomendação nº 672, outubro de 2021.") none
            role := "context"
            supports := #["interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A seção 5.1.2, pp. 14–15, recomenda RASS na COVID-19 sob ventilação mecânica invasiva. As pp. 7–9 registram a recomendação da Conitec, a recusa pela Portaria SCTIE/MS nº 6 de 25/01/2022 e o acolhimento do capítulo pelo Ministro da Saúde no Despacho nº 78 de 13/04/2022, item i." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Conferidos os três graus em vigília e os três graus durante o sono no original." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escala de Ramsay"
    category := "critical-care-sepsis"
    description := "Classificação observacional de sedação de Ramsay, de 1 a 6"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Ramsay MAE, Savege TM, Simpson BRJ, Goodwin R. Controlled sedation with alphaxalone-alphadolone. BMJ. 1974;2(5920):656-659. DOI: 10.1136/bmj.2.5920.656. https://pmc.ncbi.nlm.nih.gov/articles/PMC1613102/",
      "MSD Manual Professional Edition. The Ramsay Sedation Scale. https://www.msdmanuals.com/professional/multimedia/table/the-ramsay-sedation-scale",
      "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf"
    ]
    inputSchemaJson := Schema.object #[("score", Schema.stringEnum (grades.map Grade.code))]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.integer)] (valueSchema := Schema.integer)
    evaluate := evaluateJson }

end MedCalc.Calculators.Ramsay
