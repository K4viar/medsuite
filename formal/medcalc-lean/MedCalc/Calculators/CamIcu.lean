module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.CamIcu

open MedCalc.Json MedCalc.Types

def calculatorId : String := "cam-icu-delirium"
def clinicalVersion : String := "1.2.0"

inductive UnassessableRass where
  | unarousable
  | deepSedation
  deriving DecidableEq

def UnassessableRass.reference : UnassessableRass → Int × String
  | .unarousable => (-5, "Inacordável")
  | .deepSedation => (-4, "Sedação profunda")

def unassessableScores : Array UnassessableRass := #[.unarousable, .deepSedation]

inductive AssessableRass where
  | moderateSedation
  | lightSedation
  | drowsy
  | alertAndCalm
  | restless
  | agitated
  | veryAgitated
  | combative
  deriving DecidableEq

def AssessableRass.reference : AssessableRass → Int × String
  | .moderateSedation => (-3, "Sedação moderada")
  | .lightSedation => (-2, "Sedação leve")
  | .drowsy => (-1, "Sonolento")
  | .alertAndCalm => (0, "Alerta e calmo")
  | .restless => (1, "Inquieto")
  | .agitated => (2, "Agitado")
  | .veryAgitated => (3, "Muito agitado")
  | .combative => (4, "Combativo")

def assessableScores : Array AssessableRass := #[
  .moderateSedation, .lightSedation, .drowsy, .alertAndCalm,
  .restless, .agitated, .veryAgitated, .combative
]

structure Assessment where
  rass : AssessableRass
  hasAcuteChangeOrFluctuation : Bool
  saveAhaartErrorCount : Fin 11
  disorganizedThinkingErrorCount : Fin 6
  deriving DecidableEq

inductive Input where
  | unableToAssess (rass : UnassessableRass)
  | assessment (data : Assessment)
  deriving DecidableEq

private def parseErrorCount (input : Value) (key : String) (bound : Nat) : Option (Fin bound) := do
  let raw ← input.getInt? key
  if h : 0 ≤ raw ∧ raw.toNat < bound then
    some ⟨raw.toNat, h.2⟩
  else
    none

def parseInput (input : Value) : Option Input := do
  let score ← input.getInt? "rassScore"
  match unassessableScores.find? (·.reference.1 == score) with
  | some rass => some (.unableToAssess rass)
  | none => do
    let rass ← assessableScores.find? (·.reference.1 == score)
    let hasAcuteChangeOrFluctuation ← input.getBool? "hasAcuteChangeOrFluctuation"
    let saveAhaartErrorCount ← parseErrorCount input "saveAhaartErrorCount" 11
    let disorganizedThinkingErrorCount ← parseErrorCount input "disorganizedThinkingErrorCount" 6
    return .assessment { rass, hasAcuteChangeOrFluctuation, saveAhaartErrorCount, disorganizedThinkingErrorCount }

def hasInattention (input : Assessment) : Bool :=
  decide (3 ≤ input.saveAhaartErrorCount.val)

def hasAlteredLevelOfConsciousness (input : Assessment) : Bool :=
  decide (input.rass.reference.1 ≠ 0)

def hasDisorganizedThinking (input : Assessment) : Bool :=
  decide (2 ≤ input.disorganizedThinkingErrorCount.val)

def isPositive (input : Assessment) : Bool :=
  input.hasAcuteChangeOrFluctuation && hasInattention input &&
    (hasAlteredLevelOfConsciousness input || hasDisorganizedThinking input)

private def formatRass (reference : Int × String) : String :=
  s!"{reference.1} - {reference.2}"

private def formatPresence (present : Bool) : String :=
  if present then "presente" else "ausente"

private def formatErrors (count : Nat) (present : Bool) : String :=
  let term := if count == 1 then "erro" else "erros"
  s!"{count} {term} — {formatPresence present}"

def calculate : Input → SimpleClinicalResult
  | .unableToAssess rass =>
    { title := "CAM-ICU"
      value := .str "não avaliável"
      tone := .info
      breakdown := some #[{ label := "RASS", value := .str (formatRass rass.reference) }]
      interpretation :=
        { severity := .none
          summary := "CAM-ICU não avaliável: RASS -4 ou -5 exige interromper e reavaliar depois."
          recommendationLevel := .notApplicable
          recommendations := #["Reavalie o delirium quando o paciente estiver com RASS acima de -4."]
          warnings := #[{
            level := .caution
            message := "Não registre CAM-ICU negativo em paciente profundamente sedado ou inacordável."
          }] }
      extraFields := #[
        ("assessmentStatus", .str "unable-to-assess"),
        ("isCamIcuPositive", .null),
        ("hasAlteredLevelOfConsciousness", .null)
      ] }
  | .assessment input =>
    let altered := hasAlteredLevelOfConsciousness input
    let positive := isPositive input
    let rass := formatRass input.rass.reference
    { title := "CAM-ICU"
      value := .str (if positive then "positivo" else "negativo")
      tone := if positive then .warning else .neutral
      breakdown := some #[
        { label := "Feature 1: mudança aguda ou curso flutuante"
          value := .str (formatPresence input.hasAcuteChangeOrFluctuation) },
        { label := "Feature 2: desatenção"
          value := .str (formatErrors input.saveAhaartErrorCount.val (hasInattention input)) },
        { label := "Feature 3: nível de consciência alterado"
          value := .str (if altered then s!"presente ({rass})" else rass) },
        { label := "Feature 4: pensamento desorganizado"
          value := .str (formatErrors input.disorganizedThinkingErrorCount.val (hasDisorganizedThinking input)) }
      ]
      interpretation :=
        { severity := .none
          summary := if positive
            then "CAM-ICU positivo: critérios de delirium presentes pelo algoritmo."
            else "CAM-ICU negativo pelo algoritmo informado."
          recommendationLevel := .notApplicable
          recommendations := #[if positive
            then "Investigue causas reversíveis, revise medicamentos e aplique o protocolo institucional de prevenção e manejo de delirium."
            else "O delirium é flutuante: repita a triagem conforme o protocolo e diante de mudança clínica."]
          warnings := #[
            { level := .info
              message := "O algoritmo exige feature 1 e feature 2 (≥3 erros no teste de atenção), além de feature 3 ou feature 4 (≥2 erros nas perguntas/comando)." },
            { level := .info
              message := "Feature 3 é derivada do RASS: qualquer valor diferente de 0 conta como nível de consciência alterado." },
            { level := .caution
              message := "CAM-ICU é triagem padronizada, não identifica a causa nem define tratamento farmacológico. A SCCM 2025 não recomenda a favor ou contra antipsicóticos para tratar delirium por evidência insuficiente." }
          ] }
      extraFields := #[
        ("assessmentStatus", .str (if positive then "positive" else "negative")),
        ("isCamIcuPositive", .bool positive),
        ("hasAlteredLevelOfConsciousness", .bool altered)
      ] }

theorem rass_minus_five_stops_assessment (input : Value) (rass : input.getInt? "rassScore" = some (-5)) :
    parseInput input = some (.unableToAssess .unarousable) := by
  simp only [parseInput, rass]
  rfl

theorem rass_minus_four_stops_assessment (input : Value) (rass : input.getInt? "rassScore" = some (-4)) :
    parseInput input = some (.unableToAssess .deepSedation) := by
  simp only [parseInput, rass]
  rfl

theorem unassessable_has_null_findings (rass : UnassessableRass) :
    (calculate (.unableToAssess rass)).extraFields =
      #[("assessmentStatus", .str "unable-to-assess"), ("isCamIcuPositive", .null),
        ("hasAlteredLevelOfConsciousness", .null)] := by
  simp only [calculate]

theorem positive_iff_vanderbilt_worksheet (input : Assessment) :
    isPositive input = true ↔
      input.hasAcuteChangeOrFluctuation = true ∧
      3 ≤ input.saveAhaartErrorCount.val ∧
      (input.rass.reference.1 ≠ 0 ∨ 2 ≤ input.disorganizedThinkingErrorCount.val) := by
  simp [isPositive, hasInattention, hasAlteredLevelOfConsciousness, hasDisorganizedThinking, and_assoc]

theorem feature_three_suffices (input : Assessment) (altered : input.rass.reference.1 ≠ 0) :
    isPositive input = true ↔
      input.hasAcuteChangeOrFluctuation = true ∧ 3 ≤ input.saveAhaartErrorCount.val := by
  rw [positive_iff_vanderbilt_worksheet]
  simp [altered]

theorem feature_four_required_when_calm (input : Assessment) (calm : input.rass = .alertAndCalm) :
    isPositive input = true ↔
      input.hasAcuteChangeOrFluctuation = true ∧
      3 ≤ input.saveAhaartErrorCount.val ∧ 2 ≤ input.disorganizedThinkingErrorCount.val := by
  rw [positive_iff_vanderbilt_worksheet]
  simp [calm, AssessableRass.reference]

theorem signed_zero_is_alert_and_calm (acute : Bool) (attention : Fin 11) (thinking : Fin 6) :
    parseInput (.obj #[
      ("rassScore", .num { neg := true, mantissa := 0 }),
      ("hasAcuteChangeOrFluctuation", .bool acute),
      ("saveAhaartErrorCount", Value.ofNat attention.val),
      ("disorganizedThinkingErrorCount", Value.ofNat thinking.val)
    ]) = some (.assessment ⟨.alertAndCalm, acute, attention, thinking⟩) := by
  have count (n : Nat) : (JsonNum.ofNat n).toInt? = some (Int.ofNat n) := by
    cases n <;> simp [JsonNum.ofNat, JsonNum.toInt?]
  have signedZero : (⟨true, 0, 0⟩ : JsonNum).toInt? = some 0 := rfl
  have attentionBound : (attention.val : Int) < 11 := by omega
  have thinkingBound : (thinking.val : Int) < 6 := by omega
  simp [parseInput, unassessableScores, assessableScores, parseErrorCount, Value.getBool?,
    Value.getInt?, Value.getField?, Value.ofNat, count, signedZero,
    UnassessableRass.reference, AssessableRass.reference, List.find?, attentionBound, thinkingBound]

theorem screening_does_not_select_treatment (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by
  cases input <;> rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "rass_minus_five_and_minus_four_stop_assessment",
      "unassessable_results_have_null_findings",
      "positive_iff_vanderbilt_worksheet",
      "feature_three_suffices_given_features_one_and_two",
      "feature_four_required_when_calm",
      "signed_zero_is_alert_and_calm"
    ]
    unverifiedScope := #[
      "The assessment requires observed features and error counts. Bedside measurement, applicability and Portuguese interpretation wording are outside the formal proofs.",
      "The assessable MedCalc input requires all features to display the full breakdown. Vanderbilt bedside instructions can stop once a classification is determined."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe o RASS, a feature 1 e as contagens válidas de erros das features 2 e 4."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

private def integerEnum (scores : Array Int) : Value :=
  .obj #[("type", .str "integer"), ("enum", .arr (scores.map fun score => .num (JsonNum.ofInt score)))]

private def errorCountSchema (maximum : Nat) : Value :=
  .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat maximum)]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Ely EW, et al. JAMA. 2001;286(21):2703-2710. DOI: 10.1001/jama.286.21.2703"
        url := "https://doi.org/10.1001/jama.286.21.2703"
        version := "2001" },
      { id := "reference-2"
        citation := "Vanderbilt University. CAM-ICU Worksheet. https://cdn.prod.website-files.com/5b0849daec50243a0a1e5e0c/644943ce0147180aa05d4039_CAM-ICU-tools-2023_worksheet.pdf"
        url := "https://cdn.prod.website-files.com/5b0849daec50243a0a1e5e0c/644943ce0147180aa05d4039_CAM-ICU-tools-2023_worksheet.pdf"
        version := "Vanderbilt, CAM-ICU tools 2023, folha de avaliação" },
      { id := "reference-3"
        citation := "Vanderbilt University. CAM-ICU Flowsheet. https://assets-global.website-files.com/5b0849daec50243a0a1e5e0c/656f9d329df092cd23ca69bf_CAM-ICU-tools-2023_flowsheet.pdf"
        url := "https://assets-global.website-files.com/5b0849daec50243a0a1e5e0c/656f9d329df092cd23ca69bf_CAM-ICU-tools-2023_flowsheet.pdf"
        version := "CAM-ICU tools 2023, Flowsheet; copyright Vanderbilt 2002" },
      { id := "reference-4"
        citation := "Gusmao-Flores D, et al. Clinics. 2011;66(11):1917-1922. DOI: 10.1590/S1807-59322011001100011."
        url := "https://www.scielo.br/scielo.php?script=sci_arttext&pid=S1807-59322011001100011"
        version := "2011" },
      { id := "reference-5"
        citation := "Brasil. Ministério da Saúde. Jornada do cuidado interdisciplinar ao paciente com síndrome pós-terapia intensiva. 2026."
        url := "https://www.gov.br/saude/pt-br/composicao/saes/publicacoes/ebook-jornada-do-cuidado-interdisciplinar-ao-paciente-com-sindrome-pos-terapia-intensiva-pics-da-uti-ate-o-domicilio/"
        version := "Ministério da Saúde, Jornada do cuidado, 2026" },
      { id := "reference-6"
        citation := "Lewis K, Balas MC, Stollings JL, et al. Crit Care Med. 2025;53(3):e711-e727. https://www.sccm.org/clinical-resources/guidelines/guidelines/focused-update-padis-guideline"
        url := "https://www.sccm.org/clinical-resources/guidelines/guidelines/focused-update-padis-guideline"
        version := "2025" },
      { id := "reference-7"
        citation := "Ely EW, Vanderbilt University. The Complete CAM-ICU Training Manual, 31 August 2016, pp. 6–7. https://www.icudelirium.org/resource-downloads/cam-icu-training-manual"
        url := "https://www.icudelirium.org/resource-downloads/cam-icu-training-manual"
        version := "Manual completo de Vanderbilt, edição revisada em 31/08/2016, pp. 6–7" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "CAM-ICU positivo exige alteração aguda/flutuação e desatenção (>2 erros), mais RASS diferente de zero ou pensamento desorganizado (>1 erro)."
        sources := #[{ sourceId := "reference-3", locator := "Fluxograma Vanderbilt, características 1–4 e dois limiares de erro" }, { sourceId := "reference-5", locator := "Figura 10, seção CAM-ICU, características 1–4 e sequência brasileira de dez letras" }]
        declarations := #["MedCalc.Calculators.CamIcu.hasInattention", "MedCalc.Calculators.CamIcu.hasAlteredLevelOfConsciousness", "MedCalc.Calculators.CamIcu.hasDisorganizedThinking", "MedCalc.Calculators.CamIcu.isPositive"]
        theorems := #["MedCalc.Calculators.CamIcu.positive_iff_vanderbilt_worksheet", "MedCalc.Calculators.CamIcu.feature_three_suffices", "MedCalc.Calculators.CamIcu.feature_four_required_when_calm"]
        support := .sourceVerified
        notes := "Comparados o fluxograma Vanderbilt e a Figura 10 brasileira. A versão do Ministério apresenta ABADBADAAI, as quatro perguntas, o comando e os limites de três e dois erros usados pelo formulário." },
      { id := "domain-1"
        kind := .domain
        statement := "RASS −4/−5 encerra como não avaliável. A partir de RASS −3, pode-se prosseguir com o CAM-ICU."
        sources := #[{ sourceId := "reference-7", locator := "Página 6, Assessing Consciousness, Step 1 Level of Consciousness: RASS" }]
        declarations := #["MedCalc.Calculators.CamIcu.parseInput", "MedCalc.Calculators.CamIcu.calculate"]
        theorems := #["MedCalc.Calculators.CamIcu.rass_minus_five_stops_assessment", "MedCalc.Calculators.CamIcu.rass_minus_four_stops_assessment", "MedCalc.Calculators.CamIcu.unassessable_has_null_findings"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: a etapa inicial manda parar em RASS −4/−5, reavaliar depois e prosseguir a partir de −3. Os detalhes do contrato JSON são decisões do aplicativo." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "O resultado é triagem de delirium, sem escore de gravidade nem indicação automática de fármacos."
        sources := #[{ sourceId := "reference-4", locator := "Methods/Results, comparação ao padrão DSM-IV em quatro UTIs brasileiras" }, { sourceId := "reference-5", locator := "Seção CAM-ICU e Figura 10, desfecho binário de rastreio" }, { sourceId := "reference-6", locator := "Focused Update, pergunta sobre antipsicóticos para tratamento do delirium" }]
        declarations := #["MedCalc.Calculators.CamIcu.calculate"]
        theorems := #["MedCalc.Calculators.CamIcu.screening_does_not_select_treatment"]
        support := .sourceVerified
        notes := "A validação brasileira avalia a identificação de delirium. O fluxograma classifica presença/ausência e a atualização de tratamento não estabelece prescrição a partir de rastreio positivo." }
    ]
    publicDocs := #[
      { toolId := some "cam-icu-delirium"
        method := "Algoritmo de rastreio de delirium dependente do estado de consciência."
        population := "Adultos em UTI; RASS −4/−5 é não avaliável."
        variant := "CAM-ICU com gate RASS e conteúdo brasileiro; não ICDSC."
        calculation := "Se avaliável: mudança aguda E desatenção E (consciência alterada OU pensamento desorganizado). Não é soma de pontos."
        thresholds := "Desatenção: ≥3 erros; pensamento: ≥2; consciência: RASS ≠0. RASS ≤−4 não produz resultado negativo."
        interpretation := "Positivo exige investigação etiológica; negativo deve ser repetido diante de flutuação. Não prescreve antipsicótico."
        limitations := "Tradução, habilidade do examinador, sedação, déficit sensorial e barreiras de comunicação interferem. O Ministério da Saúde apresenta a sequência de dez letras e as quatro perguntas da versão brasileira na Figura 10."
        inputs := #[
          { label := "RASS", unit := "−5 a +4" },
          { label := "Mudança aguda/flutuação", unit := "Sim/Não" },
          { label := "Erros de atenção", unit := "0–10" },
          { label := "Erros de pensamento/comando", unit := "0–5" }
        ]
        sources := #[
          { id := "cam-vanderbilt"
            reference := .evidence "reference-7" (some "Ely et al. Vanderbilt University, CAM-ICU Training Manual.") none
            role := "definition"
            supports := #["population", "thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A etapa inicial da p. 6 encerra em RASS −4 ou −5 e permite continuar em −3." },
          { id := "cam-ms"
            reference := .evidence "reference-5" (some "Ministério da Saúde. Jornada do cuidado interdisciplinar ao paciente com síndrome pós-terapia intensiva. Figura 10.") none
            role := "definition"
            supports := #["inputs", "calculation", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Comparados a sequência de letras ABADBADAAI, as quatro perguntas, o comando e a definição dos erros nas características 2 e 4." },
          { id := "cam2001"
            reference := .evidence "reference-1" (some "Ely EW, et al. Delirium in Mechanically Ventilated Patients: CAM-ICU. JAMA. 2001;286:2703–2710. DOI: 10.1001/jama.286.21.2703.") (some "https://jamanetwork.com/journals/jama/fullarticle/194422")
            role := "definition"
            supports := #["method", "population", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Texto primário conferido para natureza algorítmica e avaliação em pacientes ventilados. Redação brasileira e desempenho local não revalidados nesta consulta." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Conferidos o bloqueio pelo RASS, a lógica, os limites de erro e as instruções brasileiras. O instrumento identifica delirium e não mede sua intensidade." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "CAM-ICU"
    category := "critical-care-sepsis"
    description := "Algoritmo CAM-ICU para triagem de delirium em pacientes críticos"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Ely EW, et al. JAMA. 2001;286(21):2703-2710. DOI: 10.1001/jama.286.21.2703",
      "Vanderbilt University. CAM-ICU Worksheet. https://cdn.prod.website-files.com/5b0849daec50243a0a1e5e0c/644943ce0147180aa05d4039_CAM-ICU-tools-2023_worksheet.pdf",
      "Vanderbilt University. CAM-ICU Flowsheet. https://assets-global.website-files.com/5b0849daec50243a0a1e5e0c/656f9d329df092cd23ca69bf_CAM-ICU-tools-2023_flowsheet.pdf",
      "Gusmao-Flores D, et al. Clinics. 2011;66(11):1917-1922. DOI: 10.1590/S1807-59322011001100011.",
      "Brasil. Ministério da Saúde. Jornada do cuidado interdisciplinar ao paciente com síndrome pós-terapia intensiva. 2026.",
      "Lewis K, Balas MC, Stollings JL, et al. Crit Care Med. 2025;53(3):e711-e727. https://www.sccm.org/clinical-resources/guidelines/guidelines/focused-update-padis-guideline",
      "Ely EW, Vanderbilt University. The Complete CAM-ICU Training Manual, 31 August 2016, pp. 6–7. https://www.icudelirium.org/resource-downloads/cam-icu-training-manual"
    ]
    inputSchemaJson := .obj #[("oneOf", .arr #[
      Schema.object #[("rassScore", integerEnum (unassessableScores.map (·.reference.1)))],
      Schema.object #[
        ("rassScore", integerEnum (assessableScores.map (·.reference.1))),
        ("hasAcuteChangeOrFluctuation", Schema.boolean),
        ("saveAhaartErrorCount", errorCountSchema 10),
        ("disorganizedThinkingErrorCount", errorCountSchema 5)
      ]
    ])]
    resultSchemaJson :=
      let nullableBool := Value.obj #[("type", .arr #[.str "boolean", .str "null"])]
      SimpleClinicalResult.schema #[
        ("assessmentStatus", Schema.stringEnum #["positive", "negative", "unable-to-assess"]),
        ("isCamIcuPositive", nullableBool),
        ("hasAlteredLevelOfConsciousness", nullableBool)
      ] (valueSchema := Schema.stringEnum #["positivo", "negativo", "não avaliável"])
    evaluate := evaluateJson }

end MedCalc.Calculators.CamIcu
