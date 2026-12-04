module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Alvarado

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "alvarado-apendicite"
def clinicalVersion : String := "2.1.0"

def temperatureRange := NumberRange.fromNats 25 45
def feverThreshold := JsonNum.ofScaled 373 1
def leukocytosisThreshold : Nat := 10

structure Input where
  migration : Bool
  anorexia : Bool
  nauseaOrVomiting : Bool
  tenderness : Bool
  rebound : Bool
  temperature : JsonNum
  wbc : JsonNum
  leftShift : Bool

def parseInput (json : Value) : Option Input := do
  let wbc ← json.getNum? "wbc"
  if !wbc.toFloat.isFinite || (wbc.neg && wbc.mantissa != 0) then none else
    return {
      migration := ← json.getBool? "migrationToRightLowerQuadrant"
      anorexia := ← json.getBool? "anorexia"
      nauseaOrVomiting := ← json.getBool? "nauseaOrVomiting"
      tenderness := ← json.getBool? "rightLowerQuadrantTenderness"
      rebound := ← json.getBool? "reboundPain"
      temperature := ← temperatureRange.read json "temperatureC"
      wbc
      leftShift := ← json.getBool? "leftShiftOrNeutrophilia" }

def fever (temperature : JsonNum) : Bool :=
  (ExactRat.ofJsonNum temperature).ge (.ofJsonNum feverThreshold)

def leukocytosis (wbc : JsonNum) : Bool :=
  (ExactRat.ofJsonNum wbc).gt (.ofNat leukocytosisThreshold)

structure Finding where
  label : String
  value : DisplayValue
  unit : Option String := none
  points : Nat

def Finding.toBreakdown (finding : Finding) : BreakdownItem :=
  { label := finding.label, value := finding.value, unit := finding.unit
    points := some (JsonNum.ofNat finding.points) }

def flag (label : String) (present : Bool) (weight : Nat := 1) : Finding :=
  { label, value := .str (if present then "Presente" else "Ausente")
    points := present.toNat * weight }

def findings (input : Input) : List Finding := [
  flag "Migração para FID" input.migration,
  flag "Anorexia" input.anorexia,
  flag "Náuseas ou vômitos" input.nauseaOrVomiting,
  flag "Dor à palpação em FID" input.tenderness 2,
  flag "Descompressão dolorosa" input.rebound,
  { label := "Temperatura oral", value := .num input.temperature, unit := some "°C"
    points := (fever input.temperature).toNat },
  { label := "Leucócitos", value := .num input.wbc, unit := some "×10⁹/L"
    points := (leukocytosis input.wbc).toNat * 2 },
  flag "Desvio à esquerda ou neutrófilos segmentados >75%" input.leftShift ]

def scoreFindings (values : List Finding) : Nat := (values.map Finding.points).sum

inductive RiskBand where
  | low | compatible | probable | veryProbable
  deriving DecidableEq

def classify (total : Nat) : RiskBand :=
  if total ≤ 4 then .low else if total ≤ 6 then .compatible else if total ≤ 8 then .probable else .veryProbable

def RiskBand.code : RiskBand → String
  | .low => "low"
  | .compatible => "compatible"
  | .probable => "probable"
  | .veryProbable => "veryProbable"

def RiskBand.label : RiskBand → String
  | .low => "Abaixo de 5"
  | .compatible => "Compatível (5–6)"
  | .probable => "Provável (7–8)"
  | .veryProbable => "Muito provável (9–10)"

def RiskBand.summary : RiskBand → String
  | .low => "abaixo do corte de 5"
  | .compatible => "faixa original compatível (5–6)"
  | .probable => "faixa original provável (7–8)"
  | .veryProbable => "faixa original muito provável (9–10)"

def RiskBand.tone : RiskBand → Tone
  | .low => .success
  | .compatible => .warning
  | _ => .danger

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .compatible => .moderate
  | _ => .high

def RiskBand.recommendationLevel : RiskBand → RecommendationLevel
  | .low => .none
  | .compatible => .consider
  | _ => .recommend

def RiskBand.recommendation : RiskBand → String
  | .low => "Pontuação abaixo de 5 reduz a probabilidade, mas não exclui apendicite se o quadro for precoce, atípico ou estiver evoluindo; planeje reavaliação e orientação de retorno."
  | .compatible => "Faixa compatível da classificação original: mantenha observação clínica, exame seriado e investigação por imagem conforme idade, sexo, gestação e protocolo local."
  | .probable => "Faixa provável da classificação original: solicite avaliação cirúrgica e prossiga com investigação individualizada; não confirme o diagnóstico nem indique cirurgia apenas pelo escore."
  | .veryProbable => "Faixa muito provável da classificação original: priorize avaliação cirúrgica imediata e defina a necessidade de imagem pelo contexto; o escore isolado não confirma o diagnóstico."

def calculate (input : Input) : SimpleClinicalResult :=
  let values := findings input
  let total := scoreFindings values
  let band := classify total
  { title := "Alvarado"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := band.tone
    metrics := some #[{ label := "Faixa original", value := .str band.label }]
    breakdown := some (values.map Finding.toBreakdown).toArray
    interpretation :=
      { severity := band.severity
        summary := s!"Alvarado {total}/10: {band.summary}."
        recommendationLevel := band.recommendationLevel
        recommendations := #[band.recommendation]
        warnings := #[
          { level := .caution
            message := "O Alvarado ≥7 não tem especificidade suficiente para confirmar apendicite em adultos. Em mulheres e crianças, a calibração é menos confiável; em pediatria, não faça o diagnóstico por escore isolado." },
          { level := .caution
            message := "Na gestação, em idosos, pessoas imunossuprimidas ou com apresentação atípica, use uma via diagnóstica própria. Instabilidade ou sinais de peritonite exigem avaliação urgente sem aguardar o escore." } ] }
    extraFields := #[("score", Value.ofNat total), ("riskBand", .str band.code)] }

theorem score_bound (input : Input) : scoreFindings (findings input) ≤ 10 := by
  have binary (present : Bool) : present.toNat ≤ 1 := by cases present <;> decide
  have migration := binary input.migration
  have anorexia := binary input.anorexia
  have nausea := binary input.nauseaOrVomiting
  have tenderness := binary input.tenderness
  have rebound := binary input.rebound
  have temp := binary (fever input.temperature)
  have whiteCount := binary (leukocytosis input.wbc)
  have shift := binary input.leftShift
  simp [scoreFindings, findings, flag]
  omega

theorem left_shift_adds_one (input : Input) :
    scoreFindings (findings { input with leftShift := true }) =
      scoreFindings (findings { input with leftShift := false }) + 1 := by
  simp [scoreFindings, findings, flag] <;> omega

theorem temperature_inclusive_leukocytosis_strict :
    fever (JsonNum.ofScaled 3729 2) = false ∧ fever (JsonNum.ofScaled 373 1) = true ∧
    leukocytosis (JsonNum.ofNat 10) = false ∧ leukocytosis (JsonNum.ofScaled 1001 2) = true := by decide

theorem mantrels_risk_bands (total : Nat) :
    (classify total = .low ↔ total < 5) ∧
    (classify total = .compatible ↔ 5 ≤ total ∧ total ≤ 6) ∧
    (classify total = .probable ↔ 7 ≤ total ∧ total ≤ 8) ∧
    (classify total = .veryProbable ↔ 9 ≤ total) := by
  by_cases low : total ≤ 4 <;> by_cases compatible : total ≤ 6 <;> by_cases probable : total ≤ 8 <;>
    simp [classify, low, compatible, probable] <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["mantrels_score_at_most_ten", "sampled_oral_temperature_and_leukocytosis_cutoff_values",
      "mantrels_risk_intervals", "confirmed_left_shift_adds_one"]
    unverifiedScope := #[
      "MANTRELS historical strata are implemented. A score below five lowers probability and a high score is not diagnostic or a treatment mandate.",
      "The clinician confirms anorexia and the left-shift finding. The original 1986 article describes acetonuria as a proxy and gives >75% neutrophils as an example of left shift. The form uses confirmed left shift or >75% segmented neutrophils. Alvarado 2016 specifies inclusive oral temperature; the 2010 ACEP adaptation uses a strict temperature threshold. A differential count is not inferred from other values.",
      "Pregnancy, children, older adults, immunosuppression and atypical presentations may require distinct pathways. Urgent assessment is independent of a score in unstable patients or patients with peritonitis." ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Revise as entradas do Alvarado: responda todos os critérios, informe temperatura entre 25 e 45 °C e leucócitos não negativos."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Alvarado A. Ann Emerg Med. 1986;15(5):557-564. DOI: 10.1016/S0196-0644(86)80993-3."
        url := "https://doi.org/10.1016/S0196-0644(86)80993-3"
        version := "1986" },
      { id := "reference-2"
        citation := "ACEP Clinical Policy on Suspected Appendicitis 2010, Table 1."
        url := "https://www.acep.org/siteassets/new-pdfs/clinical-policies/appendicitis0110.pdf"
        version := "2010" },
      { id := "reference-3"
        citation := "Ohle R, et al. BMC Med. 2011;9:139. DOI: 10.1186/1741-7015-9-139."
        url := "https://doi.org/10.1186/1741-7015-9-139"
        version := "2011" },
      { id := "reference-4"
        citation := "Podda M, et al. JAMA Surg. 2026;161(3):283-295. DOI: 10.1001/jamasurg.2025.6218."
        url := "https://doi.org/10.1001/jamasurg.2025.6218"
        version := "2026" },
      { id := "alvarado-2016"
        citation := "Alvarado A. World J Emerg Surg. 2016;11:16. DOI: 10.1186/s13017-016-0071-8."
        url := "https://doi.org/10.1186/s13017-016-0071-8"
        version := "2016" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "MANTRELS soma oito achados, com 2 pontos para dor em fossa ilíaca direita e leucocitose, demais 1; temperatura oral ≥37,3 °C, leucócitos >10 ×10⁹/L e desvio à esquerda ou neutrófilos segmentados >75%. Total 0–10."
        sources := #[{ sourceId := "reference-1", locator := "Alvarado 1986, pp. 559–560, Analysis of Diagnostic Indicants, e tabela 7" }, { sourceId := "reference-2", locator := "Tabela 1, p. 74 da revista, pesos e neutrófilos >75%" }, { sourceId := "alvarado-2016", locator := "Clinical method e Laboratory investigations: temperatura oral, bastonetes, segmentados e leucócitos" }]
        declarations := #["MedCalc.Calculators.Alvarado.fever", "MedCalc.Calculators.Alvarado.leukocytosis", "MedCalc.Calculators.Alvarado.findings", "MedCalc.Calculators.Alvarado.scoreFindings"]
        theorems := #["MedCalc.Calculators.Alvarado.score_bound", "MedCalc.Calculators.Alvarado.temperature_inclusive_leukocytosis_strict", "MedCalc.Calculators.Alvarado.left_shift_adds_one"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: pesos na tabela 1 da ACEP, neutrófilos >75% no original e em Alvarado 2016. Para a temperatura, segue a descrição inclusiva do autor em 2016. A adaptação ACEP usa >37,3 °C." },
      { id := "classification-1"
        kind := .classification
        statement := "Faixas 0–4, 5–6, 7–8 e 9–10 orientam a apresentação de risco; não substituem reavaliação, imagem ou avaliação cirúrgica."
        sources := #[{ sourceId := "reference-2", locator := "Tabela 1, faixas 1–4, 5–6, 7–8 e 9–10" }, { sourceId := "alvarado-2016", locator := "Clinical method, faixas 5–6, 7–8 e 9–10" }, { sourceId := "reference-3", locator := "Discussão da acurácia por cortes" }, { sourceId := "reference-4", locator := "Diretriz WSES 2025/2026" }]
        declarations := #["MedCalc.Calculators.Alvarado.classify", "MedCalc.Calculators.Alvarado.RiskBand.recommendation"]
        theorems := #["MedCalc.Calculators.Alvarado.mantrels_risk_bands"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: faixas descritivas de Alvarado e da ACEP. Ohle 2011 documenta sensibilidade no corte 5 e especificidade insuficiente no corte 7. A faixa abaixo de 5 inclui o zero possível quando nenhum item pontua." }
    ]
    publicDocs := #[
      { toolId := some "alvarado-apendicite"
        method := "MANTRELS para apoiar avaliação de suspeita de apendicite."
        population := "Pacientes com suspeita clínica; interpretação própria em gestação, infância, idosos e apresentações atípicas."
        variant := "Alvarado original de 10 pontos; não versão modificada sem desvio."
        calculation := "Dor à palpação em FID e leucócitos >10 ×10⁹/L valem dois pontos cada. Os demais seis critérios valem um ponto cada, incluindo temperatura oral ≥37,3 °C e desvio à esquerda ou neutrófilos segmentados >75%. Total de 0 a 10."
        thresholds := "0–4,5–6,7–8,9–10 são as quatro faixas do runtime. Exatamente 10×10⁹/L não pontua leucocitose."
        interpretation := "Nem faixa alta confirma apendicite/indica cirurgia; baixo não exclui doença inicial."
        limitations := "Não atrasar avaliação em instabilidade, sepse ou peritonite. PCR não faz parte deste escore. Todos os oito domínios precisam de resposta."
        inputs := #[
          { label := "Migração, anorexia, náusea/vômito, dor FID, rebote, desvio à esquerda", unit := "Sim/Não" },
          { label := "Temperatura oral", unit := "°C" },
          { label := "Leucócitos", unit := "10⁹/L" }
        ]
        sources := #[
          { id := "alvarado1986"
            reference := .evidence "reference-1" (some "Alvarado A. A practical score for the early diagnosis of acute appendicitis. Ann Emerg Med.1986;15:557–564. DOI:10.1016/S0196-0644(86)80993-3.") (some "https://pubmed.ncbi.nlm.nih.gov/3963537/")
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 7 e pp. 559–560, avaliação dos achados. Conferidos os pesos, leucocitose e neutrófilos >75%." },
          { id := "alvarado2016"
            reference := .evidence "alvarado-2016" (some "Alvarado A. World J Emerg Surg. 2016;11:16.") none
            role := "definition"
            supports := #["inputs", "thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "O autor especifica temperatura oral ≥37,3 °C, segmentados >75%, leucócitos >10.000 e as faixas a partir de cinco pontos." },
          { id := "acep2010"
            reference := .publicContext "ACEP. Ann Emerg Med. 2010;55:71–116. Tabela 1, p. 74." (some "https://www.acep.org/siteassets/new-pdfs/clinical-policies/appendicitis0110.pdf#page=4")
            role := "definition"
            supports := #["calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A tabela reproduz os oito pesos e os cortes de leucócitos e neutrófilos. Sua adaptação usa temperatura >37,3 °C." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os pesos e cortes seguem o instrumento original e a descrição do autor de 2016. A temperatura oral exatamente igual a 37,3 °C pontua." }
        discrepancies := #[
          { claim := "Inclusão de 37,3 °C no ponto de temperatura oral."
            observed := "O autor inclui 37,3 °C em 2016. A tabela da ACEP imprime >37,3 °C."
            sources := #["alvarado2016", "acep2010"]
            nature := "Diferença entre publicações no limite exato."
            humanDecision := "O aplicativo segue a descrição do autor." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.low, .compatible, .probable, .veryProbable]
  let scoreSchema := (NumberRange.fromNats 0 10).schema true
  let feverText := feverThreshold.toString.replace "." ","
  let helper (text : String) : String × Value :=
    ("x-medcalc-display", .obj #[("helper", .str text)])
  let temperatureSchema := match temperatureRange.schema with
    | .obj fields => .obj (fields.push (helper s!"1 ponto se a temperatura oral for ≥{feverText} °C."))
    | other => other
  let wbcSchema := Value.obj #[("type", .str "number"), ("minimum", Value.ofNat 0),
    helper s!"2 pontos se >{leukocytosisThreshold} ×10⁹/L (>10.000/mm³)."]
  { id := calculatorId
    name := "Escore de Alvarado"
    category := "emergency-trauma"
    description := "MANTRELS para apoio à estratificação de pacientes com suspeita de apendicite aguda"
    clinicalVersion
    references := #[
      "Alvarado A. Ann Emerg Med. 1986;15(5):557-564. DOI: 10.1016/S0196-0644(86)80993-3.",
      "ACEP Clinical Policy on Suspected Appendicitis 2010, Table 1.",
      "Ohle R, et al. BMC Med. 2011;9:139. DOI: 10.1186/1741-7015-9-139.",
      "Podda M, et al. JAMA Surg. 2026;161(3):283-295. DOI: 10.1001/jamasurg.2025.6218.",
      "Alvarado A. World J Emerg Surg. 2016;11:16. DOI: 10.1186/s13017-016-0071-8."
    ]
    verification
    inputSchemaJson := Schema.object #[
      ("migrationToRightLowerQuadrant", Schema.boolean), ("anorexia", Schema.boolean),
      ("nauseaOrVomiting", Schema.boolean), ("rightLowerQuadrantTenderness", Schema.boolean),
      ("reboundPain", Schema.boolean), ("temperatureC", temperatureSchema),
      ("wbc", wbcSchema), ("leftShiftOrNeutrophilia", .obj #[("type", .str "boolean"), helper "Marque sim se houver desvio à esquerda documentado ou neutrófilos segmentados >75%."]) ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("riskBand", Schema.stringEnum (bands.map RiskBand.code)) ] scoreSchema
    scoreBands := #[
      { key := RiskBand.low.code, label := RiskBand.low.label,
        shortLabel := some "Abaixo", min := 0, max := 4, tone := RiskBand.low.tone },
      { key := RiskBand.compatible.code, label := RiskBand.compatible.label,
        shortLabel := some "Compatível", min := 5, max := 6, tone := RiskBand.compatible.tone },
      { key := RiskBand.probable.code, label := RiskBand.probable.label,
        shortLabel := some "Provável", min := 7, max := 8, tone := RiskBand.probable.tone },
      { key := RiskBand.veryProbable.code, label := RiskBand.veryProbable.label,
        shortLabel := some "Muito provável", min := 9, max := 10, tone := RiskBand.veryProbable.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Alvarado
