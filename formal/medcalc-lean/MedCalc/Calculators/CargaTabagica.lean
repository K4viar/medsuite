module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.CargaTabagica

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "carga-tabagica"
def clinicalVersion : String := "1.2.0"

structure Input where
  cigarettesPerDay : JsonNum
  yearsSmoked : JsonNum

def validateInput (input : Input) : Option Input :=
  let cigarettes := input.cigarettesPerDay.toFloat
  let years := input.yearsSmoked.toFloat
  if 0 ≤ cigarettes ∧ cigarettes ≤ 200 ∧ 0 ≤ years ∧ years ≤ 100 ∧
      (0 < cigarettes ↔ 0 < years) then
    some input
  else
    none

def parseInput (json : Value) : Option Input := do
  let cigarettesPerDay ← json.getNum? "cigarettesPerDay"
  let yearsSmoked ← json.getNum? "yearsSmoked"
  validateInput { cigarettesPerDay, yearsSmoked }

def packsPerDay (cigarettesPerDay : Float) : Float :=
  cigarettesPerDay / 20

def rawPackYears (cigarettesPerDay yearsSmoked : Float) : Float :=
  packsPerDay cigarettesPerDay * yearsSmoked

def ansExposureLabel (raw : Float) : String :=
  if 20 ≤ raw then "atingido" else "não atingido"

def interpret (display : JsonNum) (raw : Float) : ClinicalInterpretation :=
  let summary :=
    if 20 ≤ display.toFloat ∧ raw < 20 then
      s!"Carga tabágica estimada: aproximadamente {display.toString} maços-ano; o cálculo não arredondado ficou abaixo de 20."
    else
      s!"Carga tabágica estimada: {display.toString} maços-ano."
  { severity := .none
    summary := summary
    recommendationLevel := .notApplicable
    recommendations := #[
      "Se o consumo variou ao longo do tempo, calcule cada período separadamente ou informe uma média ponderada pela duração. Registre também tempo desde a cessação, outros produtos de tabaco e sintomas."
    ]
    warnings := #[
      { level := .info
        message := "Maços-ano quantifica a exposição cumulativa a cigarros (considerando 20 cigarros por maço) e não mede risco individual absoluto nem diagnostica doença." },
      { level := .caution
        message := "Na saúde suplementar brasileira, 20 maços-ano é apenas um critério de alto risco da RN ANS 644/2025: a decisão compartilhada sobre TC de baixa dose considera também idade de 50–80 anos, tabagismo atual ou cessação há menos de 15 anos e ausência de sintomas. O INCA não recomenda rastreamento populacional; não use este número isoladamente para indicar exame." }
    ] }

def calculate (input : Input) : SimpleClinicalResult :=
  let cigarettes := input.cigarettesPerDay.toFloat
  let raw := rawPackYears cigarettes input.yearsSmoked.toFloat
  let display := floatRoundedToJsonNum raw 2
  { title := "Carga tabágica"
    value := .num display
    unit := some "maços-ano"
    tone := .info
    metrics := some #[
      { label := "Maços por dia", value := .num (floatRoundedToJsonNum (packsPerDay cigarettes) 2) },
      { label := "Componente ANS de 20 maços-ano", value := .str (ansExposureLabel raw) }
    ]
    breakdown := some #[
      { label := "Cigarros por dia", value := .num input.cigarettesPerDay },
      { label := "Anos fumados", value := .num input.yearsSmoked, unit := some "anos" }
    ]
    interpretation := interpret display raw
    extraFields := #[("packYears", .num display)] }

theorem validates_coherent_exposure (input : Input) :
    validateInput input = some input ↔
      0 ≤ input.cigarettesPerDay.toFloat ∧ input.cigarettesPerDay.toFloat ≤ 200 ∧
      0 ≤ input.yearsSmoked.toFloat ∧ input.yearsSmoked.toFloat ≤ 100 ∧
      (0 < input.cigarettesPerDay.toFloat ↔ 0 < input.yearsSmoked.toFloat) := by
  simp [validateInput]

theorem pack_years_from_daily_cigarettes (cigarettes years : Float) :
    rawPackYears cigarettes years = (cigarettes / 20) * years := by
  unfold rawPackYears packsPerDay
  rfl

theorem nci_pack_year_examples :
    (rawPackYears 20 1 == 1) = true ∧
    (rawPackYears 40 0.5 == 1) = true := by decide

theorem ans_exposure_label_iff (raw : Float) :
    ansExposureLabel raw = "atingido" ↔ 20 ≤ raw := by
  unfold ansExposureLabel
  split <;> simp_all

theorem ans_exposure_examples :
    ansExposureLabel (rawPackYears 20 19.999) = "não atingido" ∧
    ansExposureLabel (rawPackYears 20 20) = "atingido" := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "accepted_inputs_have_bounded_and_coherent_exposure_components",
      "nci_pack_year_reference_examples",
      "ans_exposure_label_uses_unrounded_threshold",
      "just_below_twenty_not_marked_achieved"
    ]
    unverifiedScope := #[
      "The decimal conversion, binary64 rounding across runtimes and clinical wording are outside the proofs.",
      "Pack-years are only one component of screening eligibility."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe cigarros por dia e anos fumados válidos; ambos devem ser positivos ou ambos zero."
  | some valid => okEnvelope calculatorId clinicalVersion verification (calculate valid).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "NCI/NLM Common Data Elements. Person Cigarette Smoking History Pack Year Value. https://cde.nlm.nih.gov/deView?tinyId=Q1fNmemkyg"
        url := "https://cde.nlm.nih.gov/deView?tinyId=Q1fNmemkyg"
        version := "NLM Q1fNmemkyg e caDSR 2955385, versão 1, registro desativado" },
      { id := "reference-2"
        citation := "NCI Dictionary of Cancer Terms. Pack year. https://www.cancer.gov/publications/dictionaries/cancer-terms/def/pack-year"
        url := "https://www.cancer.gov/publications/dictionaries/cancer-terms/def/pack-year"
        version := "NCI Dictionary, página sem edição declarada; consultada em 2026-11-21" },
      { id := "reference-3"
        citation := "INCA. Câncer de pulmão: versão para população. https://www.gov.br/inca/pt-br/assuntos/cancer/tipos/pulmao/versao-para-populacao/"
        url := "https://www.gov.br/inca/pt-br/assuntos/cancer/tipos/pulmao/versao-para-populacao/"
        version := "Página publicada em 05/06/2022. O INCA indica atualização em 13/07/2023. Consultada em 21/11/2026." },
      { id := "reference-4"
        citation := "Agência Nacional de Saúde Suplementar. RN 644/2025, Anexo IV. https://bvsms.saude.gov.br/bvs/saudelegis/ans/2025/res_0644_30_09_2025.html"
        url := "https://bvsms.saude.gov.br/bvs/saudelegis/ans/2025/res_0644_30_09_2025.html"
        version := "2025" },
      { id := "reference-5"
        citation := "US Preventive Services Task Force. Lung Cancer: Screening (2021). https://www.uspreventiveservicestaskforce.org/uspstf/recommendation/lung-cancer-screening"
        url := "https://www.uspreventiveservicestaskforce.org/uspstf/recommendation/lung-cancer-screening"
        version := "2021" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Maços-ano é o produto da média de maços por dia pelo número de anos fumados; 1 maço/dia durante 1 ano e 2 maços/dia durante meio ano representam 1 maço-ano."
        sources := #[{ sourceId := "reference-2", locator := "NCI Dictionary of Cancer Terms, definição pack year" }]
        declarations := #["MedCalc.Calculators.CargaTabagica.rawPackYears"]
        theorems := #["MedCalc.Calculators.CargaTabagica.nci_pack_year_examples"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Definição oficial NCI conferida; a convenção de 20 cigarros por maço tem fonte NCI/NLM separada e não consta da passagem lida." },
      { id := "formula-2"
        kind := .formula
        statement := "A conversão de cigarros para maços usa divisor 20; períodos de consumo variável requerem média ponderada pelo tempo ou soma por período."
        sources := #[{ sourceId := "reference-1", locator := "General Details, Definition; Identifiers, caDSR 2955385 versão 1" }, { sourceId := "reference-5", locator := "Clinician Summary, How to implement this recommendation, definição de pack-year" }]
        declarations := #["MedCalc.Calculators.CargaTabagica.packsPerDay", "MedCalc.Calculators.CargaTabagica.rawPackYears"]
        theorems := #["MedCalc.Calculators.CargaTabagica.pack_years_from_daily_cigarettes", "MedCalc.Calculators.CargaTabagica.nci_pack_year_examples"]
        support := .sourceVerified
        notes := "O registro NCI/NLM designa cigarros/dia × anos / 20 como definição de exposição. O status cadastral é retirado. A recomendação USPSTF confirma a convenção de vinte cigarros por maço. A soma por períodos decorre dessa definição." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "O indicador ≥20 maços-ano é apenas o componente de exposição da RN ANS 644/2025; não determina elegibilidade para rastreamento sem os demais critérios e decisão compartilhada."
        sources := #[{ sourceId := "reference-4", locator := "Anexo IV, rastreamento individualizado de câncer de pulmão" }, { sourceId := "reference-5", locator := "Recommendation summary, population and shared decision-making" }]
        declarations := #["MedCalc.Calculators.CargaTabagica.ansExposureLabel", "MedCalc.Calculators.CargaTabagica.interpret"]
        theorems := #["MedCalc.Calculators.CargaTabagica.ans_exposure_label_iff", "MedCalc.Calculators.CargaTabagica.ans_exposure_examples"]
        support := .sourceVerified
        notes := "O Anexo IV inclui de 50 a 80 anos, exposição mínima de 20 maços-ano e tabagismo atual ou cessação há menos de 15 anos. O marcador do módulo verifica apenas a exposição." },
      { id := "domain-1"
        kind := .domain
        statement := "Entradas não negativas e finitas exigem exposição coerente: ambos zero ou ambos positivos; os tetos de cigarros/dia e anos são operacionais."
        sources := #[]
        declarations := #["MedCalc.Calculators.CargaTabagica.validateInput", "MedCalc.Calculators.CargaTabagica.parseInput"]
        theorems := #["MedCalc.Calculators.CargaTabagica.validates_coherent_exposure"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente." }
    ]
    publicDocs := #[
      { method := "Estimativa de exposição cumulativa a cigarros em maços-ano usando um maço padrão de 20 cigarros."
        population := "Pessoas com história de tabagismo por cigarros. A fórmula quantifica exposição passada/cumulativa e não pressupõe tabagismo atual; outros produtos de tabaco/nicotina não são convertidos automaticamente."
        variant := "Definição convencional de pack-year com 20 cigarros por maço; indicador ANS de ≥20 calculado no valor bruto somente como componente contextual, não como recomendação de exame."
        calculation := "Maços-ano = (cigarros/dia ÷ 20) × anos fumados. O resultado é exibido com duas casas, mas a comparação com 20 maços-ano usa o valor bruto antes do arredondamento."
        thresholds := "O schema aceita 0–200 cigarros/dia e 0–100 anos; são guardrails técnicos. Ambos podem ser zero, mas um zero isolado é rejeitado. O runtime mostra se o componente de 20 maços-ano da RN ANS 644/2025 foi atingido, sem declarar elegibilidade para rastreamento."
        interpretation := "Maços-ano descreve exposição, não risco absoluto ou diagnóstico. Na RN ANS 644/2025, ≥20 é apenas um dos critérios de alto risco para decisão compartilhada sobre TC de baixa dose, junto com idade 50–80 anos e tabagismo atual ou cessação há menos de 15 anos. O INCA não recomenda rastreamento populacional."
        limitations := "O valor depende de memória e de uma média representativa; consumo variável deve ser somado por períodos ou ponderado. Não incorpora recência da cessação, exposição passiva, charutos, cachimbo, tabaco sem combustão, cigarros eletrônicos, exposições ocupacionais ou sintomas."
        inputs := #[
          { label := "Média de cigarros por dia nos períodos fumados", unit := "cigarros/dia" },
          { label := "Total de anos fumados", unit := "anos" }
        ]
        sources := #[
          { id := "nciPackYear"
            reference := .evidence "reference-2" (some "National Cancer Institute. Dictionary of Cancer Terms: pack year.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Definição oficial conferida: maços de cigarros por dia multiplicados pelo número de anos fumados; 1 maço/dia por 1 ano equivale a 1 maço-ano." },
          { id := "ans644"
            reference := .evidence "reference-4" (some "Agência Nacional de Saúde Suplementar. Resolução Normativa ANS nº 644, de 28 de agosto de 2025, Anexo III OncoRede.") none
            role := "context"
            supports := #["thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Anexo conferido: para rastreamento individualizado de alto risco, lista idade 50–80 anos, fumante atual ou cessação <15 anos e carga acumulada mínima de 20 maços-ano, com decisão compartilhada." },
          { id := "incaLung"
            reference := .publicContext "INCA. Câncer de pulmão — versão para profissionais de saúde." (some "https://www.gov.br/inca/pt-br/assuntos/cancer/tipos/pulmao/versao-para-profissionais-de-saude")
            role := "context"
            supports := #["thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Página atual conferida: não recomenda rastreamento populacional de câncer de pulmão; descreve evidência internacional em pessoas de alto risco com 20 maços-ano, 50–80 anos e cessação recente e ressalta decisão médico-paciente." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Fórmula/unidade correspondem à definição do NCI e o flag ≥20 corresponde ao componente da RN ANS, explicitamente sem transformar o número isolado em elegibilidade ou recomendação." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Cálculo da Carga Tabágica"
    category := "habits-screening-prevention"
    description := "Calcula exposição cumulativa de cigarros em maços-ano (cigarros/dia × anos ÷ 20)"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "NCI/NLM Common Data Elements. Person Cigarette Smoking History Pack Year Value. https://cde.nlm.nih.gov/deView?tinyId=Q1fNmemkyg",
      "NCI Dictionary of Cancer Terms. Pack year. https://www.cancer.gov/publications/dictionaries/cancer-terms/def/pack-year",
      "INCA. Câncer de pulmão: versão para população. https://www.gov.br/inca/pt-br/assuntos/cancer/tipos/pulmao/versao-para-populacao/",
      "Agência Nacional de Saúde Suplementar. RN 644/2025, Anexo IV. https://bvsms.saude.gov.br/bvs/saudelegis/ans/2025/res_0644_30_09_2025.html",
      "US Preventive Services Task Force. Lung Cancer: Screening (2021). https://www.uspreventiveservicestaskforce.org/uspstf/recommendation/lung-cancer-screening"
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("required", .arr #[.str "cigarettesPerDay", .str "yearsSmoked"]),
      ("properties", .obj #[
        ("cigarettesPerDay", .obj #[("type", .str "number"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat 200)]),
        ("yearsSmoked", .obj #[("type", .str "number"), ("minimum", Value.ofNat 0), ("maximum", Value.ofNat 100)])
      ]),
      ("anyOf", .arr #[
        .obj #[("properties", .obj #[
          ("cigarettesPerDay", .obj #[("const", Value.ofNat 0)]),
          ("yearsSmoked", .obj #[("const", Value.ofNat 0)])
        ])],
        .obj #[("properties", .obj #[
          ("cigarettesPerDay", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]),
          ("yearsSmoked", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)])
        ])]
      ])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("packYears", Schema.number)]
    evaluate := evaluateJson }

end MedCalc.Calculators.CargaTabagica
