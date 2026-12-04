module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Riss

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "prognostico-no-mieloma-multiplo-r-iss"
def clinicalVersion : String := "1.1.1"

inductive LdhStatus where
  | normal | elevated
  deriving DecidableEq

def LdhStatus.code : LdhStatus → String
  | .normal => "normal"
  | .elevated => "elevated"

def LdhStatus.label : LdhStatus → String
  | .normal => "normal"
  | .elevated => "elevado"

def LdhStatus.title : LdhStatus → String
  | .normal => "LDH normal (≤ limite superior)"
  | .elevated => "LDH elevado (> limite superior)"

def ldhChoices : Array LdhStatus := #[.normal, .elevated]

structure Input where
  beta2MicroglobulinMgL : JsonNum
  albuminGdl : JsonNum
  ldhStatus : LdhStatus
  hasHighRiskCytogenetics : Bool

def beta2Range : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 100⟩
def albuminRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 10⟩

def parseInput (json : Value) : Option Input := do
  let beta2MicroglobulinMgL ← beta2Range.read json "beta2MicroglobulinMgL"
  let albuminGdl ← albuminRange.read json "albuminGdl"
  let statusCode ← json.getStr? "ldhStatus"
  let ldhStatus ← ldhChoices.find? (fun status => status.code == statusCode)
  let hasHighRiskCytogenetics ← json.getBool? "hasHighRiskCytogenetics"
  return { beta2MicroglobulinMgL, albuminGdl, ldhStatus, hasHighRiskCytogenetics }

inductive Stage where
  | i | ii | iii
  deriving DecidableEq

def Stage.code : Stage → String
  | .i => "I"
  | .ii => "II"
  | .iii => "III"

def Stage.tone : Stage → Tone
  | .i => .success
  | .ii => .warning
  | .iii => .danger

def Stage.severity : Stage → Severity
  | .i => .low
  | .ii => .moderate
  | .iii => .high

def albuminStageIBoundary : ExactRat := ExactRat.ofJsonNum (JsonNum.ofScaled 35 1)

def lowerIssBoundary : ExactRat := ExactRat.ofJsonNum (JsonNum.ofScaled 35 1)
def upperIssBoundary : ExactRat := ExactRat.ofJsonNum (JsonNum.ofScaled 55 1)

def issStage (input : Input) : Stage :=
  let beta2 := ExactRat.ofJsonNum input.beta2MicroglobulinMgL
  let albumin := ExactRat.ofJsonNum input.albuminGdl
  if upperIssBoundary.le beta2 then .iii
  else if beta2.lt lowerIssBoundary && albuminStageIBoundary.le albumin then .i
  else .ii

def revisedStage (baseStage : Stage) (ldh : LdhStatus) (highRiskFISH : Bool) : Stage :=
  match baseStage with
  | .i => if ldh = .normal ∧ highRiskFISH = false then .i else .ii
  | .ii => .ii
  | .iii => if ldh = .elevated ∨ highRiskFISH = true then .iii else .ii

def calculate (input : Input) : SimpleClinicalResult :=
  let baseline := issStage input
  let stage := revisedStage baseline input.ldhStatus input.hasHighRiskCytogenetics
  let ldh := input.ldhStatus.label
  let highRisk := input.hasHighRiskCytogenetics
  { title := "R-ISS mieloma múltiplo"
    value := .str s!"R-ISS {stage.code}"
    tone := stage.tone
    metrics := some #[
      { label := "ISS basal", value := .str baseline.code },
      { label := "LDH", value := .str ldh },
      { label := "Citogenética de alto risco", value := .str (if highRisk then "presente" else "ausente") }
    ]
    breakdown := some #[
      { label := "β2-microglobulina", value := .str s!"{input.beta2MicroglobulinMgL.toString} mg/L" },
      { label := "Albumina", value := .str s!"{input.albuminGdl.toString} g/dL" },
      { label := "LDH", value := .str ldh },
      { label := "Citogenética alto risco", value := .str (if highRisk then "sim" else "não") }
    ]
    interpretation :=
      { severity := stage.severity
        summary := s!"R-ISS {stage.code} para mieloma múltiplo recém-diagnosticado."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use como estratificação prognóstica junto com avaliação hematológica, elegibilidade terapêutica e critérios atualizados de risco molecular."
        ]
        warnings := #[
          { level := .info
            message := "O R-ISS clássico (IMWG 2015) foi validado em mieloma múltiplo recém-diagnosticado; não transforma o estágio em indicação terapêutica e não substitui a avaliação hematológica." },
          { level := .info
            message := "No R-ISS clássico, alto risco citogenético significa del(17p), t(4;14) ou t(14;16) detectadas por FISH em plasmócitos; ganho/amplificação 1q e outras alterações não mudam este escore." },
          { level := .caution
            message := "O R2-ISS (EMN/HARMONY 2022) refina sobretudo o grupo R-ISS II e acrescenta ganho/amplificação 1q, além de ponderar ISS, del(17p), LDH e t(4;14); não é calculado por este módulo e não deve ser misturado ao R-ISS." },
          { level := .caution
            message := "A definição de alto risco IMS/IMWG 2025 é mais ampla que os três marcadores do R-ISS. O PCDT brasileiro (Portaria Conjunta SAES/SCTIE nº 90/2026, seção 3.4, Quadro 2) descreve o R-ISS para estadiamento. Discuta a avaliação molecular atual com hematologia." }
        ] }
    extraFields := #[("issStage", .str baseline.code), ("rIssStage", .str stage.code)] }

private theorem lower_beta2_excludes_upper (beta2 : ExactRat)
    (low : beta2.ltProp lowerIssBoundary) : ¬ upperIssBoundary.leProp beta2 := by
  have h := beta2.denPos
  change beta2.num * 10 < 35 * (beta2.den : Int) at low
  change ¬ 55 * (beta2.den : Int) ≤ beta2.num * 10
  omega

theorem iss_stage_i_iff (input : Input) :
    issStage input = .i ↔
      (ExactRat.ofJsonNum input.beta2MicroglobulinMgL).ltProp lowerIssBoundary ∧
      albuminStageIBoundary.leProp (ExactRat.ofJsonNum input.albuminGdl) := by
  by_cases low : (ExactRat.ofJsonNum input.beta2MicroglobulinMgL).ltProp lowerIssBoundary
  · have notHigh := lower_beta2_excludes_upper _ low
    simp [issStage, ExactRat.le_iff_leProp, ExactRat.lt_iff_ltProp, notHigh, low]
  · by_cases upper : upperIssBoundary.leProp (ExactRat.ofJsonNum input.beta2MicroglobulinMgL) <;>
    simp [issStage, ExactRat.le_iff_leProp, ExactRat.lt_iff_ltProp, low, upper]

theorem iss_stage_iii_iff (input : Input) :
    issStage input = .iii ↔ upperIssBoundary.leProp (ExactRat.ofJsonNum input.beta2MicroglobulinMgL) := by
  by_cases upper : upperIssBoundary.leProp (ExactRat.ofJsonNum input.beta2MicroglobulinMgL)
  · simp [issStage, ExactRat.le_iff_leProp, upper]
  · simp [issStage, ExactRat.le_iff_leProp, upper]
    split <;> decide

theorem revised_staging_table (base : Stage) (ldh : LdhStatus) (highRiskFISH : Bool) :
    (revisedStage base ldh highRiskFISH = .i ↔ base = .i ∧ ldh = .normal ∧ highRiskFISH = false) ∧
    (revisedStage base ldh highRiskFISH = .iii ↔ base = .iii ∧ (ldh = .elevated ∨ highRiskFISH = true)) ∧
    (revisedStage base ldh highRiskFISH = .ii ↔
      ¬ (base = .i ∧ ldh = .normal ∧ highRiskFISH = false) ∧
      ¬ (base = .iii ∧ (ldh = .elevated ∨ highRiskFISH = true))) := by
  cases base <;> cases ldh <;> cases highRiskFISH <;> decide

theorem no_treatment_level (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := rfl

theorem normal_ldh_selection_preserves_fish_stages (json : Value) (input : Input)
    (normal : json.getStr? "ldhStatus" = some "normal")
    (accepted : parseInput json = some input) :
    input.ldhStatus = .normal ∧ (calculate input).value =
      .str (match issStage input with
        | .i => if input.hasHighRiskCytogenetics then "R-ISS II" else "R-ISS I"
        | .ii => "R-ISS II"
        | .iii => if input.hasHighRiskCytogenetics then "R-ISS III" else "R-ISS II") := by
  have category : input.ldhStatus = .normal := by
    cases b : beta2Range.read json "beta2MicroglobulinMgL" <;> simp [parseInput, b] at accepted
    cases a : albuminRange.read json "albuminGdl" <;> simp [a] at accepted
    cases f : json.getBool? "hasHighRiskCytogenetics" <;> simp [normal, ldhChoices, LdhStatus.code, f] at accepted
    subst input
    rfl
  refine ⟨category, ?_⟩
  cases stage : issStage input <;> cases fish : input.hasHighRiskCytogenetics <;>
    simp [calculate, revisedStage, category, fish, stage, Stage.code] <;> decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["iss_stage_i_iff_b2m_below_3_5_and_albumin_at_least_3_5",
      "iss_stage_iii_iff_b2m_at_least_5_5", "imwg_2015_revised_staging_table",
      "normal_ldh_selection_preserves_fish_stages", "no_treatment_recommendation_level"]
    unverifiedScope := #[
      "This is the classical 2015 R-ISS for newly diagnosed multiple myeloma. R2-ISS and the 2025 molecular consensus are not computed.",
      "The UI convention assigns LDH exactly at the local upper limit to normal. Palumbo et al. describe normal as below the limit and high as above it, without specifying equality.",
      "The clinician supplies the laboratory LDH status and whether the FISH findings match the 2015 definition. Clinical attribution, transportability and individual survival are outside these proofs."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe β2-microglobulina, albumina, LDH e citogenética."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Palumbo A, et al. J Clin Oncol. 2015;33(26):2863-2869. DOI: 10.1200/JCO.2015.61.2267. Tabela 1."
        url := "https://doi.org/10.1200/JCO.2015.61.2267"
        version := "2015" },
      { id := "ref-2"
        citation := "Greipp PR, et al. J Clin Oncol. 2005;23(15):3412-3420. DOI: 10.1200/JCO.2005.04.242."
        url := "https://doi.org/10.1200/JCO.2005.04.242"
        version := "2005" },
      { id := "ref-3"
        citation := "Brasil. Ministério da Saúde. PCDT do Mieloma Múltiplo. Portaria Conjunta SAES/SCTIE nº 90/2026, seção 3.4, Quadro 2."
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/m/mieloma-multiplo/@@download/file"
        version := "Portaria Conjunta SAES/SCTIE nº 90, 2026" },
      { id := "ref-4"
        citation := "D'Agostino M, et al. J Clin Oncol. 2022;40(29):3406-3418. DOI: 10.1200/JCO.21.02614 (R2-ISS)."
        url := "https://doi.org/10.1200/JCO.21.02614"
        version := "2022" },
      { id := "ref-5"
        citation := "Avet-Loiseau H, et al. J Clin Oncol. 2025;43(24):2739-2751. DOI: 10.1200/JCO-24-01893 (IMS/IMWG)."
        url := "https://doi.org/10.1200/JCO-24-01893"
        version := "2025" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Prognóstico no Mieloma Múltiplo (R-ISS). Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/prognostico-no-mieloma-multiplo-r-iss.md", sha256 := "65bfffbe4a7fb4b4221fc18b40b707052aadc2465e33268945bd2639de1d9533" } }
    ]
    claims := #[
      { id := "iss-and-riss"
        kind := .formula
        statement := "ISS I requer β2-microglobulina <3,5 mg/L e albumina ≥3,5 g/dL; ISS III requer β2-microglobulina ≥5,5 mg/L. R-ISS combina ISS, LDH e del(17p)/t(4;14)/t(14;16)."
        sources := #[{ sourceId := "ref-1", locator := "Métodos, definição de ISS, iFISH e LDH; Tabela 1, linhas ISS e R-ISS" }, { sourceId := "ref-2", locator := "Resumo, definição dos três estágios pelo ISS" }, { sourceId := "ref-3", locator := "Seção 3.4, Quadro 2, linhas I a III" }]
        declarations := #["MedCalc.Calculators.Riss.issStage", "MedCalc.Calculators.Riss.revisedStage", "MedCalc.Calculators.Riss.calculate"]
        theorems := #["MedCalc.Calculators.Riss.iss_stage_i_iff", "MedCalc.Calculators.Riss.iss_stage_iii_iff", "MedCalc.Calculators.Riss.revised_staging_table"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: A tabela primária exige ISS III e pelo menos um entre FISH de alto risco e LDH alta. Os Métodos fixam β2M ≥5,5 mg/L, inclusive a igualdade, em contraste com a forma abreviada do resumo. O Quadro 2 brasileiro também usa ≥5,5." },
      { id := "version-domain"
        kind := .domain
        statement := "A aplicação representa R-ISS 2015 para mieloma múltiplo, sem substituir silenciosamente por R2-ISS 2022 ou consenso IMS/IMWG 2025."
        sources := #[{ sourceId := "ref-1", locator := "Pacientes e métodos; Tabela 1, R-ISS" }, { sourceId := "ref-4", locator := "Resumo, Results: R2-ISS, quatro grupos e anomalia 1q+" }, { sourceId := "ref-5", locator := "Resumo, consenso sobre a definição de mieloma múltiplo de alto risco" }]
        declarations := #["MedCalc.Calculators.Riss.parseInput", "MedCalc.Calculators.Riss.revisedStage", "MedCalc.Calculators.Riss.calculate"]
        theorems := #["MedCalc.Calculators.Riss.no_treatment_level"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: A coorte original é de mieloma de diagnóstico recente. R2-ISS inclui 1q+, tem quatro estágios e é um modelo diferente. O consenso de alto risco de 2025 também tem critérios próprios." },
      { id := "ldh-equality"
        kind := .classification
        statement := "A classificação local considera LDH exatamente no limite superior como normal; intervalos de entrada são operacionais e não faixas prognósticas."
        sources := #[{ sourceId := "documentation-1", locator := "Fórmula e limites protegidos" }, { sourceId := "ref-1", locator := "Métodos e Tabela 1, status de LDH normal abaixo e alto acima do limite superior local" }]
        declarations := #["MedCalc.Calculators.Riss.LdhStatus.code", "MedCalc.Calculators.Riss.ldhChoices", "MedCalc.Calculators.Riss.beta2Range", "MedCalc.Calculators.Riss.albuminRange", "MedCalc.Calculators.Riss.parseInput"]
        theorems := #["MedCalc.Calculators.Riss.normal_ldh_selection_preserves_fish_stages", "MedCalc.Calculators.Riss.revised_staging_table"]
        support := .projectDecision
        notes := "Palumbo descreve LDH normal abaixo e elevado acima do limite superior. O formulário atribui a igualdade à opção normal. O núcleo recebe a categoria informada pelo profissional. A prova caracteriza o estádio retornado nessa seleção para cada ISS e resultado de FISH." }
    ]
    publicDocs := #[
      { method := "R-ISS clássico do IMWG para mieloma múltiplo recém-diagnosticado, combinando ISS, LDH e citogenética de alto risco por FISH."
        population := "Mieloma múltiplo recém-diagnosticado com diagnóstico estabelecido. Não foi criado como sistema de estadiamento para MGUS, mieloma assintomático ou recaída."
        variant := "R-ISS IMWG 2015 clássico, com citogenética del(17p)/t(4;14)/t(14;16); não R2-ISS nem IMS/IMWG high-risk 2025."
        calculation := "ISS I: β2M <3,5 e albumina ≥3,5; ISS III: β2M ≥5,5; demais ISS II. R-ISS I: ISS I + LDH normal + sem citogenética de alto risco. R-ISS III: ISS III + (LDH elevado ou citogenética de alto risco). Demais R-ISS II."
        thresholds := "β2M exatamente 5,5 mg/L é ISS III. O campo LDH do runtime operacionaliza “normal” como ≤LSN e elevado como >LSN; o artigo original define normal <LSN e alto >LSN, deixando igualdade ao LSN literalmente sem categoria."
        interpretation := "Estratificação prognóstica histórica do NDMM; não é indicação terapêutica isolada. R2-ISS e definições moleculares contemporâneas de alto risco contêm fatores adicionais e não são calculados nesta tela."
        limitations := "O R-ISS concentra grande parte dos pacientes em estágio II e não incorpora 1q e outros marcadores atuais. Valores de β2M também refletem função renal. A escolha operacional de LDH exatamente no LSN como “normal” é uma convenção do produto, não texto literal da tabela original."
        inputs := #[
          { label := "β2-microglobulina", unit := "mg/L" },
          { label := "Albumina", unit := "g/dL" },
          { label := "LDH em relação ao LSN local", unit := "normal/elevado" },
          { label := "Citogenética de alto risco", unit := "Sim/Não", notes := some "R-ISS clássico: del(17p), t(4;14) ou t(14;16)" }
        ]
        sources := #[
          { id := "rIss2015"
            reference := .evidence "ref-1" (some "Palumbo A, et al. Revised International Staging System for Multiple Myeloma. J Clin Oncol. 2015;33:2863–2869. DOI: 10.1200/JCO.2015.61.2267.") (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC4846284/")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto/tabela conferidos: ISS I β2M <3,5 e albumina ≥3,5; ISS III β2M ≥5,5; citogenética de alto risco del(17p)/t(4;14)/t(14;16); R-ISS I e III conforme ISS, LDH e FISH. LDH normal é definido como <LSN e alto como >LSN." },
          { id := "rIssBrazil"
            reference := .evidence "ref-3" (some "Ministério da Saúde. PCDT do Mieloma Múltiplo. Portaria Conjunta SAES/SCTIE nº 90/2026.") none
            role := "context"
            supports := #["population", "thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Artigo 4º revoga a DDT de 2023. Seção 3.4, Quadro 2 mantém o R-ISS clássico e o limite ISS III ≥5,5 mg/L." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "ISS e lógica R-ISS correspondem ao original; a única divergência material é LDH exatamente igual ao LSN, que o runtime classifica como normal enquanto a tabela original usa <LSN para normal e >LSN para alto." }
        discrepancies := #[
          { claim := "A tabela original categoriza explicitamente LDH = LSN como normal."
            observed := "Runtime: ≤LSN normal. Artigo R-ISS: normal <LSN e alto >LSN; igualdade não está definida literalmente."
            sources := #["rIss2015"]
            nature := "Convenção operacional em ponto de fronteira não categorizado pela fonte primária."
            humanDecision := "Confirmar com hematologia/laboratório a convenção institucional para LDH exatamente no LSN antes de publicação clínica." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  let stages := #[Stage.i, .ii, .iii]
  let stageSchema := Schema.stringEnum (stages.map Stage.code)
  { id := calculatorId
    name := "Prognóstico no Mieloma Múltiplo (R-ISS)"
    category := "oncology-hematology"
    description := "Calcula o R-ISS clássico no mieloma múltiplo recém-diagnosticado e contextualiza R2-ISS/risco molecular atual"
    clinicalVersion := clinicalVersion
    references := #[
      "Palumbo A, et al. J Clin Oncol. 2015;33(26):2863-2869. DOI: 10.1200/JCO.2015.61.2267. Tabela 1.",
      "Greipp PR, et al. J Clin Oncol. 2005;23(15):3412-3420. DOI: 10.1200/JCO.2005.04.242.",
      "Brasil. Ministério da Saúde. PCDT do Mieloma Múltiplo. Portaria Conjunta SAES/SCTIE nº 90/2026, seção 3.4, Quadro 2.",
      "D'Agostino M, et al. J Clin Oncol. 2022;40(29):3406-3418. DOI: 10.1200/JCO.21.02614 (R2-ISS).",
      "Avet-Loiseau H, et al. J Clin Oncol. 2025;43(24):2739-2751. DOI: 10.1200/JCO-24-01893 (IMS/IMWG)."
    ]
    verification := verification
    inputSchemaJson := Schema.object #[
      ("beta2MicroglobulinMgL", beta2Range.schema),
      ("albuminGdl", albuminRange.schema),
      ("ldhStatus", .obj #[("type", .str "string"), ("oneOf", .arr (ldhChoices.map fun status =>
        .obj #[("const", .str status.code), ("title", .str status.title)]))]),
      ("hasHighRiskCytogenetics", .obj #[("type", .str "boolean"),
        ("description", .str "del(17p), t(4;14) ou t(14;16) por FISH em plasmócitos.")])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("issStage", stageSchema), ("rIssStage", stageSchema)]
      (Schema.stringEnum (stages.map (fun stage => s!"R-ISS {stage.code}")))
    evaluate := evaluateJson }

end MedCalc.Calculators.Riss
