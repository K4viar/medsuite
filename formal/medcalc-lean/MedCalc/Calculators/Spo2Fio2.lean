module

public import MedCalc.ArdsOxygenation

public section

namespace MedCalc.Calculators.Spo2Fio2

open MedCalc.ArdsOxygenation MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2"
def clinicalVersion := "2.1.0"
def spo2Range : NumberRange := .fromNats 50 97

def classify (raw : ExactRat) : Band :=
  if raw.le (.ofNat 148) then .severe
  else if raw.le (.ofNat 235) then .moderate
  else if raw.le (.ofNat 315) then .mild
  else .aboveThreshold

private def label : Band → String
  | .severe => "equivalente aproximado a hipoxemia grave"
  | .moderate => "equivalente aproximado a hipoxemia moderada"
  | .mild => "equivalente aproximado a hipoxemia leve"
  | .aboveThreshold => "acima do limiar de hipoxemia da SARA por S/F"

def rawRatio (settings : Settings) (spo2 : JsonNum) : Option ExactRat :=
  (ExactRat.ofJsonNum spo2).div? settings.correctedFio2

def rawRiceEstimate (sfRatio : ExactRat) : ExactRat :=
  (((sfRatio.sub (.ofNat 64)).mul (.ofNat 100)).divPosNat 84 (by decide))

def canEstimateRice (settings : Settings) : Bool :=
  match settings.altitude with
  | .standard _ => true
  | _ => false

def riceEstimate (settings : Settings) (sfRatio : ExactRat) : Option JsonNum :=
  let raw := rawRiceEstimate sfRatio
  if canEstimateRice settings && raw.ge (.ofNat 0) then
    some (raw.roundToJsonNum 1)
  else none

def warningsFor (settings : Settings) (spo2 : JsonNum) (raw : ExactRat) : Array ClinicalWarning :=
  let warnings := #[
    if spo2.toFloat < 90 then
      { level := .caution
        message := "SpO2 <90% exige cautela adicional: erro do oxímetro pode alterar substancialmente o S/F. Confirme sinal adequado e gasometria quando a decisão depender da categoria." }
    else
      { level := .info
        message := "S/F só é válido na Definição Global quando SpO2 <=97%. Verifique onda/sinal, posicionamento do sensor, perfusão, movimento, pigmentação cutânea e suspeita de dis-hemoglobinemia." },
    if settings.pressure.isNone then noAltitudeWarning else
      { level := .info
        message := "Foi aplicada a correção de altitude da AMIB/SBPT ao resultado principal. A expressão brasileira diverge da forma algébrica da Definição Global. A razão e a faixa internacionais aparecem separadamente nas medidas. A inversão da equação de Rice não foi exibida em altitude." }
  ]
  if canEstimateRice settings && (rawRiceEstimate raw).lt (.ofNat 0) then
    warnings.push
      { level := .caution
        message := "O S/F está abaixo do intercepto da equação de Rice; a estimativa P/F não foi exibida para evitar um valor negativo ou artificialmente truncado." }
  else warnings

def calculate (settings : Settings) (spo2 : JsonNum) (raw : ExactRat) : SimpleClinicalResult :=
  let globalRatio := settings.globalAltitudeRatio spo2
  let shown := raw.roundToJsonNum 1
  let band := classify raw
  let estimatedPf := riceEstimate settings raw
  let estimateMetric : ResultMetric :=
    match estimatedPf with
    | none => { label := "P/F estimado", value := .str "não estimado" }
    | some value => { label := "P/F estimado", value := .num value, unit := some "mmHg" }
  let status := band.classificationStatus settings
  let summaryPrefix := s!"S/F{settings.altitudeLabel} {shown.toString}: "
  let summary := summaryPrefix ++
    (if status = .provisional then s!"{label band} como {provisionalAltitudeSummary}"
    else if band = .aboveThreshold then "acima de 315, sem critério de hipoxemia para SARA por este índice."
    else if status = .formal then s!"{label band}, faixa formal de gravidade para SARA intubada."
    else s!"{label band} como faixa numérica; sem intubação com PEEP >=5 cmH2O, não atribui gravidade formal de SARA.")
  let categoryLabel := if status = .provisional then s!"{label band} como faixa provisória"
    else if band = .aboveThreshold || status = .formal then label band
    else s!"{label band} apenas como referência numérica"
  { title := "Relação SpO2/FiO2"
    value := .num shown
    unit := some "S/F"
    tone := band.tone
    extraFields := settings.resultFields ++ internationalComparison globalRatio classify ++ settings.unadjusted spo2 "unadjustedSfRatio" ++ #[
      ("sfRatio", .num shown), ("estimatedPao2Fio2Ratio", (estimatedPf.map Value.num).getD .null),
      ("severity", .str band.code), ("classificationStatus", .str status.code)
    ]
    metrics := some (#[{ label := "SpO2", value := .num spo2, unit := some "%" }] ++
      settings.fio2Metrics ++ internationalMetrics globalRatio (label ∘ classify) ++ #[estimateMetric, settings.peepMetric])
    breakdown := some #[
      { label := "S/F", value := .num shown },
      { label := "Equação Rice", value := .str "P/F = (S/F - 64) / 0,84" },
      { label := "Faixa de oxigenação", value := .str categoryLabel }]
    interpretation :=
      { severity := band.severity
        summary := summary
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use como estimativa não invasiva quando gasometria arterial não está disponível; confirme com PaO2/FiO2 quando a decisão clínica depender do valor.",
          "Em não intubados, S/F <=315 integra o critério de oxigenação somente com CNAF >=30 L/min ou VNI/CPAP com pressão expiratória >=5 cmH2O; as faixas prognósticas permanecem incertas."
        ]
        warnings := warningsFor settings spo2 raw } }

theorem global_cutoffs (raw : ExactRat) :
    (classify raw = .severe ↔ raw.le (.ofNat 148)) ∧
    (classify raw = .moderate ↔ raw.le (.ofNat 148) = false ∧ raw.le (.ofNat 235)) ∧
    (classify raw = .mild ↔ raw.le (.ofNat 148) = false ∧ raw.le (.ofNat 235) = false ∧ raw.le (.ofNat 315)) ∧
    (classify raw = .aboveThreshold ↔ raw.le (.ofNat 148) = false ∧ raw.le (.ofNat 235) = false ∧ raw.le (.ofNat 315) = false) := by
  by_cases severe : raw.le (.ofNat 148) = true <;> by_cases moderate : raw.le (.ofNat 235) = true <;>
    by_cases mild : raw.le (.ofNat 315) = true <;> simp [classify, severe, moderate, mild]

theorem clinical_severity_uses_raw_ratio (settings : Settings) (spo2 : JsonNum) (raw : ExactRat) :
    (calculate settings spo2 raw).tone = (classify raw).tone := by
  rfl

theorem rice_only_without_high_altitude_with_nonnegative_estimate (settings : Settings) (sfRatio : ExactRat) :
    (riceEstimate settings sfRatio).isSome = true ↔
      canEstimateRice settings = true ∧ (rawRiceEstimate sfRatio).ge (.ofNat 0) = true := by
  by_cases altitude : canEstimateRice settings = true <;>
    by_cases supported : (rawRiceEstimate sfRatio).ge (.ofNat 0) = true <;>
    simp [riceEstimate, altitude, supported]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "inclusive_global_definition_cutoffs",
      "classification_before_display_rounding",
      "brazilian_altitude_denominator",
      "global_altitude_multiplier",
      "formal_severity_requires_intubation_and_peep",
      "missing_pressure_makes_band_provisional",
      "rice_estimate_requires_nonnegative_value_and_no_known_high_altitude"
    ]
    unverifiedScope := #[
      altitudeLimitation,
      "The clinical applicability of S/F depends on the oxygenation signal, ventilatory support and the rest of the ARDS criteria. The inverse Rice equation is a population regression, with no individual prediction guarantee or formal numerical error bound."
    ] }

def evaluateInput (settings : Settings) (spo2 : JsonNum) : Value :=
  if !settings.adult then errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE" pediatricReason
  else match rawRatio settings spo2 with
    | some raw => okEnvelope calculatorId clinicalVersion verification (calculate settings spo2 raw).toJson
    | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "A FiO2 deve ser maior que zero."

def evaluateJson (input : Value) : Value :=
  match readSettings input, spo2Range.read input "spo2Percent" with
  | some settings, some spo2 => evaluateInput settings spo2
  | _, _ => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe SpO2 entre 50% e 97%, FiO2 válida, condição de intubação/PEEP e, se usada pressão barométrica entre 300 e 760 mmHg, informe também a altitude do local."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Rice TW, et al. Comparison of the SpO2/FIO2 ratio and the PaO2/FIO2 ratio in patients with acute lung injury or ARDS. https://pubmed.ncbi.nlm.nih.gov/17573487/"
        url := "https://pubmed.ncbi.nlm.nih.gov/17573487/"
        version := "Rice et al. Chest. 2007;132(2):410–417; DOI: 10.1378/chest.07-0617" },
      { id := "global-ards"
        citation := "Matthay MA, et al. A New Global Definition of Acute Respiratory Distress Syndrome. Am J Respir Crit Care Med. 2024;209:37–47. DOI: 10.1164/rccm.202303-0558WS."
        url := "https://doi.org/10.1164/rccm.202303-0558WS"
        version := "2024" },
      { id := "amib-2024"
        citation := "AMIB/SBPT. Orientações Práticas em Ventilação Mecânica. 2024, Tema 14, p. 131."
        url := "https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/12100249/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-11-1.pdf"
        version := "2024" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: SpO2/FiO2 e equivalência com PaO2/FiO2. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2.md", sha256 := "9278ee9d7b8b73294f29c93818036da00699a4aed3f480fb9e3ef0e679739af7" } }
    ]
    claims := #[
      { id := "ratios"
        kind := .formula
        statement := "S/F é SpO₂ em porcentagem dividida por FiO₂ em fração; a inversa opcional de Rice é P/F=(S/F−64)/0,84."
        sources := #[{ sourceId := "ref-1", locator := "Results, equation and training/validation thresholds in the original study" }, { sourceId := "global-ards", locator := "Table 1, oxygenation and footnote §" }]
        declarations := #["MedCalc.Calculators.Spo2Fio2.rawRatio", "MedCalc.Calculators.Spo2Fio2.rawRiceEstimate", "MedCalc.Calculators.Spo2Fio2.riceEstimate"]
        theorems := #["MedCalc.Calculators.Spo2Fio2.rice_only_without_high_altitude_with_nonnegative_estimate"]
        support := .sourceVerified
        notes := "A regressão publicada é S/F = 64 + 0,84 × P/F. A estimativa exibida é a inversão algébrica desta reta. O estudo não fornece predição individual exata." },
      { id := "global-bands"
        kind := .classification
        statement := "A definição global usa S/F ≤315 e, no contexto intubado elegível, cortes 315, 235 e 148; a classificação utiliza o valor bruto e SpO₂ não superior a 97%."
        sources := #[{ sourceId := "global-ards", locator := "Table 1, Intubated ARDS, oxygenation and footnotes §, ¶" }]
        declarations := #["MedCalc.Calculators.Spo2Fio2.spo2Range", "MedCalc.Calculators.Spo2Fio2.classify", "MedCalc.Calculators.Spo2Fio2.evaluateInput"]
        theorems := #["MedCalc.Calculators.Spo2Fio2.global_cutoffs", "MedCalc.Calculators.Spo2Fio2.clinical_severity_uses_raw_ratio"]
        support := .sourceVerified
        notes := "A tabela inclui os limites superiores 315, 235 e 148, saturação ≤97% e PEEP mínima de 5 para os estratos em intubados." },
      { id := "altitude-conflict"
        kind := .formula
        statement := "Acima de 1.000 m, a AMIB/SBPT divide a medida por FiO₂ × (pressão/760). A Definição Global multiplica a razão básica por pressão/760. O resultado principal segue a AMIB/SBPT e o comparativo exibe a razão e a faixa internacionais."
        sources := #[{ sourceId := "global-ards", locator := "Table 1, footnote ǁ, altitude >1,000 m" }, { sourceId := "amib-2024", locator := "Tema 14, Tabela 1, p. 131, nota sobre pressão barométrica" }]
        declarations := #["MedCalc.Calculators.Spo2Fio2.rawRatio", "MedCalc.Calculators.Spo2Fio2.warningsFor"]
        theorems := #["MedCalc.ArdsOxygenation.uses_brazilian_pressure_denominator", "MedCalc.ArdsOxygenation.global_adjustment_multiplies_unadjusted_ratio", "MedCalc.ArdsOxygenation.pressure_requires_altitude_above_1000", "MedCalc.ArdsOxygenation.high_altitude_without_pressure"]
        support := .sourceVerified
        notes := "As duas tabelas exigem altitude estritamente acima de 1.000 m. O contrato exige altitude junto com a pressão e usa a comparação decimal exata. Abaixo de 760 mmHg a razão internacional diminui e a brasileira aumenta. Cada faixa usa o valor do próprio protocolo. A superioridade clínica de uma correção não foi demonstrada." },
      { id := "rice-domain"
        kind := .domain
        statement := "A inversa de Rice é suprimida quando negativa ou quando a altitude informada supera 1.000 m; o fluxo não aplica a adultos fora dos critérios explícitos nem à pediatria."
        sources := #[{ sourceId := "documentation-1", locator := "Material altitude divergence" }]
        declarations := #["MedCalc.Calculators.Spo2Fio2.riceEstimate", "MedCalc.Calculators.Spo2Fio2.evaluateInput", "MedCalc.Calculators.Spo2Fio2.calculate"]
        theorems := #["MedCalc.Calculators.Spo2Fio2.rice_only_without_high_altitude_with_nonnegative_estimate"]
        support := .projectDecision
        notes := "Restrição conservadora de extrapolação, sem validação clínica adicional implícita." }
    ]
    publicDocs := #[
      { toolId := some "spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2"
        method := "Relação SpO₂/FiO₂ em adulto, com faixas S/F da Definição Global de SARA e estimativa opcional de P/F pela inversão da regressão de Rice quando não há altitude conhecida acima de 1.000 m."
        population := "Adulto com SpO₂ entre 50% e 97%. A Definição Global limita o uso de S/F a SpO₂ ≤97%; o aplicativo também exige confirmação de intubação + PEEP ≥5 para rotular gravidade formal."
        variant := "Combina S/F e faixas da Definição Global 2024, regressão de Rice 2007 sem altitude e correção de altitude AMIB/SBPT 2024; suprime a inversão de Rice acima de 1.000 m."
        calculation := "S/F = SpO₂/FiO₂. Sem altitude conhecida acima de 1.000 m, a estimativa de P/F é (S/F − 64)/0,84, inversão da regressão de Rice; valores negativos não são mostrados. Acima de 1.000 m, com pressão barométrica, o runtime segue AMIB/SBPT: FiO₂ corrigida = FiO₂ × (pressão/760) e S/F = SpO₂/FiO₂ corrigida; o comparativo internacional multiplica o S/F básico por pressão/760. Cada valor recebe a faixa correspondente. A estimativa de Rice é suprimida em altitude acima de 1.000 m mesmo com pressão ainda indisponível."
        thresholds := "S/F >315: acima do limiar; >235–315: leve; >148–235: moderada; ≤148: grave. Classificação usa a razão exata antes do arredondamento. SpO₂ >97% é rejeitada; SpO₂ <90% recebe cautela adicional por sensibilidade a erro de oximetria, sem criar uma nova categoria de SARA."
        interpretation := "S/F é uma aproximação não invasiva. Em não intubados, S/F ≤315 integra o critério de oxigenação apenas com CNAF ≥30 L/min ou VNI/CPAP com pressão expiratória ≥5 cmH₂O; a ferramenta não fecha diagnóstico de SARA."
        limitations := "Movimento, perfusão, posicionamento, pigmentação cutânea, dis-hemoglobinemia e mudanças recentes de FiO₂/fluxo podem afetar SpO₂. Rice foi derivado em pacientes com ALI/ARDS e SpO₂ ≤97%, e sua inversão não foi validada pela implementação com a correção brasileira de altitude. A divergência de altitude entre AMIB/SBPT e o artigo internacional permanece explícita. Acima de 1.000 m sem pressão local, a relação permanece sem ajuste e a faixa é provisória."
        inputs := #[
          { label := "Confirmação de população adulta", unit := "Sim/Não explícito", notes := some "Não é inferida de outros exames" },
          { label := "SpO₂", unit := "%" },
          { label := "FiO₂", unit := "fração 0,21–1 ou porcentagem 21–100" },
          { label := "Intubação com PEEP ≥5 cmH₂O", unit := "Sim/Não explícito" },
          { label := "Altitude do local", unit := "m", notes := some "Obrigatória junto com a pressão. O ajuste exige altitude >1.000 m." },
          { label := "Pressão barométrica local", unit := "mmHg", notes := some "Opcional, de 300 a 760 mmHg" }
        ]
        sources := #[
          { id := "rice2007"
            reference := .evidence "ref-1" (some "Rice TW, Wheeler AP, Bernard GR, et al. Comparison of the SpO2/FiO2 ratio and the PaO2/FiO2 ratio in patients with acute lung injury or ARDS. Chest. 2007;132:410–417. DOI: 10.1378/chest.07-0617.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original conferido: SpO2 ≤97%, S/F = 64 + 0,84 × P/F e correspondências S/F 235↔P/F 200 e 315↔300. Não valida inversão com correção de altitude." },
          { id := "globalArds2024"
            reference := .evidence "global-ards" (some "Matthay MA, Arabi Y, Arroliga AC, et al. A New Global Definition of Acute Respiratory Distress Syndrome. Am J Respir Crit Care Med. 2024;209:37–47. DOI: 10.1164/rccm.202303-0558WS.") (some "https://academic.oup.com/ajrccm/article/209/1/37/8427597")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Tabela da definição conferida: P/F ≤300, S/F ≤315 com SpO2 ≤97%, faixas de gravidade em intubados, critérios de suporte não invasivo e correção de altitude multiplicando a relação por pressão/760." },
          { id := "amibSbpt2024"
            reference := .publicContext "AMIB/SBPT. Orientações Práticas em Ventilação Mecânica 2024. Tema 14: diagnóstico e classificação atual da SARA." (some "https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/18120131/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-17.pdf")
            role := "context"
            supports := #["population", "inputs", "calculation", "thresholds", "interpretation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Tabela brasileira conferida: faixas P/F e S/F, SpO2 ≤97%, PEEP/CPAP e expressão FiO2 corrigida = FiO2 × pressão barométrica/760 acima de 1.000 m." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "Regressão de Rice e faixas S/F foram conferidas. A correção de altitude implementada confere com AMIB/SBPT e diverge da forma internacional; a supressão da inversão de Rice em altitude é uma salvaguarda local, não uma validação externa." }
        discrepancies := #[
          { claim := "A correção de altitude brasileira e a internacional são formas equivalentes do mesmo ajuste S/F."
            observed := "O resultado principal divide SpO₂ por FiO₂ × (Pbar/760); a Definição Global multiplica SpO₂/FiO₂ por Pbar/760."
            sources := #["globalArds2024", "amibSbpt2024"]
            nature := "Divergência algébrica material entre fontes atuais, já sinalizada no produto."
            humanDecision := "A AMIB/SBPT governa o resultado principal. O comparativo aplica a Definição Global ao mesmo dado bruto." },
          { claim := "A equação inversa de Rice está validada também após correção de altitude."
            observed := "O código deliberadamente não calcula P/F estimado quando há pressão barométrica informada."
            sources := #["rice2007", "amibSbpt2024"]
            nature := "Extrapolação não confirmada; a implementação opta por não produzir o número."
            humanDecision := "Manter ou revisar essa política apenas após avaliação clínica da evidência de validação em altitude." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Relação SpO2/FiO2"
    category := "renal-electrolytes-acid-base"
    description := "Relação S/F, faixas de oxigenação na SARA e estimativa de P/F por Rice"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Rice TW, et al. Comparison of the SpO2/FIO2 ratio and the PaO2/FIO2 ratio in patients with acute lung injury or ARDS. https://pubmed.ncbi.nlm.nih.gov/17573487/",
      "Matthay MA, et al. A New Global Definition of Acute Respiratory Distress Syndrome. Am J Respir Crit Care Med. 2024;209:37–47. DOI: 10.1164/rccm.202303-0558WS.",
      "AMIB/SBPT. Orientações Práticas em Ventilação Mecânica. 2024, Tema 14, p. 131."
    ]
    inputSchemaJson := inputSchema "spo2Percent" spo2Range.schema
    resultSchemaJson := resultSchema "sfRatio" "unadjustedSfRatio" #[
      ("estimatedPao2Fio2Ratio", .obj #[("type", .arr #[.str "number", .str "null"])])]
    evaluate := evaluateJson }

end MedCalc.Calculators.Spo2Fio2
