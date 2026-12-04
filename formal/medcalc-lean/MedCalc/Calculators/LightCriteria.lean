module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.LightCriteria

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "light-criteria"
def clinicalVersion := "1.0.0"

structure Input where
  pleuralProtein : Option ExactRat
  serumProtein : Option ExactRat
  pleuralLdh : Option ExactRat
  serumLdh : Option ExactRat
  serumLdhUln : Option ExactRat
  pleuralAlbumin : Option ExactRat
  serumAlbumin : Option ExactRat
  diuretics : Option Bool
  suspectedHeartFailure : Option Bool

def parseInput (json : Value) : Option Input := do
  let .obj _ := json | none
  return ⟨← json.readOptional "pleuralProteinGdl" readNonnegative,
    ← json.readOptional "serumProteinGdl" readPositive,
    ← json.readOptional "pleuralLdhUL" readNonnegative,
    ← json.readOptional "serumLdhUL" readPositive,
    ← json.readOptional "serumLdhUlnUL" readPositive,
    ← json.readOptional "pleuralAlbuminGdl" readNonnegative,
    ← json.readOptional "serumAlbuminGdl" readNonnegative,
    ← json.readOptional "diuretics" Value.getBool?,
    ← json.readOptional "suspectedHeartFailure" Value.getBool?⟩

def twoThirds : ExactRat := ⟨2, 3, by decide⟩
def proteinRatioCutoff := ExactRat.ofJsonNum (JsonNum.ofScaled 5 1)
def ldhRatioCutoff := ExactRat.ofJsonNum (JsonNum.ofScaled 6 1)
def albuminCutoff := ExactRat.ofJsonNum (JsonNum.ofScaled 12 1)
def proteinCutoff := ExactRat.ofJsonNum (JsonNum.ofScaled 31 1)

def ratio (pleural serum : Option ExactRat) : Option ExactRat := do
  (← pleural).div? (← serum)

def gradient (serum pleural : Option ExactRat) : Option ExactRat := do
  return (← serum).sub (← pleural)

inductive Pattern where
  | indeterminate | transudate | exudate
  deriving DecidableEq

def classify (protein ldh uln : Option Bool) : Pattern :=
  if protein == some true || ldh == some true || uln == some true then .exudate
  else if protein == some false && ldh == some false && uln == some false then .transudate
  else .indeterminate

private theorem criterion_cases (x : Option Bool) :
    x = none ∨ x = some false ∨ x = some true := by
  cases x with
  | none => exact Or.inl rfl
  | some b => cases b <;> simp

theorem exudate_iff_any_positive (p l u : Option Bool) :
    classify p l u = .exudate ↔ p = some true ∨ l = some true ∨ u = some true := by
  rcases criterion_cases p with rfl | rfl | rfl <;>
    rcases criterion_cases l with rfl | rfl | rfl <;>
    rcases criterion_cases u with rfl | rfl | rfl <;> decide

theorem transudate_iff_all_negative (p l u : Option Bool) :
    classify p l u = .transudate ↔ p = some false ∧ l = some false ∧ u = some false := by
  rcases criterion_cases p with rfl | rfl | rfl <;>
    rcases criterion_cases l with rfl | rfl | rfl <;>
    rcases criterion_cases u with rfl | rfl | rfl <;> decide

theorem strictly_above (value cutoff : ExactRat) :
    value.gt cutoff = true ↔ cutoff.ltProp value := ExactRat.gt_iff_ltProp value cutoff

private def Pattern.key : Pattern → String
  | .indeterminate => "indeterminate"
  | .transudate => "transudate"
  | .exudate => "exudate"

private def Pattern.label : Pattern → String
  | .indeterminate => "Indeterminado"
  | .transudate => "Transudato bioquímico"
  | .exudate => "Exsudato bioquímico"

private def checkLabel : Option Bool → String
  | none => "Não avaliado"
  | some true => "Positivo"
  | some false => "Negativo"

private def optionalNum (n : Option ExactRat) : DisplayValue :=
  (n.map fun v => .num (v.roundToJsonNum 2)).getD (.str "Não avaliado")

def calculate (input : Input) : SimpleClinicalResult :=
  let protein := ratio input.pleuralProtein input.serumProtein
  let ldh := ratio input.pleuralLdh input.serumLdh
  let uln := ratio input.pleuralLdh input.serumLdhUln
  let proteinPositive := protein.map (·.gt proteinRatioCutoff)
  let ldhPositive := ldh.map (·.gt ldhRatioCutoff)
  let ulnPositive := uln.map (·.gt twoThirds)
  let pattern := classify proteinPositive ldhPositive ulnPositive
  let albumin := gradient input.serumAlbumin input.pleuralAlbumin
  let totalProtein := gradient input.serumProtein input.pleuralProtein
  let albuminSupports := albumin.map (·.gt albuminCutoff)
  let proteinSupports := totalProtein.map (·.gt proteinCutoff)
  let cardiacContext := pattern == .exudate && input.suspectedHeartFailure == some true
  let warnings : Array ClinicalWarning :=
    if !cardiacContext then #[]
    else if albuminSupports == some true then
      #[⟨.caution, "O gradiente de albumina apoia possível pseudoexsudato de origem cardíaca."⟩]
    else if albuminSupports.isNone && proteinSupports == some true then
      #[⟨.caution, "O gradiente de proteína apoia possível pseudoexsudato. O gradiente de albumina, preferido nesse contexto, está indisponível."⟩]
    else if albuminSupports.isNone then
      #[⟨.info, "O gradiente de albumina está indisponível. Complete o par sérico e pleural se a suspeita cardíaca persistir."⟩]
    else if proteinSupports == some true then
      #[⟨.caution, "Os gradientes discordam. O gradiente de albumina tem melhor desempenho na suspeita de derrame cardíaco."⟩]
    else #[]
  { title := "Critérios de Light"
    value := .str pattern.label
    tone := if pattern == .exudate then .warning else .info
    metrics := some (#[
      ⟨"Proteína pleural / sérica", optionalNum protein, none⟩,
      ⟨"LDH pleural / sérica", optionalNum ldh, none⟩,
      ⟨"LDH pleural / LSN sérico", optionalNum uln, none⟩
    ] ++ (if cardiacContext then #[
      ⟨"Gradiente de albumina", optionalNum albumin, some "g/dL"⟩,
      ⟨"Gradiente de proteína", optionalNum totalProtein, some "g/dL"⟩
    ] else #[]))
    breakdown := some #[
      { label := "Proteína pleural / sérica >0,5", value := .str (checkLabel proteinPositive) },
      { label := "LDH pleural / sérica >0,6", value := .str (checkLabel ldhPositive) },
      { label := "LDH pleural >2/3 do LSN sérico", value := .str (checkLabel ulnPositive) }
    ]
    interpretation :=
      { severity := .none
        summary := match pattern with
          | .exudate => "Pelo menos um critério de Light é positivo."
          | .transudate => "Os três critérios de Light foram avaliados e são negativos."
          | .indeterminate => "Faltam dados de pelo menos um critério e nenhum critério disponível é positivo."
        recommendationLevel := .notApplicable
        recommendations := #["Integre a classificação bioquímica à investigação da causa do derrame pleural."]
        warnings := warnings ++ (if cardiacContext && input.diuretics == some true then
          #[⟨.info, "O uso de diuréticos pode concentrar o líquido pleural e produzir um exsudato pelos critérios de Light."⟩] else #[]) }
    extraFields := #[
      ("pattern", .str pattern.key),
      ("proteinCriterion", proteinPositive.map Value.bool |>.getD .null),
      ("ldhRatioCriterion", ldhPositive.map Value.bool |>.getD .null),
      ("ldhUlnCriterion", ulnPositive.map Value.bool |>.getD .null),
      ("albuminSupportsPseudoexudate", (if cardiacContext then albuminSupports else none).map Value.bool |>.getD .null),
      ("proteinSupportsPseudoexudate", (if cardiacContext then proteinSupports else none).map Value.bool |>.getD .null)
    ] }

def references : Array EvidenceSource := #[
  ⟨"light", "Light RW et al. Ann Intern Med. 1972;77:507–513.", "https://doi.org/10.7326/0003-4819-77-4-507", "1972", none⟩,
  ⟨"bts", "British Thoracic Society Guideline for Pleural Disease. Thorax. 2023;78(Suppl 3):s1–s42.", "https://www.brit-thoracic.org.uk/document-library/guidelines/pleural-disease/bts-guideline-for-pleural-disease/", "2023", none⟩,
  ⟨"inca", "INCA. Rotinas em Cirurgia Torácica. 2ª ed. 2017.", "https://ninho.inca.gov.br/jspui/bitstream/123456789/3765/1/Rotina_Torax_2ed_2017_completa.pdf", "2ª ed., 2017", none⟩,
  ⟨"bielsa", "Bielsa S et al. Respirology. 2012;17:721–726.", "https://onlinelibrary.wiley.com/doi/10.1111/j.1440-1843.2012.02155.x", "2012", none⟩
]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "light-rule", kind := .classification
        statement := "Um positivo basta. Os limites são estritos: 0,5 para a razão de proteína, 0,6 para a razão de LDH e 2/3 do LSN sérico para a LDH pleural."
        sources := #[⟨"light", "Resumo, características dos exsudatos"⟩, ⟨"bts", "Tabela 1, Light’s criteria"⟩, ⟨"inca", "p. 66, Critérios de Light para diferenciação entre transudato e exsudato"⟩]
        declarations := #["MedCalc.Calculators.LightCriteria.calculate", "MedCalc.Calculators.LightCriteria.classify"]
        theorems := #["MedCalc.Calculators.LightCriteria.exudate_iff_any_positive", "MedCalc.Calculators.LightCriteria.strictly_above"]
        support := .sourceVerified
        notes := "A tabela do BTS e a p. 66 das Rotinas do INCA confirmam as três desigualdades. O artigo de 1972 usava LDH pleural >200 IU para o terceiro critério." },
      { id := "missing", kind := .implementation
        statement := "Sem positivo conhecido, o transudato exige três critérios negativos. Dados ausentes permanecem desconhecidos."
        sources := #[]
        declarations := #["MedCalc.Calculators.LightCriteria.parseInput", "MedCalc.Calculators.LightCriteria.classify"]
        theorems := #["MedCalc.Calculators.LightCriteria.transudate_iff_all_negative"]
        support := .projectDecision
        notes := "Política de entradas incompletas e apresentação sem imputação de resultados negativos." },
      { id := "gradients", kind := .classification
        statement := "No exsudato bioquímico com suspeita cardíaca, avalie albumina soro menos pleura >1,2 g/dL e, como dado complementar, proteína soro menos pleura >3,1 g/dL."
        sources := #[⟨"bielsa", "Resumo, resultados e conclusões"⟩]
        declarations := #["MedCalc.Calculators.LightCriteria.gradient", "MedCalc.Calculators.LightCriteria.calculate"]
        theorems := #["MedCalc.Calculators.LightCriteria.strictly_above"]
        support := .sourceVerified
        notes := "Bielsa compara os dois limites estritos e favorece a albumina em derrames cardíacos. O aviso preserva a classificação bioquímica de Light." }
    ]
    publicDocs := #[{
      claimIds := #["light-rule", "missing", "gradients"]
      method := "Classificação bioquímica do derrame pleural pelos critérios de Light."
      population := "Pacientes em investigação de derrame pleural com amostras pareadas."
      variant := "Versão com limite de LDH dependente do LSN laboratorial, adotada pelo BTS."
      inputs := #[
        ⟨"Proteína pleural e sérica", "g/dL", some "Amostras pareadas"⟩,
        ⟨"LDH pleural, sérica e LSN sérico", "U/L", some "Informe o LSN do laboratório; não use a LDH sérica como substituto."⟩,
        ⟨"Albumina sérica e pleural", "g/dL", some "Par opcional para suspeita cardíaca"⟩,
        ⟨"Uso de diurético e suspeita de insuficiência cardíaca", "sim/não", some "Contexto opcional"⟩]
      calculation := "Divida o valor pleural pelo sérico e compare a LDH pleural com o LSN. Para os gradientes, subtraia o valor pleural do sérico. Compare antes de arredondar."
      thresholds := "Exsudato com proteína pleural/sérica >0,5, LDH pleural/sérica >0,6 ou LDH pleural >2/3 do LSN sérico."
      interpretation := "Um positivo basta. Transudato exige três negativos. No exsudato com suspeita cardíaca, gradiente de albumina >1,2 g/dL apoia pseudoexsudato e tem prioridade sobre o de proteína (>3,1 g/dL)."
      limitations := "Coletas desconectadas no tempo podem distorcer as razões. Complete os dados indeterminados e investigue a etiologia do derrame."
      sources := #[
        ⟨"bts", .evidence "bts" none none, "definition", #["method", "thresholds"], "relevant-content-checked", "2026-11-22", "Os três limites constam da tabela dos critérios de Light."⟩,
        ⟨"inca", .evidence "inca" none none, "context", #["inputs", "thresholds"], "relevant-content-checked", "2026-11-22", "A p. 66 das rotinas confirma as amostras e os três limites usados no Brasil."⟩,
        ⟨"bielsa", .evidence "bielsa" none none, "definition", #["interpretation"], "abstract-checked", "2026-11-22", "Resultados e conclusões comparam os dois gradientes."⟩]
      correspondence := ⟨"matched", "Usa o limite dependente do laboratório e preserva a interpretação dos gradientes como complemento."⟩
    }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["any-positive-is-exudate", "all-negative-required-for-transudate", "strict-exact-comparison"],
    #["A etiologia e a adequação das amostras exigem avaliação clínica."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Revise valores, unidades e respostas informados."

def descriptor : CalculatorDescriptor :=
  let nullableBoolean : Value := .obj #[("type", .arr #[.str "boolean", .str "null"])]
  { id := calculatorId, name := "Critérios de Light", category := "respiratory-oxygenation"
    description := "Classificação de exsudato ou transudato no derrame pleural e avaliação de gradientes."
    clinicalVersion := clinicalVersion, verification := verification
    references := references.map (·.citation)
    inputSchemaJson := Schema.object #[] #[
      ("pleuralProteinGdl", Schema.nonnegative), ("serumProteinGdl", Schema.positive),
      ("pleuralLdhUL", Schema.nonnegative), ("serumLdhUL", Schema.positive), ("serumLdhUlnUL", Schema.positive),
      ("pleuralAlbuminGdl", Schema.nonnegative), ("serumAlbuminGdl", Schema.nonnegative),
      ("diuretics", Schema.boolean), ("suspectedHeartFailure", Schema.boolean)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("pattern", Schema.stringEnum #["indeterminate", "transudate", "exudate"]),
      ("proteinCriterion", nullableBoolean), ("ldhRatioCriterion", nullableBoolean), ("ldhUlnCriterion", nullableBoolean),
      ("albuminSupportsPseudoexudate", nullableBoolean), ("proteinSupportsPseudoexudate", nullableBoolean)] Schema.string
    scoreBands := #[
      ⟨"indeterminate", "Indeterminado", 0, 0, .neutral, none⟩,
      ⟨"transudate", "Transudato bioquímico", 1, 1, .info, none⟩,
      ⟨"exudate", "Exsudato bioquímico", 2, 2, .warning, none⟩]
    evaluate := evaluateJson }

end MedCalc.Calculators.LightCriteria
