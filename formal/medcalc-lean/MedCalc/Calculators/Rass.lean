module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Rass

open MedCalc.Json MedCalc.Types

def calculatorId := "rass-agitacao-sedacao"
def clinicalVersion := "1.1.1"

inductive Grade where
  | combative
  | veryAgitated
  | agitated
  | restless
  | alertAndCalm
  | sustainedEyeContactToVoice
  | briefEyeContactToVoice
  | movementToVoiceWithoutEyeContact
  | movementOnlyToPhysicalStimulus
  | unarousable
  deriving DecidableEq

def Grade.number : Grade → Int
  | .combative => 4
  | .veryAgitated => 3
  | .agitated => 2
  | .restless => 1
  | .alertAndCalm => 0
  | .sustainedEyeContactToVoice => -1
  | .briefEyeContactToVoice => -2
  | .movementToVoiceWithoutEyeContact => -3
  | .movementOnlyToPhysicalStimulus => -4
  | .unarousable => -5

def Grade.code (grade : Grade) : String :=
  let number := grade.number
  let digit := String.singleton (Char.ofNat ('0'.toNat + number.natAbs))
  if number < 0 then "-" ++ digit else digit

def Grade.summary : Grade → String
  | .combative =>
    "Combativo: excessivamente combativo ou violento; perigo imediato para a equipe."
  | .veryAgitated =>
    "Muito agitado: puxa ou remove tubos/cateteres ou tem comportamento agressivo contra a equipe."
  | .agitated =>
    "Agitado: movimentos frequentes sem propósito ou dissincronia paciente-ventilador."
  | .restless =>
    "Inquieto: ansioso ou apreensivo, mas sem movimentos agressivos ou vigorosos."
  | .alertAndCalm =>
    "Atento e calmo."
  | .sustainedEyeContactToVoice =>
    "Sonolento: não totalmente alerta, mas desperta à voz por mais de 10 segundos com contato visual."
  | .briefEyeContactToVoice =>
    "Sedação leve: desperta brevemente à voz por menos de 10 segundos com contato visual."
  | .movementToVoiceWithoutEyeContact =>
    "Sedação moderada: qualquer movimento à voz, mas sem contato visual."
  | .movementOnlyToPhysicalStimulus =>
    "Sedação profunda: sem resposta à voz, mas com algum movimento à estimulação física."
  | .unarousable =>
    "Não despertável: sem resposta à voz ou à estimulação física."

def grades : Array Grade := #[
  .combative, .veryAgitated, .agitated, .restless, .alertAndCalm,
  .sustainedEyeContactToVoice, .briefEyeContactToVoice, .movementToVoiceWithoutEyeContact,
  .movementOnlyToPhysicalStimulus, .unarousable
]

def parseGrade (input : Value) : Option Grade := do
  let code ← input.getStr? "score"
  grades.find? (fun grade => grade.code == code)

def calculate (grade : Grade) : SimpleClinicalResult :=
  let score := JsonNum.ofInt grade.number
  let sign := if grade.number > 0 then "+" else ""
  { title := "RASS"
    value := .num score
    tone := .neutral
    interpretation :=
      { severity := .none
        summary := grade.summary
        recommendationLevel := .notApplicable
        recommendations := #[
          "Documente um alvo individual de sedação e compare-o com o RASS atual; avalie primeiro dor, delirium, ventilação e segurança."
        ]
        warnings := #[
          { level := .info
            message := "Na COVID-19 sob ventilação mecânica invasiva, a diretriz brasileira prefere sedação superficial (RASS 0 a -2). Sedação profunda pode ser necessária para assegurar ventilação protetora. Siga a meta individual prescrita." },
          { level := .caution
            message := "RASS descreve responsividade atual, não dose ou prognóstico. Bloqueio neuromuscular impede avaliar a resposta motora de forma confiável." }
        ] }
    metrics := some #[{ label := "Agitação/sedação", value := .str s!"RASS {sign}{grade.code}" }]
    extraFields := #[("score", .num score)] }

theorem source_observation_grading :
    Grade.combative.number = 4 ∧ Grade.veryAgitated.number = 3 ∧
    Grade.agitated.number = 2 ∧ Grade.restless.number = 1 ∧ Grade.alertAndCalm.number = 0 ∧
    Grade.sustainedEyeContactToVoice.number = -1 ∧ Grade.briefEyeContactToVoice.number = -2 ∧
    Grade.movementToVoiceWithoutEyeContact.number = -3 ∧
    Grade.movementOnlyToPhysicalStimulus.number = -4 ∧ Grade.unarousable.number = -5 := by decide

theorem valid_grades_round_trip (grade : Grade) :
    parseGrade (.obj #[("score", .str grade.code)]) = some grade := by
  cases grade <;> decide

theorem score_bounds (grade : Grade) : -5 ≤ grade.number ∧ grade.number ≤ 4 := by
  cases grade <;> decide

theorem grade_has_no_treatment_recommendation (grade : Grade) :
    (calculate grade).interpretation.recommendationLevel = .notApplicable := by rfl

theorem accepted_grade_is_the_documented_code (json : Value) (grade : Grade)
    (accepted : parseGrade json = some grade) :
    json.getStr? "score" = some grade.code ∧ -5 ≤ grade.number ∧ grade.number ≤ 4 := by
  cases choice : json.getStr? "score" with
  | none => simp [parseGrade, choice] at accepted
  | some code =>
    simp [parseGrade, choice] at accepted
    have codeEq : grade.code = code := by simpa using (Array.find?_eq_some_iff_getElem.mp accepted).1
    exact ⟨congrArg some codeEq.symm, score_bounds grade⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "accepted_grade_is_the_documented_code",
      "sessler_observations_map_to_all_ten_grades",
      "all_ten_wire_codes_round_trip",
      "score_bounds_minus_five_through_plus_four",
      "the_grade_does_not_assign_a_treatment_recommendation"
    ]
    unverifiedScope := #[
      "The clinician selects a grade at the bedside. The instrument does not measure contact duration or infer a grade from partial observations.",
      "The text follows the original table's more-than and less-than 10-second descriptions. Exactly 10 seconds is not a numerical input.",
      "The cited Brazilian recommendations refer to hospitalized COVID-19 patients on invasive mechanical ventilation."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseGrade input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Selecione um escore RASS válido."
  | some grade => okEnvelope calculatorId clinicalVersion verification (calculate grade).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Sessler CN, Gosnell MS, Grap MJ, et al. The Richmond Agitation-Sedation Scale: Validity and reliability in adult intensive care unit patients. Am J Respir Crit Care Med. 2002;166(10):1338-1344. DOI: 10.1164/rccm.2107138."
        url := "https://www.atsjournals.org/doi/pdf/10.1164/rccm.2107138?download=true"
        version := "2002" },
      { id := "ref-2"
        citation := "Ely EW, Truman B, Shintani A, et al. Monitoring sedation status over time in ICU patients. JAMA. 2003;289(22):2983-2991. DOI: 10.1001/jama.289.22.2983."
        url := "https://doi.org/10.1001/jama.289.22.2983"
        version := "2003" },
      { id := "ref-3"
        citation := "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf"
        url := "https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf"
        version := "Relatório nº 672, outubro de 2021. Capítulo 3 acolhido no Despacho do Ministro da Saúde nº 78, de 13/04/2022, item i." },
      { id := "ref-4"
        citation := "Lewis K, Balas MC, Stollings JL, et al. Focused update to SCCM PADIS guidelines. Crit Care Med. 2025;53(3):e711-e727. DOI: 10.1097/CCM.0000000000006574."
        url := "https://doi.org/10.1097/CCM.0000000000006574"
        version := "2025" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: RASS. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/rass-agitacao-sedacao.md", sha256 := "94f588d5487790590f6893c9e50ba42b575ed73eebad5955ed3c382bb772c796" } }
    ]
    claims := #[
      { id := "observation-sequence"
        kind := .formula
        statement := "RASS usa dez estados de +4 a −5 e a sequência observar, chamar pela voz e aplicar estímulo físico somente sem resposta à voz."
        sources := #[{ sourceId := "ref-1", locator := "pp. 1338–1339, Methods, fases 1 e 2, e Tabela 1, Description e Procedure" }]
        declarations := #["MedCalc.Calculators.Rass.Grade.summary", "MedCalc.Calculators.Rass.Grade.number", "MedCalc.Calculators.Rass.grades", "MedCalc.Calculators.Rass.calculate"]
        theorems := #["MedCalc.Calculators.Rass.source_observation_grading", "MedCalc.Calculators.Rass.valid_grades_round_trip", "MedCalc.Calculators.Rass.score_bounds"]
        support := .sourceVerified
        notes := "Conferidos os dez descritores, a ordem dos estímulos e a população adulta de UTI. A tabela de 2002 usa mais de 10 s e menos de 10 s, deixando exatamente 10 s sem classificação explícita. A seleção clínica é externa." },
      { id := "sedation-target-context"
        kind := .recommendation
        statement := "A observação deve ser comparada à meta individual de sedação; diretrizes de sedação leve não transformam o número isolado em dose ou prognóstico."
        sources := #[{ sourceId := "ref-3", locator := "Relatório nº 672, seção 5.1.2, pp. 14–15, avaliação da sedação e Figura 2. Deliberação e decisões, pp. 7–9." }, { sourceId := "ref-4", locator := "Agitation & Sedation, Recommendation e Remarks" }]
        declarations := #["MedCalc.Calculators.Rass.calculate"]
        theorems := #["MedCalc.Calculators.Rass.grade_has_no_treatment_recommendation"]
        support := .sourceVerified
        notes := "O fluxograma brasileiro distingue metas por condição em COVID-19 sob ventilação mecânica. A atualização PADIS condiciona a preferência por dexmedetomidina à prioridade de sedação leve ou redução de delirium. O resultado do aplicativo descreve o nível observado." },
      { id := "observed-assessment"
        kind := .domain
        statement := "A seleção exige um nível observado explícito e válido; o módulo não pode confirmar se bloqueio neuromuscular ou outros confundidores tornam o exame interpretável."
        sources := #[{ sourceId := "documentation-1", locator := "Escopo validado" }]
        declarations := #["MedCalc.Calculators.Rass.parseGrade", "MedCalc.Calculators.Rass.evaluateJson"]
        theorems := #["MedCalc.Calculators.Rass.accepted_grade_is_the_documented_code", "MedCalc.Calculators.Rass.valid_grades_round_trip"]
        support := .projectDecision
        notes := "A entrada obrigatória distingue avaliação documentada de ausência de avaliação. O código só verifica a opção selecionada; a confiabilidade do exame sob bloqueio neuromuscular e outros confundidores permanece fora da verificação formal. A prova estabelece que todo grau aceito corresponde ao código informado no JSON, dentro de −5 a +4, e que os dez códigos são aceitos." }
    ]
    publicDocs := #[
      { toolId := some "rass-agitacao-sedacao"
        method := "Observação de agitação e responsividade pela RASS."
        population := "Pacientes adultos de terapia intensiva; interpretar no contexto de sedação e avaliação clínica."
        variant := "Escala original preservada, sem categorias locais de gravidade."
        calculation := "Categoria observacional selecionada, sem soma de itens."
        thresholds := "De +4 (combativo) a −5 (não despertável); 0 alerta/calmo."
        interpretation := "O resultado não calcula dose, prognóstico ou conduta; comparar com objetivo de sedação individual."
        limitations := "Avaliar observação, resposta à voz e estímulo físico. O bloqueio neuromuscular limita a resposta motora. A faixa preferencial de 0 a −2 no protocolo brasileiro diz respeito a pacientes com COVID-19 sob ventilação mecânica invasiva. A meta é individual."
        inputs := #[
          { label := "Estado observado", unit := "categoria da escala" }
        ]
        sources := #[
          { id := "rass2002"
            reference := .evidence "ref-1" (some "Sessler CN, et al. The Richmond Agitation-Sedation Scale. Am J Respir Crit Care Med. 2002;166:1338–1344. DOI: 10.1164/rccm.2107138.") none
            role := "definition"
            supports := #["method", "population", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Métodos e Tabela 1 conferidos. A descrição original usa >10 s e <10 s e deixa exatamente 10 s sem categoria explícita." },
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
            summary := "Os dez descritores e a sequência de observação, voz e estímulo físico correspondem à Tabela 1." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "RASS"
    category := "critical-care-sepsis"
    description := "Richmond Agitation-Sedation Scale de +4 a -5"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Sessler CN, Gosnell MS, Grap MJ, et al. The Richmond Agitation-Sedation Scale: Validity and reliability in adult intensive care unit patients. Am J Respir Crit Care Med. 2002;166(10):1338-1344. DOI: 10.1164/rccm.2107138.",
      "Ely EW, Truman B, Shintani A, et al. Monitoring sedation status over time in ICU patients. JAMA. 2003;289(22):2983-2991. DOI: 10.1001/jama.289.22.2983.",
      "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf",
      "Lewis K, Balas MC, Stollings JL, et al. Focused update to SCCM PADIS guidelines. Crit Care Med. 2025;53(3):e711-e727. DOI: 10.1097/CCM.0000000000006574."
    ]
    inputSchemaJson := Schema.object #[("score", Schema.stringEnum (grades.map Grade.code))]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.integer)] (valueSchema := Schema.integer)
    evaluate := evaluateJson }

end MedCalc.Calculators.Rass
