module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.SoreThroat

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "sore-throat"
def clinicalVersion := "2.0.0"

inductive Mode where
  | centor | mcisaac | feverpain
  deriving DecidableEq

def Mode.code : Mode → String
  | .centor => "centor"
  | .mcisaac => "mcisaac"
  | .feverpain => "feverpain"

def Mode.title : Mode → String
  | .centor => "Centor"
  | .mcisaac => "McIsaac"
  | .feverpain => "FeverPAIN"

def Mode.all : Array Mode := #[.centor, .mcisaac, .feverpain]

def ageRange := NumberRange.fromNats 3 130
def centorKeys := #["historyOfTemperatureGt38", "tonsillarExudate",
  "tenderAnteriorCervicalNodes", "coughAbsent"]
def mcisaacKeys := #["reportedOrMeasuredTemperatureGt38", "tonsillarExudateOrSwelling",
  "tenderAnteriorCervicalNodes", "coughAbsent"]
def feverpainKeys := #["feverLast24Hours", "purulence", "attendsRapidlyWithin3Days",
  "severelyInflamedTonsils", "noCoughOrCoryza"]

def Mode.criteria : Mode → Array String
  | .centor => centorKeys
  | .mcisaac => mcisaacKeys
  | .feverpain => feverpainKeys

structure Input where
  mode : Mode
  age : Nat
  criteria : List Bool

def parseInput (input : Value) : Option Input := do
  let modeName ← input.getStr? "mode"
  let mode ← Mode.all.find? (fun mode => mode.code == modeName)
  let age ← (← ageRange.read input "ageYears").toInt?
  let criteria ← mode.criteria.mapM (input.getBool? ·)
  pure {mode, age := age.toNat, criteria := criteria.toList}

def ageAdjustment (age : Nat) : Int :=
  if age ≤ 14 then 1 else if age ≥ 45 then -1 else 0

def score (input : Input) : Int :=
  let base := Int.ofNat (input.criteria.count true)
  if input.mode = .mcisaac then base + ageAdjustment input.age else base

inductive Band where
  | low | intermediate | high
  deriving DecidableEq

def Band.code : Band → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def classify (mode : Mode) (total : Int) : Band :=
  if mode = .centor then
    if total ≤ 2 then .low else .high
  else
    if total ≤ 1 then .low else if total ≥ 4 then .high else .intermediate

def advice (mode : Mode) (band : Band) : String :=
  match mode, band with
  | .mcisaac, .low => "Baixa probabilidade após ajuste por idade; evite antibiótico de rotina."
  | .mcisaac, .intermediate => "Considere teste para estreptococo antes de antibiótico."
  | .mcisaac, .high => "Alta probabilidade após ajuste por idade; teste/tratamento conforme protocolo local."
  | _, .low => "NICE NG84: não oferecer antibiótico de rotina; orientar cuidados sintomáticos e reavaliação se houver piora."
  | .feverpain, .intermediate => "NICE NG84: considerar cuidados sem antibiótico ou prescrição diferida, conforme avaliação clínica."
  | .centor, .intermediate => ""
  | _, .high => "NICE NG84: considerar prescrição imediata ou diferida após avaliação clínica e conforme o protocolo local."

def recommendationLevel (age : Nat) (band : Band) : RecommendationLevel :=
  if age < 5 then .notApplicable else if band = .low then .none else .consider

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let shown := JsonNum.ofInt total
  let band := classify input.mode total
  let needsFeverPath := input.age < 5
  let caution := needsFeverPath || band != .low
  let adjustment := JsonNum.ofInt (ageAdjustment input.age)
  { title := input.mode.title
    value := .num shown
    unit := some "pontos"
    tone := if caution then .warning else .success
    metrics := if input.mode = .mcisaac then
      some #[{label := "Ajuste por idade", value := .num adjustment, unit := some "pontos"}]
      else none
    interpretation :=
      { severity := if caution then .moderate else .low
        summary := s!"{input.mode.title}: {total} pontos."
        recommendationLevel := recommendationLevel input.age band
        recommendations := #[if needsFeverPath then
          "Em menores de 5 anos com febre, não aplique a recomendação de stewardship deste cartão; use a avaliação pediátrica de febre e o protocolo local."
          else advice input.mode band]
        warnings := #[
          { level := .caution
            message := "Não use estes escores se houver sinais de via aérea ameaçada, abscesso peritonsilar, imunossupressão importante, febre reumática prévia ou toxicidade sistêmica." },
          { level := .info
            message := if input.mode = .mcisaac then
              "McIsaac estima probabilidade de estreptococo; não equivale ao caminho de prescrição NICE de Centor ou FeverPAIN."
              else "Aplique o instrumento selecionado pelo caminho NICE NG84, sem combinar seu resultado com outros escores." },
          { level := .info
            message := "A orientação NICE é internacional; confirme diagnóstico e conduta no protocolo brasileiro/local aplicável." }] }
    extraFields := #[("mode", .str input.mode.code), ("score", .num shown), ("band", .str band.code)] ++
      (if input.mode = .mcisaac then #[("ageAdjustment", .num adjustment)] else #[]) }

theorem criteria_sizes :
    (Mode.criteria .centor).size = 4 ∧
    (Mode.criteria .mcisaac).size = 4 ∧
    (Mode.criteria .feverpain).size = 5 := ⟨rfl, rfl, rfl⟩

theorem score_is_unit_sum (mode : Mode) (age : Nat) (criteria : List Bool) :
    score ⟨mode, age, criteria⟩ =
      Int.ofNat (criteria.map (fun answer => if answer then 1 else 0)).sum +
        (if mode = .mcisaac then ageAdjustment age else 0) := by
  have count_eq (answers : List Bool) :
      answers.count true = (answers.map (fun answer => if answer then 1 else 0)).sum := by
    induction answers with
    | nil => rfl
    | cons answer rest ih =>
      cases answer <;> simp [ih, Nat.add_comm]
  simp only [score, count_eq]
  split <;> simp_all

theorem score_toggle_item (mode : Mode) (age : Nat) (before after : List Bool) :
    score ⟨mode, age, before ++ true :: after⟩ =
      score ⟨mode, age, before ++ false :: after⟩ + 1 := by
  simp [score, List.count_append]
  split <;> omega

theorem mcisaac_age_cutoffs (age : Nat) :
    (ageAdjustment age = 1 ↔ age ≤ 14) ∧
    (ageAdjustment age = 0 ↔ 15 ≤ age ∧ age ≤ 44) ∧
    (ageAdjustment age = -1 ↔ 45 ≤ age) := by
  by_cases child : age ≤ 14 <;> by_cases older : age ≥ 45 <;>
    simp [ageAdjustment, child, older] <;> omega

theorem centor_nice_band (total : Int) : classify .centor total = .high ↔ 3 ≤ total := by
  by_cases low : total ≤ 2 <;> simp [classify, low] <;> omega

theorem feverpain_nice_bands (total : Int) :
    (classify .feverpain total = .low ↔ total ≤ 1) ∧
    (classify .feverpain total = .intermediate ↔ 2 ≤ total ∧ total ≤ 3) ∧
    (classify .feverpain total = .high ↔ 4 ≤ total) := by
  by_cases low : total ≤ 1 <;> by_cases high : total ≥ 4 <;>
    simp [classify, low, high] <;> omega

theorem mcisaac_bands (total : Int) :
    (classify .mcisaac total = .low ↔ total ≤ 1) ∧
    (classify .mcisaac total = .intermediate ↔ 2 ≤ total ∧ total ≤ 3) ∧
    (classify .mcisaac total = .high ↔ 4 ≤ total) := by
  by_cases low : total ≤ 1 <;> by_cases high : total ≥ 4 <;>
    simp [classify, low, high] <;> omega

theorem no_recommendation_below_five (age : Nat) (band : Band) (child : age < 5) :
    recommendationLevel age band = .notApplicable := by simp [recommendationLevel, child]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["criteria_sizes", "score_is_unit_sum", "score_toggle_item", "mcisaac_age_adjustment", "mcisaac_risk_bands", "nice_ng84_centor_feverpain_bands", "no_stewardship_under_five"]
    unverifiedScope := #[
      "Centor was derived in adults. The application retains its declared shared input domain and defers stewardship decisions under age 5.",
      "Clinical examination, red flags, detection of GAS and prescribing are outside the proofs. McIsaac does not use the NICE prescription pathway."] }

def inputSchema : Value :=
  Value.obj #[("oneOf", .arr (Mode.all.map fun mode => Schema.object
    (#[("mode", Value.obj #[("const", .str mode.code)]), ("ageYears", ageRange.schema true)] ++
      mode.criteria.map fun key => (key, Schema.boolean))))]

def evaluate (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade a partir de 3 anos e todos os critérios do instrumento selecionado."
  | some parsed => okEnvelope calculatorId clinicalVersion verification (calculate parsed).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Centor RM, et al. The diagnosis of strep throat in adults in the emergency room. 1981. PMID: 6763125."
        url := "https://pubmed.ncbi.nlm.nih.gov/6763125/"
        version := "1981; Med Decis Making 1(3):239–246; PMID 6763125" },
      { id := "ref-2"
        citation := "McIsaac WJ, et al. A clinical score to reduce unnecessary antibiotic use in patients with sore throat. 1998. PMID: 9475915."
        url := "https://pubmed.ncbi.nlm.nih.gov/9475915/"
        version := "1998; CMAJ 158(1):75–83; PMID 9475915" },
      { id := "ref-3"
        citation := "Little P, et al. Clinical score and rapid antigen detection test to guide antibiotic use for sore throats: PRISM trial. BMJ. 2013;347:f5806."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC3805475/"
        version := "2013; BMJ 347:f5806; PMC3805475" },
      { id := "ref-4"
        citation := "NICE NG84. Sore throat (acute): antimicrobial prescribing. Recommendations."
        url := "https://www.nice.org.uk/guidance/ng84/chapter/Recommendations"
        version := "2018; PDF p. 27 e recomendações 1.1.2–1.1.13 consultados em 2026-11-21" },
      { id := "nice-summary"
        citation := "NICE NG84. Sore throat (acute): antimicrobial prescribing. Visual summary."
        url := "https://www.nice.org.uk/guidance/ng84/resources/sore-throat-acute-in-adults-antimicrobial-prescribing-visual-summary-pdf-11315864557"
        version := "Updated February 2023" },
      { id := "ref-5"
        citation := "Fine AM, et al. Large-scale validation of the Centor and McIsaac scores to predict group A streptococcal pharyngitis. Arch Intern Med. 2012;172(11):847-852. PMC3627733."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC3627733/"
        version := "2012; PMC3627733" },
      { id := "idsa-2025"
        citation := "IDSA. Group A Streptococcal Pharyngitis: Risk Assessment Using Clinical Scoring Systems. 2025."
        url := "https://www.idsociety.org/practice-guideline/streptococcal-pharyngitis2/"
        version := "2025; tabela 2 da versão online" }
    ]
    claims := #[
      { id := "centor-feverpain"
        kind := .formula
        statement := "Centor NICE e McIsaac somam quatro achados e FeverPAIN soma cinco, com um ponto por item. Centor NICE exige exsudato tonsilar e história de temperatura acima de 38 °C. McIsaac aceita edema ou exsudato e história de temperatura acima de 38 °C ou medição acima desse limiar."
        sources := #[
          { sourceId := "ref-1", locator := "Texto integral (PMID 6763125), tabela 3: quatro variáveis de Centor em adultos no PS (exsudato tonsilar, linfonodos cervicais anteriores dolorosos/aumentados, ausência de tosse, história de febre)" },
          { sourceId := "ref-3", locator := "Methods (PMC3805475), Score 2 (FeverPAIN) em ≥3 anos: febre nas últimas 24 h, purulência, consulta ≤3 dias, tonsilas inflamadas, ausência de tosse/coriza" },
          { sourceId := "ref-4", locator := "PDF NG84, Terms used in the guideline, p. 27: blocos FeverPAIN criteria e Centor criteria" },
          { sourceId := "nice-summary", locator := "Página 1, blocos FeverPAIN score e Centor score" },
          { sourceId := "ref-2", locator := "Derivation of the score e figura Step 1, pp. 77–79: história ou medição acima de 38 °C e edema ou exsudato" },
          { sourceId := "idsa-2025", locator := "Tabela 2 da versão online: variante diagnóstica com edema ou exsudato para ambos os instrumentos" }
        ]
        declarations := #["MedCalc.Calculators.SoreThroat.centorKeys", "MedCalc.Calculators.SoreThroat.mcisaacKeys", "MedCalc.Calculators.SoreThroat.feverpainKeys", "MedCalc.Calculators.SoreThroat.Mode.criteria", "MedCalc.Calculators.SoreThroat.score"]
        theorems := #["MedCalc.Calculators.SoreThroat.criteria_sizes", "MedCalc.Calculators.SoreThroat.score_is_unit_sum", "MedCalc.Calculators.SoreThroat.score_toggle_item", "MedCalc.Calculators.SoreThroat.mcisaac_age_cutoffs"]
        support := .sourceVerified
        notes := "Centor 1981 (tabela 3) registra história de febre; NG84 especifica história acima de 38 °C e exsudato. A tabela 2 da diretriz IDSA 2025 admite edema no Centor para estratificação diagnóstica. O caminho de prescrição usa a definição NG84. McIsaac segue a derivação e a figura de 1998. Fine 2012 (Statistical Analysis) aplicou ajuste etário sobre uma base com exsudato e história de febre." },
      { id := "mcisaac-age"
        kind := .formula
        statement := "McIsaac acrescenta +1 aos 3–14 anos, zero aos 15–44 e −1 a partir de 45 anos à soma dos quatro critérios próprios."
        sources := #[
          { sourceId := "ref-2", locator := "Texto integral de McIsaac 1998, derivação do escore, pp. 77–79" },
          { sourceId := "ref-5", locator := "Statistical Analysis (ajuste e normalização dos extremos) e Table 4 (faixas etárias), PMC3627733" }
        ]
        declarations := #["MedCalc.Calculators.SoreThroat.ageAdjustment", "MedCalc.Calculators.SoreThroat.score", "MedCalc.Calculators.SoreThroat.classify"]
        theorems := #["MedCalc.Calculators.SoreThroat.mcisaac_age_cutoffs", "MedCalc.Calculators.SoreThroat.mcisaac_bands"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 no texto integral aberto de Fine et al. 2012 (PMC3627733, Tables 1 e 4) e na derivação de McIsaac 1998 (PMID 9475915); a soma aritmética bruta varia de −1 a 5, enquanto os estratos publicados frequentemente agrupam ≤0 em 0 e ≥4 em 4." },
      { id := "nice-pathways"
        kind := .recommendation
        statement := "NICE separa FeverPAIN 0–1/Centor 0–2, FeverPAIN 2–3 e FeverPAIN 4–5/Centor 3–4; os caminhos consideram ausência, prescrição diferida ou imediata após avaliação clínica."
        sources := #[
          { sourceId := "nice-summary", locator := "Página 1, caminhos de prescrição segundo FeverPAIN/Centor" },
          { sourceId := "ref-4", locator := "Recomendações 1.1.6, 1.1.8, 1.1.10, 1.1.12 e 1.1.13" },
          { sourceId := "ref-3", locator := "Methods (PMC3805475), Allocated groups (Clinical score): faixas FeverPAIN 0/1, 2–3 e ≥4" }
        ]
        declarations := #["MedCalc.Calculators.SoreThroat.classify", "MedCalc.Calculators.SoreThroat.advice", "MedCalc.Calculators.SoreThroat.recommendationLevel"]
        theorems := #["MedCalc.Calculators.SoreThroat.centor_nice_band", "MedCalc.Calculators.SoreThroat.feverpain_nice_bands"]
        support := .sourceVerified
        notes := "Cortes e opções de conduta conferidos em 2026-11-21 no texto integral NICE NG84, no resumo visual oficial e no ensaio PRISM (PMC3805475). São recomendações da NICE, não uma aprovação nacional brasileira nem uma prescrição por escore isolado." },
      { id := "under-five"
        kind := .domain
        statement := "Crianças menores de 5 anos com febre devem seguir a avaliação pediátrica de febre; o caminho de antibioticoterapia desta interface fica não aplicável."
        sources := #[{ sourceId := "ref-4", locator := "Recomendação 1.1.2" }]
        declarations := #["MedCalc.Calculators.SoreThroat.parseInput", "MedCalc.Calculators.SoreThroat.recommendationLevel", "MedCalc.Calculators.SoreThroat.calculate"]
        theorems := #["MedCalc.Calculators.SoreThroat.no_recommendation_below_five"]
        support := .sourceVerified
        notes := "A recomendação 1.1.2 foi lida em 2026-11-21. A opção de continuar mostrando somente somas descritivas entre 3 e 4 anos é uma decisão do produto." }
    ]
    publicDocs := #[
      { toolId := some "centor"
        claimIds := #["centor-feverpain", "nice-pathways", "under-five"]
        method := "Centor conforme NICE NG84 para dor de garganta aguda."
        population := "Dor de garganta aguda; schema≥3 anos e recomendação de stewardship não aplicável antes de 5 anos."
        variant := "O caminho de prescrição usa os critérios NG84. A variante diagnóstica IDSA 2025 também aceita edema no item tonsilar."
        calculation := "Um ponto por cada um dos quatro achados;0–4."
        thresholds := "0–2 baixo;3–4 alto no caminho NICE."
        interpretation := "Interpretação apenas do modo selecionado; decisões diagnósticas/antibiótico seguem avaliação e protocolo local."
        limitations := "Via aérea ameaçada, abscesso, toxicidade, imunossupressão importante ou febre reumática prévia exigem via própria. Não combina os escores."
        inputs := #[
          { label := "Idade", unit := "anos≥3" },
          { label := "História de temperatura > 38 °C, exsudato tonsilar, linfonodos cervicais anteriores dolorosos e ausência de tosse", unit := "quatro respostas explícitas" }
        ]
        sources := #[
          { id := "centor1981"
            reference := .evidence "ref-1" (some "Centor RM, et al. The diagnosis of strep throat in adults in the emergency room. Med Decis Making. 1981;1(3):239–246. PMID: 6763125.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 3 do artigo original conferida: adultos no PS e quatro variáveis (exsudato tonsilar, linfonodos cervicais anteriores aumentados/dolorosos, ausência de tosse e história de febre)." },
          { id := "nice-ng84"
            reference := .evidence "ref-4" (some "NICE. Sore throat (acute): antimicrobial prescribing. NG84 (2018; visual summary 2023).") none
            role := "definition"
            supports := #["method", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendações 1.1.2–1.1.13, PDF completo (p. 27, Terms used in the guideline) e resumo visual conferidos para Centor 0–2 vs 3–4 e ressalva <5 anos; não é norma brasileira." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Critérios e faixas conferidos em Centor 1981 e NICE NG84; não se presume equivalência a protocolo brasileiro ou confirmação etiológica." } },
      { toolId := some "mcisaac"
        claimIds := #["centor-feverpain", "mcisaac-age", "under-five"]
        method := "Centor modificado com ajuste etário McIsaac."
        population := "Dor de garganta aguda; schema≥3 anos e recomendação de stewardship não aplicável antes de 5 anos."
        variant := "Modo independente; troca não transporta respostas dos outros instrumentos."
        calculation := "Um ponto por achado. Some 1 dos 3 aos 14 anos, 0 dos 15 aos 44 e −1 a partir dos 45. Total de −1 a 5."
        thresholds := "Runtime:≤1 baixo;2–3 intermediário;≥4 alto. Não aplicar esses limites ao Centor/FeverPAIN."
        interpretation := "Interpretação apenas do modo selecionado; decisões diagnósticas/antibiótico seguem avaliação e protocolo local."
        limitations := "Via aérea ameaçada, abscesso, toxicidade, imunossupressão importante ou febre reumática prévia exigem via própria. Não combina os escores."
        inputs := #[
          { label := "Idade", unit := "anos≥3" },
          { label := "Temperatura > 38 °C relatada ou medida, edema ou exsudato tonsilar, linfonodos cervicais anteriores dolorosos e ausência de tosse", unit := "quatro respostas explícitas" }
        ]
        sources := #[
          { id := "mcisaac1998"
            reference := .evidence "ref-2" (some "McIsaac WJ, et al. A clinical score to reduce unnecessary antibiotic use in patients with sore throat. CMAJ. 1998;158(1):75–83. PMID: 9475915.") none
            role := "definition"
            supports := #["method", "population", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Artigo de 1998, pp. 77–79: 521 pacientes de 3 a 76 anos em atenção primária. A derivação usa história ou medição acima de 38 °C. A figura inclui edema ou exsudato." },
          { id := "fine2012"
            reference := .evidence "ref-5" (some "Fine AM, et al. Large-scale validation of the Centor and McIsaac scores to predict group A streptococcal pharyngitis. Arch Intern Med. 2012;172(11):847–852. PMC3627733.") none
            role := "context"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral (PMC3627733, Tables 1 e 4) conferido: +1 para <15 anos (3–14), 0 para 15–44 e −1 para ≥45 anos. A soma aritmética varia de −1 a 5. As publicações agrupam estratos extremos em 0 e 4." }
        ]
        correspondence :=
          { status := "partial"
            summary := "McIsaac 1998 fundamenta os critérios de temperatura e de tonsilas. Fine 2012 registra o ajuste etário e aplica uma base com exsudato e história de febre. A conduta segue o protocolo local." } },
      { toolId := some "feverpain"
        claimIds := #["centor-feverpain", "nice-pathways", "under-five"]
        method := "FeverPAIN por cinco achados de faringite."
        population := "Dor de garganta aguda; schema≥3 anos e recomendação de stewardship não aplicável antes de 5 anos."
        variant := "Modo independente; troca não transporta respostas dos outros instrumentos."
        calculation := "Um ponto por febre 24 h, pus, consulta≤3 dias, tonsila muito inflamada, ausência de tosse/coriza;0–5."
        thresholds := "0–1 baixo;2–3 intermediário;4–5 alto no caminho NICE."
        interpretation := "Interpretação apenas do modo selecionado; decisões diagnósticas/antibiótico seguem avaliação e protocolo local."
        limitations := "Via aérea ameaçada, abscesso, toxicidade, imunossupressão importante ou febre reumática prévia exigem via própria. Não combina os escores."
        inputs := #[
          { label := "Idade", unit := "anos≥3" },
          { label := "Cinco achados FeverPAIN", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "prism2013"
            reference := .evidence "ref-3" (some "Little P, et al. Clinical score and rapid antigen detection test to guide antibiotic use for sore throats: PRISM trial. BMJ. 2013;347:f5806. PMC3805475.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral (PMC3805475, Methods) conferido: pacientes ≥3 anos, cinco critérios FeverPAIN e estratificação 0/1, 2–3 e ≥4." },
          { id := "nice-ng84"
            reference := .evidence "ref-4" (some "NICE. Sore throat (acute): antimicrobial prescribing. NG84 (2018; visual summary 2023).") none
            role := "definition"
            supports := #["method", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendações 1.1.2–1.1.13, PDF completo (p. 27) e resumo visual conferidos para FeverPAIN 0–1, 2–3 e 4–5 e ressalva <5 anos; não é norma brasileira." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Critérios e faixas conferidos no ensaio PRISM (PMC3805475) e na NICE NG84; não se presume equivalência a protocolo brasileiro ou confirmação etiológica." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Dor de garganta"
    category := "emergency-trauma"
    description := "Centor, McIsaac e FeverPAIN com caminhos de interpretação separados."
    clinicalVersion
    verification
    references := #[
      "Centor RM, et al. The diagnosis of strep throat in adults in the emergency room. 1981. PMID: 6763125.",
      "McIsaac WJ, et al. A clinical score to reduce unnecessary antibiotic use in patients with sore throat. 1998. PMID: 9475915.",
      "Little P, et al. Clinical score and rapid antigen detection test to guide antibiotic use for sore throats: PRISM trial. BMJ. 2013;347:f5806.",
      "NICE NG84. Sore throat (acute): antimicrobial prescribing. Recommendations.",
      "NICE NG84. Sore throat (acute): antimicrobial prescribing. Visual summary.",
      "Fine AM, et al. Large-scale validation of the Centor and McIsaac scores to predict group A streptococcal pharyngitis. Arch Intern Med. 2012;172(11):847-852. PMC3627733.",
      "IDSA. Group A Streptococcal Pharyngitis: Risk Assessment Using Clinical Scoring Systems. 2025."
    ]
    inputSchemaJson := inputSchema
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("mode", Schema.stringEnum (Mode.all.map Mode.code)),
      ("score", Schema.integer), ("band", Schema.stringEnum #["low", "intermediate", "high"])]
      Schema.integer #[("ageAdjustment", Schema.integer)]
    evaluate }

end MedCalc.Calculators.SoreThroat
