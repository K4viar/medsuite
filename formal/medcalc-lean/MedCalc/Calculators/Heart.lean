module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Heart

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "heart-score"
def clinicalVersion : String := "1.1.1"

abbrev Grade := Fin 3

structure Input where
  history : Grade
  ecg : Grade
  age : Grade
  riskFactors : Grade
  troponin : Grade

def readGrade (json : Value) (key : String) : Option Grade :=
  match json.getInt? key with
  | some 0 => some 0
  | some 1 => some 1
  | some 2 => some 2
  | _ => none

def parseInput (json : Value) : Option Input := do
  return {
    history := ← readGrade json "history"
    ecg := ← readGrade json "ecg"
    age := ← readGrade json "age"
    riskFactors := ← readGrade json "riskFactors"
    troponin := ← readGrade json "troponin" }

def score (input : Input) : Nat :=
  input.history.val + input.ecg.val + input.age.val + input.riskFactors.val + input.troponin.val

inductive RiskBand where
  | low | moderate | high
  deriving DecidableEq

def RiskBand.code : RiskBand → String
  | .low => "low"
  | .moderate => "moderate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "Baixo"
  | .moderate => "Moderado"
  | .high => "Alto"

def RiskBand.maximum : RiskBand → Nat
  | .low => 3
  | .moderate => 6
  | .high => 10

def RiskBand.minimum : RiskBand → Nat
  | .low => 0
  | .moderate => RiskBand.low.maximum + 1
  | .high => RiskBand.moderate.maximum + 1

def RiskBand.tone : RiskBand → Tone
  | .low => .success
  | .moderate => .warning
  | .high => .danger

def RiskBand.toScoreBand (band : RiskBand) : ScoreBand :=
  { key := band.code, label := band.label, min := band.minimum, max := band.maximum, tone := band.tone }

def RiskBand.maceRisk : RiskBand → String
  | .low => "~1,7% em 6 semanas"
  | .moderate => "~12-17% em 6 semanas"
  | .high => "~50-65% em 6 semanas"

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .moderate => .moderate
  | .high => .high

def RiskBand.recommendationLevel : RiskBand → RecommendationLevel
  | .low => .consider
  | .moderate => .recommend
  | .high => .urgent

def RiskBand.summaryPrefix : RiskBand → String
  | .low => "Baixo risco"
  | .moderate => "Risco moderado"
  | .high => "Alto risco"

def RiskBand.recommendation : RiskBand → String
  | .low => "Baixo risco. O escore pode apoiar alta precoce quando ECG, troponina seriada, contexto clínico e protocolo local forem concordantes."
  | .moderate => "Risco moderado. O escore apoia observação, troponinas seriadas e avaliação cardiológica conforme o contexto."
  | .high => "Alto risco. O escore apoia avaliação cardiológica urgente e condução em ambiente monitorado conforme protocolo institucional."

def classify (total : Nat) : RiskBand :=
  if total ≤ RiskBand.low.maximum then .low
  else if total ≤ RiskBand.moderate.maximum then .moderate
  else .high

def calculate (input : Input) : Value :=
  let total := score input
  let band := classify total
  let interpretation : ClinicalInterpretation :=
    { severity := band.severity
      summary := s!"{band.summaryPrefix} ({band.minimum}-{band.maximum} pontos; {band.maceRisk})"
      recommendationLevel := band.recommendationLevel
      recommendations := #[band.recommendation]
      warnings := #[
        { level := if band = .high then .danger else .caution
          message := "Não use o HEART Score de forma isolada; integre ECG, troponina do laboratório local e julgamento clínico." },
        { level := .info
          message := "Esta versão usa as categorias da troponina convencional. Troponina de alta sensibilidade exige pontos de corte e deltas específicos do ensaio." } ] }
  .obj #[("score", Value.ofNat total), ("riskBand", .str band.code),
    ("components", .obj #[
      ("history", Value.ofNat input.history.val),
      ("ecg", Value.ofNat input.ecg.val),
      ("age", Value.ofNat input.age.val),
      ("riskFactors", Value.ofNat input.riskFactors.val),
      ("troponin", Value.ofNat input.troponin.val) ]),
    ("interpretation", interpretation.toJson)]

theorem score_at_most_ten (input : Input) : score input ≤ 10 := by
  have h := input.history.isLt
  have e := input.ecg.isLt
  have a := input.age.isLt
  have r := input.riskFactors.isLt
  have t := input.troponin.isLt
  unfold score
  omega

theorem all_five_grade_answers_required (json : Value) (input : Input) :
    parseInput json = some input ↔
      readGrade json "history" = some input.history ∧
      readGrade json "ecg" = some input.ecg ∧
      readGrade json "age" = some input.age ∧
      readGrade json "riskFactors" = some input.riskFactors ∧
      readGrade json "troponin" = some input.troponin := by
  cases input
  simp [parseInput, Option.bind_eq_some_iff, and_assoc, and_left_comm, and_comm]

theorem six_week_event_risk_bands (input : Input) :
    let total := score input
    (classify total = .low ↔ total ≤ 3) ∧
    (classify total = .moderate ↔ 4 ≤ total ∧ total ≤ 6) ∧
    (classify total = .high ↔ 7 ≤ total ∧ total ≤ 10) := by
  have upper := score_at_most_ten input
  dsimp only
  by_cases low : score input ≤ 3 <;> by_cases moderate : score input ≤ 6 <;>
    simp [classify, RiskBand.maximum, low, moderate] <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["all_five_grade_answers_required", "total_at_most_ten", "six_week_event_risk_score_bands"]
    unverifiedScope := #[
      "Clinicians confirm the five grades; the calculator does not infer them from symptoms, ECG waveforms, or assay measurements. Conventional troponin boundaries follow Backus 2013, and age 45 starts the one-point group as in SBC 2025 Table 14 rather than the age wording in Backus 2013.",
      "Displayed approximate six-week MACE risk uses the prospective 2013 low-band rate of 1.7%, and rounded moderate/high ranges across the distinct 2010 and 2013 cohorts (11.6–16.6% and 50.1–65.2%). Cohort estimates are not individually calibrated predictions.",
      "This instrument does not implement the serial-troponin HEART Pathway, a high-sensitivity assay algorithm, or a standalone disposition rule."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Entrada inválida para HEART Score."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input)

def gradeSchema := (NumberRange.fromNats 0 2).schema true

def choicesSchema (options : Array (String × String)) (helper : Option String := none) : Value :=
  let choices := options.mapIdx fun idx (label, detail) =>
    Value.obj #[("const", Value.ofNat idx), ("title", .str label), ("description", .str detail)]
  .obj (#[("type", .str "integer"), ("oneOf", .arr choices)] ++
    (helper.map fun detail => #[("description", .str detail)]).getD #[])

def inputSchema : Value :=
  Schema.object #[
    ("history", choicesSchema #[
      ("Levemente suspeita", "Dor atípica, pleurítica, posicional, reproduzível à palpação ou sem critérios típicos de isquemia."),
      ("Moderadamente suspeita", "História mista, sem padrão claramente típico nem claramente atípico."),
      ("Altamente suspeita", "Dor opressiva, irradiação, início ao esforço, alívio com nitrato ou associação a diaforese/náusea.") ]),
    ("ecg", choicesSchema #[
      ("ECG normal", "Sem alterações relevantes de ST-T."),
      ("Alterações inespecíficas", "ST-T inespecífico, BRE conhecido, HVE, alteração de repolarização ou marcapasso."),
      ("Alteração isquêmica importante", "Depressão significativa do segmento ST nova ou não sabidamente antiga; STEMI estabelecido segue protocolo próprio.") ]),
    ("age", choicesSchema #[
      ("< 45 anos", "Paciente com menos de 45 anos."),
      ("45-64 anos", "Paciente entre 45 e 64 anos."),
      (">= 65 anos", "Paciente com 65 anos ou mais.") ]),
    ("riskFactors", choicesSchema #[
      ("Nenhum fator conhecido", "Sem fator de risco cardiovascular conhecido."),
      ("1-2 fatores", "Um a dois fatores de risco cardiovascular, sem doença aterosclerótica documentada."),
      (">= 3 fatores ou aterosclerose documentada", "Três ou mais fatores de risco ou IAM, PCI/CABG, AVC/AIT ou doença arterial periférica prévios.") ]
      (some "Conte HAS, hipercolesterolemia, diabetes, obesidade (IMC > 30 kg/m²), tabagismo atual ou cessado há até 3 meses e história familiar precoce em primeiro grau. Doença aterosclerótica documentada vale 2 pontos independentemente dessa contagem.")),
    ("troponin", choicesSchema #[
      ("<= LSN", "Troponina dentro do limite normal do método local."),
      ("> LSN e < 3x LSN", "Troponina acima do limite normal, mas abaixo de três vezes o LSN."),
      (">= 3x LSN", "Troponina igual ou superior a três vezes o LSN.") ]
      (some "Interpretar sempre em relação ao LSN do laboratório local; não usar corte absoluto hardcoded.")) ]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Six AJ, Backus BE, Kelder JC. Neth Heart J. 2008;16(6):191-196. DOI: 10.1007/BF03086144."
      url := "https://doi.org/10.1007/BF03086144"
      version := "Ano(s) explicitado(s) na referência: 2008" },
    { id := "reference-2"
      citation := "Backus BE, et al. Crit Pathw Cardiol. 2010;9(3):164-169. DOI: 10.1097/HPC.0b013e3181ec36d8."
      url := "https://doi.org/10.1097/HPC.0b013e3181ec36d8"
      version := "Ano(s) explicitado(s) na referência: 2010" },
    { id := "reference-3"
      citation := "Backus BE, et al. Int J Cardiol. 2013;168(3):2153-2158. DOI: 10.1016/j.ijcard.2013.01.255. Table 1 and 6-week outcomes."
      url := "https://em.umaryland.edu/files/uploads/1312081410_International_Journal_of_Cardiology_2013_Backus.pdf"
      version := "Backus et al., 2013" },
    { id := "reference-4"
      citation := "Silva PGMB, et al. Diretriz Brasileira de Atendimento à Dor Torácica na Unidade de Emergência – 2025. DOI: 10.36660/abc.20250620. Tabela 14."
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC12981354/"
      version := "SBC, 2025" },
    { id := "reference-5"
      citation := "Gulati M, et al. 2021 AHA/ACC Guideline for the Evaluation and Diagnosis of Chest Pain. DOI: 10.1161/CIR.0000000000001029."
      url := "https://doi.org/10.1161/CIR.0000000000001029"
      version := "Ano(s) explicitado(s) na referência: 2021" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "HEART soma história, ECG, idade, fatores de risco e troponina, cada um 0–2, até dez; todas as cinco avaliações precisam estar preenchidas."
      sources := #[{ sourceId := "reference-1", locator := "Six et al., Tabela 1, cinco domínios do HEART score" }, { sourceId := "reference-3", locator := "Backus et al., Tabela 1, troponina convencional e escores 0–2" }, { sourceId := "reference-4", locator := "SBC 2025, Tabela 14, escore HEART e idade intermediária de 45–64 anos" }]
      declarations := #["MedCalc.Calculators.Heart.score", "MedCalc.Calculators.Heart.parseInput", "MedCalc.Calculators.Heart.inputSchema"]
      theorems := #["MedCalc.Calculators.Heart.score_at_most_ten", "MedCalc.Calculators.Heart.all_five_grade_answers_required"]
      support := .sourceVerified
      notes := "Comparados os grupos de história, ECG, idade, fatores de risco e troponina. A interface usa 45 anos como início do grupo intermediário conforme a tabela brasileira; o exame deve ter o limite do ensaio identificado." },
    { id := "classification-2"
      kind := .classification
      statement := "As faixas 0–3, 4–6 e 7–10 mostram riscos históricos de eventos em seis semanas; o escore não assegura alta nem exclui outras causas graves de dor torácica."
      sources := #[{ sourceId := "reference-3", locator := "Backus et al., Results, MACE em seis semanas para 0–3, 4–6 e 7–10" }, { sourceId := "reference-4", locator := "SBC 2025, seções 4.2 e 4.2.1.1, condições de aplicação e papel do ECG/troponina" }]
      declarations := #["MedCalc.Calculators.Heart.classify", "MedCalc.Calculators.Heart.RiskBand.maceRisk", "MedCalc.Calculators.Heart.RiskBand.recommendation", "MedCalc.Calculators.Heart.calculate"]
      theorems := #["MedCalc.Calculators.Heart.six_week_event_risk_bands"]
      support := .sourceVerified
      notes := "Conferidas as taxas da validação prospectiva de 1,7, 16,6 e 50,1%. Alta exige avaliação clínica adicional e avaliação apropriada da troponina." }
  ]
  publicDocs := #[
    { toolId := some "heart-score"
      method := "Soma categórica dos cinco domínios HEART."
      population := "Pacientes com dor torácica aguda em avaliação de SCA na emergência."
      variant := "HEART categórico de troponina convencional; percentuais históricos de coortes posteriores."
      calculation := "Soma história+ECG+idade+fatores+troponina, total 0–10. O avaliador recebe categorias já atribuídas, não valores laboratoriais brutos."
      thresholds := "0–3 baixo; 4–6 moderado; 7–10 alto. Código exibe ~1,7%, ~12–17% e ~50–65% de MACE em seis semanas."
      interpretation := "Baixo risco só apoia alta com ECG, troponina seriada, contexto e protocolo concordantes."
      limitations := "Categorias subjetivas; não constitui via de troponina ultrassensível 0/1 h ou 0/2 h. Percentuais exibidos não são calibração individual/local."
      inputs := #[
        { label := "História, ECG, idade, fatores de risco e troponina", unit := "0, 1 ou 2 pontos por domínio", notes := some "Inteiros; troponina na categoria relativa ao limite do ensaio. ECG de 2 pontos indica depressão significativa do ST." }
      ]
      sources := #[
        { id := "backus2013"
          reference := .evidence "reference-3" (some "Backus BE, et al. Prospective validation of the HEART score for chest pain patients. Int J Cardiol. 2013.") none
          role := "definition"
          supports := #["calculation", "thresholds", "interpretation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabela 1 e resultados de eventos em seis semanas: 1,7, 16,6 e 50,1%." },
        { id := "six2008"
          reference := .publicContext "Six AJ, Backus BE, Kelder JC. Neth Heart J. 2008;16:191–196." (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC2442661/")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Conteúdo primário indexado, soma de cinco domínios 0–2 e faixas conferidos. Coorte original mostra 2,5%, 20,3% e 72,7%, diferentes das estimativas históricas de validação exibidas no aplicativo." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Itens da Tabela 1 confrontados com Six e Backus. As taxas são as de Backus 2013; 45 anos inicia o grupo intermediário conforme a SBC 2025." }
      discrepancies := #[
        { claim := "Percentuais exibidos são os valores da derivação Six 2008."
          observed := "Código usa 1,7%, 12–17%, 50–65%; derivação primária consultada usa 2,5%, 20,3%, 72,7%."
          sources := #["six2008"]
          nature := "Coortes distintas, não necessariamente erro aritmético. Referências de validação são necessárias para sustentar valores exibidos."
          humanDecision := "Identificar explicitamente a coorte/validação de cada estimativa, sem atribuí-las à derivação." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.low, .moderate, .high]
  let bandSchema := Value.obj #[("type", .str "string"), ("oneOf", .arr (bands.map fun band =>
    Value.obj #[("const", .str band.code), ("title", .str band.label), ("description", .str band.maceRisk)]))]
  { id := calculatorId
    name := "Escore HEART"
    category := "cardiovascular"
    description := "Estratificação de risco de eventos cardiovasculares maiores em pacientes com dor torácica aguda no pronto-socorro"
    clinicalVersion
    references := #[
      "Six AJ, Backus BE, Kelder JC. Neth Heart J. 2008;16(6):191-196. DOI: 10.1007/BF03086144.",
      "Backus BE, et al. Crit Pathw Cardiol. 2010;9(3):164-169. DOI: 10.1097/HPC.0b013e3181ec36d8.",
      "Backus BE, et al. Int J Cardiol. 2013;168(3):2153-2158. DOI: 10.1016/j.ijcard.2013.01.255. Table 1 and 6-week outcomes.",
      "Silva PGMB, et al. Diretriz Brasileira de Atendimento à Dor Torácica na Unidade de Emergência – 2025. DOI: 10.36660/abc.20250620. Tabela 14.",
      "Gulati M, et al. 2021 AHA/ACC Guideline for the Evaluation and Diagnosis of Chest Pain. DOI: 10.1161/CIR.0000000000001029."
    ]
    verification
    inputSchemaJson := inputSchema
    resultSchemaJson := Schema.object #[
      ("score", (NumberRange.fromNats RiskBand.low.minimum RiskBand.high.maximum).schema true),
      ("riskBand", bandSchema),
      ("components", Schema.object #[
        ("history", gradeSchema), ("ecg", gradeSchema), ("age", gradeSchema),
        ("riskFactors", gradeSchema), ("troponin", gradeSchema) ]),
      ("interpretation", ClinicalInterpretation.schema) ]
    scoreBands := bands.map RiskBand.toScoreBand
    evaluate := evaluateJson }

end MedCalc.Calculators.Heart
