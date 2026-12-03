module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Das28

open MedCalc.Json MedCalc.Math MedCalc.Types

def clinicalVersion := "1.1.0"
def jointRange : NumberRange := .fromNats 0 28
def globalRange : NumberRange := .fromNats 0 100

inductive Marker where
  | esr | crp
  deriving DecidableEq

def Marker.id : Marker → String
  | .esr => "das-28-vhs-artrite-reumatoide"
  | .crp => "das-28-pcr-artrite-reumatoide"

def Marker.key : Marker → String
  | .esr => "esrMmH"
  | .crp => "crpMgL"

def Marker.label : Marker → String
  | .esr => "VHS"
  | .crp => "PCR"

def Marker.unit : Marker → String
  | .esr => "mm/h"
  | .crp => "mg/L"

def Marker.title : Marker → String
  | .esr => "DAS28-VHS"
  | .crp => "DAS28-CRP"

def Marker.minimum : Marker → Nat
  | .esr => 1
  | .crp => 0

structure Input where
  tender : Nat
  swollen : Nat
  markerReading : JsonNum
  global : JsonNum

private def readCount (input : Value) (key : String) : Option Nat := do
  let number ← jointRange.read input key
  let value ← number.toInt?
  pure value.toNat

def Marker.read (marker : Marker) (input : Value) : Option JsonNum :=
  (input.getNum? marker.key).filter fun number =>
    number.toFloat.isFinite && decide (Float.ofNat marker.minimum ≤ number.toFloat)

def parseInput (marker : Marker) (input : Value) : Option Input := do
  let tender ← readCount input "tenderJointCount28"
  let swollen ← readCount input "swollenJointCount28"
  let markerReading ← marker.read input
  let global ← globalRange.read input "patientGlobalMm"
  pure { tender, swollen, markerReading, global }

inductive Band where
  | remission | low | moderate | high
  deriving DecidableEq

def Band.code : Band → String
  | .remission => "remission"
  | .low => "low"
  | .moderate => "moderate"
  | .high => "high"

def Band.label : Band → String
  | .remission => "remissão"
  | .low => "baixa atividade"
  | .moderate => "atividade moderada"
  | .high => "alta atividade"

def Band.tone : Band → Tone
  | .remission => .success
  | .low => .info
  | .moderate => .warning
  | .high => .danger

def Band.severity : Band → Severity
  | .remission => .none
  | .low => .low
  | .moderate => .moderate
  | .high => .high

def classify (marker : Marker) (raw : Float) : Band :=
  match marker with
  | .esr =>
    if raw ≤ 2.6 then .remission else if raw ≤ 3.2 then .low else if raw ≤ 5.1 then .moderate else .high
  | .crp =>
    if raw < 2.3 then .remission else if raw < 2.7 then .low else if raw ≤ 4.1 then .moderate else .high

def markerContribution (marker : Marker) (reading : Float) : Float :=
  match marker with
  | .esr => 0.7 * reading.log
  | .crp => 0.36 * (reading + 1).log + 0.96

def rawScore (tender swollen marker global : Float) : Float :=
  tender + swollen + marker + global

def warningsFor (marker : Marker) : Array ClinicalWarning :=
  match marker with
  | .esr => #[
      { level := .info
        message := "O DAS28 usa 28 articulações e pode subestimar atividade em pés/tornozelos ou doença extra-articular não capturada." },
      { level := .info
        message := "Este módulo segue o PCDT brasileiro 2026 para DAS-28/VHS (remissão ≤2,6). Fontes clássicas DAS28/EULAR comumente usam <2,6; não misture essa convenção nem compare diretamente o DAS28-VHS com o DAS28-PCR." }]
  | .crp => #[
      { level := .caution
        message := "PCR deve ser informada em mg/L; se o laboratório reportar mg/dL, converta para mg/L antes de usar este módulo." },
      { level := .info
        message := "Os cortes do DAS28-PCR (2,3; 2,7; 4,1) são calibrados por Inoue et al. em uma coorte japonesa e não devem ser misturados aos cortes do DAS28-VHS. O PCDT brasileiro 2026 apresenta a tabela tradicional do DAS-28/VHS (remissão ≤2,6) como contexto; não compare diretamente os métodos. O DAS28 também não cobre pés/tornozelos nem atividade extra-articular." }]

def calculate (marker : Marker) (input : Input) : SimpleClinicalResult :=
  let tender := 0.56 * (Float.ofNat input.tender).sqrt
  let swollen := 0.28 * (Float.ofNat input.swollen).sqrt
  let lab := markerContribution marker input.markerReading.toFloat
  let global := 0.014 * input.global.toFloat
  let raw := rawScore tender swollen lab global
  let band := classify marker raw
  let displayed := floatRoundedToJsonNum raw 2
  { title := marker.title
    value := .num displayed
    unit := some "pontos"
    tone := band.tone
    metrics := some #[
      { label := "Atividade", value := .str band.label },
      { label := marker.label, value := .num input.markerReading, unit := some marker.unit }]
    breakdown := some #[
      { label := "Articulações dolorosas", value := .num (JsonNum.ofNat input.tender),
        points := some (floatRoundedToJsonNum tender 2) },
      { label := "Articulações edemaciadas", value := .num (JsonNum.ofNat input.swollen),
        points := some (floatRoundedToJsonNum swollen 2) },
      { label := marker.label, value := .str s!"{FloatDecimal.formatInputNumber input.markerReading} {marker.unit}",
        points := some (floatRoundedToJsonNum lab 2) },
      { label := "Avaliação global", value := .str s!"{FloatDecimal.formatInputNumber input.global} mm",
        points := some (floatRoundedToJsonNum global 2) }]
    interpretation :=
      { severity := band.severity
        summary := s!"{marker.title} {displayed.toString}: {band.label} da artrite reumatoide."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use junto com avaliação clínica, duração dos sintomas, tratamento atual e metas treat-to-target de artrite reumatoide."]
        warnings := warningsFor marker }
    extraFields := #[("score", .num displayed), ("activityBand", .str band.code)] }

theorem brazilian_esr_cutoffs (raw : Float) :
    (classify .esr raw = .remission ↔ raw ≤ 2.6) ∧
    (classify .esr raw = .low ↔ ¬ raw ≤ 2.6 ∧ raw ≤ 3.2) ∧
    (classify .esr raw = .moderate ↔ ¬ raw ≤ 2.6 ∧ ¬ raw ≤ 3.2 ∧ raw ≤ 5.1) ∧
    (classify .esr raw = .high ↔ ¬ raw ≤ 2.6 ∧ ¬ raw ≤ 3.2 ∧ ¬ raw ≤ 5.1) := by
  by_cases remission : raw ≤ 2.6 <;> by_cases low : raw ≤ 3.2 <;>
    by_cases moderate : raw ≤ 5.1 <;> simp [classify, remission, low, moderate]

theorem inoue_crp_cutoffs (raw : Float) :
    (classify .crp raw = .remission ↔ raw < 2.3) ∧
    (classify .crp raw = .low ↔ ¬ raw < 2.3 ∧ raw < 2.7) ∧
    (classify .crp raw = .moderate ↔ ¬ raw < 2.3 ∧ ¬ raw < 2.7 ∧ raw ≤ 4.1) ∧
    (classify .crp raw = .high ↔ ¬ raw < 2.3 ∧ ¬ raw < 2.7 ∧ ¬ raw ≤ 4.1) := by
  by_cases remission : raw < 2.3 <;> by_cases low : raw < 2.7 <;>
    by_cases moderate : raw ≤ 4.1 <;> simp [classify, remission, low, moderate]

theorem accepts_marker_iff (marker : Marker) (input : Value) (reading : JsonNum) :
    marker.read input = some reading ↔
      input.getNum? marker.key = some reading ∧ reading.toFloat.isFinite = true ∧
      Float.ofNat marker.minimum ≤ reading.toFloat := by
  simp [Marker.read, Option.filter_eq_some_iff]

theorem band_uses_unrounded_score (marker : Marker) (input : Input) :
    (calculate marker input).tone =
      (classify marker (rawScore
        (0.56 * (Float.ofNat input.tender).sqrt)
        (0.28 * (Float.ofNat input.swollen).sqrt)
        (markerContribution marker input.markerReading.toFloat) (0.014 * input.global.toFloat))).tone := by
  rfl

def verification (marker : Marker) : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      if marker = .crp then "inoue_crp_activity_cutoffs" else "brazilian_esr_activity_cutoffs",
      "finite_marker_and_variant_minimum",
      "classification_before_display_rounding"
    ]
    unverifiedScope := #[
      "Binary64 log and sqrt operations and the error of measurements have no formal error bound.",
      "The measures use 28 joints and omit activity outside this examination. Compare longitudinal values using the same marker and cutoffs."
    ] }

def evaluateJson (marker : Marker) (input : Value) : Value :=
  match parseInput marker input with
  | none => errorEnvelope marker.id clinicalVersion "INVALID_INPUT"
      s!"Informe contagens articulares, {marker.label} em {marker.unit} e avaliação global."
  | some data => okEnvelope marker.id clinicalVersion (verification marker) (calculate marker data).toJson

def evidence (marker : Marker) : ScientificEvidence :=
  let sharedSources : Array EvidenceSource := #[
    { id := "reference-1"
      citation := "Prevoo ML, et al. Development and validation of DAS28. https://pubmed.ncbi.nlm.nih.gov/7818570/"
      url := "https://pubmed.ncbi.nlm.nih.gov/7818570/"
      version := "Arthritis Rheum 1995;38(1):44–48 (PMID 7818570)" },
    { id := "reference-2"
      citation := "Inoue E, et al. Comparison of thresholds for ESR and CRP. https://pmc.ncbi.nlm.nih.gov/articles/PMC1856019/"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC1856019/"
      version := "Ann Rheum Dis 2007;66(3):407–409 (PMC1856019)" },
    { id := "reference-3"
      citation := "Ministério da Saúde. PCDT da Artrite Reumatoide. Portaria Conjunta SAES/SCTIE nº 33/2026."
      url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/a/artrite-reumatoide/view"
      version := "Portaria Conjunta SAES/SCTIE nº 33, 2026-01-19 (anexo atualizado em maio de 2026)" },
    { id := "wells-2009"
      citation := "Wells G, Becker J-C, Teng J, et al. Validation of the 28-joint DAS and EULAR response criteria based on CRP. Ann Rheum Dis. 2009;68:954–960. https://pmc.ncbi.nlm.nih.gov/articles/PMC2674547/"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC2674547/"
      version := "Ann Rheum Dis 2009;68(6):954–960 (PMC2674547)" },
    { id := "das-score-nl"
      citation := "DAS-score.nl. Alternative validated formulae: DAS28(4) and DAS28-CRP(4). https://www.das-score.nl/en/das-and-das28/how-to-meaure-the-das28/how-to-calculate-the-das28/alternative-validated-formulae"
      url := "https://www.das-score.nl/en/das-and-das28/how-to-meaure-the-das28/how-to-calculate-the-das28/alternative-validated-formulae"
      version := "DAS-score.nl, Alternative validated formulae (consultado em 2026-11-21)" }
  ]
  match marker with
  | .esr =>
    { sources := sharedSources
      claims := #[
        { id := "formula-1"
          kind := .formula
          statement := "DAS28-VHS = 0,56√TJC28 + 0,28√SJC28 + 0,70 ln(VHS) + 0,014 avaliação global em mm; VHS deve ser ≥1 mm/h."
          sources := #[
            { sourceId := "reference-3", locator := "Material Suplementar, p. 31, Quadro S1: 0,56×√(dolorosas28) + 0,28×√(edemaciadas28) + 0,70×ln(VHS) + 0,014×EVAp (0 a 100 mm)" },
            { sourceId := "wells-2009", locator := "PMC2674547, Methods: DAS28 (ESR) = 0.56*√(TJC28)+0.28*√(SJC28)+0.014*GH+0.70*ln(ESR)" },
            { sourceId := "das-score-nl", locator := "DAS28(4) = 0.56*sqrt(t28) + 0.28*sqrt(sw28) + 0.70*Ln(ESR) + 0.014*GH" }
          ]
          declarations := #["MedCalc.Calculators.Das28.markerContribution", "MedCalc.Calculators.Das28.rawScore", "MedCalc.Calculators.Das28.Marker.minimum", "MedCalc.Calculators.Das28.Marker.read"]
          theorems := #["MedCalc.Calculators.Das28.accepts_marker_iff"]
          support := .sourceVerified
          notes := "Conferido em 2026-11-21 no Quadro S1 (p. 31) do PDF oficial do PCDT da Artrite Reumatoide 2026, em Wells et al. 2009 (PMC2674547) e em DAS-score.nl. O mínimo técnico VHS ≥1 mm/h preserva o domínio logarítmico não negativo do escore." },
        { id := "classification-1"
          kind := .classification
          statement := "Para VHS, o app segue o PCDT brasileiro: remissão ≤2,6, baixa ≤3,2, moderada ≤5,1 e alta >5,1; o endpoint 2,6 difere da convenção clássica <2,6 e a classificação usa o valor bruto antes do arredondamento."
          sources := #[
            { sourceId := "reference-3", locator := "p. 7, Quadro 2 (linha DAS-28): Remissão ≤ 2,6; Baixa > 2,6–3,2; Moderada > 3,2–5,1; Alta > 5,1" },
            { sourceId := "das-score-nl", locator := "Limiares clássicos DAS28: High >5.1, low <3.2, remission <2.6" }
          ]
          declarations := #["MedCalc.Calculators.Das28.classify", "MedCalc.Calculators.Das28.calculate"]
          theorems := #["MedCalc.Calculators.Das28.brazilian_esr_cutoffs", "MedCalc.Calculators.Das28.band_uses_unrounded_score"]
          support := .sourceVerified
          notes := "Conferido em 2026-11-21 no Quadro 2 (p. 7) do PDF oficial do PCDT da Artrite Reumatoide 2026: o protocolo brasileiro imprime remissão ≤ 2,6 (enquanto DAS-score.nl e Wells et al. 2009 usam < 2,6); a implementação segue o PCDT no ponto exato 2,6 e explicita a divergência." }
      ]
      publicDocs := #[
        { toolId := some "das-28-vhs-artrite-reumatoide"
          method := "DAS28-VHS/ESR de quatro variáveis para atividade da artrite reumatoide, com 28 articulações, VHS e avaliação global do paciente."
          population := "Adultos com artrite reumatoide em acompanhamento. O VHS precisa ser ≥1 mm/h para manter o domínio logarítmico; não há teto clínico artificial no schema."
          variant := "Fórmula DAS28-ESR(4) clássica (Quadro S1 do PCDT 2026; Wells et al. 2009; DAS-score.nl), porém com a convenção brasileira vigente de remissão ≤2,6 (Quadro 2 do PCDT 2026). Esta escolha difere no único ponto exato 2,6 da convenção clássica DAS-score (<2,6)."
          calculation := "DAS28-VHS = 0,56√TJC28 + 0,28√SJC28 + 0,70 ln(VHS mm/h) + 0,014×global(mm). A classificação usa o valor bruto; score e componentes são arredondados a duas casas para exibição."
          thresholds := "Implementação brasileira: ≤2,6 remissão; >2,6–3,2 baixa; >3,2–5,1 moderada; >5,1 alta. O endpoint exato 2,6 é remissão no runtime e no PCDT brasileiro 2026, enquanto fontes DAS/EULAR clássicas usam <2,6."
          interpretation := "Use para seguimento de atividade com o mesmo método ao longo do tempo. O PCDT brasileiro recomenda avaliação regular de atividade e consistência do instrumento usado; o resultado não determina sozinho mudança terapêutica."
          limitations := "O ponto exato 2,6 tem convenções publicadas conflitantes. VHS é influenciado por idade, sexo, anemia e outras condições inflamatórias. O escore omite pés/tornozelos e atividade extra-articular; remissão DAS28 não é sinônimo de remissão Boolean ACR/EULAR."
          inputs := #[
            { label := "Articulações dolorosas entre 28", unit := "contagem inteira 0–28" },
            { label := "Articulações edemaciadas entre 28", unit := "contagem inteira 0–28" },
            { label := "Velocidade de hemossedimentação (VHS/ESR)", unit := "mm/h", notes := some "Mínimo técnico 1 mm/h" },
            { label := "Avaliação global pelo paciente", unit := "VAS 0–100 mm" }
          ]
          sources := #[
            { id := "dasScore"
              reference := .publicContext "DAS-score.nl. How to calculate the DAS28 and alternative validated formulae." (some "https://www.das-score.nl/en/das-and-das28/how-to-meaure-the-das28/how-to-calculate-the-das28")
              role := "definition"
              supports := #["method", "inputs", "calculation", "thresholds", "variant"]
              checkStatus := "relevant-content-checked"
              checkedOn := "2026-10-01"
              checkNote := "Fórmula DAS28-VHS (0,56√tender28 + 0,28√swollen28 + 0,70 ln(ESR) + 0,014 GH) e limiares clássicos (<2,6 remissão; <3,2 baixa; >5,1 alta) conferidos na página oficial." },
            { id := "wells2009"
              reference := .evidence "wells-2009" (some "Wells G, Becker J-C, Teng J, et al. Validation of the 28-joint Disease Activity Score (DAS28) and EULAR response criteria based on C-reactive protein. Ann Rheum Dis. 2009;68(6):954–960.") none
              role := "definition"
              supports := #["method", "inputs", "calculation", "thresholds", "limitations", "variant"]
              checkStatus := "relevant-content-checked"
              checkedOn := "2026-10-01"
              checkNote := "Texto integral PMC2674547 (Methods) conferido: explicita lado a lado DAS28 (CRP) = 0,56√(TJC28) + 0,28√(SJC28) + 0,014×GH + 0,36×ln(CRP+1) + 0,96 (CRP em mg/L) e DAS28 (ESR) = 0,56√(TJC28) + 0,28√(SJC28) + 0,014×GH + 0,70×ln(ESR) (ESR em mm/h, VAS 0–100 mm)." },
            { id := "prevoo1995"
              reference := .evidence "reference-1" (some "Prevoo MLL, van 't Hof MA, Kuper HH, et al. Modified disease activity scores that include twenty-eight-joint counts. Arthritis Rheum. 1995;38:44–48. DOI: 10.1002/art.1780380107.") none
              role := "definition"
              supports := #["method", "population", "limitations"]
              checkStatus := "abstract-checked"
              checkedOn := "2026-10-01"
              checkNote := "Publicação original identificada e resumo conferido para o desenvolvimento dos escores com 28 articulações; a equação de quatro componentes foi conferida em Wells et al. 2009 (PMC2674547), DAS-score.nl e no Quadro S1 do PCDT 2026." },
            { id := "brazilRa2026"
              reference := .publicContext "Ministério da Saúde/Conitec. PCDT da Artrite Reumatoide. Portaria Conjunta SAES/SCTIE nº 33, de 19 de janeiro de 2026 (anexo atualizado em maio de 2026)." (some "https://www.gov.br/saude/pt-br/assuntos/pcdt/a/artrite-reumatoide/@@download/file")
              role := "context"
              supports := #["population", "calculation", "thresholds", "interpretation", "limitations", "variant"]
              checkStatus := "relevant-content-checked"
              checkedOn := "2026-10-01"
              checkNote := "PDF oficial conferido no Quadro 2 (p. 7) e no Material Suplementar, Quadro S1 (p. 31): DAS-28 remissão ≤2,6; baixa >2,6–3,2; moderada >3,2–5,1; alta >5,1 e fórmula 0,56×√(dolorosas28) + 0,28×√(edemaciadas28) + 0,70×ln(VHS) + 0,014×EVAp. Recomenda manter o mesmo instrumento longitudinalmente." }
          ]
          correspondence :=
            { status := "divergence"
              summary := "Fórmula (Quadro S1, p. 31 do PCDT 2026) e limites 3,2/5,1 correspondem ao DAS28 clássico, mas o runtime segue o Quadro 2 (p. 7) do PCDT brasileiro 2026 em 2,6 inclusive para remissão, enquanto a referência clássica (DAS-score.nl e Wells et al. 2009) usa <2,6. A divergência é deliberada e restrita à fronteira exata." }
          discrepancies := #[
            { claim := "O endpoint de remissão é idêntico em todas as referências DAS28-VHS."
              observed := "Runtime/PCDT 2026 (Quadro 2, p. 7): score 2,6 é remissão (≤2,6). DAS-score clássico e Wells et al. 2009 (PMC2674547): remissão exige <2,6, portanto 2,6 entra em baixa atividade."
              sources := #["dasScore", "wells2009", "brazilRa2026"]
              nature := "Diferença de convenção no ponto exato de corte, com potencial para classificação distinta em 2,6."
              humanDecision := "Definir qual convenção deve governar comparações externas/históricas e manter a variante declarada no produto." }
          ] }
      ] }
  | .crp =>
    { sources := sharedSources
      claims := #[
        { id := "formula-1"
          kind := .formula
          statement := "DAS28-PCR mantém os termos articulares/globais e usa 0,36 ln(PCR+1)+0,96; PCR em mg/L deve ser ≥0."
          sources := #[
            { sourceId := "wells-2009", locator := "PMC2674547, Methods: DAS28 (CRP) = 0.56*√(TJC28) + 0.28*√(SJC28) + 0.014*GH + 0.36*ln(CRP+1) + 0.96, com CRP em mg/L" },
            { sourceId := "das-score-nl", locator := "DAS28-CRP(4) = 0.56*sqrt(TJC28) + 0.28*sqrt(SJC28) + 0.36*ln(CRP+1) + 0.014*GH + 0.96" }
          ]
          declarations := #["MedCalc.Calculators.Das28.markerContribution", "MedCalc.Calculators.Das28.rawScore", "MedCalc.Calculators.Das28.Marker.minimum", "MedCalc.Calculators.Das28.Marker.read"]
          theorems := #["MedCalc.Calculators.Das28.accepts_marker_iff"]
          support := .sourceVerified
          notes := "Conferido em 2026-11-21 no texto integral de Wells et al. 2009 (PMC2674547, Methods) e na página oficial DAS-score.nl (Alternative validated formulae)." },
        { id := "classification-1"
          kind := .classification
          statement := "Para PCR, o app usa os cortes Inoue 2,3/2,7/4,1, próprios da variante; classificação usa valor bruto antes de arredondar a apresentação."
          sources := #[
            { sourceId := "reference-2", locator := "PMC1856019, Abstract, Tabela 1, Figura 2 e Resultados (n = 6.729): limiares DAS28-CRP 2,3; 2,7 e 4,1 correspondentes a DAS28-ESR 2,6; 3,2 e 5,1" },
            { sourceId := "reference-3", locator := "p. 7, Quadro 2 e p. 31, Quadro S1: tabela nacional DAS-28 referenciada à fórmula com VHS" }
          ]
          declarations := #["MedCalc.Calculators.Das28.classify", "MedCalc.Calculators.Das28.calculate"]
          theorems := #["MedCalc.Calculators.Das28.inoue_crp_cutoffs", "MedCalc.Calculators.Das28.band_uses_unrounded_score"]
          support := .sourceVerified
          notes := "Conferido em 2026-11-21 no texto integral de Inoue et al. 2007 (PMC1856019): pontos de corte 2,3 (remissão), 2,7 (baixa atividade) e 4,1 (alta atividade) derivados por curvas ROC em 6.729 pacientes. A escolha dos operadores de fronteira (<2,3; <2,7; ≤4,1) sobre o escore bruto preserva os limiares específicos da variante PCR sem misturá-los com o Quadro 2 do PCDT (baseado em VHS)." }
      ]
      publicDocs := #[
        { toolId := some "das-28-pcr-artrite-reumatoide"
          method := "DAS28-CRP de quatro variáveis para quantificar atividade de artrite reumatoide usando 28 articulações, PCR e avaliação global do paciente."
          population := "Adultos com artrite reumatoide em acompanhamento. A ferramenta mede atividade de doença; não estabelece diagnóstico, não pontua pés/tornozelos nem atividade extra-articular e não calcula resposta longitudinal EULAR."
          variant := "DAS28-CRP(4) com +0,96 e ln(PCR+1), combinado com os cortes CRP 2,3/2,7/4,1 de Inoue. O PCDT brasileiro atual fornece uma tabela genérica DAS-28 com 2,6/3,2/5,1 (referenciada à fórmula com VHS no Quadro S1) e não é aplicado ao modo PCR."
          calculation := "DAS28-CRP = 0,56√TJC28 + 0,28√SJC28 + 0,36 ln(PCR mg/L + 1) + 0,014×global(mm) + 0,96. A classificação usa o valor bruto; total e contribuições são arredondados a duas casas apenas para exibição."
          thresholds := "<2,3: remissão; 2,3–<2,7: baixa; 2,7–4,1 inclusive: moderada; >4,1: alta. Esses cortes são específicos de PCR e não devem ser substituídos pelos limites 2,6/3,2/5,1 do DAS28-VHS."
          interpretation := "O score é um índice composto de atividade. Os cortes PCR de Inoue aproximam estados definidos pelo DAS28-VHS, mas o estudo mostra divergência individual, sobretudo em atividade baixa/remissão. Use o mesmo método e unidade longitudinalmente."
          limitations := "Os cortes PCR foram derivados em uma grande coorte japonesa e os autores pedem cautela de transportabilidade. PCR e VHS não são escalas intercambiáveis. O DAS28 omite pés/tornozelos, pode divergir de SDAI/CDAI e a “remissão” do score não equivale automaticamente à remissão Boolean ACR/EULAR."
          inputs := #[
            { label := "Articulações dolorosas entre 28", unit := "contagem inteira 0–28" },
            { label := "Articulações edemaciadas entre 28", unit := "contagem inteira 0–28" },
            { label := "Proteína C reativa", unit := "mg/L", notes := some "Não inserir mg/dL sem conversão externa ×10" },
            { label := "Avaliação global pelo paciente", unit := "VAS 0–100 mm" }
          ]
          sources := #[
            { id := "dasScoreCrp"
              reference := .evidence "das-score-nl" (some "DAS-score.nl. Alternative validated formulae: DAS28-CRP(4).") none
              role := "definition"
              supports := #["method", "inputs", "calculation", "variant"]
              checkStatus := "relevant-content-checked"
              checkedOn := "2026-10-01"
              checkNote := "Fórmula DAS28-CRP(4) conferida na página oficial: 0,56√TJC28 + 0,28√SJC28 + 0,36 ln(CRP+1) + 0,014 GH + 0,96." },
            { id := "wells2009"
              reference := .evidence "wells-2009" (some "Wells G, Becker J-C, Teng J, et al. Validation of the 28-joint Disease Activity Score (DAS28) and EULAR response criteria based on C-reactive protein. Ann Rheum Dis. 2009;68(6):954–960.") none
              role := "definition"
              supports := #["method", "inputs", "calculation", "thresholds", "limitations", "variant"]
              checkStatus := "relevant-content-checked"
              checkedOn := "2026-10-01"
              checkNote := "Texto integral PMC2674547 (Methods) conferido: explicita lado a lado DAS28 (CRP) = 0,56√(TJC28) + 0,28√(SJC28) + 0,014×GH + 0,36×ln(CRP+1) + 0,96 (CRP em mg/L) e DAS28 (ESR) = 0,56√(TJC28) + 0,28√(SJC28) + 0,014×GH + 0,70×ln(ESR) (ESR em mm/h, VAS 0–100 mm)." },
            { id := "inoue2007"
              reference := .evidence "reference-2" (some "Inoue E, Yamanaka H, Hara M, Tomatsu T, Kamatani N. Comparison of DAS28-ESR and DAS28-CRP threshold values. Ann Rheum Dis. 2007;66:407–409. DOI: 10.1136/ard.2006.054205.") none
              role := "definition"
              supports := #["population", "thresholds", "interpretation", "limitations", "variant"]
              checkStatus := "relevant-content-checked"
              checkedOn := "2026-10-01"
              checkNote := "Texto integral PMC1856019 (Tabela 1, Figura 2 e Resultados em 6.729 pacientes japoneses) conferido: pontos de corte DAS28-CRP 2,3 / 2,7 / 4,1 (estimativas ROC 2,32 / 2,67 / 4,09) correspondentes aos limiares DAS28-ESR 2,6 / 3,2 / 5,1; autores alertam para variabilidade e transportabilidade." },
            { id := "prevoo1995"
              reference := .evidence "reference-1" (some "Prevoo MLL, van 't Hof MA, Kuper HH, et al. Modified disease activity scores that include twenty-eight-joint counts. Arthritis Rheum. 1995;38:44–48. DOI: 10.1002/art.1780380107.") none
              role := "definition"
              supports := #["method", "population", "limitations"]
              checkStatus := "abstract-checked"
              checkedOn := "2026-10-01"
              checkNote := "Publicação original identificada e resumo conferido para o desenvolvimento dos escores com 28 articulações; a equação de quatro componentes foi conferida em Wells et al. 2009 (PMC2674547), DAS-score.nl e no Quadro S1 do PCDT 2026." },
            { id := "brazilRa2026"
              reference := .publicContext "Ministério da Saúde/Conitec. PCDT da Artrite Reumatoide. Portaria Conjunta SAES/SCTIE nº 33, de 19 de janeiro de 2026 (anexo atualizado em maio de 2026)." (some "https://www.gov.br/saude/pt-br/assuntos/pcdt/a/artrite-reumatoide/@@download/file")
              role := "context"
              supports := #["population", "calculation", "thresholds", "interpretation", "limitations", "variant"]
              checkStatus := "relevant-content-checked"
              checkedOn := "2026-10-01"
              checkNote := "PDF oficial conferido no Quadro 2 (p. 7) e no Material Suplementar, Quadro S1 (p. 31): DAS-28 remissão ≤2,6; baixa >2,6–3,2; moderada >3,2–5,1; alta >5,1 e fórmula 0,56×√(dolorosas28) + 0,28×√(edemaciadas28) + 0,70×ln(VHS) + 0,014×EVAp. Recomenda manter o mesmo instrumento longitudinalmente." }
          ]
          correspondence :=
            { status := "matched"
              summary := "A fórmula corresponde ao DAS28-CRP(4) validado (Wells et al. 2009, PMC2674547; DAS-score.nl) e as bandas correspondem aos cortes específicos de Inoue et al. 2007 (PMC1856019). A diferença frente à tabela genérica brasileira (baseada em VHS no Quadro S1) é explicitamente uma escolha de variante, não uma mistura silenciosa de marcadores." } }
      ] }

def descriptor (marker : Marker) : CalculatorDescriptor :=
  { id := marker.id
    name := marker.title
    category := "rheumatology-dermatology"
    description := s!"Atividade da artrite reumatoide com {marker.label} e exame de 28 articulações"
    clinicalVersion := clinicalVersion
    verification := verification marker
    references := #[
      "Prevoo ML, et al. Development and validation of DAS28. https://pubmed.ncbi.nlm.nih.gov/7818570/",
      "Inoue E, et al. Comparison of thresholds for ESR and CRP. https://pmc.ncbi.nlm.nih.gov/articles/PMC1856019/",
      "Ministério da Saúde. PCDT da Artrite Reumatoide. Portaria Conjunta SAES/SCTIE nº 33/2026.",
      "Wells G, Becker J-C, Teng J, et al. Validation of the 28-joint DAS and EULAR response criteria based on CRP. Ann Rheum Dis. 2009;68:954–960. https://pmc.ncbi.nlm.nih.gov/articles/PMC2674547/",
      "DAS-score.nl. Alternative validated formulae: DAS28(4) and DAS28-CRP(4). https://www.das-score.nl/en/das-and-das28/how-to-meaure-the-das28/how-to-calculate-the-das28/alternative-validated-formulae"
    ]
    inputSchemaJson := Schema.object #[
      ("tenderJointCount28", jointRange.schema true), ("swollenJointCount28", jointRange.schema true),
      (marker.key, .obj #[("type", .str "number"), ("minimum", Value.ofNat marker.minimum)]),
      ("patientGlobalMm", globalRange.schema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", Schema.number), ("activityBand", Schema.stringEnum (#[Band.remission, .low, .moderate, .high].map Band.code))
    ]
    evaluate := evaluateJson marker }

end MedCalc.Calculators.Das28
