module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Pasi

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "gravidade-da-psoriase-pasi"
def clinicalVersion := "1.1.2"

structure RegionInput where
  erythema : Fin 5
  induration : Fin 5
  scaling : Fin 5
  area : Fin 7

structure Input where
  head : RegionInput
  upperLimbs : RegionInput
  trunk : RegionInput
  lowerLimbs : RegionInput

inductive Region where
  | head | upperLimbs | trunk | lowerLimbs

def Region.all : Array Region := #[.head, .upperLimbs, .trunk, .lowerLimbs]

def Region.key : Region → String
  | .head => "head"
  | .upperLimbs => "upperLimbs"
  | .trunk => "trunk"
  | .lowerLimbs => "lowerLimbs"

def Region.label : Region → String
  | .head => "Cabeça"
  | .upperLimbs => "Membros superiores"
  | .trunk => "Tronco"
  | .lowerLimbs => "Membros inferiores"

def Region.weightTenths : Region → Nat
  | .head => 1
  | .upperLimbs => 2
  | .trunk => 3
  | .lowerLimbs => 4

def Region.reading (region : Region) (input : Input) : RegionInput :=
  match region with
  | .head => input.head
  | .upperLimbs => input.upperLimbs
  | .trunk => input.trunk
  | .lowerLimbs => input.lowerLimbs

def Region.contribution (region : Region) (reading : RegionInput) : Nat :=
  region.weightTenths * (reading.erythema.val + reading.induration.val + reading.scaling.val) * reading.area.val

def scoreTenths (input : Input) : Nat :=
  Region.head.contribution input.head + Region.upperLimbs.contribution input.upperLimbs +
    Region.trunk.contribution input.trunk + Region.lowerLimbs.contribution input.lowerLimbs

inductive Band where
  | noneToMild | moderate | severe
  deriving DecidableEq

def Band.code : Band → String
  | .noneToMild => "none-to-mild"
  | .moderate => "moderate"
  | .severe => "severe"

def Band.label : Band → String
  | .noneToMild => "ausente a leve"
  | .moderate => "moderada"
  | .severe => "grave"

def Band.severity : Band → Severity
  | .noneToMild => .low
  | .moderate => .moderate
  | .severe => .high

def Band.tone : Band → Tone
  | .noneToMild => .success
  | .moderate => .warning
  | .severe => .danger

def classify (tenths : Nat) : Band :=
  if tenths < 50 then .noneToMild else if tenths ≤ 100 then .moderate else .severe

private def readLevel (input : Value) (key : String) (size : Nat) : Option (Fin size) := do
  let value ← input.getInt? key
  if value < 0 then none else
    if valid : value.toNat < size then some ⟨value.toNat, valid⟩ else none

private def readRegion (input : Value) (region : Region) : Option RegionInput := do
  let raw ← input.getField? region.key
  let erythema ← readLevel raw "erythema" 5
  let induration ← readLevel raw "induration" 5
  let scaling ← readLevel raw "scaling" 5
  let area ← readLevel raw "area" 7
  pure { erythema, induration, scaling, area }

def parseInput (input : Value) : Option Input := do
  let head ← readRegion input .head
  let upperLimbs ← readRegion input .upperLimbs
  let trunk ← readRegion input .trunk
  let lowerLimbs ← readRegion input .lowerLimbs
  pure { head, upperLimbs, trunk, lowerLimbs }

private def regionScore (region : Region) (input : Input) : JsonNum :=
  JsonNum.ofScaled (Int.ofNat (region.contribution (region.reading input))) 1

def calculate (input : Input) : SimpleClinicalResult :=
  let tenths := scoreTenths input
  let displayed := JsonNum.ofScaled (Int.ofNat tenths) 1
  let band := classify tenths
  { title := "PASI"
    value := .num displayed
    unit := some "pontos"
    tone := band.tone
    metrics := some (Region.all.map fun region =>
      { label := region.label, value := .num (regionScore region input), unit := some "pontos" })
    breakdown := some (Region.all.map fun region =>
      let reading := region.reading input
      { label := region.label
        value := .str s!"{reading.erythema.val}/{reading.induration.val}/{reading.scaling.val}; área {reading.area.val}"
        points := some (regionScore region input) })
    interpretation :=
      { severity := band.severity
        summary := s!"PASI {displayed.toString}: psoríase {band.label} por faixas práticas."
        recommendationLevel := .consider
        recommendations := #[
          "Use para seguimento padronizado de psoríase em placas junto com BSA, DLQI, sítios especiais e resposta ao tratamento."]
        warnings := #[
          { level := .info
            message := "PASI é uma medida descritiva de psoríase em placas; não é diagnóstico e não deve determinar sozinho elegibilidade ou escolha de tratamento. Considere BSA, DLQI, PGA, sítios especiais, sintomas e comorbidades." },
          { level := .info
            message := "Faixas descritivas exibidas (<5 ausente a leve; 5–10 moderada; >10 grave) variam entre estudos e diretrizes. O PCDT brasileiro usa PASI ≤10 versus >10 como um critério de gravidade/tratamento, junto de BSA, DLQI e sítios especiais; não trate essas faixas como equivalentes." },
          { level := .info
            message := "O PCDT brasileiro apresenta uma tabela com tronco 0,2 e membros superiores 0,3; esta implementação segue a fórmula original/EMA (tronco 0,3 e membros superiores 0,2). Não combine os dois conjuntos de pesos." }] }
    extraFields := #[("score", .num displayed), ("severityBand", .str band.code)] }

theorem ema_regional_weights :
    Region.head.weightTenths = 1 ∧ Region.upperLimbs.weightTenths = 2 ∧
    Region.trunk.weightTenths = 3 ∧ Region.lowerLimbs.weightTenths = 4 := by decide

theorem maximal_pasi_is_attained :
    let region : RegionInput := ⟨4, 4, 4, 6⟩
    scoreTenths ⟨region, region, region, region⟩ = 720 := by decide

theorem region_contribution_bound (region : Region) (reading : RegionInput) :
    region.contribution reading ≤ region.weightTenths * 72 := by
  have signs : reading.erythema.val + reading.induration.val + reading.scaling.val ≤ 12 := by
    have := reading.erythema.isLt
    have := reading.induration.isLt
    have := reading.scaling.isLt
    omega
  have area : reading.area.val ≤ 6 := by
    have := reading.area.isLt
    omega
  calc
    region.contribution reading ≤ (region.weightTenths * 12) * 6 :=
      Nat.mul_le_mul (Nat.mul_le_mul_left _ signs) area
    _ = region.weightTenths * 72 := by rw [Nat.mul_assoc]

theorem score_bound (input : Input) : scoreTenths input ≤ 720 := by
  have head := region_contribution_bound .head input.head
  have upper := region_contribution_bound .upperLimbs input.upperLimbs
  have trunk := region_contribution_bound .trunk input.trunk
  have lower := region_contribution_bound .lowerLimbs input.lowerLimbs
  simp [Region.weightTenths] at head upper trunk lower
  unfold scoreTenths
  omega

theorem descriptive_cutoffs (tenths : Nat) :
    (classify tenths = .noneToMild ↔ tenths < 50) ∧
    (classify tenths = .moderate ↔ 50 ≤ tenths ∧ tenths ≤ 100) ∧
    (classify tenths = .severe ↔ 100 < tenths) := by
  by_cases mild : tenths < 50 <;> by_cases moderate : tenths ≤ 100 <;>
    simp [classify, mild, moderate] <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["exact_ema_weights_and_attainable_maximum", "regional_contribution_bounds", "total_at_most_72", "exact_descriptive_cutoffs"]
    unverifiedScope := #[
      "EMA/original regional weights are used. The Brazilian PCDT table transposes trunk and upper limbs.",
      "Area and clinical sign scores are supplied by the caller. The descriptive bands have no proved treatment eligibility meaning."] }

private def areaLabels : Array String := #[
  "0% da região", "<10% da região", "10–29% da região", "30–49% da região",
  "50–69% da região", "70–89% da região", "90–100% da região"]

def inputSchema : Value :=
  let sign := (NumberRange.fromNats 0 4).schema true
  Schema.object (Region.all.map fun region =>
    let area := Value.obj #[
      ("type", .str "integer"),
      ("description", .str s!"Escolha a faixa percentual acometida dentro desta região corporal (peso regional do PASI: {region.weightTenths * 10}% da superfície corporal)."),
      ("oneOf", .arr (areaLabels.mapIdx fun index label =>
        Value.obj #[("const", Value.ofNat index), ("title", .str s!"{index} — {label}")]))]
    (region.key, Schema.object #[("erythema", sign), ("induration", sign), ("scaling", sign), ("area", area)]))

def evaluate (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe sinais 0-4 e área 0-6 em todas as regiões do PASI."
  | some parsed => okEnvelope calculatorId clinicalVersion verification (calculate parsed).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "original"
      citation := "https://doi.org/10.1159/000250839"
      url := "https://doi.org/10.1159/000250839"
      version := "Fredriksson e Pettersson, Dermatologica 157 (1978), pp. 238–244." },
    { id := "ema"
      citation := "https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-clinical-investigation-medicinal-products-indicated-treatment-psoriasis_en.pdf"
      url := "https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-clinical-investigation-medicinal-products-indicated-treatment-psoriasis_en.pdf"
      version := "EMEA/CHMP/EWP/2454/02, novembro de 2004, em vigor desde junho de 2005." },
    { id := "cadth"
      citation := "https://www.ncbi.nlm.nih.gov/books/NBK518586/"
      url := "https://www.ncbi.nlm.nih.gov/books/NBK518586/"
      version := "CADTH, Apremilast (Otezla), setembro de 2017, Apêndice 5." },
    { id := "pcdt"
      citation := "https://www.gov.br/saude/pt-br/assuntos/pcdt/p/psoriase"
      url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/p/psoriase"
      version := "PCDT da Psoríase, Portaria Conjunta 18/2021, anexo atualizado em junho de 2025." },
    { id := "letter"
      citation := "https://doi.org/10.1046/j.1365-2133.1998.02425.x"
      url := "https://doi.org/10.1046/j.1365-2133.1998.02425.x"
      version := "Finlay e Gibson, Br J Dermatol 139 (1998), p. 534, PMID 9767307." }
  ]
  claims := #[
    { id := "formula"
      kind := .formula
      statement := "Em cada região, some eritema, infiltração e descamação (0–4), multiplique pela extensão (0–6) e pelo peso regional. A soma varia de 0 a 72."
      sources := #[{ sourceId := "ema", locator := "Apêndice, p. 17/18, tabela de sinais e extensão e equação abaixo da tabela" }, { sourceId := "cadth", locator := "Apêndice 5, seção Psoriasis Area and Severity Index, tabela de extensão e fórmula" }]
      declarations := #["MedCalc.Calculators.Pasi.Region.weightTenths", "MedCalc.Calculators.Pasi.Region.contribution", "MedCalc.Calculators.Pasi.scoreTenths"]
      theorems := #["MedCalc.Calculators.Pasi.ema_regional_weights", "MedCalc.Calculators.Pasi.region_contribution_bound", "MedCalc.Calculators.Pasi.score_bound", "MedCalc.Calculators.Pasi.maximal_pasi_is_attained"]
      support := .sourceVerified
      notes := "Os quatro coeficientes e os limites foram confrontados diretamente com o apêndice da EMA, que reproduz o instrumento original. A EMA usa <10% para a primeira faixa acometida. O CADTH explicita zero para ausência de acometimento." },
    { id := "pesos-brasil"
      kind := .formula
      statement := "A fórmula usada atribui 0,2 a membros superiores e 0,3 ao tronco. O Quadro 2 do PCDT brasileiro imprime 0,2 para tronco e 0,3 para membros superiores."
      sources := #[{ sourceId := "ema", locator := "Apêndice, p. 17/18, equação do PASI" }, { sourceId := "pcdt", locator := "p. 6, Quadro 2, coluna PSC, linhas Tronco e Membros superiores" }, { sourceId := "letter", locator := "p. 534, parágrafos 2–3 da carta de Finlay e Gibson, sobre as pp. 239–240 da publicação de 1978" }]
      declarations := #["MedCalc.Calculators.Pasi.Region.weightTenths"]
      theorems := #["MedCalc.Calculators.Pasi.ema_regional_weights"]
      support := .sourceVerified
      notes := "A carta identifica a transposição no texto da página 239 do artigo de 1978 e confirma a equação da página 240. Os pesos da equação aparecem também no apêndice da EMA. O Quadro 2 do PCDT apresenta esses dois pesos em ordem inversa." },
    { id := "faixas"
      kind := .classification
      statement := "A classificação descritiva agrupa PASI <5, 5–10 e >10. O PCDT brasileiro usa ≤10 e >10 entre os critérios de gravidade para o seu fluxo."
      sources := #[{ sourceId := "cadth", locator := "Apêndice 5, Psoriasis Area and Severity Index, primeiro parágrafo" }, { sourceId := "pcdt", locator := "pp. 5–6, avaliação do PASI e seção 4, critérios de inclusão" }, { sourceId := "ema", locator := "seção 3.2, classificação de gravidade de psoríase em placas" }]
      declarations := #["MedCalc.Calculators.Pasi.classify", "MedCalc.Calculators.Pasi.calculate"]
      theorems := #["MedCalc.Calculators.Pasi.descriptive_cutoffs"]
      support := .sourceVerified
      notes := "O CADTH explicita moderado de 5 a 10 e grave acima de 10. O rótulo ausente a leve agrupa os valores restantes. A pontuação em décimos separa 10,0 de 10,1; a elegibilidade terapêutica exige avaliação própria." }
  ]
  publicDocs := #[
    { toolId := some "gravidade-da-psoriase-pasi"
      method := "Psoriasis Area and Severity Index (PASI) para psoríase em placas, somando gravidade e extensão em quatro regiões corporais."
      population := "Pessoas com psoríase em placas avaliadas por profissional. A ferramenta mede gravidade/extensão cutânea e não substitui diagnóstico, BSA, DLQI, PGA, sítios especiais ou critérios terapêuticos."
      variant := "Fórmula PASI original/EMA com pesos 0,1 cabeça, 0,2 membros superiores, 0,3 tronco e 0,4 membros inferiores. O produto não adota a tabela brasileira que troca os pesos de tronco e membros superiores."
      calculation := "PASI = 0,1(Eh+Ih+Dh)Ah + 0,2(Eu+Iu+Du)Au + 0,3(Et+It+Dt)At + 0,4(El+Il+Dl)Al. Máximo 72. O runtime usa cabeça 10%, membros superiores 20%, tronco 30% e membros inferiores 40%, com pontos em décimos exatos."
      thresholds := "Faixas descritivas locais: <5 ausente/leve; 5–10 moderada; >10 grave, classificadas no valor bruto. Não são um padrão universal de gravidade. O PCDT brasileiro usa PASI ≤10 versus >10 como um dos critérios de inclusão/gravidade junto com BSA, DLQI e sítios especiais."
      interpretation := "Útil para quantificar extensão/gravidade e acompanhar resposta. PASI isoladamente pode sub-representar doença em sítios especiais ou pequenas áreas de alto impacto e não deve decidir terapia sozinho."
      limitations := "Área e intensidade são estimativas clínicas com variabilidade. As faixas <5/5–10/>10 são apenas descritivas. O PCDT brasileiro vigente contém uma tabela com tronco 0,2 e membros superiores 0,3; isso conflita com a fórmula original/EMA usada pelo runtime e deve permanecer explícito."
      inputs := #[
        { label := "Cabeça, membros superiores, tronco e membros inferiores", unit := "quatro regiões" },
        { label := "Eritema, induração/infiltração e descamação por região", unit := "inteiros 0–4" },
        { label := "Área por região", unit := "0=0%; 1=<10%; 2=10–29%; 3=30–49%; 4=50–69%; 5=70–89%; 6=90–100%" }
      ]
      sources := #[
        { id := "fredriksson1978"
          reference := .evidence "original" (some "Fredriksson T, Pettersson U. Severe psoriasis—oral therapy with a new retinoid. Dermatologica. 1978;157:238–244. DOI: 10.1159/000250839.") (some "https://pubmed.ncbi.nlm.nih.gov/357213/")
          role := "definition"
          supports := #["method", "population", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-01"
          checkNote := "Artigo original identificado; resumo confirma a criação do PASI como índice de área e gravidade. A fórmula detalhada foi conferida na reprodução oficial da EMA." },
        { id := "emaPasi"
          reference := .evidence "ema" (some "European Medicines Agency. Guideline on clinical investigation of medicinal products indicated for the treatment of psoriasis. Appendix: PASI.") none
          role := "definition"
          supports := #["inputs", "calculation", "thresholds", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Apêndice, p. 17/18, conferido: sinais 0–4, área 1–6, pesos cabeça 0,1/membros superiores 0,2/tronco 0,3/membros inferiores 0,4 e fórmula completa do PASI." },
        { id := "finlay1998"
          reference := .publicContext "Finlay AY, Gibson SL. Error in the original description of the psoriasis area and severity index. Br J Dermatol. 1998;139:534." (some "https://academic.oup.com/bjd/article-abstract/139/3/534/6683627")
          role := "definition"
          supports := #["calculation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Na p. 534, os autores localizam a transposição na p. 239 da descrição de 1978 e confirmam a equação da p. 240, com 0,2 para membros superiores e 0,3 para tronco." },
        { id := "brazilPsoriasis2025"
          reference := .publicContext "Ministério da Saúde. PCDT da Psoríase. Anexo alterado em 18 de junho de 2025." (some "https://www.gov.br/saude/pt-br/assuntos/pcdt/p/psoriase/@@download/file")
          role := "context"
          supports := #["thresholds", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Quadros 1–2, pp. 5–6, conferidos: PASI 0–72 e critério ≤10/>10; a tabela oficial imprime cabeça 0,1, tronco 0,2, membros superiores 0,3, membros inferiores 0,4, divergindo da fórmula original/EMA." },
        { id := "cadthPasi"
          reference := .evidence "cadth" (some "CADTH. Validity of Outcome Measures: Psoriasis Area and Severity Index. NCBI Bookshelf.") none
          role := "context"
          supports := #["thresholds", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Resumo de medida de desfecho conferido para intervalo 0–72, limitações e faixas descritivas práticas <5, 5–10 e >10; essas faixas não são tratadas como critério terapêutico universal." }
      ]
      correspondence :=
        { status := "divergence"
          summary := "A fórmula executada corresponde à reprodução original/EMA, mas diverge materialmente da tabela do PCDT brasileiro vigente nos pesos de tronco e membros superiores. As bandas de exibição também são descritivas e não equivalem ao critério terapêutico PCDT." }
      discrepancies := #[
        { claim := "A tabela PASI do PCDT brasileiro e a fórmula original/EMA usam os mesmos pesos regionais."
          observed := "Runtime/EMA: cabeça 0,1; membros superiores 0,2; tronco 0,3; membros inferiores 0,4. PCDT Brasil: cabeça 0,1; tronco 0,2; membros superiores 0,3; membros inferiores 0,4."
          sources := #["emaPasi", "brazilPsoriasis2025"]
          nature := "Transposição material dos coeficientes 0,2 e 0,3 entre tronco e membros superiores na fonte brasileira."
          humanDecision := "O cálculo usa a equação confirmada pela carta de Finlay e Gibson e pela EMA. A comparação com o Quadro 2 do PCDT identifica onde os resultados divergem." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Gravidade da Psoríase (PASI)"
    category := "rheumatology-dermatology"
    description := "PASI calculado com os pesos da fórmula original/EMA em quatro regiões corporais."
    clinicalVersion
    verification
    references := #[
      "https://doi.org/10.1159/000250839",
      "https://www.ema.europa.eu/en/documents/scientific-guideline/guideline-clinical-investigation-medicinal-products-indicated-treatment-psoriasis_en.pdf",
      "https://www.ncbi.nlm.nih.gov/books/NBK518586/",
      "https://www.gov.br/saude/pt-br/assuntos/pcdt/p/psoriase",
      "https://doi.org/10.1046/j.1365-2133.1998.02425.x"
    ]
    inputSchemaJson := inputSchema
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 72).schema),
      ("severityBand", Schema.stringEnum #[Band.noneToMild.code, Band.moderate.code, Band.severe.code])]
    evaluate }

end MedCalc.Calculators.Pasi
