module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.AsthmaControl

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "classificacao-do-controle-da-asma-gina-2025"
def clinicalVersion := "1.2.0"

private def minimumAge : Nat := 6
private def maximumAge : Nat := 130

private def eligibleAge (age : Int) : Bool :=
  decide (Int.ofNat minimumAge ≤ age ∧ age ≤ Int.ofNat maximumAge)

structure Criteria where
  daytimeSymptoms : Bool
  wakingAtNight : Bool
  frequentSaba : Bool
  activityLimitation : Bool

def parseInput (json : Value) : Option Criteria := do
  let age ← json.getInt? "ageYears"
  if !eligibleAge age then none
  else
    let daytimeSymptoms ← json.getBool? "hasDaytimeSymptomsMoreThanTwicePerWeek"
    let wakingAtNight ← json.getBool? "hasAnyNightWakingDueToAsthma"
    let frequentSaba ← json.getBool? "hasRelieverUseMoreThanTwicePerWeek"
    let activityLimitation ← json.getBool? "hasAnyActivityLimitation"
    return ⟨daytimeSymptoms, wakingAtNight, frequentSaba, activityLimitation⟩

def Criteria.answers (criteria : Criteria) : Array (String × Bool) := #[
  ("Sintomas diurnos >2 vezes/semana", criteria.daytimeSymptoms),
  ("Despertar noturno por asma", criteria.wakingAtNight),
  ("SABA de alívio >2 vezes/semana", criteria.frequentSaba),
  ("Limitação de atividade", criteria.activityLimitation)
]

def Criteria.score (criteria : Criteria) : Nat :=
  criteria.answers.foldl (fun total (_, answer) => total + answer.toNat) 0

inductive Control where
  | well | partly | uncontrolled
  deriving DecidableEq

def classify (score : Nat) : Control :=
  if score == 0 then .well else if score ≤ 2 then .partly else .uncontrolled

def Control.details : Control → String × String × Severity × Tone
  | .well => ("well-controlled", "bem controlada", .none, .info)
  | .partly => ("partly-controlled", "parcialmente controlada", .moderate, .warning)
  | .uncontrolled => ("uncontrolled", "não controlada", .high, .danger)

def calculate (criteria : Criteria) : SimpleClinicalResult :=
  let score := criteria.score
  let (level, label, severity, tone) := (classify score).details
  { title := "Controle da asma (GINA 2026)"
    value := .str label
    tone
    metrics := some #[{ label := "Critérios presentes", value := .num (JsonNum.ofNat score), unit := some "/4" }]
    breakdown := some (criteria.answers.map fun (label, answer) =>
      { label, value := .str (if answer then "sim" else "não"), points := some (JsonNum.ofNat answer.toNat) })
    interpretation :=
      { severity
        summary := s!"GINA 2026: {score} de 4 critérios presentes; asma {label}."
        recommendationLevel := if score == 0 then .consider else .recommend
        recommendations := #[
          if score == 0 then
            "Mantenha seguimento e confirme fatores de risco, técnica inalatória e adesão."
          else
            "Reavalie adesão, técnica inalatória, exposição a gatilhos e necessidade de ajuste terapêutico conforme estratégia GINA."
        ]
        warnings := #[
          { level := .info
            message := "Esta é uma classificação de controle sintomático das últimas 4 semanas. Avalie separadamente risco futuro, exacerbações, função pulmonar, comorbidades e o período desde a última revisão." },
          { level := .info
            message := "O critério de alívio da GINA 2026 se refere a SABA para sintomas; não inclui reliever ICS-formoterol nem uso preventivo antes de exercício." },
          { level := .caution
            message := "Aplicável a pessoas com 6 anos ou mais. Para crianças de até 5 anos, use a avaliação própria do PCDT da Asma 2026; não extrapole estes limiares." }
        ] }
    extraFields := #[("score", Value.ofNat score), ("controlLevel", .str level)] }

theorem score_counts_each_criterion_once (criteria : Criteria) :
    criteria.score = criteria.daytimeSymptoms.toNat + criteria.wakingAtNight.toNat +
      criteria.frequentSaba.toNat + criteria.activityLimitation.toNat := by
  rcases criteria with ⟨day, night, saba, activity⟩
  cases day <;> cases night <;> cases saba <;> cases activity <;> decide

theorem score_at_most_four (criteria : Criteria) : criteria.score ≤ 4 := by
  rcases criteria with ⟨day, night, saba, activity⟩
  cases day <;> cases night <;> cases saba <;> cases activity <;> decide

theorem gina_control_bands (criteria : Criteria) :
    (classify criteria.score = .well ↔ criteria.score = 0) ∧
    (classify criteria.score = .partly ↔ 1 ≤ criteria.score ∧ criteria.score ≤ 2) ∧
    (classify criteria.score = .uncontrolled ↔ 3 ≤ criteria.score ∧ criteria.score ≤ 4) := by
  rcases criteria with ⟨day, night, saba, activity⟩
  cases day <;> cases night <;> cases saba <;> cases activity <;> decide

theorem refuses_age_below_six (json : Value) (age : Int) (parsed : json.getInt? "ageYears" = some age)
    (underage : age < 6) : parseInput json = none := by
  have below : ¬ (6 : Int) ≤ age := by omega
  simp [parseInput, parsed, eligibleAge, minimumAge, below]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["four_named_criteria_counted_once", "score_at_most_four",
      "gina_box_2_2_symptom_control_bands", "age_below_six_rejected"]
    unverifiedScope := #[
      "The assessment counts reports over the last four weeks. Correct interpretation of symptoms and SABA use is outside the proof.",
      "Control of symptoms is distinct from future exacerbation risk and from any treatment adjustment."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade válida (6 anos ou mais) e os quatro critérios de controle da asma."
  | some criteria => okEnvelope calculatorId clinicalVersion verification (calculate criteria).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "GINA. Global Strategy for Asthma Management and Prevention, 2026, Box 2-2. https://ginasthma.org/wp-content/uploads/2026/05/GINA-2026-Strategy-Report-WMS.pdf"
        url := "https://ginasthma.org/wp-content/uploads/2026/05/GINA-2026-Strategy-Report-WMS.pdf"
        version := "2026; Box 2-2 p. 41 e Box 11-1 p. 204" },
      { id := "reference-2"
        citation := "Brasil. PCDT da Asma. Portaria Conjunta SAES/SCTIE nº 43, de 24 de março de 2026. https://www.gov.br/saude/pt-br/assuntos/pcdt/a/asma/@@download/file"
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/a/asma/@@download/file"
        version := "Portaria Conjunta SAES/SCTIE nº 43, 24/03/2026; seção 3.1.5 p. 11 e Quadro suplementar 1 p. 51" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Em pessoas ≥6 anos, quatro perguntas sobre as últimas quatro semanas somam 0–4: sintomas diurnos >2×/semana, despertar noturno por asma, SABA de alívio >2×/semana e limitação de atividade."
        sources := #[
          { sourceId := "reference-1", locator := "Box 2-2A e notas * e †, p. 41 (adultos, adolescentes e crianças 6–11 anos); Box 11-1, p. 204 (via separada para ≤5 anos)" },
          { sourceId := "reference-2", locator := "Seção 3.1.5 (p. 11) e Material Suplementar, Quadro suplementar 1 (p. 51): quatro itens em 4 semanas para ≥6 anos e quadro separado para ≤5 anos" }
        ]
        declarations := #["MedCalc.Calculators.AsthmaControl.Criteria.answers", "MedCalc.Calculators.AsthmaControl.Criteria.score", "MedCalc.Calculators.AsthmaControl.parseInput"]
        theorems := #["MedCalc.Calculators.AsthmaControl.score_counts_each_criterion_once", "MedCalc.Calculators.AsthmaControl.score_at_most_four", "MedCalc.Calculators.AsthmaControl.refuses_age_below_six"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 diretamente nos PDFs integrais GINA 2026 (Box 2-2A e notas * e †, p. 41) e PCDT de Asma 2026 (seção 3.1.5, p. 11, e Quadro suplementar 1, p. 51). A nota † da GINA explicita que o item de alívio refere-se a SABA, excluindo ICS-formoterol sob demanda e uso pré-exercício; o quadro do PCDT usa a redação genérica 'medicamento de resgate' e a seção 3.1.5 especifica usuários de SABA." },
      { id := "classification-1"
        kind := .classification
        statement := "Nenhum critério corresponde a controle bom, 1–2 a controle parcial e 3–4 a não controlada; o questionário não substitui avaliação de risco futuro."
        sources := #[
          { sourceId := "reference-1", locator := "Box 2-2A e Box 2-2B, p. 41: classificação None / 1–2 / 3–4 e domínio separado de fatores de risco para desfechos adversos" },
          { sourceId := "reference-2", locator := "Quadro suplementar 1, p. 51: Nenhum item (controlada), 1–2 itens (parcialmente controlada) e 3–4 itens (não controlada)" }
        ]
        declarations := #["MedCalc.Calculators.AsthmaControl.classify", "MedCalc.Calculators.AsthmaControl.Control.details", "MedCalc.Calculators.AsthmaControl.calculate"]
        theorems := #["MedCalc.Calculators.AsthmaControl.gina_control_bands"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 diretamente em GINA 2026 (Box 2-2A e 2-2B, p. 41) e PCDT de Asma 2026 (Quadro suplementar 1, p. 51). O teto operacional de 130 anos é guarda de entrada do aplicativo." }
    ]
    publicDocs := #[
      { method := "Classificação do controle recente de sintomas da asma pela grade GINA 2026: quatro perguntas binárias sobre as últimas quatro semanas, sem incorporar fatores de risco futuro ao número de sintomas positivos."
        population := "Adultos, adolescentes e crianças a partir de 6 anos. O schema aceita idade inteira de 6 a 130 anos; crianças de 5 anos ou menos exigem o pathway específico da GINA e não são calculadas por esta versão."
        variant := "Rota histórica mantém “GINA 2025” no slug, mas a implementação 1.2.0 e a documentação usam a grade de controle GINA 2026 para ≥6 anos; a identidade clínica exibida foi atualizada sem renomear a URL pública."
        calculation := "Soma um ponto para cada resposta positiva entre os quatro itens de sintomas. O resultado varia de 0 a 4 e não usa função pulmonar, exacerbações, adesão ou fatores de risco como pontos adicionais."
        thresholds := "0 item: bem controlada; 1–2 itens: parcialmente controlada; 3–4 itens: não controlada. A janela temporal é de quatro semanas. Idade <6 anos é bloqueada."
        interpretation := "Classifica apenas controle recente de sintomas. A GINA orienta avaliar separadamente risco futuro de exacerbação, limitação persistente ao fluxo aéreo e efeitos adversos do tratamento; bom controle sintomático não elimina risco futuro."
        limitations := "A frequência de uso de alívio depende da estratégia terapêutica: o item >2/semana é formulado para SABA e não deve ser transposto mecanicamente para ICS-formoterol de alívio. Não é escore de gravidade basal da asma, não decide sozinho step-up/step-down e não cobre ≤5 anos."
        inputs := #[
          { label := "Idade", unit := "anos inteiros" },
          { label := "Sintomas diurnos de asma >2 vezes/semana", unit := "Sim/Não" },
          { label := "Qualquer despertar noturno por asma", unit := "Sim/Não" },
          { label := "Uso de SABA de alívio por sintomas >2 vezes/semana", unit := "Sim/Não", notes := some "Não conta uso preventivo antes de exercício; este item é específico para pacientes que usam SABA como alívio." },
          { label := "Qualquer limitação de atividade por asma", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "gina2026"
            reference := .evidence "reference-1" (some "Global Initiative for Asthma. Global Strategy for Asthma Management and Prevention. 2026 update.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Box 2-2A, Box 2-2B e notas * e † (p. 41) conferidos no PDF integral: quatro perguntas referentes às últimas 4 semanas, item de alívio específico para SABA (excluindo ICS-formoterol e pré-exercício), classificação 0/1–2/3–4, população ≥6 anos e Box 11-1 (p. 204) separado para ≤5 anos." },
          { id := "brazilAsthma2026"
            reference := .evidence "reference-2" (some "Ministério da Saúde. Protocolo Clínico e Diretrizes Terapêuticas de Asma. Portaria Conjunta SAES/SCTIE nº 43, de 24 de março de 2026.") none
            role := "context"
            supports := #["population", "calculation", "thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PDF oficial conferido: seção 3.1.5 (p. 11, destacando usuários de SABA) e Material Suplementar, Quadro suplementar 1 (p. 51), reproduzindo os quatro itens em 4 semanas e faixas 0/1–2/3–4 para ≥6 anos, além da grade separada para ≤5 anos." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os quatro itens, janela temporal, população ≥6 anos e faixas 0/1–2/3–4 correspondem à GINA 2026. O PCDT brasileiro vigente é contexto nacional e não é usado para inventar uma segunda regra de pontuação." }
        discrepancies := #[
          { claim := "O slug “gina-2025” identifica a versão clínica efetivamente implementada."
            observed := "A rota legada foi preservada por compatibilidade, mas metadata e regra atual declaram GINA 2026, versão 1.2.0."
            sources := #["gina2026"]
            nature := "Divergência nominal de URL legada, sem divergência de cálculo atual."
            humanDecision := "Decidir futuramente se a URL deve ganhar alias/migração; não quebrar identidade pública nesta etapa de fechamento." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Classificação do Controle da Asma (GINA, 2026; ≥6 anos)"
    category := "respiratory-oxygenation"
    description := "Classifica o controle sintomático da asma nas últimas quatro semanas a partir dos 6 anos"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "GINA. Global Strategy for Asthma Management and Prevention, 2026, Box 2-2. https://ginasthma.org/wp-content/uploads/2026/05/GINA-2026-Strategy-Report-WMS.pdf",
      "Brasil. PCDT da Asma. Portaria Conjunta SAES/SCTIE nº 43, de 24 de março de 2026. https://www.gov.br/saude/pt-br/assuntos/pcdt/a/asma/@@download/file"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", (NumberRange.fromNats minimumAge maximumAge).schema true),
      ("hasDaytimeSymptomsMoreThanTwicePerWeek", Schema.boolean),
      ("hasAnyNightWakingDueToAsthma", Schema.boolean),
      ("hasRelieverUseMoreThanTwicePerWeek", Schema.boolean),
      ("hasAnyActivityLimitation", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 4).schema true),
      ("controlLevel", Schema.stringEnum #["well-controlled", "partly-controlled", "uncontrolled"])
    ] (valueSchema := Schema.string)
    scoreBands := #[
      { key := "well-controlled", label := "Bem controlada",
        shortLabel := some "Bem controlada", min := 0, max := 0, tone := .info },
      { key := "partly-controlled", label := "Parcialmente controlada",
        shortLabel := some "Parcial", min := 1, max := 2, tone := .warning },
      { key := "uncontrolled", label := "Não controlada",
        shortLabel := some "Não controlada", min := 3, max := 4, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.AsthmaControl
