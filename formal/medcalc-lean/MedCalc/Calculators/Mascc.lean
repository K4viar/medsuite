module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Mascc

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "risco-de-neutropenia-febril-mascc"
def clinicalVersion : String := "1.2.0"

inductive Burden where
  | noneOrMild | moderate | severe
  deriving DecidableEq

def Burden.code : Burden → String
  | .noneOrMild => "none-or-mild"
  | .moderate => "moderate"
  | .severe => "severe"

def Burden.points : Burden → Nat
  | .noneOrMild => 5
  | .moderate => 3
  | .severe => 0

def Burden.title : Burden → String
  | .noneOrMild => "Sem sintomas ou sintomas leves"
  | .moderate => "Sintomas moderados"
  | .severe => "Sintomas graves ou moribundo"

def burdenChoices : Array Burden := #[.noneOrMild, .moderate, .severe]

structure Input where
  ageYears : Nat
  burden : Burden
  hasNoHypotension : Bool
  hasNoCopd : Bool
  hasSolidTumorOrNoPriorFungalInfection : Bool
  hasNoDehydration : Bool
  isOutpatientAtFeverOnset : Bool

def minAge : Nat := 18
def maxAge : Nat := 120
def ageCutoff : Nat := 60
def lowRiskCutoff : Nat := 21

def parseInput (json : Value) : Option Input := do
  let age ← json.getInt? "ageYears"
  if (minAge : Int) ≤ age ∧ age ≤ (maxAge : Int) then
    let burdenCode ← json.getStr? "burdenOfIllness"
    return {
      ageYears := age.toNat
      burden := ← burdenChoices.find? (fun option => option.code == burdenCode)
      hasNoHypotension := ← json.getBool? "hasNoHypotension"
      hasNoCopd := ← json.getBool? "hasNoCopd"
      hasSolidTumorOrNoPriorFungalInfection := ← json.getBool? "hasSolidTumorOrNoPriorFungalInfection"
      hasNoDehydration := ← json.getBool? "hasNoDehydration"
      isOutpatientAtFeverOnset := ← json.getBool? "isOutpatientAtFeverOnset" }
  else none

structure Criterion where
  label : String
  answer : String
  points : Nat

def flagPoints (present : Bool) (weight : Nat) : Nat := if present then weight else 0

def Criterion.flag (label : String) (present : Bool) (weight : Nat) : Criterion :=
  { label, answer := if present then "sim" else "não", points := flagPoints present weight }

def agePoints (age : Nat) : Nat := if age < ageCutoff then 2 else 0

def criteria (input : Input) : List Criterion :=
  [ ⟨"Carga da neutropenia febril", input.burden.title.toLower, input.burden.points⟩
  , .flag "Sem hipotensão (PAS >90 mmHg)" input.hasNoHypotension 5
  , .flag "Sem DPOC" input.hasNoCopd 4
  , .flag "Tumor sólido ou neoplasia hematológica sem infecção fúngica prévia"
      input.hasSolidTumorOrNoPriorFungalInfection 4
  , .flag "Sem desidratação que requeira fluidos IV" input.hasNoDehydration 3
  , .flag "Ambulatorial no início da febre" input.isOutpatientAtFeverOnset 3
  , ⟨s!"Idade <{ageCutoff} anos", s!"{input.ageYears} anos", agePoints input.ageYears⟩ ]

def score (input : Input) : Nat := ((criteria input).map Criterion.points).sum

def isLowRisk (total : Nat) : Bool := lowRiskCutoff ≤ total

def interpret (total : Nat) : ClinicalInterpretation :=
  let low := isLowRisk total
  let risk := if low then "baixo risco" else "alto risco"
  { severity := if low then .low else .high
    summary := s!"MASCC {total}/26: {risk} de complicações graves na neutropenia febril."
    recommendationLevel := if low then .consider else .recommend
    recommendations := #[
      if low then
        s!"Escore >={lowRiskCutoff} apenas apoia a discussão de terapia oral/ambulatorial; não autoriza alta nem define o local do tratamento. Confirme estabilidade, foco, função orgânica, neutropenia esperada, microbiologia e suporte/retorno conforme protocolo local."
      else "Sugere necessidade de manejo hospitalar ou vigilância estreita conforme protocolo de neutropenia febril."
    ]
    warnings := #[
      { level := .caution
        message := s!"MASCC não substitui avaliação de sepse, foco infeccioso, estabilidade hemodinâmica, função renal/hepática, expectativa de neutropenia profunda/prolongada ou acesso a retorno; >={lowRiskCutoff} não significa alta automática." },
      { level := .caution
        message := s!"Instabilidade, pneumonia, disfunção orgânica, leucemia aguda, infecção de cateter ou infecção grave de tecidos moles podem exigir manejo hospitalar mesmo com escore >={lowRiskCutoff}." }
    ] }

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let low := isLowRisk total
  let scoreValue := JsonNum.ofNat total
  { title := "MASCC"
    value := .num scoreValue
    unit := some "pontos"
    tone := if low then .success else .danger
    metrics := some #[{ label := "Ponto de corte de baixo risco", value := .str s!">={lowRiskCutoff}" }]
    breakdown := some ((criteria input).map (fun criterion =>
      { label := criterion.label, value := .str criterion.answer
        points := some (JsonNum.ofNat criterion.points) })).toArray
    interpretation := interpret total
    extraFields := #[("score", .num scoreValue),
      ("riskBand", .str (if low then "low-risk" else "high-risk")), ("isLowRisk", .bool low)] }

private theorem flag_at_most_weight (present : Bool) (weight : Nat) : flagPoints present weight ≤ weight := by
  cases present <;> simp [flagPoints]

theorem score_at_most_26 (input : Input) : score input ≤ 26 := by
  have burden : input.burden.points ≤ 5 := by cases input.burden <;> decide
  have age : agePoints input.ageYears ≤ 2 := by unfold agePoints; split <;> decide
  have := flag_at_most_weight input.hasNoHypotension 5
  have := flag_at_most_weight input.hasNoCopd 4
  have := flag_at_most_weight input.hasSolidTumorOrNoPriorFungalInfection 4
  have := flag_at_most_weight input.hasNoDehydration 3
  have := flag_at_most_weight input.isOutpatientAtFeverOnset 3
  simp only [score, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Criterion.flag]
  omega

theorem burden_is_exclusive (input : Input) :
    score { input with burden := .noneOrMild } = score { input with burden := .severe } + 5 ∧
    score { input with burden := .moderate } = score { input with burden := .severe } + 3 := by
  simp only [score, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Burden.points]
  omega

theorem strict_age_cutoff (age : Nat) :
    (agePoints age = 2 ↔ age < 60) ∧ (agePoints age = 0 ↔ 60 ≤ age) := by
  by_cases young : age < 60 <;> simp [agePoints, ageCutoff, young] <;> omega

theorem low_risk_at_least_21 (input : Input) :
    isLowRisk (score input) = true ↔ 21 ≤ score input := by
  unfold isLowRisk lowRiskCutoff
  exact decide_eq_true_iff

theorem low_risk_recommendation_level (input : Input) (low : isLowRisk (score input) = true) :
    (calculate input).interpretation.recommendationLevel = .consider := by
  simp [calculate, interpret, low]

theorem parseInput_rejects_under_18 (json : Value) (age : Int) (ageFound : json.getInt? "ageYears" = some age)
    (underAdultAge : age < 18) : parseInput json = none := by
  have notAdult : ¬ (18 : Int) ≤ age := by omega
  simp [parseInput, ageFound, minAge, notAdult]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_26", "exclusive_burden_weights_five_three_zero",
      "age_under_60_adds_two", "low_risk_iff_score_at_least_21",
      "low_risk_recommendation_level_is_consider", "age_under_18_rejected"]
    unverifiedScope := #[
      "The score is for adults with febrile neutropenia. The user confirms the clinical criteria; the score does not diagnose febrile neutropenia or determine disposition by itself.",
      "The no-hypotension label follows the ASCO/IDSA 2018 score table (systolic pressure >90 mmHg). The original derivation described hypotension as systolic pressure <90 mmHg.",
      "Burden of illness is clinician-assessed, and the 18–120 age input range is the app's adult domain. Clinical eligibility for outpatient care and individual complication probabilities are not verified."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade adulta (>=18 anos) e todos os domínios MASCC válidos."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Klastersky J, et al. J Clin Oncol. 2000;18(16):3038-3051. DOI: 10.1200/JCO.2000.18.16.3038. Tabela 6."
      url := "https://doi.org/10.1200/JCO.2000.18.16.3038"
      version := "Ano(s) explicitado(s) na referência: 2000" },
    { id := "reference-2"
      citation := "Taplitz RA, et al. ASCO/IDSA. J Clin Oncol. 2018;36(14):1443-1453. DOI: 10.1200/JCO.2017.77.6211."
      url := "https://doi.org/10.1200/JCO.2017.77.6211"
      version := "Ano(s) explicitado(s) na referência: 2018, 2017" },
    { id := "reference-3"
      citation := "Freifeld AG, et al. Clinical practice guideline for the use of antimicrobial agents in neutropenic patients with cancer: 2010 update by the Infectious Diseases Society of America. Clin Infect Dis. 2011;52(4):e56–e93. DOI: 10.1093/cid/cir073."
      url := "https://doi.org/10.1093/cid/cir073"
      version := "Ano(s) explicitado(s) na referência: 2011" },
    { id := "reference-4"
      citation := "Klastersky J, et al. ESMO. Ann Oncol. 2016;27(suppl 5):v111-v118. DOI: 10.1093/annonc/mdw325."
      url := "https://doi.org/10.1093/annonc/mdw325"
      version := "Ano(s) explicitado(s) na referência: 2016" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "MASCC soma carga de sintomas mutuamente exclusiva, ausência de hipotensão, ausência de DPOC, tumor/infecção fúngica prévia, hidratação, condição ambulatorial e idade <60; máximo 26."
      sources := #[{ sourceId := "reference-1", locator := "Resumo, Results, fatores e pesos na coorte de derivação" }, { sourceId := "reference-2", locator := "Tabela 1, MASCC Scoring System, notas sobre carga dos sintomas e pontuação máxima" }]
      declarations := #["MedCalc.Calculators.Mascc.Burden.points", "MedCalc.Calculators.Mascc.agePoints", "MedCalc.Calculators.Mascc.criteria", "MedCalc.Calculators.Mascc.score"]
      theorems := #["MedCalc.Calculators.Mascc.score_at_most_26", "MedCalc.Calculators.Mascc.burden_is_exclusive", "MedCalc.Calculators.Mascc.strict_age_cutoff"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: A tabela atribui 5/3/0 aos graus mutuamente exclusivos de sintomas, 5 à PAS >90, 4 à ausência de DPOC, 4 ao tipo de neoplasia/história fúngica, 3 a cada item de hidratação e ambulatorialidade e 2 à idade <60." },
    { id := "classification-2"
      kind := .classification
      statement := "MASCC ≥21 é baixo risco de complicações no instrumento, mas não determina alta ou antimicrobiano; o uso é restrito a adultos com câncer e neutropenia febril."
      sources := #[{ sourceId := "reference-1", locator := "Resumo, validação do limiar ≥21 para baixo risco" }, { sourceId := "reference-2", locator := "Tabela 1 e recomendações de seleção para atendimento ambulatorial em adultos, critérios clínicos, logísticos e psicossociais" }]
      declarations := #["MedCalc.Calculators.Mascc.isLowRisk", "MedCalc.Calculators.Mascc.interpret", "MedCalc.Calculators.Mascc.parseInput"]
      theorems := #["MedCalc.Calculators.Mascc.low_risk_at_least_21", "MedCalc.Calculators.Mascc.low_risk_recommendation_level", "MedCalc.Calculators.Mascc.parseInput_rejects_under_18"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: O corte de 21 é inclusivo e o máximo é 26. A diretriz condiciona o manejo ambulatorial também à avaliação clínica e à capacidade de seguimento. A faixa 18–120 para a entrada de idade pertence ao aplicativo." }
  ]
  publicDocs := #[
    { method := "MASCC Risk Index para estratificar risco de complicações graves em adultos com câncer e neutropenia febril na apresentação."
      population := "Adultos com câncer e neutropenia febril. O schema bloqueia idade <18 anos e exige todos os domínios na apresentação inicial."
      variant := "MASCC original de sete fatores, máximo 26, corte baixo risco ≥21; restrito pelo produto a adultos."
      calculation := "Carga nenhuma/leve=5, moderada=3, grave/moribundo=0; sem hipotensão=5; sem DPOC=4; tumor sólido ou heme sem infecção fúngica prévia=4; sem desidratação IV=3; início ambulatorial=3; idade <60=2. Máximo 26."
      thresholds := "MASCC ≥21 = baixo risco no modelo; <21 = alto risco. A categoria de carga é única, não cumulativa."
      interpretation := "Baixo risco apoia avaliação de estratégias menos intensivas/ambulatoriais somente após julgamento clínico e critérios de estabilidade, foco, função orgânica, duração/profundidade esperada da neutropenia, suporte e retorno. Não autoriza alta automática."
      limitations := "Não substitui avaliação de sepse. Pneumonia, instabilidade, disfunção orgânica, leucemia aguda, infecção de cateter/tecidos moles e neutropenia profunda/prolongada podem impor manejo hospitalar apesar de score ≥21. “Carga da doença” exige julgamento e não tem definição bedside totalmente objetiva."
      inputs := #[
        { label := "Carga da doença/neutropenia febril", unit := "nenhuma/leve; moderada; grave/moribundo" },
        { label := "Sem hipotensão", unit := "PAS >90 mmHg" },
        { label := "Sem DPOC", unit := "Sim/Não" },
        { label := "Tumor sólido ou neoplasia hematológica sem infecção fúngica prévia", unit := "Sim/Não" },
        { label := "Sem desidratação que requeira fluidos IV", unit := "Sim/Não" },
        { label := "Ambulatorial no início da febre", unit := "Sim/Não" },
        { label := "Idade", unit := "anos inteiros" }
      ]
      sources := #[
        { id := "mascc2000"
          reference := .publicContext "Klastersky J, et al. The MASCC risk index: a multinational scoring system for identifying low-risk febrile neutropenic cancer patients. J Clin Oncol. 2000;18:3038–3051. PMID: 10944139." (some "https://pubmed.ncbi.nlm.nih.gov/10944139/")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "O resumo do estudo original lista os fatores, pesos e corte de baixo risco ≥21. A Tabela 1 de ASCO/IDSA explicita a carga de sintomas mutuamente exclusiva." },
        { id := "masccValidation"
          reference := .publicContext "Uys A, Rapoport BL, Anderson R. Prospective validation of the MASCC risk-index score. Support Care Cancer. 2004;12:555–560." (some "https://pubmed.ncbi.nlm.nih.gov/15197637/")
          role := "definition"
          supports := #["thresholds", "interpretation", "limitations"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "Validação prospectiva conferida: score ≥21 classificado como baixo risco; <21 alto risco." },
        { id := "ascoIdsa2018"
          reference := .publicContext "Taplitz RA, et al. Outpatient Management of Fever and Neutropenia in Adults Treated for Malignancy: ASCO/IDSA Guideline Update. 2018." (some "https://www.idsociety.org/practice-guideline/fever-and-neutropenia-in-adults-with-cancer/")
          role := "context"
          supports := #["population", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Diretriz atual consultada: MASCC é parte da seleção, junto com julgamento clínico e critérios logísticos/psicossociais; baixo risco não equivale a alta automática." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Pesos, máximo e cutoff ≥21 correspondem ao índice MASCC publicado/corroborado; as proteções contra interpretar baixo risco como alta seguem contexto atual." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 26).schema true
  { id := calculatorId
    name := "Risco de Neutropenia Febril (MASCC)"
    category := "oncology-hematology"
    description := "Calcula o MASCC adulto para estratificação de complicações na neutropenia febril"
    clinicalVersion := clinicalVersion
    references := #[
      "Klastersky J, et al. J Clin Oncol. 2000;18(16):3038-3051. DOI: 10.1200/JCO.2000.18.16.3038. Tabela 6.",
      "Taplitz RA, et al. ASCO/IDSA. J Clin Oncol. 2018;36(14):1443-1453. DOI: 10.1200/JCO.2017.77.6211.",
      "Freifeld AG, et al. Clinical practice guideline for the use of antimicrobial agents in neutropenic patients with cancer: 2010 update by the Infectious Diseases Society of America. Clin Infect Dis. 2011;52(4):e56–e93. DOI: 10.1093/cid/cir073.",
      "Klastersky J, et al. ESMO. Ann Oncol. 2016;27(suppl 5):v111-v118. DOI: 10.1093/annonc/mdw325."
    ]
    verification := verification
    inputSchemaJson := Schema.object #[
      ("ageYears", (NumberRange.fromNats minAge maxAge).schema true),
      ("burdenOfIllness", .obj #[("type", .str "string"), ("oneOf", .arr (burdenChoices.map fun burden =>
        .obj #[("const", .str burden.code), ("title", .str s!"{burden.title} ({burden.points})")]))]),
      ("hasNoHypotension", .obj #[("type", .str "boolean"), ("description", .str "Pressão sistólica >90 mmHg.")]),
      ("hasNoCopd", Schema.boolean),
      ("hasSolidTumorOrNoPriorFungalInfection", .obj #[("type", .str "boolean"),
        ("description", .str "Tumor sólido ou neoplasia hematológica sem infecção fúngica prévia.")]),
      ("hasNoDehydration", .obj #[("type", .str "boolean"),
        ("description", .str "Sem desidratação que requeira fluidos IV.")]),
      ("isOutpatientAtFeverOnset", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("riskBand", Schema.stringEnum #["low-risk", "high-risk"]), ("isLowRisk", Schema.boolean)] scoreSchema
    scoreBands := #[
      { key := "high", label := "Alto risco de complicações graves",
        shortLabel := some "Alto", min := 0, max := lowRiskCutoff - 1, tone := .danger },
      { key := "low", label := "Baixo risco de complicações graves",
        shortLabel := some "Baixo", min := lowRiskCutoff, max := 26, tone := .success }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Mascc
