module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.BicarbonateReplacement

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "reposicao-de-bicarbonato"
def clinicalVersion := "2.0.1"
def weightRange : NumberRange := .fromNats 20 300
def phRange : NumberRange := ⟨JsonNum.ofScaled 65 1, JsonNum.ofScaled 78 1⟩
def paco2Range : NumberRange := .fromNats 5 100
def bicarbonateRange : NumberRange := .fromNats 1 40
def distributionFactor : JsonNum := JsonNum.ofScaled 4 1

inductive Context where
  | bicarbonateLoss | acuteAcidemia | akiOrShock | ketoacidosis | hyperkalemia | chronicKidneyDisease | toxicology
  deriving DecidableEq

def Context.code : Context → String
  | .bicarbonateLoss => "acute-bicarbonate-loss"
  | .acuteAcidemia => "other-severe-acute-acidemia"
  | .akiOrShock => "aki-or-shock"
  | .ketoacidosis => "diabetic-ketoacidosis"
  | .hyperkalemia => "isolated-hyperkalemia"
  | .chronicKidneyDisease => "chronic-kidney-disease"
  | .toxicology => "toxicology"

def contexts : Array Context :=
  #[.bicarbonateLoss, .acuteAcidemia, .akiOrShock, .ketoacidosis, .hyperkalemia, .chronicKidneyDisease, .toxicology]

def Context.review : Context → Except String ClinicalWarning
  | .bicarbonateLoss => .ok ⟨.info,
      "Em perda verdadeira de bicarbonato, trate a causa e reavalie a gasometria; o espaço aparente varia com a intensidade da acidemia."⟩
  | .acuteAcidemia => .ok ⟨.caution,
      "Na acidemia aguda de outras causas, o benefício depende do contexto. A correção da causa, da perfusão e da ventilação tem precedência."⟩
  | .akiOrShock => .ok ⟨.caution,
      "Em IRA/choque, esta fórmula não seleciona tratamento nem substitui indicação de terapia renal substitutiva. Ensaios recentes não demonstraram benefício no desfecho primário."⟩
  | .ketoacidosis => .error
      "Na cetoacidose diabética, use protocolo específico. A SBD considera bicarbonato apenas em acidemia extrema e não usa esta fórmula de déficit."
  | .hyperkalemia => .error
      "Esta fórmula não trata hipercalemia isolada. Bicarbonato intravenoso não é terapia aguda rotineira nem substitui as medidas de emergência."
  | .chronicKidneyDisease => .error
      "Na doença renal crônica, a reposição oral é titulada por protocolo; esta fórmula intravenosa aguda não se aplica."
  | .toxicology => .error
      "Indicações toxicológicas usam doses e objetivos próprios; esta fórmula de déficit não se aplica."

structure Input where
  adult : Bool
  context : Context
  weight : JsonNum
  measuredPh : JsonNum
  paco2 : JsonNum
  bicarbonate : JsonNum

def parseInput (value : Value) : Option Input := do
  let adult ← value.getBool? "isAdult"
  let code ← value.getStr? "clinicalContext"
  let context ← contexts.find? (·.code == code)
  let weight ← weightRange.read value "weightKg"
  let measuredPh ← phRange.read value "bloodPh"
  let paco2 ← paco2Range.read value "paco2MmHg"
  let bicarbonate ← bicarbonateRange.read value "currentBicarbonateMeqL"
  pure { adult, context, weight, measuredPh, paco2, bicarbonate }

def calculatedPh (input : Input) : Float :=
  6.1 + (input.bicarbonate.toFloat / (0.03 * input.paco2.toFloat)).log10

def rawTarget (input : Input) : ExactRat :=
  (⟨3, 10, by decide⟩ : ExactRat).mul (.ofJsonNum input.paco2)

def rawDeficit (weight difference : ExactRat) : ExactRat :=
  (weight.mul (.ofJsonNum distributionFactor)).mul difference

theorem partial_target_and_buffer_deficit (input : Input) (weight difference : ExactRat) :
    (rawTarget input).num = 3 * (ExactRat.ofJsonNum input.paco2).num ∧
    (rawTarget input).den = 10 * (ExactRat.ofJsonNum input.paco2).den ∧
    (rawDeficit weight difference).num = weight.num * 4 * difference.num ∧
    (rawDeficit weight difference).den = weight.den * 10 * difference.den := by
  exact ⟨rfl, rfl, rfl, rfl⟩

def eligible (input : Input) : Except String ClinicalWarning :=
  if !input.adult then .error
    "Método restrito a adultos. Protocolos pediátricos usam coeficientes e alvos diferentes."
  else match input.context.review with
    | .error reason => .error reason
    | .ok contextWarning =>
      if input.measuredPh.toFloat ≥ 7 then .error
        "O método foi restringido a acidemia grave com pH abaixo de 7,00; um déficit matemático acima desse limite não estabelece indicação."
      else if (input.measuredPh.toFloat - calculatedPh input).abs > 0.08 + 0.000000001 then .error
        "pH, PaCO₂ e HCO₃⁻ são incompatíveis entre si. Confirme que os três valores pertencem à mesma gasometria."
      else if (rawTarget input).le (.ofJsonNum input.bicarbonate) then .error
        "O par gasométrico não produz diferença positiva até o alvo parcial de pH 7,10; não há estimativa aplicável por este método."
      else .ok contextWarning

def calculate (input : Input) (contextWarning : ClinicalWarning) : SimpleClinicalResult :=
  let target := rawTarget input
  let difference := target.sub (.ofJsonNum input.bicarbonate)
  let shownTarget := target.roundToJsonNum 1
  let shownDifference := difference.roundToJsonNum 1
  let shownDeficit := (rawDeficit (.ofJsonNum input.weight) difference).roundToJsonNum 0
  let shownPh := floatRoundedToJsonNum (calculatedPh input) 2
  { title := "Estimativa teórica pelo método 0,4"
    value := .num shownDeficit
    unit := some "mEq"
    tone := .info
    metrics := some #[
      { label := "Alvo parcial calculado (pH 7,10)", value := .num shownTarget, unit := some "mEq/L" },
      { label := "Diferença até o alvo", value := .num shownDifference, unit := some "mEq/L" },
      { label := "pH recalculado do par HCO₃⁻/PaCO₂", value := .num shownPh },
      { label := "Fator fixo do método", value := .num distributionFactor }
    ]
    extraFields := #[
      ("bicarbonateDeficitMeq", .num shownDeficit), ("targetBicarbonateMeqL", .num shownTarget),
      ("deltaBicarbonateMeqL", .num shownDifference), ("calculatedBloodPh", .num shownPh),
      ("distributionFactor", .num distributionFactor), ("clinicalContext", .str input.context.code)
    ]
    interpretation :=
      { severity := .none
        summary := s!"Estimativa matemática pelo método 0,4: {shownDeficit.toString} mEq. Não corresponde a uma dose prescrita."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Confirme causa, perfusão, ventilação e gasometria seriada antes de qualquer decisão terapêutica.",
          "Se a equipe decidir tratar, siga protocolo local titulado e não administre automaticamente o total estimado."
        ]
        warnings := #[
          { level := .danger
            message := "Não converta este resultado diretamente em volume, ampolas, concentração ou velocidade de infusão." },
          { level := .caution
            message := "O bicarbonato gera CO₂; ventilação inadequada pode agravar hipercapnia e acidose intracelular ou do sistema nervoso central." },
          { level := .caution
            message := "Monitore sódio, potássio, cálcio ionizado, osmolaridade e balanço volêmico; há risco de hipernatremia, hipocalemia, hipocalcemia e sobrecarga." },
          contextWarning
        ] } }

theorem valid_requires_severe_acidemia_consistent_gas_and_positive_difference
    (input : Input) (warning : ClinicalWarning) (accepted : eligible input = .ok warning) :
    input.adult = true ∧
    (input.context = .bicarbonateLoss ∨ input.context = .acuteAcidemia ∨ input.context = .akiOrShock) ∧
    ¬ input.measuredPh.toFloat ≥ 7 ∧
    ¬ (input.measuredPh.toFloat - calculatedPh input).abs > 0.08 + 0.000000001 ∧
    (rawTarget input).le (.ofJsonNum input.bicarbonate) = false := by
  cases adult : input.adult <;> cases context : input.context <;> simp_all [eligible, Context.review]
  all_goals
    split at accepted <;> (try contradiction)
    split at accepted <;> (try contradiction)
    split at accepted <;> (try contradiction)
    simp_all

theorem never_returns_a_therapeutic_recommendation (input : Input) (warning : ClinicalWarning) :
    (calculate input warning).interpretation.recommendationLevel = .notApplicable := by
  rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "exact_partial_target_and_buffer_deficit",
      "valid_result_requires_adult_eligible_context_severe_acidemia_consistent_gas_and_positive_deficit",
      "estimate_never_returns_therapeutic_recommendation"
    ]
    unverifiedScope := #[
      "Target, deficit and their rounding use exact decimal arithmetic. Binary64 division and log10 in the gas consistency check are outside the formal proof.",
      "The 0.4 method estimates a partial buffer deficit. The coefficient and weight basis are not clinically validated across body compositions or degrees of acidemia. Treatment indications require clinical assessment."
    ] }

def evaluateJson (value : Value) : Value :=
  match parseInput value with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe população, contexto, peso e uma gasometria completa em intervalos plausíveis."
  | some input => match eligible input with
    | .error reason => errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE" reason
    | .ok warning => okEnvelope calculatorId clinicalVersion verification (calculate input warning).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Merck Manual Professional. Metabolic Acidosis, Kassirer–Bleich method and worked example. https://www.merckmanuals.com/professional/nephrology/acid-base-regulation-and-disorders/metabolic-acidosis"
        url := "https://www.merckmanuals.com/professional/nephrology/acid-base-regulation-and-disorders/metabolic-acidosis"
        version := "Merck Manual Professional, revisão 2025-03; atualização 2026-09" },
      { id := "reference-2"
        citation := "Garella S, Dana CL, Chazan JA. Severity of Metabolic Acidosis as a Determinant of Bicarbonate Requirements. https://doi.org/10.1056/NEJM197307192890303"
        url := "https://doi.org/10.1056/NEJM197307192890303"
        version := "1973" },
      { id := "reference-3"
        citation := "Sociedade Brasileira de Diabetes. Diagnóstico e tratamento da cetoacidose diabética. https://diretriz.diabetes.org.br/diagnostico-e-tratamento-da-cetoacidose-diabetica/"
        url := "https://diretriz.diabetes.org.br/diagnostico-e-tratamento-da-cetoacidose-diabetica/"
        version := "Diretriz SBD, capítulo revisado em 27 de março de 2023" },
      { id := "reference-4"
        citation := "Jung B, et al. BICARICU-2. https://doi.org/10.1001/jama.2025.20231"
        url := "https://doi.org/10.1001/jama.2025.20231"
        version := "2025" },
      { id := "reference-5"
        citation := "SODa-BIC Investigators. https://doi.org/10.1056/NEJMoa2600526"
        url := "https://doi.org/10.1056/NEJMoa2600526"
        version := "2026" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "O método estima alvo parcial de HCO₃ = 0,30 × PaCO₂ e quantidade teórica = peso ×0,4×(alvo−HCO₃ observado), em mEq, para alvo de pH 7,10."
        sources := #[{ sourceId := "reference-1", locator := "Treatment, Sodium bicarbonate; método Kassirer–Bleich e exemplo de 70 kg" }]
        declarations := #["MedCalc.Calculators.BicarbonateReplacement.distributionFactor", "MedCalc.Calculators.BicarbonateReplacement.rawTarget", "MedCalc.Calculators.BicarbonateReplacement.calculate"]
        theorems := #["MedCalc.Calculators.BicarbonateReplacement.partial_target_and_buffer_deficit"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Conferidas as duas expressões e o exemplo no Merck Manual, revisão março de 2025 e atualização setembro de 2026. É uma estimativa matemática, sem validar administração automática." },
      { id := "domain-1"
        kind := .domain
        statement := "O avaliador exige adulto, contexto aceito, pH <7,00, gasometria coerente e diferença de bicarbonato positiva; não retorna recomendação terapêutica, ampola ou velocidade de infusão."
        sources := #[]
        declarations := #["MedCalc.Calculators.BicarbonateReplacement.Context.review", "MedCalc.Calculators.BicarbonateReplacement.eligible", "MedCalc.Calculators.BicarbonateReplacement.calculate", "MedCalc.Calculators.BicarbonateReplacement.evaluateJson"]
        theorems := #["MedCalc.Calculators.BicarbonateReplacement.valid_requires_severe_acidemia_consistent_gas_and_positive_difference", "MedCalc.Calculators.BicarbonateReplacement.never_returns_a_therapeutic_recommendation"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente. As faixas de peso, gasometria e tolerância de coerência são controles operacionais; o coeficiente fixo não prevê a resposta do paciente." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "CAD, DRC crônica, hipercalemia isolada e indicações toxicológicas usam vias próprias; a fórmula não incorpora protocolos desses contextos nem presume benefício clínico."
        sources := #[{ sourceId := "reference-1", locator := "Treatment of Metabolic Acidosis: tratar a causa, acidemia grave e efeitos adversos do bicarbonato" }, { sourceId := "reference-3", locator := "Recomendação sobre reposição de bicarbonato na cetoacidose diabética" }, { sourceId := "reference-4", locator := "BICARICU-2: desfecho primário de mortalidade em 90 dias" }, { sourceId := "reference-5", locator := "SODa-BIC: desfecho primário de eventos renais adversos em 30 dias" }]
        declarations := #["MedCalc.Calculators.BicarbonateReplacement.Context.review", "MedCalc.Calculators.BicarbonateReplacement.calculate"]
        theorems := #["MedCalc.Calculators.BicarbonateReplacement.never_returns_a_therapeutic_recommendation"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: A SBD tem protocolo próprio de CAD e reserva bicarbonato a situações específicas. Os dois ensaios em UTI não demonstraram benefício nos respectivos desfechos primários. O método aritmético não foi validado como prescrição para as demais etiologias excluídas." }
    ]
    publicDocs := #[
      { toolId := some "reposicao-de-bicarbonato"
        method := "Estimativa matemática adulta pelo método do Merck para correção parcial de acidemia metabólica grave até pH teórico 7,10; o resultado é explicitamente apresentado como estimativa, não como dose prescrita."
        population := "Adulto com contexto clínico selecionado, pH <7,00 e pH/PaCO₂/HCO₃⁻ coerentes da mesma gasometria. O avaliador bloqueia pediatria, cetoacidose diabética, hipercalemia isolada, DRC crônica e toxicologia porque essas vias têm objetivos/protocolos próprios."
        variant := "Método Merck de alvo parcial pH 7,10 e fator fixo 0,4, com gates adicionais da versão 2.0.0 para pH <7,00, coerência da gasometria e exclusão de contextos com protocolo próprio."
        calculation := "Alvo parcial de HCO₃⁻ = 0,30 × PaCO₂, correspondente a pH 7,10 no método. Diferença = alvo − HCO₃ atual, limitada a valor positivo. Estimativa = peso × 0,4 × diferença. O cálculo usa valores brutos antes do arredondamento; mostra alvo/diferença com uma casa e mEq final inteiro."
        thresholds := "Só retorna cálculo para adulto com pH medido <7,00, trio gasométrico coerente dentro de 0,08 unidade de pH e diferença positiva até o alvo. Guardrails técnicos: peso 20–300 kg, pH 6,50–7,80, PaCO₂ 5–100 mmHg e HCO₃ 1–40 mEq/L. Esses limites não provam indicação terapêutica."
        interpretation := "O valor não deve ser convertido automaticamente em ampolas, volume, concentração ou velocidade. A decisão de administrar bicarbonato depende da causa, perfusão, ventilação, eletrólitos, função renal e protocolo específico, com reavaliação seriada."
        limitations := "O espaço aparente de bicarbonato varia com a intensidade da acidemia e composição corporal; o fator fixo 0,4 não prediz resposta individual. Ensaios contemporâneos em AKI grave e em choque não demonstraram benefício nos respectivos desfechos primários. A via de sepse/choque permanece somente como estimativa não prescritiva e não substitui critérios de terapia renal substitutiva."
        inputs := #[
          { label := "Confirmação de população adulta", unit := "Sim/Não explícito", notes := some "Não é inferida de outros exames" },
          { label := "Contexto clínico", unit := "categoria explícita" },
          { label := "Peso corporal", unit := "kg" },
          { label := "pH sanguíneo", unit := "sem unidade" },
          { label := "PaCO₂", unit := "mmHg" },
          { label := "HCO₃⁻ atual", unit := "mEq/L" }
        ]
        sources := #[
          { id := "merckBicarbonate2026"
            reference := .evidence "reference-1" (some "Merck Manual Professional. Metabolic Acidosis.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Método publicado conferido: alvo parcial pH 7,10, HCO3 desejado = 0,30 × PaCO2 e estimativa = diferença × 0,4 × peso, incluindo o exemplo 70 kg/6,92/40/8 → 112 mEq." },
          { id := "sbdDka2026"
            reference := .evidence "reference-3" (some "Sociedade Brasileira de Diabetes. Diagnóstico e tratamento da cetoacidose diabética. Diretriz SBD 2026.") none
            role := "context"
            supports := #["population", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Recomendação de bicarbonato não rotineiro e via específica para adulto com pH <6,9 conferida; a diretriz usa dose fixa/protocolo próprio, não a fórmula deste instrumento." },
          { id := "sccmSepsis2026"
            reference := .publicContext "Surviving Sepsis Campaign. International Guidelines for Management of Sepsis and Septic Shock 2026." (some "https://sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-campaign-international-guidelines-for-management-of-sepsis-and-septic-shock-2026")
            role := "context"
            supports := #["population", "thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Recomendações atuais de bicarbonato conferidas: contra uso para melhorar hemodinâmica em acidemia láctica por hipoperfusão e sugestão condicional em choque séptico com pH ≤7,2 e AKI 2/3." },
          { id := "bicaricu2"
            reference := .evidence "reference-4" (some "Jung B, Jabaudon M, De Jong A, et al. Sodium Bicarbonate for Severe Metabolic Acidemia and Acute Kidney Injury: The BICARICU-2 Randomized Clinical Trial. JAMA. 2025;334:2000–2010. DOI: 10.1001/jama.2025.20231.") (some "https://jamanetwork.com/journals/jama/fullarticle/2840824")
            role := "limitation"
            supports := #["population", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Ensaio e desfecho primário conferidos: em acidemia grave com AKI moderada/grave, bicarbonato não reduziu mortalidade em 90 dias; menor uso de KRT foi desfecho secundário." },
          { id := "sodaBic2026"
            reference := .evidence "reference-5" (some "SODa-BIC Investigators. Sodium Bicarbonate for Critically Ill Adults with Metabolic Acidosis and Shock. N Engl J Med. 2026;395:1062–1074. DOI: 10.1056/NEJMoa2600526.") (some "https://www.nejm.org/doi/full/10.1056/NEJMoa2600526")
            role := "limitation"
            supports := #["population", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Ensaio atual conferido: em adultos com acidose metabólica recebendo vasopressores, bicarbonato não reduziu o composto renal adverso em 30 dias versus placebo." },
          { id := "msCkdBicarbonate"
            reference := .publicContext "Ministério da Saúde. Linha de Cuidado da Doença Renal Crônica em Adultos: planejamento terapêutico." (some "https://linhasdecuidado.saude.gov.br/portal/doenca-renal-cronica-%28DRC%29-em-adultos/unidade-hospitalar/planejamento-terapeutico/")
            role := "context"
            supports := #["population", "thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Via de DRC conferida: bicarbonato venoso <22 mEq/L conduz a suplementação oral titulada à normalidade, distinta desta estimativa IV aguda." }
        ]
        correspondence :=
          { status := "partial"
            summary := "A fórmula 0,4 e o exemplo de 112 mEq correspondem diretamente ao método Merck. Os gates de contexto e a apresentação não prescritiva incorporam evidência/guidelines atuais, mas não formam um instrumento de dose validado como conjunto." }
        discrepancies := #[
          { claim := "O número calculado é uma dose terapêutica validada para qualquer acidemia grave."
            observed := "O código restringe o cálculo, mantém recommendationLevel não aplicável e declara que o resultado é apenas estimativa matemática."
            sources := #["merckBicarbonate2026", "bicaricu2", "sodaBic2026", "sccmSepsis2026"]
            nature := "A fórmula histórica não equivale a demonstração contemporânea de benefício nem a um protocolo de administração universal."
            humanDecision := "Validar clinicamente se o instrumento deve permanecer disponível, para quais cenários e com quais requisitos de protocolo local antes do uso assistencial." },
          { claim := "Cetoacidose, DRC e choque devem reutilizar automaticamente a mesma estimativa."
            observed := "CAD e DRC são bloqueadas; choque/AKI pode gerar apenas estimativa com aviso e sem indicação terapêutica."
            sources := #["sbdDka2026", "msCkdBicarbonate", "sccmSepsis2026", "bicaricu2", "sodaBic2026"]
            nature := "Contextos atuais têm protocolos e evidência próprios, distintos da fórmula genérica."
            humanDecision := "Manter a separação dos pathways e revisar qualquer ampliação de escopo com responsável clínico." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Reposição de bicarbonato"
    category := "renal-electrolytes-acid-base"
    description := "Estimativa teórica adulta pelo método 0,4 em acidemia metabólica aguda"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Merck Manual Professional. Metabolic Acidosis, Kassirer–Bleich method and worked example. https://www.merckmanuals.com/professional/nephrology/acid-base-regulation-and-disorders/metabolic-acidosis",
      "Garella S, Dana CL, Chazan JA. Severity of Metabolic Acidosis as a Determinant of Bicarbonate Requirements. https://doi.org/10.1056/NEJM197307192890303",
      "Sociedade Brasileira de Diabetes. Diagnóstico e tratamento da cetoacidose diabética. https://diretriz.diabetes.org.br/diagnostico-e-tratamento-da-cetoacidose-diabetica/",
      "Jung B, et al. BICARICU-2. https://doi.org/10.1001/jama.2025.20231",
      "SODa-BIC Investigators. https://doi.org/10.1056/NEJMoa2600526"
    ]
    inputSchemaJson := Schema.object #[
      ("isAdult", Schema.boolean), ("clinicalContext", Schema.stringEnum (contexts.map Context.code)),
      ("weightKg", weightRange.schema), ("bloodPh", phRange.schema),
      ("paco2MmHg", paco2Range.schema), ("currentBicarbonateMeqL", bicarbonateRange.schema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("bicarbonateDeficitMeq", Schema.integer), ("targetBicarbonateMeqL", Schema.number),
      ("deltaBicarbonateMeqL", Schema.number), ("calculatedBloodPh", Schema.number),
      ("distributionFactor", .obj #[("const", .num distributionFactor)]),
      ("clinicalContext", Schema.stringEnum (contexts.map Context.code))
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.BicarbonateReplacement
