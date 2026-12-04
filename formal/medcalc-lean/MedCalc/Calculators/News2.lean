module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.News2

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "nacional-para-alerta-precoce-2-news-2"
def clinicalVersion : String := "1.2.0"

inductive Spo2Scale where
  | standard | hypercapnic
  deriving DecidableEq

def Spo2Scale.code : Spo2Scale → String
  | .standard => "scale-1"
  | .hypercapnic => "scale-2"

def Spo2Scale.label : Spo2Scale → String
  | .standard => "Escala 1 (padrão)"
  | .hypercapnic => "Escala 2 (hipercapnia confirmada; alvo 88-92%)"

def scales : Array Spo2Scale := #[.standard, .hypercapnic]

inductive Consciousness where
  | alert | newConfusion | voice | pain | unresponsive

def Consciousness.code : Consciousness → String
  | .alert => "alert"
  | .newConfusion => "new-confusion"
  | .voice => "voice"
  | .pain => "pain"
  | .unresponsive => "unresponsive"

def Consciousness.label : Consciousness → String
  | .alert => "Alerta"
  | .newConfusion => "Nova confusão"
  | .voice => "Resposta à voz"
  | .pain => "Resposta à dor"
  | .unresponsive => "Irresponsivo"

def Consciousness.points : Consciousness → Fin 4
  | .alert => 0
  | _ => 3

def consciousnessOptions : Array Consciousness := #[.alert, .newConfusion, .voice, .pain, .unresponsive]

structure Input where
  ageYears : Nat
  isPregnant : Bool
  hasSpinalCordInjury : Bool
  respiratoryRate : JsonNum
  oxygenSaturationPercent : JsonNum
  spo2Scale : Spo2Scale
  hasBloodGasConfirmedHypercapnicRespiratoryFailure : Option Bool
  hasDocumentedScale2Decision : Option Bool
  supplementalOxygen : Bool
  temperatureC : JsonNum
  systolicBp : JsonNum
  heartRate : JsonNum
  consciousness : Consciousness

def ageRange : NumberRange := NumberRange.fromNats 0 130
def saturationRange : NumberRange := NumberRange.fromNats 0 100

def nonnegativeNumber (json : Value) (key : String) : Option JsonNum := do
  let num ← json.getNum? key
  if num.neg && num.mantissa != 0 || !num.toFloat.isFinite then none else some num

def optionalBool (json : Value) (key : String) : Option (Option Bool) :=
  if (json.getField? key).isNone then some none else (json.getBool? key).map some

def parseInput (json : Value) : Option Input := do
  let age ← (← ageRange.read json "ageYears").toInt?
  let scaleCode ← json.getStr? "spo2Scale"
  let consciousnessCode ← json.getStr? "consciousness"
  return {
    ageYears := age.toNat
    isPregnant := ← json.getBool? "isPregnant"
    hasSpinalCordInjury := ← json.getBool? "hasSpinalCordInjury"
    respiratoryRate := ← nonnegativeNumber json "respiratoryRate"
    oxygenSaturationPercent := ← saturationRange.read json "oxygenSaturationPercent"
    spo2Scale := ← scales.find? (·.code == scaleCode)
    hasBloodGasConfirmedHypercapnicRespiratoryFailure := ← optionalBool json "hasBloodGasConfirmedHypercapnicRespiratoryFailure"
    hasDocumentedScale2Decision := ← optionalBool json "hasDocumentedScale2Decision"
    supplementalOxygen := ← json.getBool? "supplementalOxygen"
    temperatureC := ← nonnegativeNumber json "temperatureC"
    systolicBp := ← nonnegativeNumber json "systolicBp"
    heartRate := ← nonnegativeNumber json "heartRate"
    consciousness := ← consciousnessOptions.find? (·.code == consciousnessCode) }

def checkScale (scale : Spo2Scale) (gasConfirmed decisionDocumented : Option Bool) : Except String Unit :=
  match scale with
  | .standard => .ok ()
  | .hypercapnic =>
    if gasConfirmed ≠ some true then
      .error "Escala 2 exige insuficiência respiratória hipercápnica confirmada por gasometria atual ou prévia."
    else if decisionDocumented ≠ some true then
      .error "Escala 2 exige decisão de profissional competente documentada no prontuário para alvo de SpO₂ 88-92%."
    else .ok ()

def checkEligibility (input : Input) : Except String Unit :=
  if input.ageYears < 16 then
    .error "NEWS2 não se aplica a menores de 16 anos; use um sistema pediátrico apropriado."
  else if input.isPregnant then
    .error "NEWS2 não se aplica durante a gestação; use um escore obstétrico de alerta precoce."
  else checkScale input.spo2Scale input.hasBloodGasConfirmedHypercapnicRespiratoryFailure input.hasDocumentedScale2Decision

def scoreAtMost (value : JsonNum) (bands : List (Nat × Fin 4)) (fallback : Fin 4) : Fin 4 :=
  let measured := ExactRat.ofJsonNum value
  (bands.find? (fun band => measured.le (ExactRat.ofNat band.1))).map Prod.snd |>.getD fallback

def spo2Points (measured : JsonNum) (scale : Spo2Scale) (supplementalOxygen : Bool) : Fin 4 :=
  match scale with
  | .standard => scoreAtMost measured [(91, 3), (93, 2), (95, 1)] 0
  | .hypercapnic =>
    if supplementalOxygen then
      scoreAtMost measured [(83, 3), (85, 2), (87, 1), (92, 0), (94, 1), (96, 2)] 3
    else scoreAtMost measured [(83, 3), (85, 2), (87, 1)] 0

structure Points where
  respiratory : Fin 4
  spo2 : Fin 4
  onOxygen : Bool
  temperature : Fin 4
  systolic : Fin 4
  heart : Fin 4
  consciousness : Fin 4

def points (input : Input) : Points :=
  { respiratory := scoreAtMost input.respiratoryRate [(8, 3), (11, 1), (20, 0), (24, 2)] 3
    spo2 := spo2Points input.oxygenSaturationPercent input.spo2Scale input.supplementalOxygen
    onOxygen := input.supplementalOxygen
    temperature := scoreAtMost input.temperatureC [(35, 3), (36, 1), (38, 0), (39, 1)] 2
    systolic := scoreAtMost input.systolicBp [(90, 3), (100, 2), (110, 1), (219, 0)] 3
    heart := scoreAtMost input.heartRate [(40, 3), (50, 1), (90, 0), (110, 1), (130, 2)] 3
    consciousness := input.consciousness.points }

def Points.oxygen (p : Points) : Nat := if p.onOxygen then 2 else 0

def Points.total (p : Points) : Nat :=
  p.respiratory.val + p.spo2.val + p.oxygen + p.temperature.val + p.systolic.val + p.heart.val + p.consciousness.val

def Points.hasExtremeParameter (p : Points) : Bool :=
  [p.respiratory, p.spo2, p.temperature, p.systolic, p.heart, p.consciousness].any (·.val == 3)

inductive Response where
  | routine | low | isolatedThree | medium | high
  deriving DecidableEq

def classify (total : Nat) (singleRed : Bool) : Response :=
  if 7 ≤ total then .high
  else if 5 ≤ total then .medium
  else if singleRed then .isolatedThree
  else if 1 ≤ total then .low
  else .routine

def Response.label : Response → String
  | .routine | .low => "baixo risco"
  | .isolatedThree => "baixo-médio risco por parâmetro 3"
  | .medium => "risco médio"
  | .high => "alto risco"

def Response.riskBand : Response → String
  | .routine | .low => "low"
  | .isolatedThree => "low-medium"
  | .medium => "medium"
  | .high => "high"

def Response.tone : Response → Tone
  | .routine | .low => .success
  | .isolatedThree | .medium => .warning
  | .high => .danger

def Response.severity : Response → Severity
  | .routine => .none
  | .low => .low
  | .isolatedThree => .moderate
  | .medium => .high
  | .high => .critical

def Response.level : Response → RecommendationLevel
  | .routine => .consider
  | .low => .recommend
  | _ => .urgent

def Response.recommendations : Response → Array String
  | .routine => #["Mantenha monitorização NEWS2 de rotina, no mínimo a cada 12 horas."]
  | .low => #[
    "Monitore no mínimo a cada 4-6 horas.",
    "Solicite avaliação por profissional de enfermagem competente para decidir se é necessário aumentar a monitorização ou escalonar o cuidado."]
  | .isolatedThree => #[
    "Monitore no mínimo a cada hora.",
    "Informe a equipe médica para revisão urgente e decisão sobre escalonamento, pois um parâmetro isolado recebeu 3 pontos."]
  | .medium => #[
    "Monitore no mínimo a cada hora inicialmente.",
    "Notifique imediatamente a equipe médica e solicite avaliação em até 60 minutos por profissional/equipe competente em doença aguda; considere ambiente monitorizado.",
    "Documente o horário do escalonamento, da resposta, da avaliação e o plano, incluindo eventual limiar individualizado."]
  | .high => #[
    "Mantenha monitorização contínua dos sinais vitais; se o registro não for contínuo, repita-o ao menos a cada 30 minutos inicialmente.",
    "Solicite avaliação emergencial em até 30 minutos por equipe com competências em cuidados críticos, incluindo manejo avançado de via aérea; se não houver melhora, obtenha revisão por clínico sênior em até 60 minutos.",
    "Considere unidade de maior dependência ou UTI e documente o horário do escalonamento, da resposta, da avaliação e do plano."]

def warnings (input : Input) : Array ClinicalWarning :=
  let base : Array ClinicalWarning := #[
    { level := .info
      message := "NEWS2 é destinado a pacientes com 16 anos ou mais e não deve ser usado durante a gestação." },
    { level := .info
      message := "Julgamento clínico e preocupação com deterioração devem sempre prevalecer. Os tempos exibidos são a resposta hospitalar do RCP; limiares de ação na comunidade não foram definidos e o protocolo institucional local deve prevalecer." },
    { level := .caution
      message := "No Brasil, o NEWS2 foi adaptado transculturalmente, mas os fluxos de resposta são institucionais. O protocolo HC-UFTM/Ebserh de 2024, por exemplo, usa um fluxo local; não substitua o protocolo da sua instituição por estas recomendações genéricas do RCP." }
  ]
  let withSpinal := if input.hasSpinalCordInjury then base.push
    { level := .caution
      message := "NEWS2 pode ser pouco confiável na lesão medular, especialmente tetraplegia ou paraplegia alta, por disfunção autonômica. Use com cautela e escalone por preocupação clínica." } else base
  if input.spo2Scale = .hypercapnic then withSpinal.push
    { level := .info
      message := "Escala 2 aplicada porque há insuficiência respiratória hipercápnica confirmada por gasometria e decisão clínica documentada para alvo de SpO₂ 88-92%." } else withSpinal

def calculate (input : Input) : SimpleClinicalResult :=
  let p := points input
  let response := classify p.total p.hasExtremeParameter
  let score := JsonNum.ofNat p.total
  let row (label value : String) (points : Nat) : BreakdownItem :=
    { label, value := .str value, points := some (JsonNum.ofNat points) }
  let format := FloatDecimal.formatInputNumber
  { title := "NEWS2"
    value := .num score
    unit := some "pontos"
    tone := response.tone
    metrics := some #[
      { label := "Estrato", value := .str response.label },
      { label := "Escala SpO₂", value := .str input.spo2Scale.label }
    ]
    breakdown := some #[
      row "FR" s!"{format input.respiratoryRate} irpm" p.respiratory.val,
      row "SpO₂" s!"{format input.oxygenSaturationPercent}%" p.spo2.val,
      row "Oxigênio suplementar" (if input.supplementalOxygen then "sim" else "não") p.oxygen,
      row "Temperatura" s!"{format input.temperatureC} °C" p.temperature.val,
      row "PAS" s!"{format input.systolicBp} mmHg" p.systolic.val,
      row "FC" s!"{format input.heartRate} bpm" p.heart.val,
      row "Consciência" input.consciousness.label p.consciousness.val
    ]
    interpretation :=
      { severity := response.severity
        summary := s!"NEWS2 {p.total}: {response.label}."
        recommendationLevel := response.level
        recommendations := response.recommendations
        warnings := warnings input }
    extraFields := #[("score", .num score), ("riskBand", .str response.riskBand)] }

theorem scale2_requires_both_confirmations (gasConfirmed documented : Option Bool) :
    checkScale .hypercapnic gasConfirmed documented = .ok () ↔ gasConfirmed = some true ∧ documented = some true := by
  simp only [checkScale]
  by_cases gas : gasConfirmed = some true <;> by_cases decision : documented = some true <;> simp [gas, decision]

theorem eligible_adult_age_and_not_pregnant (input : Input) (valid : checkEligibility input = .ok ()) :
    16 ≤ input.ageYears ∧ input.isPregnant = false := by
  unfold checkEligibility at valid
  split at valid
  · cases valid
  · rename_i adult
    split at valid
    · cases valid
    · rename_i notPregnant
      exact ⟨Nat.le_of_not_gt adult, Bool.eq_false_iff.mpr notPregnant⟩

theorem score_at_most_20 (p : Points) : p.total ≤ 20 := by
  have := p.respiratory.isLt
  have := p.spo2.isLt
  have := p.temperature.isLt
  have := p.systolic.isLt
  have := p.heart.isLt
  have := p.consciousness.isLt
  unfold Points.total Points.oxygen
  split <;> omega

theorem escalation_thresholds (score : Nat) (red : Bool) :
    (classify score red = .high ↔ 7 ≤ score) ∧
    (classify score red = .medium ↔ 5 ≤ score ∧ score < 7) ∧
    (classify score red = .isolatedThree ↔ score < 5 ∧ red = true) := by
  unfold classify
  by_cases high : 7 ≤ score <;> by_cases medium : 5 ≤ score <;> cases red <;>
    simp [high, medium] <;> (try split) <;> simp_all <;> omega

theorem scale2_saturation_above_target_without_oxygen (measured : JsonNum)
    (high : (ExactRat.ofNat 92).ltProp (ExactRat.ofJsonNum measured)) :
    (spo2Points measured .hypercapnic false).val = 0 := by
  let saturation := ExactRat.ofJsonNum measured
  change (ExactRat.ofNat 92).ltProp saturation at high
  simp [ExactRat.ltProp, ExactRat.ofNat] at high
  change (92 : Int) * (saturation.den : Int) < saturation.num at high
  have den := saturation.denPos
  have below83 : ¬ saturation.leProp (ExactRat.ofNat 83) := by
    simp [ExactRat.leProp, ExactRat.ofNat]
    omega
  have below85 : ¬ saturation.leProp (ExactRat.ofNat 85) := by
    simp [ExactRat.leProp, ExactRat.ofNat]
    omega
  have below87 : ¬ saturation.leProp (ExactRat.ofNat 87) := by
    simp [ExactRat.leProp, ExactRat.ofNat]
    omega
  simp [spo2Points, scoreAtMost, ExactRat.le_iff_leProp, ← show saturation = ExactRat.ofJsonNum measured from rfl,
    below83, below85, below87] <;> decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["requires_age_at_least_16_not_pregnant", "scale_2_requires_both_confirmations",
      "scale_2_above_target_on_air_adds_no_saturation_points", "total_at_most_20", "rcp_escalation_thresholds"]
    unverifiedScope := #[
      "Used for hospitalized patients with appropriate clinical scope. Hypercapnic respiratory failure and a documented target decision must be established independently.",
      "Decimal measurements are compared without intermediate rounding using the app's existing extensions of the chart bands.",
      "Response guidance represents general RCP hospital practice. Local escalation, measurement accuracy, special populations and deterioration despite a low score are outside the proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  let fail := errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
  match parseInput json with
  | none => fail "Informe idade, aplicabilidade, sinais vitais, escala de SpO₂, oxigênio e consciência."
  | some input =>
    match checkEligibility input with
    | .error reason => fail reason
    | .ok _ => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def inputSchema : Value :=
  let numeric := .obj #[("type", .str "number"), ("minimum", Value.ofNat 0)]
  let qualifications := #[
    ("hasBloodGasConfirmedHypercapnicRespiratoryFailure", Schema.boolean),
    ("hasDocumentedScale2Decision", Schema.boolean)
  ]
  let base := Schema.object #[
    ("ageYears", ageRange.schema true), ("isPregnant", Schema.boolean),
    ("hasSpinalCordInjury", Schema.boolean), ("respiratoryRate", numeric),
    ("oxygenSaturationPercent", saturationRange.schema), ("spo2Scale", Schema.stringEnum (scales.map Spo2Scale.code)),
    ("supplementalOxygen", Schema.boolean), ("temperatureC", numeric), ("systolicBp", numeric),
    ("heartRate", numeric), ("consciousness", Schema.stringEnum (consciousnessOptions.map Consciousness.code))
  ] qualifications
  let confirmedTwice := Schema.object (qualifications.map fun (key, _) => (key, .obj #[("const", .bool true)]))
  match base with
  | .obj fields => .obj (fields ++ #[
    ("if", Schema.object #[("spo2Scale", .obj #[("const", .str Spo2Scale.hypercapnic.code)])]),
    ("then", confirmedTwice)])
  | schema => schema

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Royal College of Physicians. National Early Warning Score (NEWS) 2. 2017. Charts 1–4."
      url := "https://www.rcp.ac.uk/media/a4ibkkbf/news2-final-report_0_0.pdf"
      version := "Royal College of Physicians, dezembro de 2017, relatório NEWS2, quadros 1–4" },
    { id := "reference-2"
      citation := "Royal College of Physicians. NEWS2 additional implementation guidance. 2020."
      url := "https://www.rcp.ac.uk/media/umzn4ntq/news2_additional-guidance-002-_0.pdf"
      version := "Ano(s) explicitado(s) na referência: 2020" },
    { id := "reference-3"
      citation := "Oliveira APA, Urbanetto JS, Caregnato RCA. Adaptação transcultural do NEWS2 para o português do Brasil. 2020."
      url := "https://doi.org/10.1590/1983-1447.2020.20190424"
      version := "Rev Gaúcha Enferm. 2020;41:e20190424. DOI 10.1590/1983-1447.2020.20190424" },
    { id := "reference-4"
      citation := "HC-UFTM/Ebserh. Protocolo de uso do escore NEWS no pronto-socorro adulto. 2024."
      url := "https://www.gov.br/ebserh-intensifica-assistencia-a-distancia-como-estrategia-de-combate-a-covid-19/pt-br/hospitais-universitarios/regiao-sudeste/hc-uftm/documentos/protocolos-assistenciais/PRT.CPAM.071_Uso_de_Escore_News_no_Pronto_Socorro_Adulto.pdf"
      version := "Ano(s) explicitado(s) na referência: 2024" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "NEWS2 agrega seis parâmetros fisiológicos e oxigênio suplementar, com ACVPU/nova confusão; escala SpO₂ 2 exige insuficiência hipercápnica confirmada e alvo 88–92% prescrito."
      sources := #[{ sourceId := "reference-1", locator := "Chart 1, The NEWS scoring system, p. 29, e seção 5 sobre insuficiência respiratória hipercápnica" }, { sourceId := "reference-2", locator := "Additional implementation guidance, The use of SpO₂ Scale 2" }]
      declarations := #["MedCalc.Calculators.News2.points", "MedCalc.Calculators.News2.spo2Points", "MedCalc.Calculators.News2.Points.total", "MedCalc.Calculators.News2.checkScale", "MedCalc.Calculators.News2.checkEligibility"]
      theorems := #["MedCalc.Calculators.News2.scale2_requires_both_confirmations", "MedCalc.Calculators.News2.eligible_adult_age_and_not_pregnant", "MedCalc.Calculators.News2.score_at_most_20", "MedCalc.Calculators.News2.scale2_saturation_above_target_without_oxygen"]
      support := .sourceVerified
      notes := "Conferidos os sete termos e as duas linhas de saturação em ar e com oxigênio. A escala 2 requer alvo prescrito e hipercapnia documentada por gasometria. O total conta oxigênio suplementar uma vez." },
    { id := "classification-2"
      kind := .classification
      statement := "Os gatilhos hospitalares incluem total 0, 1–4, três pontos em um parâmetro, ≥5 e ≥7; o limiar ≥7 exige resposta de emergência e monitorização contínua."
      sources := #[{ sourceId := "reference-1", locator := "Chart 4, Clinical response to the NEWS trigger thresholds" }]
      declarations := #["MedCalc.Calculators.News2.classify", "MedCalc.Calculators.News2.Response.recommendations"]
      theorems := #["MedCalc.Calculators.News2.escalation_thresholds"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferido o quadro oficial RCP 2017. Os tempos específicos de atendimento de 30/60 minutos descritos na implementação adicional de 2020 não são confirmados por este quadro de 2017." },
    { id := "domain-3"
      kind := .domain
      statement := "Aplicação ≥16 anos, fora da gravidez; o fluxo hospitalar RCP e o protocolo institucional brasileiro não constituem um limiar comunitário nacional universal."
      sources := #[{ sourceId := "reference-1", locator := "Seção 2, Who should the NEWS be used for?" }, { sourceId := "reference-2", locator := "NEWS2 in out-of-hospital settings e orientação de resposta clínica" }, { sourceId := "reference-3", locator := "Oliveira et al., Métodos e Resultados, Figuras 1–3 da adaptação brasileira. IVC médio 0,98 e alfa 0,712" }, { sourceId := "reference-4", locator := "PRT.CPAM.071, objetivo e campo de aplicação, pronto-socorro adulto do HC-UFTM" }]
      declarations := #["MedCalc.Calculators.News2.checkEligibility", "MedCalc.Calculators.News2.warnings", "MedCalc.Calculators.News2.calculate"]
      theorems := #["MedCalc.Calculators.News2.eligible_adult_age_and_not_pregnant"]
      support := .sourceVerified
      notes := "A prova estabelece que toda avaliação elegível tem idade ≥16 anos e ausência de gestação informada, conforme o RCP. A publicação brasileira valida a adaptação linguística e o documento hospitalar descreve um fluxo institucional para adultos." }
  ]
  publicDocs := #[
    { method := "NEWS2 para deterioração aguda com escala de SpO₂ selecionada de modo explícito."
      population := "Pessoas ≥16 anos, contexto hospitalar; gestação é bloqueada e lesão medular exige cautela."
      variant := "NEWS2 RCP 2017 com orientação operacional 2020; não adapta automaticamente o fluxo à instituição."
      calculation := "Soma de seis parâmetros fisiológicos (0–3 cada) mais oxigênio=2; total 0–20. Qualquer consciência não alerta soma 3. Escala 2 penaliza SpO₂ >92 somente em oxigênio."
      thresholds := "0; 1–4 sem item 3; qualquer item 3; 5–6; ≥7 determinam a resposta exibida. Escala 2 só com insuficiência hipercápnica confirmada e alvo 88–92% prescrito/documentado."
      interpretation := "O fluxo hospitalar RCP impresso exige capacidade real de resposta; preocupação clínica sobrepõe o número."
      limitations := "Não define resposta comunitária universal. DPOC isolada não autoriza escala 2. Ausências não são imputadas; zero numérico não é ausência."
      inputs := #[
        { label := "FR/FC", unit := "min⁻¹/bpm" },
        { label := "SpO₂", unit := "%" },
        { label := "Oxigênio suplementar", unit := "Sim/Não" },
        { label := "Temperatura", unit := "°C" },
        { label := "PAS", unit := "mmHg" },
        { label := "Consciência", unit := "ACVPU/nova confusão" },
        { label := "Escala 2", unit := "hipercapnia e alvo prescritos confirmados" }
      ]
      sources := #[
        { id := "news2017"
          reference := .evidence "reference-1" (some "Royal College of Physicians. National Early Warning Score 2. 2017.") none
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Conferidos parâmetros, condições de uso da escala 2 e resposta hospitalar; não transformar fluxo NHS em norma institucional brasileira." },
        { id := "news2020"
          reference := .evidence "reference-2" none none
          role := "definition"
          supports := #["interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Guia oficial conferido para resposta clínica e ressalva de que gatilhos comunitários não foram estabelecidos." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Escalas, aplicação e limites operacionais correspondem aos documentos RCP consultados." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 20).schema true
  let bands : Array Response := #[.low, .isolatedThree, .medium, .high]
  { id := calculatorId
    name := "NEWS2"
    category := "critical-care-sepsis"
    description := "NEWS2 hospitalar para deterioração aguda em pessoas ≥16 anos, com resposta clínica do RCP"
    clinicalVersion := clinicalVersion
    references := #[
      "Royal College of Physicians. National Early Warning Score (NEWS) 2. 2017. Charts 1–4.",
      "Royal College of Physicians. NEWS2 additional implementation guidance. 2020.",
      "Oliveira APA, Urbanetto JS, Caregnato RCA. Adaptação transcultural do NEWS2 para o português do Brasil. 2020.",
      "HC-UFTM/Ebserh. Protocolo de uso do escore NEWS no pronto-socorro adulto. 2024."
    ]
    verification := verification
    inputSchemaJson := inputSchema
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("riskBand", Schema.stringEnum (bands.map Response.riskBand))] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.News2
