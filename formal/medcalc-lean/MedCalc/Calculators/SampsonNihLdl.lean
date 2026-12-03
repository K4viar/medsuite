module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.SampsonNihLdl

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "sampson-nih-ldl"
def clinicalVersion := "1.0.0"

structure Input where
  total : ExactRat
  hdl : ExactRat
  tg : ExactRat

def parseInput (json : Value) : Option Input := do
  let total ← readPositive json "totalCholesterolMgDl"
  let hdl ← readPositive json "hdlMgDl"
  let tg ← readPositive json "triglyceridesMgDl"
  if hdl.lt total then some ⟨total, hdl, tg⟩ else none

def nonHdl (input : Input) : ExactRat := input.total.sub input.hdl

def rawEstimate (input : Input) : ExactRat :=
  let scaledTotal := (input.total.mul (.ofNat 1000)).divPosNat 948 (by decide)
  let scaledHdl := (input.hdl.mul (.ofNat 1000)).divPosNat 971 (by decide)
  let tgTerm := (input.tg.mul (.ofNat 100)).divPosNat 856 (by decide)
  let interaction := (input.tg.mul (nonHdl input)).divPosNat 2140 (by decide)
  let quadratic := (input.tg.mul input.tg).divPosNat 16100 (by decide)
  ((scaledTotal.sub scaledHdl).sub ((tgTerm.add interaction).sub quadratic)).sub ⟨944, 100, by decide⟩

def eligible (input : Input) : Bool := input.tg.le (.ofNat 800)

def estimate (input : Input) : Option JsonNum :=
  if eligible input && decide (0 ≤ (rawEstimate input).num)
  then some ((rawEstimate input).roundToJsonNum 2) else none

theorem inclusive_tg_limit (input : Input) :
    eligible input = true ↔ input.tg.leProp (.ofNat 800) :=
  ExactRat.le_iff_leProp _ _

theorem estimate_requires_eligible_nonnegative (input : Input) :
    (estimate input).isSome = true ↔ eligible input = true ∧ 0 ≤ (rawEstimate input).num := by
  by_cases tg : eligible input = true <;> by_cases raw : 0 ≤ (rawEstimate input).num <;>
    simp [estimate, tg, raw]

def calculate (input : Input) : SimpleClinicalResult :=
  let ldl := estimate input
  let other := (nonHdl input).roundToJsonNum 2
  let summary := if !eligible input then
      "Triglicerídeos acima de 800 mg/dL estão fora do domínio da equação de Sampson-NIH."
    else if ldl.isNone then
      "A equação produz LDL-C negativo. Revise o lipidograma e o método laboratorial."
    else "LDL-C estimado pela equação de Sampson-NIH 2020."
  { title := "LDL-C Sampson-NIH"
    value := (ldl.map DisplayValue.num).getD (.str "Não calculável")
    unit := if ldl.isSome then some "mg/dL" else none
    tone := if ldl.isSome then .info else .warning
    metrics := some #[⟨"Colesterol não-HDL", .num other, some "mg/dL"⟩]
    interpretation :=
      { severity := .none, summary := summary, recommendationLevel := .notApplicable
        recommendations := #[
          "A SBC 2025 recomenda Martin/Hopkins para estimar LDL-C e prioriza o colesterol não-HDL quando os triglicerídeos são superiores a 800 mg/dL.",
          "Interprete o lipidograma de acordo com o risco cardiovascular global."
        ] ++ (if input.tg.gt (.ofNat 440) then #["Se a amostra foi colhida sem jejum, a SBC 2025 recomenda considerar nova coleta após 12 horas de jejum, a critério clínico."] else #[])
        warnings := if ldl.isNone then #[⟨.caution, summary⟩] else #[] }
    extraFields := #[("ldlMgDl", (ldl.map Value.num).getD .null), ("nonHdlMgDl", .num other),
      ("validByTriglycerides", .bool (eligible input))] }

def references : Array EvidenceSource := #[
  ⟨"sampson", "Sampson M et al. JAMA Cardiol. 2020;5(5):540–548.", "https://pmc.ncbi.nlm.nih.gov/articles/PMC7240357/", "2020", none⟩,
  ⟨"nhanes", "CDC. NHANES 2021–2023, Triglyceride and LDL-Cholesterol.", "https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/2021/DataFiles/TRIGLY_L.htm", "2021–2023", none⟩,
  ⟨"sbc", "SBC. Diretriz Brasileira de Dislipidemias e Prevenção da Aterosclerose, 2025.", "https://www.scielo.br/j/abc/a/tRJrwGzKX6C4GvMqdJpZcGk/?lang=pt", "2025", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "equation", kind := .formula
        statement := "A equação NIH 2 estima LDL-C em mg/dL usando colesterol total, HDL-C, TG, não-HDL e o termo quadrático de TG."
        sources := #[⟨"sampson", "Equação 2 e conclusões"⟩, ⟨"nhanes", "NIH Equation 2 e LBDLDLN"⟩]
        declarations := #["MedCalc.Calculators.SampsonNihLdl.rawEstimate", "MedCalc.Calculators.SampsonNihLdl.nonHdl"]
        support := .sourceVerified
        notes := "Coeficientes e sinais conferidos na equação. O CDC usa limite estrito de 800 mg/dL para publicação do dado." },
      { id := "triglycerides", kind := .domain
        statement := "A estimativa aplica o limite inclusivo de TG de 800 mg/dL."
        sources := #[⟨"sampson", "Conclusões, aplicação em amostras com TG até 800 mg/dL"⟩]
        declarations := #["MedCalc.Calculators.SampsonNihLdl.eligible"]
        theorems := #["MedCalc.Calculators.SampsonNihLdl.inclusive_tg_limit"]
        support := .sourceVerified
        notes := "O limite segue a conclusão dos autores sobre o intervalo estudado." },
      { id := "input-policy", kind := .implementation
        statement := "Exige CT, HDL-C e TG positivos, HDL-C menor que CT e suprime resultados de LDL-C negativos."
        sources := #[]
        declarations := #["MedCalc.Calculators.SampsonNihLdl.parseInput", "MedCalc.Calculators.SampsonNihLdl.estimate"]
        theorems := #["MedCalc.Calculators.SampsonNihLdl.estimate_requires_eligible_nonnegative"]
        support := .projectDecision
        notes := "Checagens de coerência e arredondamento único na exibição." },
      { id := "brazil", kind := .recommendation
        statement := "A SBC recomenda Martin/Hopkins, prioriza não-HDL para TG >800 e recomenda considerar nova coleta em jejum de 12 h para TG >440 em amostra sem jejum."
        sources := #[⟨"sbc", "Seção 3.1.1.2.2, recomendações para coleta e cálculo do LDL-c"⟩]
        declarations := #["MedCalc.Calculators.SampsonNihLdl.calculate"]
        support := .sourceVerified
        notes := "Contexto brasileiro exibido junto à estimativa NIH 2." }]
    publicDocs := #[{
      toolId := some calculatorId
      claimIds := #["equation", "triglycerides", "input-policy", "brazil"]
      method := "Estimativa laboratorial de LDL-C pela equação Sampson-NIH."
      population := "Pessoas com lipidograma disponível e triglicerídeos de até 800 mg/dL."
      variant := "Equação NIH 2, publicada em 2020."
      inputs := #[⟨"Colesterol total, HDL-C e triglicerídeos", "mg/dL", some "Informe valores positivos do mesmo lipidograma, com CT maior que HDL-C."⟩]
      calculation := "Não-HDL = CT − HDL-C. LDL-C = CT/0,948 − HDL-C/0,971 − (TG/8,56 + TG × não-HDL/2140 − TG²/16100) − 9,44."
      thresholds := "O cálculo inclui TG de 800 mg/dL. Um valor superior ou uma estimativa negativa deixa o LDL-C indisponível."
      interpretation := "Interprete o resultado junto ao risco cardiovascular global. A SBC 2025 recomenda Martin/Hopkins e prioriza não-HDL quando TG >800 mg/dL."
      limitations := "A exatidão da estimativa depende do lipidograma e da população clínica. Quando TG >440 mg/dL em amostra sem jejum, a SBC recomenda considerar nova coleta após 12 horas de jejum, a critério clínico."
      sources := #[
        ⟨"sampson", .evidence "sampson" none none, "definition", #["calculation", "thresholds"], "relevant-content-checked", "2026-11-22", "Equação 2 e limite informado nas conclusões."⟩,
        ⟨"nhanes", .evidence "nhanes" none none, "context", #["variant"], "relevant-content-checked", "2026-11-22", "A publicação do NHANES usa TG <800 mg/dL."⟩,
        ⟨"sbc", .evidence "sbc" none none, "context", #["interpretation", "limitations"], "relevant-content-checked", "2026-11-22", "Recomendações de coleta e estimação de LDL-C."⟩]
      correspondence := ⟨"matched", "Usa a equação original com aritmética exata antes de arredondar."⟩ }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["inclusive-triglyceride-limit", "estimate-requires-eligible-nonnegative-result"],
    #["O desempenho clínico depende da população e das medições laboratoriais."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe CT, HDL-C e triglicerídeos positivos em mg/dL, com CT maior que HDL-C."

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "LDL-C pela equação de Sampson-NIH", category := "cardiovascular"
    description := "Estima LDL-C em mg/dL pela equação NIH 2 com triglicerídeos de até 800 mg/dL."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := Schema.object #[("totalCholesterolMgDl", Schema.positive), ("hdlMgDl", Schema.positive), ("triglyceridesMgDl", Schema.positive)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("ldlMgDl", .obj #[("type", .arr #[.str "number", .str "null"])]),
      ("nonHdlMgDl", Schema.number), ("validByTriglycerides", Schema.boolean)
    ] (.obj #[("type", .arr #[.str "number", .str "string"])])
    evaluate := evaluateJson }

end MedCalc.Calculators.SampsonNihLdl
