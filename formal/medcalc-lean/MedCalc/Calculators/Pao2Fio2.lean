module

public import MedCalc.ArdsOxygenation
import all MedCalc.ArdsOxygenation

public section

namespace MedCalc.Calculators.Pao2Fio2

open MedCalc.ArdsOxygenation MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "relacao-pao2-fio2-ards"
def clinicalVersion := "2.1.0"

def pao2UpperLimit : Nat := 800

def readPao2 (input : Value) : Option JsonNum :=
  (input.getNum? "pao2MmHg").filter fun number =>
    let reading := ExactRat.ofJsonNum number
    reading.gt (.ofNat 0) && reading.le (.ofNat pao2UpperLimit)

def classify (raw : ExactRat) : Band :=
  if raw.le (.ofNat 100) then .severe
  else if raw.le (.ofNat 200) then .moderate
  else if raw.le (.ofNat 300) then .mild
  else .aboveThreshold

private def label : Band → String
  | .severe => "hipoxemia grave"
  | .moderate => "hipoxemia moderada"
  | .mild => "hipoxemia leve"
  | .aboveThreshold => "acima do limiar de hipoxemia da SARA"

def rawRatio (settings : Settings) (pao2 : JsonNum) : Option ExactRat :=
  (ExactRat.ofJsonNum pao2).div? settings.correctedFio2

def calculate (settings : Settings) (pao2 : JsonNum) (raw : ExactRat) : SimpleClinicalResult :=
  let globalRatio := settings.globalAltitudeRatio pao2
  let shown := raw.roundToJsonNum 1
  let band := classify raw
  let status := band.classificationStatus settings
  let summaryPrefix := s!"Relação P/F{settings.altitudeLabel} {shown.toString} mmHg: "
  let summary := summaryPrefix ++
    (if status = .provisional then s!"{label band} como {provisionalAltitudeSummary}"
    else if band = .aboveThreshold then "acima de 300 mmHg, sem critério de hipoxemia para SARA por este índice."
    else if status = .formal then s!"{label band}, faixa formal de gravidade para SARA intubada."
    else s!"{label band} como faixa numérica; sem intubação com PEEP >=5 cmH2O, não atribui gravidade formal de SARA.")
  let categoryLabel := if status = .provisional then s!"{label band} como faixa provisória"
    else if band = .aboveThreshold || status = .formal then label band
    else s!"{label band} apenas como referência numérica"
  { title := "Relação PaO2/FiO2"
    value := .num shown
    unit := some "mmHg"
    tone := band.tone
    extraFields := settings.resultFields ++ internationalComparison globalRatio classify ++ settings.unadjusted pao2 "unadjustedRatio" ++
      #[("ratio", .num shown), ("severity", .str band.code), ("classificationStatus", .str status.code)]
    metrics := some (#[{ label := "PaO2", value := .num pao2, unit := some "mmHg" }] ++
      settings.fio2Metrics ++ internationalMetrics globalRatio (label ∘ classify) ++ #[settings.peepMetric])
    breakdown := some #[
      { label := "P/F", value := .num shown, unit := some "mmHg" },
      { label := "Faixa de oxigenação", value := .str categoryLabel }]
    interpretation :=
      { severity := band.severity
        summary := summary
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use para quantificar oxigenação e acompanhar tendência em conjunto com FiO2, modo ventilatório, PEEP, imagem e causa da insuficiência respiratória.",
          "Em não intubados, P/F <=300 integra o critério de oxigenação somente com CNAF >=30 L/min ou VNI/CPAP com pressão expiratória >=5 cmH2O; as faixas de gravidade não estão validadas nesse grupo."
        ]
        warnings := #[
          { level := .info
            message := "A relação P/F isolada não diagnostica SARA. A Definição Global também exige fator predisponente, início em até uma semana, imagem bilateral e edema não explicado primariamente por causa cardiogênica/sobrecarga." },
          if settings.pressure.isNone then noAltitudeWarning else
            { level := .info
              message := "Foi aplicada a correção de altitude da AMIB/SBPT ao resultado principal. A expressão brasileira diverge da forma algébrica da Definição Global. A razão e a faixa internacionais aparecem separadamente nas medidas. Meça após pelo menos 30 minutos em repouso desde a mudança de posição, FiO2 ou fluxo." }
        ] } }

theorem global_cutoffs (raw : ExactRat) :
    (classify raw = .severe ↔ raw.le (.ofNat 100)) ∧
    (classify raw = .moderate ↔ raw.le (.ofNat 100) = false ∧ raw.le (.ofNat 200)) ∧
    (classify raw = .mild ↔ raw.le (.ofNat 100) = false ∧ raw.le (.ofNat 200) = false ∧ raw.le (.ofNat 300)) ∧
    (classify raw = .aboveThreshold ↔ raw.le (.ofNat 100) = false ∧ raw.le (.ofNat 200) = false ∧ raw.le (.ofNat 300) = false) := by
  by_cases severe : raw.le (.ofNat 100) = true <;> by_cases moderate : raw.le (.ofNat 200) = true <;>
    by_cases mild : raw.le (.ofNat 300) = true <;> simp [classify, severe, moderate, mild]

theorem clinical_severity_uses_raw_ratio (settings : Settings) (pao2 : JsonNum) (raw : ExactRat) :
    (calculate settings pao2 raw).tone = (classify raw).tone := by
  rfl

theorem altitude_presentation_preserves_both_conventions (settings : Settings) (pao2 pressure : JsonNum)
    (brazilian global : ExactRat) (atAltitude : settings.pressure = some pressure)
    (localRatio : (ExactRat.ofJsonNum pao2).div? ((ExactRat.ofJsonNum settings.fio2Fraction).mul
      ((ExactRat.ofJsonNum pressure).divPosNat 760 (by decide))) = some brazilian)
    (comparison : settings.globalAltitudeRatio pao2 = some global) :
    rawRatio settings pao2 = some brazilian ∧
      (calculate settings pao2 brazilian).value = .num (brazilian.roundToJsonNum 1) ∧
      (calculate settings pao2 brazilian).interpretation.severity = (classify brazilian).severity ∧
      ("globalDefinitionRatio", Value.num (global.roundToJsonNum 1)) ∈ (calculate settings pao2 brazilian).extraFields ∧
      ("globalDefinitionBand", Value.str (classify global).code) ∈ (calculate settings pao2 brazilian).extraFields := by
  refine ⟨?_, rfl, rfl, ?_, ?_⟩
  · simpa [rawRatio, uses_brazilian_pressure_denominator settings pressure atAltitude] using localRatio
  all_goals simp [calculate, comparison, internationalComparison]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "inclusive_global_definition_cutoffs",
      "classification_before_display_rounding",
      "brazilian_altitude_denominator",
      "global_altitude_multiplier",
      "brazilian_main_value_and_separate_global_band_at_altitude",
      "formal_severity_requires_intubation_and_peep",
      "missing_pressure_makes_band_provisional"
    ]
    unverifiedScope := #[
      altitudeLimitation,
      "The instrument evaluates an oxygenation component only. Predisposing factors, imaging, edema and respiratory support require clinical assessment. Both tables include P/F = 200 in the moderate category."
    ] }

def evaluateInput (settings : Settings) (pao2 : JsonNum) : Value :=
  if !settings.adult then errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE" pediatricReason
  else match rawRatio settings pao2 with
    | some raw => okEnvelope calculatorId clinicalVersion verification (calculate settings pao2 raw).toJson
    | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "A FiO2 deve ser maior que zero."

def evaluateJson (input : Value) : Value :=
  match readSettings input, readPao2 input with
  | some settings, some pao2 => evaluateInput settings pao2
  | _, _ => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe PaO2 positiva de até 800 mmHg, FiO2 válida, condição de intubação/PEEP e, se usada pressão barométrica entre 300 e 760 mmHg, informe também a altitude do local."

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Matthay MA, et al. A New Global Definition of Acute Respiratory Distress Syndrome, table 1. https://pmc.ncbi.nlm.nih.gov/articles/PMC10870872/"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC10870872/"
      version := "Matthay et al., Am J Respir Crit Care Med. 2024;209(1):37–47" },
    { id := "reference-2"
      citation := "AMIB/SBPT. Orientações Práticas em Ventilação Mecânica, tema 14, tabela 1, p. 131. https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/12100249/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-11-1.pdf"
      url := "https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/12100249/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-11-1.pdf"
      version := "AMIB/SBPT, Orientações Práticas em Ventilação Mecânica, setembro de 2024" },
    { id := "documentation-1"
      citation := "Registro interno MedCalc: Relação PaO2/FiO2. Não equivale a conferência independente das fontes citadas."
      url := ""
      version := "Nota interna do repositório (integridade conferida por SHA-256)"
      artifact := some { path := "docs/clinical-references/medcalc/references/relacao-pao2-fio2-ards.md", sha256 := "a0d50777601ec82939fa1b0a1e0bead7a0e8135fb03d59c76f0e88cf736b4887" } }
  ]
  claims := #[
      { id := "protocolo-principal"
        kind := .domain
        statement := "Ao informar pressão em altitude, a apresentação principal preserva a convenção AMIB/SBPT. A razão internacional recebe faixa própria."
        sources := #[{ sourceId := "documentation-1", locator := "Material altitude divergence" }]
        declarations := #["MedCalc.Calculators.Pao2Fio2.calculate", "MedCalc.ArdsOxygenation.internationalComparison"]
        theorems := #["MedCalc.Calculators.Pao2Fio2.altitude_presentation_preserves_both_conventions", "MedCalc.ArdsOxygenation.global_adjustment_multiplies_unadjusted_ratio"]
        support := .projectDecision
        notes := "Com pressão informada, a prova liga o denominador brasileiro ao valor principal e à sua classificação. A razão da Definição Global aparece com sua própria faixa no comparativo." },
    { id := "formula-1"
      kind := .formula
      statement := "A razão básica é PaO₂ dividida por FiO₂ em fração; classificação usa o valor bruto. As bandas 100, 200 e 300 são apenas o componente de oxigenação da definição de SARA."
      sources := #[{ sourceId := "reference-1", locator := "Table 1, Intubated ARDS, oxygenation and footnotes §, ¶" }, { sourceId := "reference-2", locator := "Tema 14, Tabela 1, p. 131, hipoxemia em intubados" }]
      declarations := #["MedCalc.Calculators.Pao2Fio2.rawRatio", "MedCalc.Calculators.Pao2Fio2.classify", "MedCalc.Calculators.Pao2Fio2.calculate"]
      theorems := #["MedCalc.Calculators.Pao2Fio2.global_cutoffs", "MedCalc.Calculators.Pao2Fio2.clinical_severity_uses_raw_ratio"]
      support := .sourceVerified
      notes := "As duas tabelas incluem 100, 200 e 300 no estrato inferior. O valor de 200 foi confirmado também na imagem da tabela brasileira." },
    { id := "formula-2"
      kind := .formula
      statement := "Acima de 1.000 m, a AMIB/SBPT divide a medida por FiO₂ × (pressão/760). A Definição Global multiplica a razão básica por pressão/760. O resultado principal segue a AMIB/SBPT e o comparativo exibe a razão e a faixa internacionais."
      sources := #[{ sourceId := "reference-1", locator := "Table 1, footnote ǁ, altitude >1,000 m" }, { sourceId := "reference-2", locator := "Tema 14, Tabela 1, p. 131, nota sobre pressão barométrica" }]
      declarations := #["MedCalc.Calculators.Pao2Fio2.rawRatio", "MedCalc.ArdsOxygenation.Settings.correctedFio2"]
      theorems := #["MedCalc.ArdsOxygenation.uses_brazilian_pressure_denominator", "MedCalc.ArdsOxygenation.global_adjustment_multiplies_unadjusted_ratio", "MedCalc.ArdsOxygenation.pressure_requires_altitude_above_1000", "MedCalc.ArdsOxygenation.high_altitude_without_pressure"]
      support := .sourceVerified
      notes := "As duas tabelas exigem altitude estritamente acima de 1.000 m. O contrato exige altitude junto com a pressão e usa a comparação decimal exata. Abaixo de 760 mmHg a razão internacional diminui e a brasileira aumenta. Cada faixa usa o valor do próprio protocolo. A superioridade clínica de uma correção não foi demonstrada." },
    { id := "domain-3"
      kind := .domain
      statement := "As faixas formais de gravidade exigem adulto intubado com PEEP ≥5; uma razão isolada não confirma todos os critérios de SARA."
      sources := #[{ sourceId := "reference-1", locator := "Table 1, all ARDS, nonintubated and intubated categories and note ¶" }]
      declarations := #["MedCalc.Calculators.Pao2Fio2.evaluateInput", "MedCalc.Calculators.Pao2Fio2.calculate", "MedCalc.ArdsOxygenation.Band.classificationStatus"]
      theorems := #["MedCalc.ArdsOxygenation.formal_severity_requires_intubation_and_peep", "MedCalc.ArdsOxygenation.missing_pressure_makes_band_provisional"]
      support := .sourceVerified
      notes := "Conferidos o contexto de intubação, PEEP ≥5, suporte não invasivo e critérios temporais, radiológicos e de edema." }
  ]
  publicDocs := #[
    { toolId := some "relacao-pao2-fio2-ards"
      method := "Relação PaO₂/FiO₂ em adulto com categorização de hipoxemia da Definição Global de SARA e correção opcional de altitude segundo a expressão publicada pela AMIB/SBPT."
      population := "Adulto. A gravidade formal é atribuída pelo aplicativo apenas quando há confirmação de intubação com PEEP ≥5 cmH₂O; em não intubados a relação é exibida como componente numérico e a documentação lembra os requisitos de CNAF/VNI/CPAP da Definição Global."
      variant := "Definição Global 2024 para faixas e elegibilidade, porém com correção de altitude da AMIB/SBPT 2024 por FiO₂ corrigida. Essa variante brasileira não é algebraicamente equivalente à correção multiplicativa do artigo internacional."
      calculation := "Sem ajuste, P/F = PaO₂/FiO₂. Acima de 1.000 m, com pressão barométrica: a implementação segue AMIB/SBPT, calcula FiO₂ corrigida = FiO₂ × (pressão/760) e então P/F = PaO₂/FiO₂ corrigida. O comparativo internacional multiplica a razão básica por pressão/760 e calcula sua própria faixa. A classificação usa a razão exata. A exibição usa uma casa decimal."
      thresholds := "P/F >300: acima do limiar de hipoxemia; >200–300: leve; >100–200: moderada; ≤100: grave. As categorias formais do aplicativo exigem intubação + PEEP ≥5. Para não intubados, P/F ≤300 integra a definição apenas no contexto de CNAF ≥30 L/min ou VNI/CPAP com pressão expiratória ≥5 cmH₂O e com os demais critérios de SARA."
      interpretation := "A relação de oxigenação isolada não diagnostica SARA: início temporal, imagem bilateral e edema não predominantemente cardiogênico/sobrecarga também precisam ser avaliados. Sem suporte elegível, o programa evita transformar a faixa numérica em gravidade formal."
      limitations := "FiO₂ estimada, mudanças recentes de suporte, altitude e qualidade da gasometria alteram o valor. O contrato exige altitude junto com a pressão barométrica e aceita pressões de 300 a 760 mmHg. Há uma divergência material entre a fórmula brasileira de altitude implementada e a fórmula algébrica do artigo internacional; o produto a expõe em vez de ocultá-la. Acima de 1.000 m sem pressão local, a relação permanece sem ajuste e a faixa é provisória."
      inputs := #[
        { label := "Confirmação de população adulta", unit := "Sim/Não explícito", notes := some "Não é inferida de outros exames" },
        { label := "PaO₂", unit := "mmHg" },
        { label := "FiO₂", unit := "fração 0,21–1 ou porcentagem 21–100" },
        { label := "Intubação com PEEP ≥5 cmH₂O", unit := "Sim/Não explícito" },
        { label := "Altitude do local", unit := "m", notes := some "Obrigatória junto com a pressão. O ajuste exige altitude >1.000 m." },
        { label := "Pressão barométrica local", unit := "mmHg", notes := some "Opcional, de 300 a 760 mmHg" }
      ]
      sources := #[
        { id := "globalArds2024"
          reference := .evidence "reference-1" (some "Matthay MA, Arabi Y, Arroliga AC, et al. A New Global Definition of Acute Respiratory Distress Syndrome. Am J Respir Crit Care Med. 2024;209:37–47. DOI: 10.1164/rccm.202303-0558WS.") (some "https://academic.oup.com/ajrccm/article/209/1/37/8427597")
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
          summary := "Faixas P/F e requisitos de suporte conferem. A correção de altitude do runtime corresponde ao documento AMIB/SBPT, mas diverge em direção algébrica da Definição Global internacional para pressões abaixo de 760 mmHg." }
      discrepancies := #[
        { claim := "A correção de altitude usada no runtime é equivalente à expressão internacional da Definição Global."
          observed := "O resultado principal divide PaO₂ por FiO₂ × (Pbar/760), seguindo AMIB/SBPT. O artigo internacional multiplica a relação PaO₂/FiO₂ por Pbar/760."
          sources := #["globalArds2024", "amibSbpt2024"]
          nature := "Divergência material entre fontes atuais: para pressão local inferior a 760 mmHg, as duas expressões deslocam a relação em direções opostas."
          humanDecision := "O resultado principal preserva o protocolo brasileiro. O comparativo usa a fórmula e a faixa da Definição Global." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Relação PaO2/FiO2"
    category := "renal-electrolytes-acid-base"
    description := "Relação P/F e faixas de oxigenação na Definição Global de SARA em adultos"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Matthay MA, et al. A New Global Definition of Acute Respiratory Distress Syndrome, table 1. https://pmc.ncbi.nlm.nih.gov/articles/PMC10870872/",
      "AMIB/SBPT. Orientações Práticas em Ventilação Mecânica, tema 14, tabela 1, p. 131. https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/12100249/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-11-1.pdf"
    ]
    inputSchemaJson := inputSchema "pao2MmHg" (.obj #[
      ("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0), ("maximum", Value.ofNat pao2UpperLimit)
    ])
    resultSchemaJson := resultSchema "ratio" "unadjustedRatio"
    evaluate := evaluateJson }

end MedCalc.Calculators.Pao2Fio2
