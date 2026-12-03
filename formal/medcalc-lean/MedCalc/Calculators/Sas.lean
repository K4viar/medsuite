module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Sas

open MedCalc.Json MedCalc.Types

def calculatorId : String := "sas-agitacao-sedacao"
def clinicalVersion : String := "1.1.1"

inductive Level where
  | unarousable
  | verySedated
  | sedated
  | calmAndCooperative
  | agitated
  | veryAgitated
  | dangerousAgitation
  deriving DecidableEq

def Level.reference : Level → Nat × String
  | .unarousable => (1, "1")
  | .verySedated => (2, "2")
  | .sedated => (3, "3")
  | .calmAndCooperative => (4, "4")
  | .agitated => (5, "5")
  | .veryAgitated => (6, "6")
  | .dangerousAgitation => (7, "7")

def Level.number (level : Level) : Nat := level.reference.1
def Level.code (level : Level) : String := level.reference.2

def Level.summary : Level → String
  | .unarousable =>
    "Não desperta; não comunica nem segue comandos, com pouca ou nenhuma resposta a estímulo nocivo."
  | .verySedated =>
    "Muito sedado; desperta a estímulo físico, mas não comunica nem segue comandos e pode mover-se espontaneamente."
  | .sedated =>
    "Sedado; difícil de despertar, responde à voz ou estímulo físico leve, segue comandos simples e volta a dormir."
  | .calmAndCooperative =>
    "Calmo, cooperativo, facilmente despertável e segue comandos."
  | .agitated =>
    "Agitado; ansioso ou fisicamente agitado, mas acalma com orientação verbal."
  | .veryAgitated =>
    "Muito agitado; permanece inquieto apesar de orientação verbal frequente, pode morder o tubo endotraqueal e requer contenção."
  | .dangerousAgitation =>
    "Agitação perigosa; puxa tubo ou dispositivos, tenta remover cateteres ou sair do leito, debate-se ou agride a equipe."

def levels : Array Level :=
  #[.unarousable, .verySedated, .sedated, .calmAndCooperative,
    .agitated, .veryAgitated, .dangerousAgitation]

def parseLevel (code : String) : Option Level :=
  levels.find? (·.code == code)

def parseInput (input : Value) : Option Level :=
  (input.getStr? "score").bind parseLevel

def calculate (level : Level) : SimpleClinicalResult :=
  let score := JsonNum.ofNat level.number
  { title := "SAS"
    value := .num score
    tone := .neutral
    metrics := some #[{ label := "Agitação/sedação", value := .str ("SAS " ++ level.code) }]
    interpretation :=
      { severity := .none
        summary := level.summary
        recommendationLevel := .notApplicable
        recommendations := #[
          "Em pacientes agitados, registre o grau mais grave de agitação observado.",
          "Compare com o alvo individual e avalie dor, delirium, ventilação e segurança antes de ajustar condutas."
        ]
        warnings := #[
          { level := .info
            message := "A SAS descreve observação atual e não define dose, prognóstico ou alvo universal. Não converta SAS e RASS numericamente." },
          { level := .info
            message := "Na COVID-19 sob ventilação mecânica invasiva, a diretriz do Ministério da Saúde recomenda RASS para monitorar a sedação. Use SAS quando for a escala padronizada pelo serviço." }
        ] }
    extraFields := #[("score", .num score)] }

theorem riker_level_mapping :
    parseLevel "1" = some .unarousable ∧
    parseLevel "2" = some .verySedated ∧
    parseLevel "3" = some .sedated ∧
    parseLevel "4" = some .calmAndCooperative ∧
    parseLevel "5" = some .agitated ∧
    parseLevel "6" = some .veryAgitated ∧
    parseLevel "7" = some .dangerousAgitation := by decide

theorem riker_numeric_mapping :
    (parseLevel "1").map Level.number = some 1 ∧
    (parseLevel "2").map Level.number = some 2 ∧
    (parseLevel "3").map Level.number = some 3 ∧
    (parseLevel "4").map Level.number = some 4 ∧
    (parseLevel "5").map Level.number = some 5 ∧
    (parseLevel "6").map Level.number = some 6 ∧
    (parseLevel "7").map Level.number = some 7 := by decide

theorem level_code_round_trip (level : Level) :
    parseLevel level.code = some level := by
  cases level <;> decide

theorem score_bounds (level : Level) : 1 ≤ level.number ∧ level.number ≤ 7 := by
  cases level <;> decide

theorem requires_string_score (input : Value) (absent : input.getStr? "score" = none) :
    parseInput input = none := by
  simp [parseInput, absent]

theorem observation_has_no_severity_or_treatment_classification (level : Level) :
    (calculate level).tone = .neutral ∧
    (calculate level).interpretation.severity = .none ∧
    (calculate level).interpretation.recommendationLevel = .notApplicable :=
  ⟨rfl, rfl, rfl⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "riker_table_1_codes_match_all_seven_levels",
      "accepted_codes_produce_reference_scores",
      "all_level_codes_round_trip",
      "score_between_one_and_seven",
      "missing_or_non_string_score_is_rejected",
      "all_levels_keep_neutral_observation_without_treatment_classification"
    ]
    unverifiedScope := #[
      "The clinician selects the observed level. Bedside assessment, clinical applicability and Portuguese wording are outside the formal proofs.",
      "The cited Brazilian recommendation for RASS concerns hospitalized adults with COVID-19 receiving invasive mechanical ventilation."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Selecione um escore SAS válido."
  | some level => okEnvelope calculatorId clinicalVersion verification (calculate level).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Riker RR, Picard JT, Fraser GL. Crit Care Med. 1999;27(7):1325-1329. DOI: 10.1097/00003246-199907000-00022"
        url := "https://doi.org/10.1097/00003246-199907000-00022"
        version := "1999" },
      { id := "ref-2"
        citation := "Society of Critical Care Medicine. Sedation–Agitation Scale (SAS). Tabela 1 de Riker et al., reproduzida com permissão. https://www.sccm.org/SCCM/media/SCCM/PDFs/Agitation-Sedation-Agitation-Scale.pdf"
        url := "https://www.sccm.org/SCCM/media/SCCM/PDFs/Agitation-Sedation-Agitation-Scale.pdf"
        version := "Reprodução autorizada da Tabela 1, Riker et al., Crit Care Med 1999;27:1325–1329" },
      { id := "ref-3"
        citation := "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf"
        url := "https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf"
        version := "Relatório nº 672, outubro de 2021. Capítulo 3 acolhido no Despacho do Ministro da Saúde nº 78, de 13/04/2022, item i." },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: SAS de Riker. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/sas-agitacao-sedacao.md", sha256 := "7049b83bb81be2033e970225372be72efefdcdc1beb956e4928f58cb17abe8e1" } }
    ]
    claims := #[
      { id := "sas-levels"
        kind := .formula
        statement := "SAS codifica sete estados: 1 não despertável, 2 muito sedado, 3 sedado, 4 calmo/cooperativo, 5 agitado, 6 muito agitado e 7 agitação perigosa."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, Objective, Patients e Conclusions" }, { sourceId := "ref-2", locator := "p. 1, Tabela 1 e instrução após a tabela" }]
        declarations := #["MedCalc.Calculators.Sas.levels", "MedCalc.Calculators.Sas.Level.reference", "MedCalc.Calculators.Sas.Level.number", "MedCalc.Calculators.Sas.Level.summary"]
        theorems := #["MedCalc.Calculators.Sas.riker_level_mapping", "MedCalc.Calculators.Sas.riker_numeric_mapping", "MedCalc.Calculators.Sas.score_bounds"]
        support := .sourceVerified
        notes := "O resumo de Riker confirma validação em adultos de UTI. A reprodução autorizada pela SCCM confirma descritores, a ordem 1–7 e o registro do grau mais intenso de agitação observado." },
      { id := "explicit-observation"
        kind := .domain
        statement := "É exigida seleção explícita do estado observado; a interface não presume SAS 4 para um campo intocado."
        sources := #[{ sourceId := "documentation-1", locator := "Escopo validado" }]
        declarations := #["MedCalc.Calculators.Sas.parseLevel", "MedCalc.Calculators.Sas.parseInput", "MedCalc.Calculators.Sas.evaluateJson"]
        theorems := #["MedCalc.Calculators.Sas.level_code_round_trip", "MedCalc.Calculators.Sas.requires_string_score"]
        support := .projectDecision
        notes := "Não preencher previamente um estado evita transformar ausência de exame em observação de paciente calmo e cooperativo. A validação da seleção é uma propriedade da interface; a avaliação clínica e a escolha correta do descritor continuam externas ao software." },
      { id := "no-universal-target"
        kind := .recommendation
        statement := "A observação SAS não determina dose ou alvo universal de sedação, e não é convertida automaticamente em RASS."
        sources := #[{ sourceId := "documentation-1", locator := "Papel atual e gap brasileiro" }, { sourceId := "ref-3", locator := "Relatório nº 672, seção 5.1.2, pp. 14–15, avaliação da sedação e Figura 2. Deliberação e decisões, pp. 7–9." }]
        declarations := #["MedCalc.Calculators.Sas.calculate"]
        theorems := #["MedCalc.Calculators.Sas.observation_has_no_severity_or_treatment_classification"]
        support := .projectDecision
        notes := "O relatório recomenda RASS para COVID-19 sob ventilação mecânica invasiva. Os sete estados SAS provêm de Riker e da tabela reproduzida pela SCCM. A opção de preservar o escore SAS sem conversão é do aplicativo." }
    ]
    publicDocs := #[
      { toolId := some "sas-agitacao-sedacao"
        method := "Observação de sedação/agitação pela SAS de Riker."
        population := "Pacientes adultos de terapia intensiva; interpretar no contexto de sedação e avaliação clínica."
        variant := "Escala original preservada, sem categorias locais de gravidade."
        calculation := "Categoria escolhida de sete descrições; em agitação registrar a mais intensa observada."
        thresholds := "1 não despertável; 4 calmo/cooperativo; 7 agitação perigosa."
        interpretation := "O resultado não calcula dose, prognóstico ou conduta; comparar com objetivo de sedação individual."
        limitations := "A SAS deve seguir a padronização do serviço e ser registrada em sua própria escala. Para pacientes com COVID-19 sob ventilação mecânica invasiva, a diretriz brasileira recomenda RASS."
        inputs := #[
          { label := "Estado observado", unit := "categoria da escala" }
        ]
        sources := #[
          { id := "sas1999"
            reference := .evidence "ref-2" (some "Riker RR, Picard JT, Fraser GL. Sedation-Agitation Scale. Crit Care Med. 1999;27:1325–1329; reprodução autorizada SCCM.") none
            role := "definition"
            supports := #["method", "population", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 1 e instrução de graduação conferidas visualmente no PDF oficial da SCCM. O resumo original confirma a população adulta de UTI." },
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
            summary := "Os sete descritores correspondem à reprodução autorizada pela SCCM." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "SAS"
    category := "critical-care-sepsis"
    description := "Sedation-Agitation Scale de Riker, de 1 a 7"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Riker RR, Picard JT, Fraser GL. Crit Care Med. 1999;27(7):1325-1329. DOI: 10.1097/00003246-199907000-00022",
      "Society of Critical Care Medicine. Sedation–Agitation Scale (SAS). Tabela 1 de Riker et al., reproduzida com permissão. https://www.sccm.org/SCCM/media/SCCM/PDFs/Agitation-Sedation-Agitation-Scale.pdf",
      "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf"
    ]
    inputSchemaJson := Schema.object #[("score", Schema.stringEnum (levels.map Level.code))]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", .obj #[("type", .str "integer"), ("minimum", Value.ofNat 1), ("maximum", Value.ofNat 7)])
    ] (valueSchema := Schema.integer)
    evaluate := evaluateJson }

end MedCalc.Calculators.Sas
