module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Rodwell

open MedCalc.Json MedCalc.Types

def calculatorId := "rodwell-sepse-neonatal"
def clinicalVersion := "1.1.0"

inductive PmnCount where
  | normal | abnormal | noMature
  deriving DecidableEq

def PmnCount.code : PmnCount → String
  | .normal => "normal"
  | .abnormal => "abnormal"
  | .noMature => "no-mature"

def PmnCount.points : PmnCount → Nat
  | .normal => 0
  | .abnormal => 1
  | .noMature => 2

def PmnCount.label : PmnCount → String
  | .normal => "Normal para idade/peso"
  | .abnormal => "Aumentada ou diminuída para idade/peso"
  | .noMature => s!"Sem neutrófilos maduros ({PmnCount.noMature.points} pontos)"

def pmnChoices : Array PmnCount := #[.normal, .abnormal, .noMature]

structure Input where
  abnormalLeukocytes : Bool
  totalPmn : PmnCount
  elevatedImmaturePmn : Bool
  elevatedImmatureToTotal : Bool
  elevatedImmatureToMature : Bool
  lowPlatelets : Bool
  degenerativeChanges : Bool

def parseInput (input : Value) : Option Input := do
  let abnormalLeukocytes ← input.getBool? "hasAbnormalTotalLeukocyteCount"
  let pmnCode ← input.getStr? "totalNeutrophilCount"
  let totalPmn ← pmnChoices.find? (·.code == pmnCode)
  let elevatedImmaturePmn ← input.getBool? "hasElevatedImmatureNeutrophilCount"
  let elevatedImmatureToTotal ← input.getBool? "hasElevatedImmatureToTotalRatio"
  let elevatedImmatureToMature ← input.getBool? "hasImmatureToMatureRatioAtLeastPoint3"
  let lowPlatelets ← input.getBool? "hasPlateletsAtMost150000"
  let degenerativeChanges ← input.getBool? "hasDegenerativeNeutrophilChanges"
  return ⟨abnormalLeukocytes, totalPmn, elevatedImmaturePmn, elevatedImmatureToTotal,
    elevatedImmatureToMature, lowPlatelets, degenerativeChanges⟩

def Input.otherFindings (input : Input) : List (String × Bool) := [
  ("Neutrófilos imaturos elevados", input.elevatedImmaturePmn),
  ("Relação imaturos/totais (I:T) elevada", input.elevatedImmatureToTotal),
  ("Relação imaturos/maduros (I:M) ≥0,30", input.elevatedImmatureToMature),
  ("Plaquetas ≤150.000/mm³", input.lowPlatelets),
  ("Alterações degenerativas pronunciadas em neutrófilos", input.degenerativeChanges)
]

def leukocyteLabel := "Leucócitos totais anormais"
def totalPmnLabel := "Contagem total de neutrófilos (PMN)"

def score (input : Input) : Nat :=
  ((leukocyteLabel, input.abnormalLeukocytes) :: input.otherFindings).countP Prod.snd + input.totalPmn.points

inductive Band where
  | low | moderate | high
  deriving DecidableEq

def Band.reference : Band → ScoreBand
  | .low => { key := "low", label := "sepse menos provável pelo hemograma", shortLabel := some "Menos provável", min := 0, max := 2, tone := .success }
  | .moderate => { key := "moderate", label := "triagem hematológica alterada", shortLabel := some "Triagem alterada", min := 3, max := 4, tone := .warning }
  | .high => { key := "high", label := "forte alteração hematológica", shortLabel := some "Forte alteração", min := 5, max := 8, tone := .danger }

def classify (n : Nat) : Band :=
  if n ≤ Band.low.reference.max then .low
  else if n ≤ Band.moderate.reference.max then .moderate
  else .high

private def bandLabel (band : Band) : String :=
  let reference := band.reference
  let interval := if band = .high then s!"≥{reference.min}" else s!"{reference.min}–{reference.max}"
  s!"{interval} pontos: {reference.label}"

private def booleanBreakdown (label : String) (present : Bool) : BreakdownItem :=
  { label
    value := .str (if present then "Presente" else "Ausente")
    points := some (JsonNum.ofNat (if present then 1 else 0)) }

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let band := classify total
  let breakdown := #[
    booleanBreakdown leukocyteLabel input.abnormalLeukocytes,
    { label := totalPmnLabel, value := .str input.totalPmn.label
      points := some (JsonNum.ofNat input.totalPmn.points) }
  ] ++ (input.otherFindings.map fun (label, present) => booleanBreakdown label present).toArray
  let severity := match band with
    | .low => Severity.low
    | .moderate => .moderate
    | .high => .high
  { title := "Escore de Rodwell"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.reference.tone
    breakdown := some breakdown
    interpretation :=
      { severity
        summary := s!"Rodwell {total}/{Band.high.reference.max}: {bandLabel band}; não confirma nem exclui sepse."
        recommendationLevel := if band = .low then .none else .consider
        recommendations := #[
          if band = .low
            then "Se a suspeita clínica persistir, mantenha avaliação clínica seriada e siga o protocolo neonatal para hemocultura e exames complementares."
            else "Reavalie o recém-nascido, priorize hemocultura quando indicada e integre o hemograma a sinais clínicos, PCR/procalcitonina e protocolo local; não inicie, mantenha ou suspenda antibiótico apenas pelo escore."
        ]
        warnings := #[
          { level := .danger
            message := "O escore é uma triagem hematológica auxiliar, não um diagnóstico nem um gatilho terapêutico. Hemocultura, avaliação clínica e reavaliação seriada continuam essenciais." },
          { level := .caution
            message := "Contagens de leucócitos/neutrófilos e a relação I:T dependem de idade gestacional, peso ao nascer e hora de vida; use referências neonatais locais e unidades em células/mm³." },
          { level := .info
            message := "Diretrizes atuais ressaltam a baixa especificidade dos índices leucocitários isolados; um resultado baixo não exclui sepse e um alto não a confirma." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("band", .str band.reference.key)] }

theorem table_one_pmn_points :
    PmnCount.normal.points = 0 ∧ PmnCount.abnormal.points = 1 ∧ PmnCount.noMature.points = 2 := by decide

theorem no_mature_replaces_one_point_with_two (input : Input) :
    score { input with totalPmn := .noMature } = score { input with totalPmn := .abnormal } + 1 := by rfl

theorem immature_to_mature_status_independent (input : Input) :
    score { input with elevatedImmatureToMature := true } =
      score { input with elevatedImmatureToMature := false } + 1 := by
  simp [score, Input.otherFindings, List.countP_cons]
  omega

theorem score_at_most_eight (input : Input) : score input ≤ 8 := by
  have countBound :=
    List.countP_le_length (p := Prod.snd) (l := (leukocyteLabel, input.abnormalLeukocytes) :: input.otherFindings)
  have pmnBound : input.totalPmn.points ≤ 2 := by cases input.totalPmn <;> decide
  simp [Input.otherFindings] at countBound
  simp only [score, Input.otherFindings]
  omega

theorem below_derivation_split_iff_low (n : Nat) : classify n = .low ↔ n < 3 := by
  by_cases low : n ≤ 2 <;> by_cases moderate : n ≤ 4 <;>
    simp [classify, Band.reference, low, moderate] <;> omega

theorem moderate_iff_three_to_four (n : Nat) : classify n = .moderate ↔ 3 ≤ n ∧ n ≤ 4 := by
  by_cases low : n ≤ 2 <;> by_cases moderate : n ≤ 4 <;>
    simp [classify, Band.reference, low, moderate] <;> omega

theorem high_iff_at_least_five (n : Nat) : classify n = .high ↔ 5 ≤ n := by
  by_cases low : n ≤ 2 <;> by_cases moderate : n ≤ 4 <;>
    simp [classify, Band.reference, low, moderate] <;> omega

theorem missing_pmn_requires_classification (input : Value)
    (absent : input.getStr? "totalNeutrophilCount" = none) : parseInput input = none := by
  simp [parseInput, absent]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "rodwell_table_one_pmn_zero_one_two",
      "two_point_no_mature_exception_replaces_ordinary_abnormal_point",
      "immature_to_mature_finding_remains_independent",
      "score_at_most_eight",
      "primary_derivation_threshold_three",
      "moderate_three_to_four_and_high_five_or_more",
      "missing_pmn_classification_is_rejected"
    ]
    unverifiedScope := #[
      "The caller supplies fully assessed neonatal hematologic findings. The engine does not select neonatal laboratory reference intervals or infer I:M when the denominator is unavailable.",
      "The 1988 derivation selected ≥3 as the discriminating threshold. The ≥5 tier is a descriptive convention used in subsequent HSS publications and carries no autonomous diagnostic or treatment instruction.",
      "Clinical applicability, diagnostic performance and Portuguese interpretation wording are outside the formal proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe critérios hematológicos válidos do Rodwell."
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Rodwell RL, Leslie AL, Tudehope DI. J Pediatr. 1988;112(5):761–767. Table I. https://doi.org/10.1016/S0022-3476(88)80699-1"
        url := "https://doi.org/10.1016/S0022-3476(88)80699-1"
        version := "1988" },
      { id := "ref-2"
        citation := "Narasimha A, Harendra Kumar ML. Indian J Hematol Blood Transfus. 2011;27:14–17. https://pmc.ncbi.nlm.nih.gov/articles/PMC3102509/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC3102509/"
        version := "2011" },
      { id := "ref-3"
        citation := "Sociedade Brasileira de Pediatria. Sepse neonatal precoce e a abordagem do recém-nascido de risco, 2022. https://www.sbp.com.br/fileadmin/user_upload/23488c-DC_Sepse_neonatal_precoce_e_abordagem_RN_de_risco.pdf"
        url := "https://www.sbp.com.br/fileadmin/user_upload/23488c-DC_Sepse_neonatal_precoce_e_abordagem_RN_de_risco.pdf"
        version := "2022" },
      { id := "ref-4"
        citation := "Anvisa. Critérios Diagnósticos de Infecção Associada à Assistência à Saúde — Neonatologia, 2017. https://www.gov.br/anvisa/pt-br/centraisdeconteudo/publicacoes/servicosdesaude/publicacoes/caderno-3-criterios-diagnosticos-de-infeccao-associada-a-assistencia-a-saude-neonatologia.pdf"
        url := "https://www.gov.br/anvisa/pt-br/centraisdeconteudo/publicacoes/servicosdesaude/publicacoes/caderno-3-criterios-diagnosticos-de-infeccao-associada-a-assistencia-a-saude-neonatologia.pdf"
        version := "2017" },
      { id := "ref-5"
        citation := "WHO. Recommendations for management of serious bacterial infections in infants aged 0–59 days, 2024. https://www.who.int/publications/i/item/9789240102903"
        url := "https://www.who.int/publications/i/item/9789240102903"
        version := "2024" }
    ]
    claims := #[
      { id := "hematologic-score"
        kind := .formula
        statement := "O HSS neonatal soma sete achados; contagem de PMN anormal sem neutrófilos maduros recebe 2 em vez de 1, permitindo máximo 8."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, critérios hematológicos da derivação" }, { sourceId := "ref-2", locator := "p. 15, tabela 1 e Methods logo abaixo, exceção para ausência de PMN maduros" }]
        declarations := #["MedCalc.Calculators.Rodwell.PmnCount.points", "MedCalc.Calculators.Rodwell.score"]
        theorems := #["MedCalc.Calculators.Rodwell.table_one_pmn_points", "MedCalc.Calculators.Rodwell.no_mature_replaces_one_point_with_two", "MedCalc.Calculators.Rodwell.score_at_most_eight"]
        support := .sourceVerified
        notes := "Conferidos os sete critérios no estudo original e, na validação primária de 2011, o peso 2 no lugar de 1 e a amplitude 0–8. A diferença de pontuação se aplica a uma única linha." },
      { id := "laboratory-domain"
        kind := .domain
        statement := "As entradas são achados hematológicos previamente classificados considerando idade gestacional e pós-natal; o módulo não transforma hemograma bruto em normalidade neonatal."
        sources := #[{ sourceId := "ref-2", locator := "p. 15, tabela 1, contagem de leucócitos por idade pós-natal, razões I:T e I:M e plaquetas" }, { sourceId := "ref-3", locator := "Avaliação laboratorial do recém-nascido de risco, contagem total e diferencial e quadro 3" }, { sourceId := "ref-4", locator := "Capítulo de sepse neonatal, descrição do escore de Rodwell e alterações de neutrófilos/plaquetas" }]
        declarations := #["MedCalc.Calculators.Rodwell.parseInput", "MedCalc.Calculators.Rodwell.Input.otherFindings", "MedCalc.Calculators.Rodwell.leukocyteLabel", "MedCalc.Calculators.Rodwell.totalPmnLabel"]
        theorems := #["MedCalc.Calculators.Rodwell.missing_pmn_requires_classification"]
        support := .sourceVerified
        notes := "As fontes mostram que contagens e interpretação dependem do momento da coleta. A validação usa plaquetas ≤150.000/µL, enquanto o caderno Anvisa usa <150.000/mm³. O app recebe a classificação já estabelecida do hemograma." },
      { id := "screening-only"
        kind := .classification
        statement := "A separação original em ≥3 pontos apoia suspeita de infecção; as faixas descritivas não confirmam sepse nem autorizam antibiótico, e pontuação baixa não exclui doença."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, resultados do ponto de corte ≥3" }, { sourceId := "ref-2", locator := "pp. 15–16, tabelas 2 e 5, interpretação por estrato e grupos clínicos" }, { sourceId := "ref-3", locator := "Avaliação laboratorial na sepse neonatal precoce, quadro 3" }]
        declarations := #["MedCalc.Calculators.Rodwell.classify", "MedCalc.Calculators.Rodwell.calculate"]
        theorems := #["MedCalc.Calculators.Rodwell.below_derivation_split_iff_low", "MedCalc.Calculators.Rodwell.moderate_iff_three_to_four", "MedCalc.Calculators.Rodwell.high_iff_at_least_five"]
        support := .sourceVerified
        notes := "O estudo original avaliou ≥3 pontos. A validação de 2011 documenta ≤2, 3–4 e ≥5. A discriminação varia entre coortes e a hemocultura e a avaliação clínica permanecem necessárias." }
    ]
    publicDocs := #[
      { method := "HSS neonatal como avaliação adjunta de hemograma/diferencial/esfregaço já interpretados."
        population := "Avaliação de possível sepse neonatal; não pediatria geral ou adulto."
        variant := "Rodwell/HSS com exceção sem PMN maduros; não confundir≤150.000 original com<150.000 de algumas adaptações."
        calculation := "Cada achado positivo vale 1; PMN total sem maduros vale 2 em vez de 1; total 0–8. Não calcula razões a partir de contagens."
        thresholds := "I: M≥0,30 e plaquetas≤150.000/mm³ são os descritores. Faixas do runtime 0–2,3–4,≥5; corte histórico de triagem≥3."
        interpretation := "Não confirma/exclui sepse e não decide antibiótico sozinho; integrar exame clínico, culturas e evolução."
        limitations := "Normas hematológicas variam por IG/peso/horas. A validação de 2011 documenta a exceção de 2 pontos para ausência de PMN maduros. Dado ausente não vira normal."
        inputs := #[
          { label := "Leucócitos, imaturos, I: T, I: M, plaquetas, alterações degenerativas", unit := "achados Sim/Não explícitos" },
          { label := "PMN totais", unit := "normal/anormal/sem maduros" }
        ]
        sources := #[
          { id := "rodwell1988"
            reference := .publicContext "Rodwell et al. Early diagnosis of neonatal sepsis using a hematologic scoring system. J Pediatr. 1988;112:761–767." (some "https://pubmed.ncbi.nlm.nih.gov/3361389/")
            role := "definition"
            supports := #["method", "population", "thresholds", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "O artigo descreve os achados, o limiar ≥3 e a variação com a idade gestacional e pós-natal." },
          { id := "narasimha2011"
            reference := .evidence "ref-2" (some "Narasimha e Harendra Kumar. Significance of Hematological Scoring System in Early Diagnosis of Neonatal Sepsis. 2011.") none
            role := "definition"
            supports := #["inputs", "calculation", "thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabelas 1 e 2, pp. 15–16: PMN total sem maduros = 2, plaquetas ≤150.000/µL, e faixas ≤2, 3–4 e ≥5." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os sete achados conferem com o resumo original. As tabelas da validação de Narasimha confirmam a exceção de 2 pontos, o máximo de 8 e as três faixas históricas." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreBounds := Value.obj #[("type", .str "integer"),
    ("minimum", Value.ofNat 0), ("maximum", Value.ofNat Band.high.reference.max)]
  { id := calculatorId
    name := "Escore de Rodwell (sepse neonatal)"
    category := "neonatal-pediatrics"
    description := "Hematologic Scoring System de Rodwell para triagem auxiliar de sepse neonatal"
    clinicalVersion := clinicalVersion
    verification
    references := #[
      "Rodwell RL, Leslie AL, Tudehope DI. J Pediatr. 1988;112(5):761–767. Table I. https://doi.org/10.1016/S0022-3476(88)80699-1",
      "Narasimha A, Harendra Kumar ML. Indian J Hematol Blood Transfus. 2011;27:14–17. https://pmc.ncbi.nlm.nih.gov/articles/PMC3102509/",
      "Sociedade Brasileira de Pediatria. Sepse neonatal precoce e a abordagem do recém-nascido de risco, 2022. https://www.sbp.com.br/fileadmin/user_upload/23488c-DC_Sepse_neonatal_precoce_e_abordagem_RN_de_risco.pdf",
      "Anvisa. Critérios Diagnósticos de Infecção Associada à Assistência à Saúde — Neonatologia, 2017. https://www.gov.br/anvisa/pt-br/centraisdeconteudo/publicacoes/servicosdesaude/publicacoes/caderno-3-criterios-diagnosticos-de-infeccao-associada-a-assistencia-a-saude-neonatologia.pdf",
      "WHO. Recommendations for management of serious bacterial infections in infants aged 0–59 days, 2024. https://www.who.int/publications/i/item/9789240102903"
    ]
    inputSchemaJson := Schema.object #[
      ("hasAbnormalTotalLeukocyteCount", Schema.boolean),
      ("totalNeutrophilCount", .obj #[
        ("type", .str "string"),
        ("description", .str s!"Classifique pela faixa de neutrófilos por peso ao nascer e hora de vida. Sem PMN maduros, a versão original atribui {PmnCount.noMature.points} pontos (em vez de {PmnCount.abnormal.points})."),
        ("oneOf", .arr (pmnChoices.map fun option =>
          .obj #[("const", .str option.code), ("title", .str option.label)]))
      ]),
      ("hasElevatedImmatureNeutrophilCount", Schema.boolean),
      ("hasElevatedImmatureToTotalRatio", Schema.boolean),
      ("hasImmatureToMatureRatioAtLeastPoint3", Schema.boolean),
      ("hasPlateletsAtMost150000", Schema.boolean),
      ("hasDegenerativeNeutrophilChanges", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreBounds),
      ("band", Schema.stringEnum (#[Band.low, .moderate, .high].map (·.reference.key)))
    ] (valueSchema := scoreBounds)
    scoreBands := #[Band.low.reference, Band.moderate.reference, Band.high.reference]
    evaluate := evaluateJson }

end MedCalc.Calculators.Rodwell
