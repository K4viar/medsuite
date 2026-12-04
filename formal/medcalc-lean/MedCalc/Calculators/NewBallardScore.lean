module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.NewBallardScore

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "new-ballard-score"
def clinicalVersion := "1.0.0"

structure Item where
  key : String
  label : String
  minimum : Int
  options : Array String

def Item.maximum (item : Item) : Int := item.minimum + item.options.size - 1

def neuromuscular : Array Item := #[
  ⟨"posture", "Postura", 0, #[
    "Braços e pernas estendidos", "Flexão inicial das pernas com braços estendidos", "Flexão parcial dos joelhos e dos membros superiores",
    "Quadris fletidos sem adução, em posição de rã", "Quadris fletidos e aduzidos, braços fletidos"]⟩,
  ⟨"squareWindow", "Janela quadrada do punho", -1, #[">90°", "90°", "60°", "45°", "30°", "0°"]⟩,
  ⟨"armRecoil", "Recuo do braço", 0, #["180°", "140–180°", "110–140°", "90–110°", "<90°"]⟩,
  ⟨"poplitealAngle", "Ângulo poplíteo", -1, #["180°", "160°", "140°", "120°", "100°", "90°", "<90°"]⟩,
  ⟨"scarfSign", "Sinal do cachecol", -1, #[
    "Cachecol completo ao nível do pescoço", "Cotovelo na linha axilar oposta", "Cotovelo na linha mamilar oposta",
    "Cotovelo no processo xifoide", "Cotovelo na linha mamilar do mesmo lado", "Cotovelo na linha axilar do mesmo lado"]⟩,
  ⟨"heelToEar", "Calcanhar à orelha", -1, #[
    "Calcanhar à altura da orelha", "Calcanhar à altura do nariz",
    "Calcanhar à altura do queixo", "Calcanhar na linha mamilar",
    "Calcanhar na região umbilical", "Calcanhar na prega femoral"]⟩]

def physical : Array Item := #[
  ⟨"skin", "Pele", -1, #[
    "Pegajosa, frágil e transparente", "Gelatinosa, vermelha e translúcida", "Lisa e rosada, com veias visíveis",
    "Descamação superficial ou erupção, poucas veias", "Fissuras e áreas pálidas, veias raras",
    "Pele apergaminhada, fissuras profundas, vasos não visíveis", "Espessa, fissurada e enrugada"]⟩,
  ⟨"lanugo", "Lanugo", -1, #["Ausente", "Escasso", "Abundante", "Afinando", "Áreas sem lanugo", "Quase todo ausente"]⟩,
  ⟨"plantarSurface", "Superfície plantar", -2, #[
    "Comprimento <40 mm", "Comprimento de 40 a 50 mm", "Comprimento >50 mm sem prega",
    "Marcas avermelhadas tênues", "Apenas prega anterior transversal", "Pregas nos dois terços anteriores", "Pregas em toda a planta"]⟩,
  ⟨"breast", "Mama", -1, #[
    "Imperceptível", "Mal perceptível", "Aréola plana, sem broto", "Aréola pontilhada, broto de 1–2 mm",
    "Aréola elevada, broto de 3–4 mm", "Aréola cheia, broto de 5–10 mm"]⟩,
  ⟨"eyeEar", "Olho e orelha", -2, #[
    "Pálpebras firmemente fusionadas", "Pálpebras frouxamente fusionadas", "Pálpebras abertas, pavilhão plano fica dobrado",
    "Pavilhão discretamente curvo, macio, com retorno lento", "Pavilhão bem curvo, macio, com retorno fácil",
    "Pavilhão formado e firme, com retorno imediato", "Cartilagem espessa, orelha rígida"]⟩,
  ⟨"genitals", "Genitais", -1, #[
    "M: escroto plano e liso / F: clitóris proeminente, lábios planos",
    "M: escroto vazio, rugas tênues / F: clitóris proeminente, pequenos lábios pouco desenvolvidos",
    "M: testículos no canal superior, rugas raras / F: clitóris proeminente, pequenos lábios em crescimento",
    "M: testículos em descida, poucas rugas / F: grandes e pequenos lábios igualmente proeminentes",
    "M: testículos descidos, rugas nítidas / F: grandes lábios volumosos, pequenos lábios pequenos",
    "M: testículos pendentes, rugas profundas / F: grandes lábios cobrem clitóris e pequenos lábios"]⟩]

structure Input where
  postnatalHours : ExactRat
  neuromuscularScores : Array Int
  physicalScores : Array Int

def Item.read (item : Item) (json : Value) : Option Int := do
  let value ← json.getInt? item.key
  if item.minimum ≤ value && value ≤ item.maximum then some value else none

def parseInput (json : Value) : Option Input := do
  let hours ← readNonnegative json "postnatalHours"
  return ⟨hours, ← neuromuscular.mapM (·.read json), ← physical.mapM (·.read json)⟩

def completedWeeks (score : Int) : Option Int :=
  if -10 ≤ score && score ≤ 50 then some (24 + (2 * score) / 5) else none

theorem below_grid (score : Int) (h : score < -10) : completedWeeks score = none := by
  simp [completedWeeks, show ¬ -10 ≤ score by omega]

theorem above_grid (score : Int) (h : 50 < score) : completedWeeks score = none := by
  simp [completedWeeks, show ¬ score ≤ 50 by omega]

theorem complete_week_range (score weeks : Int) (h : completedWeeks score = some weeks) :
    20 ≤ weeks ∧ weeks ≤ 44 := by
  unfold completedWeeks at h
  split at h
  · simp_all
    omega
  · contradiction

theorem official_grid (k : Int) (lower : -2 ≤ k) (upper : k ≤ 10) :
    completedWeeks (5 * k) = some (24 + 2 * k) := by
  simp [completedWeeks, show -10 ≤ 5 * k by omega, show 5 * k ≤ 50 by omega]
  omega

def calculate (input : Input) : SimpleClinicalResult :=
  let neuro := input.neuromuscularScores.foldl (· + ·) 0
  let physicalTotal := input.physicalScores.foldl (· + ·) 0
  let score := neuro + physicalTotal
  let weeks := completedWeeks score
  let warnings : Array ClinicalWarning :=
    (if weeks.isNone then #[⟨.caution, "Escore fora da grade publicada. A idade gestacional não pode ser estimada por essa grade."⟩] else #[]) ++
    (if input.postnatalHours.gt (.ofNat 96) then
      #[⟨.caution, "Exame após 96 horas de vida, fora da janela avaliada no estudo."⟩]
    else if weeks.any (· < 26) && input.postnatalHours.ge (.ofNat 12) then
      #[⟨.caution, "Para idade gestacional estimada abaixo de 26 semanas, a concordância foi maior com exame antes de 12 horas de vida."⟩]
    else #[])
  { title := "New Ballard Score"
    value := (weeks.map fun n => DisplayValue.num (JsonNum.ofScaled n 0)).getD (.str "Fora da grade")
    unit := if weeks.isSome then some "semanas completas" else none
    tone := if warnings.isEmpty then .info else .warning
    metrics := some #[
      ⟨"Escore total", .num (JsonNum.ofScaled score 0), some "pontos"⟩,
      ⟨"Maturidade neuromuscular", .num (JsonNum.ofScaled neuro 0), some "pontos"⟩,
      ⟨"Maturidade física", .num (JsonNum.ofScaled physicalTotal 0), some "pontos"⟩]
    interpretation :=
      { severity := .none
        summary := if weeks.isSome then "Idade gestacional estimada em semanas completas pelos 12 itens do New Ballard."
          else "O escore total está fora do intervalo de −10 a 50 da grade publicada."
        recommendationLevel := .notApplicable
        recommendations := #["Interprete a estimativa com a história obstétrica e os dados pré-natais."]
        warnings }
    extraFields := #[
      ("score", Value.ofInt score), ("neuromuscularScore", Value.ofInt neuro),
      ("physicalScore", Value.ofInt physicalTotal), ("gestationalAgeWeeks", (weeks.map Value.ofInt).getD .null)] }

def references : Array EvidenceSource := #[
  ⟨"ballard", "Ballard JL et al. J Pediatr. 1991;119(3):417–423.", "https://www.ballardscore.com/files/NewBallardScoreArticle.pdf", "1991", none⟩,
  ⟨"faq", "Jeanne L. Ballard. New Ballard Score: Frequently Asked Questions.", "https://www.ballardscore.com/CatalogView/FAQ", "FAQ da autora, consultada em 2026-11-22", none⟩,
  ⟨"ses-sp", "SES-SP. Manual de Neonatologia.", "https://www.saude.sp.gov.br/resources/ses/perfil/gestor/homepage/programa-de-fortalecimento-da-gestao-da-saude-no-estado-de-sao-paulo/consultas-publicas/manual_de_neonatologia.pdf", "Manual de Neonatologia", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "items", kind := .classification
        statement := "O New Ballard soma seis itens neuromusculares e seis itens físicos, incluindo escores de −1 e −2 onde previstos."
        sources := #[⟨"ballard", "Figura 1, p. 418"⟩]
        declarations := #["MedCalc.Calculators.NewBallardScore.neuromuscular", "MedCalc.Calculators.NewBallardScore.physical", "MedCalc.Calculators.NewBallardScore.calculate"]
        support := .sourceVerified
        notes := "Conferidos os doze itens, as colunas e os valores negativos da figura." },
      { id := "conversion", kind := .formula
        statement := "A interpolação 24 + 0,4 × total reproduz a grade de −10 a 50 pontos, correspondente a 20 a 44 semanas. Exiba semanas completas."
        sources := #[⟨"ballard", "Figura 1, p. 418, Maturity Rating"⟩, ⟨"faq", "Calculation Standard e Formula for Computer Calculation"⟩]
        declarations := #["MedCalc.Calculators.NewBallardScore.completedWeeks"]
        theorems := #["MedCalc.Calculators.NewBallardScore.official_grid", "MedCalc.Calculators.NewBallardScore.complete_week_range"]
        support := .sourceVerified
        notes := "A tabela original dá 24 semanas com 0 e sobe duas semanas a cada cinco pontos. A FAQ exemplifica 27 pontos como 34 semanas completas." },
      { id := "timing", kind := .domain
        statement := "Em menores de 26 semanas, a concordância foi maior antes de 12 h. Nos demais, manteve-se até 96 h."
        sources := #[⟨"ballard", "Resultados, Tabela V"⟩]
        declarations := #["MedCalc.Calculators.NewBallardScore.calculate"]
        support := .sourceVerified
        notes := "O aviso usa a idade estimada para contextualizar a janela do estudo. O estudo comparou com idade gestacional de referência." },
      { id := "complete-exam", kind := .implementation
        statement := "Exige todos os itens e idade pós-natal. Preserva o escore fora da grade sem extrapolar."
        sources := #[]
        declarations := #["MedCalc.Calculators.NewBallardScore.parseInput", "MedCalc.Calculators.NewBallardScore.completedWeeks"]
        theorems := #["MedCalc.Calculators.NewBallardScore.below_grid", "MedCalc.Calculators.NewBallardScore.above_grid"]
        support := .projectDecision
        notes := "A política exige um exame completo e preserva a soma aritmética mesmo abaixo de −10." },
      { id := "continuous-angle", kind := .implementation
        statement := "As âncoras discretas da ficha não definem uma regra para converter qualquer medida angular em pontos."
        sources := #[⟨"ballard", "Figura 1, p. 418, colunas de janela quadrada, recuo do braço e ângulo poplíteo"⟩]
        declarations := #["MedCalc.Calculators.NewBallardScore.Item.read"]
        support := .unverified
        notes := "O instrumento recebe o ponto escolhido na ficha. A fonte não estabelece um algoritmo contínuo de conversão." }]
    publicDocs := #[{
      toolId := some calculatorId
      claimIds := #["items", "conversion", "timing", "complete-exam", "continuous-angle"]
      method := "Estimativa clínica da idade gestacional pelo exame de maturidade neonatal."
      population := "Recém-nascidos. O estudo incluiu idades gestacionais de 20 a 44 semanas e exames até 96 horas de vida."
      variant := "New Ballard Score de 1991 com 12 itens."
      inputs := #[
        ⟨"Idade pós-natal ao exame", "horas", none⟩,
        ⟨"Maturidade neuromuscular", "seis itens", some "Use as colunas ilustradas da Figura 1 e os ângulos discretos da ficha."⟩,
        ⟨"Maturidade física", "seis itens", some "Escolha uma opção de genitais apropriada ao exame."⟩]
      calculation := "Some os 12 itens e aplique 24 + 0,4 × escore. Exiba o número de semanas completas."
      thresholds := "−10 pontos correspondem a 20 semanas, 0 a 24 e 50 a 44. Totais inferiores a −10 ficam fora da grade."
      interpretation := "Interprete junto à história obstétrica. Para menores de 26 semanas, o estudo encontrou melhor concordância antes de 12 horas de vida."
      limitations := "Item ausente ou não avaliável impede a estimativa. A grade é discreta e alguns itens exigem comparação com a figura original."
      sources := #[
        ⟨"ballard", .evidence "ballard" none none, "definition", #["inputs", "calculation", "thresholds", "population"], "relevant-content-checked", "2026-11-22", "Figura 1 e Tabela V conferidas no artigo original."⟩,
        ⟨"faq", .evidence "faq" none none, "definition", #["calculation"], "relevant-content-checked", "2026-11-22", "A autora explica que se registram apenas semanas completas."⟩]
      correspondence := ⟨"matched", "Preserva os itens e os pontos negativos, e usa interpolação inteira dentro da grade oficial."⟩ }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["matches-official-grid", "complete-weeks-in-published-range", "no-extrapolation"],
    #["O exame e a interpretação da idade gestacional exigem avaliação clínica."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe a idade pós-natal e selecione uma opção válida para cada um dos 12 itens."

private def Item.schema (item : Item) : Value :=
  .obj #[("type", .str "integer"), ("title", .str item.label),
    ("oneOf", .arr (item.options.mapIdx fun index label =>
      .obj #[("const", Value.ofInt (item.minimum + index)), ("title", .str label)]))]

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "New Ballard Score", category := "neonatal-pediatrics"
    description := "Estima idade gestacional de 20 a 44 semanas pela maturidade neuromuscular e física."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := Schema.object (#[("postnatalHours", Schema.nonnegative)] ++
      (neuromuscular ++ physical).map (fun item => (item.key, item.schema)))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", Schema.integer), ("neuromuscularScore", Schema.integer), ("physicalScore", Schema.integer),
      ("gestationalAgeWeeks", .obj #[("type", .arr #[.str "integer", .str "null"])])
    ] (.obj #[("type", .arr #[.str "integer", .str "string"])])
    evaluate := evaluateJson }

end MedCalc.Calculators.NewBallardScore
