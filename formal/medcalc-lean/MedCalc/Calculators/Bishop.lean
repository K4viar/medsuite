module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Bishop

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "bishop-score"
def clinicalVersion := "1.2.0"

inductive Consistency where
  | firm | medium | soft

def Consistency.option : Consistency → String
  | .firm => "firm"
  | .medium => "medium"
  | .soft => "soft"

def Consistency.points : Consistency → Nat
  | .firm => 0
  | .medium => 1
  | .soft => 2

inductive Position where
  | posterior | midposition | anterior

def Position.option : Position → String
  | .posterior => "posterior"
  | .midposition => "midposition"
  | .anterior => "anterior"

def Position.points : Position → Nat
  | .posterior => 0
  | .midposition => 1
  | .anterior => 2

structure Input where
  dilationCm : JsonNum
  effacementPercent : JsonNum
  station : Int
  consistency : Consistency
  position : Position

private def dilationRange := NumberRange.fromNats 0 10
private def effacementRange := NumberRange.fromNats 0 100
private def stationRange : NumberRange := ⟨JsonNum.ofInt (-3), JsonNum.ofInt 2⟩
def consistencies : Array Consistency := #[.firm, .medium, .soft]
def positions : Array Position := #[.posterior, .midposition, .anterior]

def parseInput (json : Value) : Option Input := do
  let dilationCm ← dilationRange.read json "dilationCm"
  let effacementPercent ← effacementRange.read json "effacementPercent"
  let station ← (stationRange.read json "station").bind JsonNum.toInt?
  let consistencyName ← json.getStr? "consistency"
  let consistency ← consistencies.find? (fun option => option.option == consistencyName)
  let positionName ← json.getStr? "position"
  let position ← positions.find? (fun option => option.option == positionName)
  return ⟨dilationCm, effacementPercent, station, consistency, position⟩

def tier (measure : ExactRat) (first second third : Nat) : Nat :=
  if measure.ge (ExactRat.ofNat third) then 3
  else if measure.ge (ExactRat.ofNat second) then 2
  else if measure.ge (ExactRat.ofNat first) then 1 else 0

def dilationPoints (value : JsonNum) : Nat := tier (ExactRat.ofJsonNum value) 1 3 5
def effacementPoints (value : JsonNum) : Nat := tier (ExactRat.ofJsonNum value) 40 60 80

def stationPoints (station : Int) : Nat :=
  if station ≥ 1 then 3 else if station ≥ -1 then 2 else if station == -2 then 1 else 0

structure Scores where
  dilation : Nat
  effacement : Nat
  station : Nat
  consistency : Nat
  position : Nat

def points (input : Input) : Scores :=
  ⟨dilationPoints input.dilationCm, effacementPoints input.effacementPercent,
    stationPoints input.station, input.consistency.points, input.position.points⟩

def Scores.total (s : Scores) : Nat := s.dilation + s.effacement + s.station + s.consistency + s.position

def Scores.toJson (s : Scores) : Value :=
  .obj #[
    ("dilation", Value.ofNat s.dilation), ("effacement", Value.ofNat s.effacement),
    ("station", Value.ofNat s.station), ("consistency", Value.ofNat s.consistency),
    ("position", Value.ofNat s.position)
  ]

def unfavorableBand : ScoreBand := ⟨"unfavorable", "Desfavorável", 0, 6, .danger, some "Desfav."⟩
def intermediateBand : ScoreBand := ⟨"intermediate", "Intermediário", 7, 7, .warning, some "Interm."⟩
def favorableBand : ScoreBand := ⟨"favorable", "Favorável", 8, 13, .success, none⟩

def interpret (total : Nat) : ClinicalInterpretation :=
  let (severity, summary, level, recommendation) :=
    if total ≤ unfavorableBand.max then
      (.moderate, s!"≤{unfavorableBand.max}: colo desfavorável", .consider,
        "Colo desfavorável; considerar maturação cervical conforme protocolo local e contexto materno-fetal.")
    else if total ≤ intermediateBand.max then
      (.low, s!"{intermediateBand.min}: acima do corte de 6 para a escolha do método", .consider,
        "O escore 7 está acima do corte de 6 usado pelo NICE para escolher o método. Integre o exame à indicação obstétrica e ao protocolo do serviço.")
    else
      (.none, s!"≥{favorableBand.min}: colo favorável", .none,
        "Colo favorável; há maior probabilidade de indução bem-sucedida, sem substituir o protocolo institucional.")
  { severity := severity
    summary := summary
    recommendationLevel := level
    recommendations := #[recommendation]
    warnings := #[
      { level := .info
        message := "O Bishop Score apoia a avaliação cervical pré-indução, mas deve ser integrado à indicação obstétrica, paridade, vitalidade fetal e protocolo institucional." }
    ] }

def calculate (input : Input) : Value :=
  let score := points input
  .obj #[
    ("totalScore", Value.ofNat score.total), ("components", score.toJson),
    ("interpretation", (interpret score.total).toJson)
  ]

theorem table_dilation :
    List.map (dilationPoints ∘ JsonNum.ofNat) [0, 1, 2, 3, 4, 5, 8] = [0, 1, 1, 2, 2, 3, 3] := by decide

theorem table_effacement :
    List.map (effacementPoints ∘ JsonNum.ofNat) [0, 30, 40, 50, 60, 70, 80, 100] = [0, 0, 1, 1, 2, 2, 3, 3] := by decide

theorem dilation_intervals (value : JsonNum) :
    let x := ExactRat.ofJsonNum value
    let den : Int := x.den
    (dilationPoints value = 0 ↔ x.num < den) ∧
    (dilationPoints value = 1 ↔ den ≤ x.num ∧ x.num < 3 * den) ∧
    (dilationPoints value = 2 ↔ 3 * den ≤ x.num ∧ x.num < 5 * den) ∧
    (dilationPoints value = 3 ↔ 5 * den ≤ x.num) := by
  have hd := (ExactRat.ofJsonNum value).denPos
  by_cases top : 5 * ((ExactRat.ofJsonNum value).den : Int) ≤ (ExactRat.ofJsonNum value).num <;>
    by_cases middle : 3 * ((ExactRat.ofJsonNum value).den : Int) ≤ (ExactRat.ofJsonNum value).num <;>
    by_cases low : ((ExactRat.ofJsonNum value).den : Int) ≤ (ExactRat.ofJsonNum value).num <;>
    simp [dilationPoints, tier, ExactRat.ge, ExactRat.le, ExactRat.ofNat, top, middle, low] <;> omega

theorem effacement_intervals (value : JsonNum) :
    let x := ExactRat.ofJsonNum value
    let den : Int := x.den
    (effacementPoints value = 0 ↔ x.num < 40 * den) ∧
    (effacementPoints value = 1 ↔ 40 * den ≤ x.num ∧ x.num < 60 * den) ∧
    (effacementPoints value = 2 ↔ 60 * den ≤ x.num ∧ x.num < 80 * den) ∧
    (effacementPoints value = 3 ↔ 80 * den ≤ x.num) := by
  have hd := (ExactRat.ofJsonNum value).denPos
  by_cases top : 80 * ((ExactRat.ofJsonNum value).den : Int) ≤ (ExactRat.ofJsonNum value).num <;>
    by_cases middle : 60 * ((ExactRat.ofJsonNum value).den : Int) ≤ (ExactRat.ofJsonNum value).num <;>
    by_cases low : 40 * ((ExactRat.ofJsonNum value).den : Int) ≤ (ExactRat.ofJsonNum value).num <;>
    simp [effacementPoints, tier, ExactRat.ge, ExactRat.le, ExactRat.ofNat, top, middle, low] <;> omega

theorem table_station :
    List.map stationPoints [-3, -2, -1, 0, 1, 2] = [0, 1, 2, 2, 3, 3] := by decide

theorem table_consistency_and_position :
    consistencies.toList.map Consistency.points = [0, 1, 2] ∧
    positions.toList.map Position.points = [0, 1, 2] := by decide

private theorem tier_at_most_three (m : ExactRat) (a b c : Nat) : tier m a b c ≤ 3 := by
  unfold tier
  split
  · decide
  · split
    · decide
    · split <;> decide

theorem total_at_most_thirteen (input : Input) : (points input).total ≤ 13 := by
  have d : dilationPoints input.dilationCm ≤ 3 := tier_at_most_three _ _ _ _
  have e : effacementPoints input.effacementPercent ≤ 3 := tier_at_most_three _ _ _ _
  have s : stationPoints input.station ≤ 3 := by
    unfold stationPoints
    split
    · decide
    · split
      · decide
      · split <;> decide
  have c : input.consistency.points ≤ 2 := by cases input.consistency <;> decide
  have p : input.position.points ≤ 2 := by cases input.position <;> decide
  simp only [points, Scores.total]
  omega

theorem medcalc_interpretation_bands : ∀ score : Fin 14,
    ((interpret score.val).severity = .moderate ↔ score.val ≤ 6) ∧
    ((interpret score.val).severity = .low ↔ score.val = 7) ∧
    ((interpret score.val).severity = .none ↔ 8 ≤ score.val ∧ score.val ≤ 13) := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "complete_dilation_effacement_intervals_and_discrete_component_points",
      "total_at_most_thirteen",
      "medcalc_descriptive_band_boundaries"
    ]
    unverifiedScope := #[
      "A Figura 1 de Bishop tabula medidas discretas. O aplicativo estende os pontos de corte a medidas contínuas. A validade preditiva dessas extensões não é demonstrada pelas provas.",
      "O artigo de 1964 descreve indução eletiva em uma população selecionada com escore ≥9. A interpretação exibida usa a NG207. O escore isolado não estabelece indicação nem método de indução."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Invalid input"
  | some data => okEnvelope calculatorId clinicalVersion verification (calculate data)

private def threePointSchema := (NumberRange.fromNats 0 3).schema true
private def twoPointSchema := (NumberRange.fromNats 0 2).schema true

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Bishop EH. Pelvic scoring for elective induction. Obstet Gynecol. 1964;24:266-268. PMID: 14199536."
        url := "https://pubmed.ncbi.nlm.nih.gov/14199536/"
        version := "1964" },
      { id := "reference-2"
        citation := "NICE NG207. Inducing labour. https://www.nice.org.uk/guidance/ng207/chapter/recommendations"
        url := "https://www.nice.org.uk/guidance/ng207/chapter/Recommendations"
        version := "NICE NG207, novembro de 2021" },
      { id := "reference-3"
        citation := "ACOG. Cervical Ripening in Pregnancy. Clinical Practice Guideline No. 9. Obstet Gynecol. 2025."
        url := "https://doi.org/10.1097/AOG.0000000000005951"
        version := "ACOG CPG 9, 2025" },
      { id := "reference-4"
        citation := "EBSERH/MEAC. Indução do trabalho de parto com feto vivo. PRO.UOBT-MEAC.032, v7, 2025."
        url := "https://www.gov.br/ebserh/pt-br/hospitais-universitarios/regiao-nordeste/ch-ufc/acesso-a-informacao/protocolos-e-pops/protocolos-meac/maternidade-escola-assis-chateaubriand/obstetricia/pro-med-obs-017-v6-inducao-do-trabalho-de-parto-com-feto-vivo.pdf/@@download/file/1000"
        version := "V7, 17 de dezembro de 2025" },
      { id := "reference-5"
        citation := "ANS. Parto Adequado: estratégias de qualificação da jornada da gestante. 2023."
        url := "https://www.gov.br/ans/pt-br/assuntos/noticias/sobre-ans/ans-divulga-relatorio-sobre-parto-adequado/Parto_Adequado_Estratgias_de_Qualificao_da_Jornada_da_Gestante_r14.pdf/@@download/file"
        version := "2023" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: docs/clinical-references/medcalc/references/bishop-score.md. Interpretação documentada; não é a publicação científica original."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/bishop-score.md", sha256 := "392f316acc5d6d49925c9997f0d3cecf109b4a2543607ade780b7c60c5ea2302" } }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "Bishop soma dilatação, apagamento e estação (0–3 cada), consistência e posição (0–2 cada), total 0–13; estação −1/0 recebe 2 e +1/+2 recebe 3."
        sources := #[{ sourceId := "reference-1", locator := "Figura 1, p. 267, cinco componentes. Texto da seção Pelvic Score, corte original de 9" }]
        declarations := #["MedCalc.Calculators.Bishop.dilationPoints", "MedCalc.Calculators.Bishop.effacementPoints", "MedCalc.Calculators.Bishop.stationPoints", "MedCalc.Calculators.Bishop.Consistency.points", "MedCalc.Calculators.Bishop.Position.points", "MedCalc.Calculators.Bishop.Scores.total"]
        theorems := #["MedCalc.Calculators.Bishop.table_dilation", "MedCalc.Calculators.Bishop.table_effacement", "MedCalc.Calculators.Bishop.table_station", "MedCalc.Calculators.Bishop.table_consistency_and_position", "MedCalc.Calculators.Bishop.total_at_most_thirteen"]
        support := .sourceVerified
        notes := "Conferidas as categorias e as pontuações de cada célula na Figura 1. Os espaços entre as medidas discretas da figura são descritos separadamente." },
      { id := "classification-1"
        kind := .classification
        statement := "A interface mantém três faixas de exibição. Até 6 coincide com o grupo de escolha de método do NICE, 7 é mostrado separadamente e a partir de 8 o colo costuma estar favorável pela definição do NICE."
        sources := #[{ sourceId := "reference-2", locator := "Terms used in this guideline, Bishop score. Recomendações 1.3.7 a 1.3.9" }, { sourceId := "documentation-1", locator := "Current Interpretation, item de 7 pontos" }, { sourceId := "reference-3", locator := "Background, cervical ripening and Bishop score, variabilidade dos limiares" }, { sourceId := "reference-4", locator := "Quadro 2, nota de interpretação, <7 e >7" }, { sourceId := "reference-5", locator := "Fluxograma de condução da indução, índice ≥6 com cardiotocografia categoria I" }]
        declarations := #["MedCalc.Calculators.Bishop.unfavorableBand", "MedCalc.Calculators.Bishop.intermediateBand", "MedCalc.Calculators.Bishop.favorableBand", "MedCalc.Calculators.Bishop.interpret"]
        theorems := #["MedCalc.Calculators.Bishop.medcalc_interpretation_bands"]
        support := .projectDecision
        notes := "A divisão do escore 7 em uma faixa própria é uma decisão de apresentação. NICE usa ≤6 e >6 para escolher métodos e descreve ≥8 como geralmente favorável. ACOG descreve variação dos limiares. EBSERH e ANS ilustram protocolos brasileiros com critérios próprios." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "O método de maturação/indução depende do protocolo local e de fatores obstétricos ausentes do escore; NICE usa ≤6 versus >6 para caminhos específicos."
        sources := #[{ sourceId := "reference-2", locator := "NG207, recomendações 1.3.7, 1.3.8 e 1.3.9, e definição de Bishop score" }]
        declarations := #["MedCalc.Calculators.Bishop.calculate", "MedCalc.Calculators.Bishop.interpret"]
        theorems := #[]
        support := .sourceVerified
        notes := "As recomendações 1.3.7–1.3.9 distinguem ≤6 e >6 entre gestantes que já têm indicação de indução. A calculadora comunica a avaliação cervical e não prescreve um procedimento." },
      { id := "continuous-measures"
        kind := .domain
        statement := "Para medidas entre as categorias da Figura 1, o aplicativo atribui o próximo ponto em 1, 3 e 5 cm de dilatação ou em 40, 60 e 80% de apagamento."
        sources := #[{ sourceId := "documentation-1", locator := "Current Code-Backed Scoring, intervalos numéricos" }]
        declarations := #["MedCalc.Calculators.Bishop.dilationPoints", "MedCalc.Calculators.Bishop.effacementPoints"]
        theorems := #["MedCalc.Calculators.Bishop.dilation_intervals", "MedCalc.Calculators.Bishop.effacement_intervals"]
        support := .projectDecision
        notes := "A prova abrange todas as entradas decimais. Bishop publicou faixas discretas de dilatação e apagamento." }
    ]
    publicDocs := #[
      { method := "Escore de Bishop de cinco domínios para descrever maturação cervical antes de indução: dilatação, apagamento, estação da apresentação, consistência e posição cervical."
        population := "Contexto obstétrico de avaliação pré-indução por exame vaginal. A interface não verifica por si só indicação/contraindicação de indução, termo, apresentação, membranas, cicatriz uterina, paridade ou vitalidade fetal."
        variant := "Tabela clássica de Bishop. A extensão contínua dos intervalos e o rótulo intermediário em 7 são escolhas da interface."
        calculation := "Runtime: dilatação <1/1–<3/3–<5/≥5 cm = 0/1/2/3; apagamento <40/40–<60/60–<80/≥80% = 0/1/2/3; estação −3/−2/−1 ou 0/+1 ou +2 = 0/1/2/3; consistência firme/média/amolecida = 0/1/2; posição posterior/intermediária/anterior = 0/1/2. Total 0–13."
        thresholds := "A NICE distingue ≤6 de >6 para a escolha do método e descreve ≥8 como colo geralmente pronto. A interface mostra 7 separadamente para preservar os dois limites."
        interpretation := "Serve como descrição de maturação cervical e probabilidade de resposta à indução, não como ordem de indução ou escolha automática de método. Conduta depende de indicação obstétrica, condições materno-fetais e protocolo institucional."
        limitations := "A tabela clássica publicada lista faixas discretas de apagamento 0–30/40–50/60–70/80 e dilatação fechado/1–2/3–4/5–6. O código preenche os intervalos não explicitados e aceita dilatação até 10 cm, mantendo pontuação máxima. O protocolo EBSERH atual também usa uma variante de estação em que “0 ou abaixo” recebe 3 pontos, diferente do runtime."
        inputs := #[
          { label := "Dilatação cervical", unit := "cm" },
          { label := "Apagamento cervical", unit := "%" },
          { label := "Estação fetal", unit := "−3, −2, −1, 0, +1 ou +2" },
          { label := "Consistência cervical", unit := "firme, média ou amolecida" },
          { label := "Posição cervical", unit := "posterior, intermediária ou anterior" }
        ]
        sources := #[
          { id := "bishop1964"
            reference := .evidence "reference-1" (some "Bishop EH. Pelvic Scoring for Elective Induction. Obstet Gynecol. 1964;24:266–268. PMID: 14199536.") (some "https://epp.evidencio.com/uploads/files/models/files/1293/0bf17b-Bishop%20EH%2C%201964.pdf")
            role := "definition"
            supports := #["method", "population", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Figura 1 do artigo original. Conferidos cinco itens, pesos e categorias discretas para colo e estação." },
          { id := "niceBishop"
            reference := .evidence "reference-2" (some "NICE. Inducing labour. NG207, 2021.") none
            role := "context"
            supports := #["thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendações 1.3.7–1.3.9 distinguem ≤6 de >6 na escolha do método. O glossário descreve ≥8 como colo geralmente pronto." },
          { id := "bishopClassicTable"
            reference := .publicContext "ACOG Practice Bulletin No. 107. Induction of Labor. Obstet Gynecol. 2009;114:386–397. Table 1, adapted from Bishop 1964." (some "https://www.mnhospitals.org/wp-content/uploads/Portals/Documents/patientsafety/Perinatal/acog--practice_bulletin_107_2009.pdf")
            role := "definition"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela clássica conferida: dilatação fechado/1–2/3–4/5–6; apagamento 0–30/40–50/60–70/80; estação −3/−2/−1 ou 0/+1 ou +2; consistência e posição em 0–2." },
          { id := "acogRipening2025"
            reference := .publicContext "ACOG Clinical Practice Guideline No. 9. Cervical Ripening in Pregnancy. 2025." (some "https://www.acog.org/clinical/clinical-guidance/clinical-practice-guideline/articles/2025/06/cervical-ripening-in-pregnancy")
            role := "context"
            supports := #["population", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Diretriz vigente conferida para contexto de maturação cervical em gestação a termo, feto único, vértice e membranas íntegras; a página oficial mantém uma tabela do Bishop, mas não foi usada para inventar novos pontos de corte de interpretação." },
          { id := "ebserhBishop2025"
            reference := .publicContext "EBSERH/MEAC. Indução de trabalho de parto com feto vivo. PRO.UOBT-MEAC.032 V7. 17/12/2025." (some "https://www.gov.br/ebserh/pt-br/hospitais-universitarios/regiao-nordeste/ch-ufc/acesso-a-informacao/protocolos-e-pops/protocolos-meac/maternidade-escola-assis-chateaubriand/obstetricia/pro-med-obs-017-v6-inducao-do-trabalho-de-parto-com-feto-vivo.pdf/%40%40download/file/1000")
            role := "context"
            supports := #["calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Quadro e fluxo conferidos: tabela institucional usa estação “0 ou abaixo” como 3 pontos, dilatação >5 e apagamento >80; protocolo chama <7 desfavorável e >7 favorável, usa balão com Bishop <6 e misoprostol com Bishop <7." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "Os cinco itens seguem a Figura 1 de Bishop. O aplicativo estende intervalos discretos para aceitar medidas contínuas e identifica as diferenças do protocolo EBSERH." }
        discrepancies := #[
          { claim := "A tabela executável é reprodução literal, ponto a ponto, da tabela clássica publicada."
            observed := "O código pontua apagamento 51–59% como 1 e 71–79% como 2, embora a tabela clássica reproduzida liste 40–50 e 60–70; também mantém 3 pontos para qualquer dilatação ≥5 até o limite técnico de 10 cm."
            sources := #["bishop1964", "bishopClassicTable"]
            nature := "Preenchimento contínuo de lacunas/extension do domínio de uma tabela originalmente categórica."
            humanDecision := "Definir se o produto deve manter essa interpolação pragmática ou exigir categorias literais; não alterar a pontuação nesta etapa documental." },
          { claim := "Os rótulos ≤6/7/≥8 e a tabela são equivalentes ao protocolo EBSERH/MEAC vigente."
            observed := "EBSERH V7 descreve <7 como desfavorável e >7 como favorável, usa balão com <6 e misoprostol com <7; sua tabela atribui 3 pontos à estação “0 ou abaixo”."
            sources := #["ebserhBishop2025", "acogRipening2025"]
            nature := "Diferença de variante e de corte operacional entre o instrumento local e protocolos contemporâneos."
            humanDecision := "Escolher protocolo institucional/nacional de referência antes de usar os rótulos como conduta assistencial." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore de Bishop"
    category := "obstetrics-fetal"
    description := "Avaliação cervical pré-indução com os cinco componentes da tabela de Bishop"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Bishop EH. Pelvic scoring for elective induction. Obstet Gynecol. 1964;24:266-268. PMID: 14199536.",
      "NICE NG207. Inducing labour. https://www.nice.org.uk/guidance/ng207/chapter/recommendations",
      "ACOG. Cervical Ripening in Pregnancy. Clinical Practice Guideline No. 9. Obstet Gynecol. 2025.",
      "EBSERH/MEAC. Indução do trabalho de parto com feto vivo. PRO.UOBT-MEAC.032, v7, 2025.",
      "ANS. Parto Adequado: estratégias de qualificação da jornada da gestante. 2023."
    ]
    inputSchemaJson := Schema.object #[
      ("dilationCm", dilationRange.schema), ("effacementPercent", effacementRange.schema),
      ("station", stationRange.schema true), ("consistency", Schema.stringEnum (consistencies.map Consistency.option)),
      ("position", Schema.stringEnum (positions.map Position.option))
    ]
    resultSchemaJson := Schema.object #[
      ("totalScore", (NumberRange.fromNats 0 favorableBand.max).schema true),
      ("components", Schema.object #[
        ("dilation", threePointSchema), ("effacement", threePointSchema), ("station", threePointSchema),
        ("consistency", twoPointSchema), ("position", twoPointSchema)
      ]),
      ("interpretation", ClinicalInterpretation.schema)
    ]
    scoreBands := #[unfavorableBand, intermediateBand, favorableBand]
    evaluate := evaluateJson }

end MedCalc.Calculators.Bishop
