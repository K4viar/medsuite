module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.RevisedGeneva

open MedCalc.Json MedCalc.Types

def calculatorId := "revised-geneva"
def clinicalVersion := "1.1.0"

inductive Variant where
  | revised | simplified
  deriving DecidableEq

def Variant.key : Variant → String
  | .revised => "revised" | .simplified => "simplified"

def Variant.label : Variant → String
  | .revised => "Revisado" | .simplified => "Simplificado"

structure Input where
  age : Nat
  heartRate : Nat
  previousVte : Bool
  surgeryOrFracture : Bool
  activeCancer : Bool
  unilateralLegPain : Bool
  hemoptysis : Bool
  deepVeinPainAndEdema : Bool

def Variant.weight (variant : Variant) (revised simplified : Nat) : Nat :=
  match variant with
  | .revised => revised
  | .simplified => simplified

def heartRatePoints (variant : Variant) (rate : Nat) : Nat :=
  if rate ≥ 95 then variant.weight 5 2
  else if rate ≥ 75 then variant.weight 3 1 else 0

def contributions (variant : Variant) (input : Input) : Array (String × Nat) :=
  let pts (condition : Bool) (revised simplified : Nat) := if condition then variant.weight revised simplified else 0
  #[
    ("Idade >65 anos", pts (input.age > 65) 1 1),
    ("TEP ou TVP prévia", pts input.previousVte 3 1),
    ("Cirurgia ou fratura recente", pts input.surgeryOrFracture 2 1),
    ("Neoplasia ativa ou curada há menos de um ano", pts input.activeCancer 2 1),
    ("Dor unilateral em membro inferior", pts input.unilateralLegPain 3 1),
    ("Hemoptise", pts input.hemoptysis 2 1),
    ("Frequência cardíaca", heartRatePoints variant input.heartRate),
    ("Dor à palpação venosa profunda e edema unilateral", pts input.deepVeinPainAndEdema 4 1)
  ]

def score (variant : Variant) (input : Input) : Nat :=
  (contributions variant input).foldl (fun n item => n + item.2) 0

theorem heart_rate_groups (v : Variant) (hr : Nat) :
    (hr < 75 → heartRatePoints v hr = 0) ∧
    (75 ≤ hr ∧ hr < 95 → heartRatePoints v hr = v.weight 3 1) ∧
    (95 ≤ hr → heartRatePoints v hr = v.weight 5 2) := by
  by_cases high : 95 ≤ hr <;> by_cases middle : 75 ≤ hr <;>
    simp [heartRatePoints, high, middle] <;> (intros; omega)

theorem score_bounds (input : Input) :
    score .revised input ≤ 22 ∧ score .simplified input ≤ 9 := by
  cases input with
  | mk age hr vte surgery cancer pain blood edema =>
    have nonneg (b : Bool) (points : Nat) : (if b then points else 0) ≤ points := by cases b <;> simp
    have b1 := nonneg vte 3
    have b2 := nonneg surgery 2
    have b3 := nonneg cancer 2
    have b4 := nonneg pain 3
    have b5 := nonneg blood 2
    have b6 := nonneg edema 4
    have b7 := nonneg vte 1
    have b8 := nonneg surgery 1
    have b9 := nonneg cancer 1
    have b10 := nonneg pain 1
    have b11 := nonneg blood 1
    have b12 := nonneg edema 1
    by_cases older : age > 65 <;> by_cases high : hr ≥ 95 <;> by_cases middle : hr ≥ 75 <;>
      simp [score, contributions, heartRatePoints, Variant.weight, older, high, middle] <;> omega

private def lowBand (v : Variant) : ScoreBand :=
  ⟨v.key ++ "-low", "Baixa", 0, v.weight 3 1, .info, none⟩

private def intermediateBand (v : Variant) : ScoreBand :=
  ⟨v.key ++ "-intermediate", "Intermediária", v.weight 4 2, v.weight 10 4, .warning, none⟩

private def highBand (v : Variant) : ScoreBand :=
  ⟨v.key ++ "-high", "Alta", v.weight 11 5, v.weight 22 9, .danger, none⟩

private def unlikelyBand (v : Variant) : ScoreBand :=
  ⟨v.key ++ "-unlikely", "TEP improvável", 0, v.weight 5 2, .info, none⟩

private def likelyBand (v : Variant) : ScoreBand :=
  ⟨v.key ++ "-likely", "TEP provável", v.weight 6 3, v.weight 22 9, .warning, none⟩

def threeBands (v : Variant) : Array ScoreBand := #[lowBand v, intermediateBand v, highBand v]

def twoBands (v : Variant) : Array ScoreBand := #[unlikelyBand v, likelyBand v]

def threeTier (v : Variant) (n : Nat) : ScoreBand :=
  if n ≥ (highBand v).min then highBand v
  else if n ≥ (intermediateBand v).min then intermediateBand v else lowBand v

def twoTier (v : Variant) (n : Nat) : ScoreBand :=
  if n ≥ (likelyBand v).min then likelyBand v else unlikelyBand v

theorem two_tier_cutoff (v : Variant) (n : Nat) :
    (twoTier v n).key = v.key ++ "-likely" ↔ v.weight 6 3 ≤ n := by
  cases v <;> simp [twoTier, likelyBand, unlikelyBand, Variant.weight, Variant.key] <;> split <;> simp_all

theorem three_tier_boundaries (v : Variant) (n : Nat) :
    ((threeTier v n).key = v.key ++ "-low" ↔ n < v.weight 4 2) ∧
    ((threeTier v n).key = v.key ++ "-intermediate" ↔ v.weight 4 2 ≤ n ∧ n < v.weight 11 5) ∧
    ((threeTier v n).key = v.key ++ "-high" ↔ v.weight 11 5 ≤ n) := by
  by_cases high : v.weight 11 5 ≤ n <;> by_cases mid : v.weight 4 2 ≤ n <;>
    cases v <;> simp_all [threeTier, lowBand, intermediateBand, highBand, Variant.weight, Variant.key] <;>
    (try omega) <;> (split <;> simp_all) <;> (try omega) <;> (split <;> simp_all <;> omega)

private def criterionFields : Array String :=
  #["previousVte", "surgeryOrFracture", "activeCancer", "unilateralLegPain", "hemoptysis", "deepVeinPainAndEdema"]

def parseInput (json : Value) : Option (Variant × Option Input × Option Bool) := do
  let .obj _ := json | none
  let variant ← match json.getStr? "variant" with
    | some "revised" => some Variant.revised
    | some "simplified" => some Variant.simplified
    | _ => none
  let age ← json.readOptional "ageYears" fun v k => do
    let n ← v.getNat? k
    if 18 ≤ n then some n else none
  let hr ← json.readOptional "heartRateBpm" fun v k => do
    let n ← v.getNat? k
    if n > 0 then some n else none
  let unstable ← json.readOptional "hemodynamicallyUnstable" Value.getBool?
  let criteria ← criterionFields.mapM fun key => json.readOptional key Value.getBool?
  let input : Option Input := do
    return ⟨← age, ← hr, ← criteria[0]?.join, ← criteria[1]?.join,
      ← criteria[2]?.join, ← criteria[3]?.join, ← criteria[4]?.join, ← criteria[5]?.join⟩
  return (variant, input, unstable)

def calculate (variant : Variant) (input : Option Input) (unstable : Option Bool) : SimpleClinicalResult :=
  let stableInput := if unstable == some false then input else none
  let result := stableInput.map (score variant)
  let three := result.map (threeTier variant)
  let two := result.map (twoTier variant)
  let urgent := unstable == some true
  let status := if urgent then "unstable" else if result.isSome then "scored" else "incomplete"
  { title := "Escore de Genebra " ++ variant.label
    value := .str (if urgent then "Avaliação urgente" else (result.map fun n => s!"{n} pontos").getD "Incompleto")
    tone := if urgent then .danger else (three.map (·.tone)).getD .info
    metrics := do
      let a ← three
      let b ← two
      return #[⟨"Probabilidade em três faixas", .str a.label, none⟩, ⟨"Probabilidade em duas faixas", .str b.label, none⟩]
    breakdown := stableInput.map fun data =>
      (contributions variant data).map fun (label, points) =>
        {label, value := .num (JsonNum.ofNat points), points := some (JsonNum.ofNat points)}
    interpretation := {
      severity := if urgent then .critical else match three.map ScoreBand.tone with
        | some Tone.danger => .high
        | some Tone.warning => .moderate
        | some _ => .low
        | none => .none
      summary := if urgent then "A instabilidade hemodinâmica exige avaliação urgente na suspeita de TEP."
        else if unstable.isNone then "Confirme a ausência de instabilidade hemodinâmica para calcular o escore."
        else if result.isNone then "Informe idade, frequência cardíaca e presença ou ausência de cada achado."
        else "O escore estima a probabilidade clínica pré-teste de TEP agudo."
      recommendationLevel := if urgent then .urgent else .consider
      recommendations := if urgent then #["Siga a via de urgência para suspeita de TEP com instabilidade hemodinâmica."]
        else #["Integre o escore à avaliação clínica e à estratégia diagnóstica adotada no serviço."]
      warnings := (if unstable.isNone then #[⟨.caution, "Estabilidade hemodinâmica não informada."⟩] else #[]) ++
        #[⟨.info, "O escore isolado não confirma nem exclui TEP."⟩] }
    extraFields := #[
      ("status", .str status), ("variant", .str variant.key), ("score", (result.map Value.ofNat).getD .null),
      ("threeTier", (three.map fun b => .str b.key).getD .null),
      ("twoTier", (two.map fun b => .str b.key).getD .null)
    ] }

def references : Array EvidenceSource := #[
  ⟨"legal", "Le Gal G et al. Ann Intern Med. 2006;144:165–171.", "https://pubmed.ncbi.nlm.nih.gov/16461960/", "2006", none⟩,
  ⟨"klok", "Klok FA et al. Arch Intern Med. 2008;168:2131–2136.", "https://jamanetwork.com/journals/jamainternalmedicine/fullarticle/414578", "2008", none⟩,
  ⟨"esc", "2019 ESC Guidelines for the diagnosis and management of acute pulmonary embolism. Eur Heart J. 2020;41:543–603.", "https://academic.oup.com/eurheartj/article/41/4/543/5556136", "2019", none⟩,
  ⟨"sbc", "Diretriz Conjunta sobre Tromboembolismo Venoso. Arq Bras Cardiol. 2022;118:797–857.", "https://abccardiol.org/wp-content/uploads/articles_xml/0066-782X-abc-118-04-0797/0066-782X-abc-118-04-0797.x95083.pdf", "2022", none⟩
]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "weights", kind := .formula
        statement := "O escore revisado soma até 22 pontos e o simplificado até 9. A frequência cardíaca contribui com uma faixa por vez."
        sources := #[⟨"klok", "Tabela 1 e Métodos, simplificação"⟩, ⟨"esc", "Tabela 5, versões original e simplificada"⟩]
        declarations := #["MedCalc.Calculators.RevisedGeneva.contributions", "MedCalc.Calculators.RevisedGeneva.heartRatePoints"]
        theorems := #["MedCalc.Calculators.RevisedGeneva.heart_rate_groups", "MedCalc.Calculators.RevisedGeneva.score_bounds"]
        support := .sourceVerified
        notes := "Os pesos da faixa ≥95 bpm são 5/2 na Tabela 5 da ESC. Os incrementos adicionais de Klok são 2/1 sobre a faixa de ≥75." },
      { id := "probability", kind := .classification
        statement := "Revisado: três faixas 0–3/4–10/11–22, duas faixas 0–5/6–22. Simplificado: três faixas 0–1/2–4/5–9, duas faixas 0–2/3–9."
        sources := #[⟨"esc", "Tabela 5, Clinical probability"⟩, ⟨"klok", "Resultados, classificação e ponto de corte dicotômico"⟩]
        declarations := #["MedCalc.Calculators.RevisedGeneva.threeTier", "MedCalc.Calculators.RevisedGeneva.twoTier"]
        theorems := #["MedCalc.Calculators.RevisedGeneva.three_tier_boundaries", "MedCalc.Calculators.RevisedGeneva.two_tier_cutoff"]
        support := .sourceVerified
        notes := "A tabela da ESC distingue as duas apresentações dentro de cada versão. Klok descreve o corte ≥3 para TEP provável no simplificado." },
      { id := "stability", kind := .recommendation
        statement := "Instabilidade hemodinâmica na suspeita de TEP requer a via diagnóstica urgente."
        sources := #[⟨"esc", "Seção 7.1 e Figuras 4–5, avaliação com ou sem instabilidade"⟩]
        declarations := #["MedCalc.Calculators.RevisedGeneva.calculate"]
        support := .sourceVerified
        notes := "A diretriz separa o algoritmo de instabilidade da avaliação de probabilidade em pacientes estáveis." },
      { id := "form", kind := .implementation
        statement := "O usuário escolhe uma versão e vê as duas interpretações. Os critérios aguardam respostas explícitas."
        sources := #[]
        declarations := #["MedCalc.Calculators.RevisedGeneva.parseInput", "MedCalc.Calculators.RevisedGeneva.calculate"]
        support := .projectDecision
        notes := "Uma omissão não pontua como ausência. O escore exige ausência explícita de instabilidade. Instabilidade confirmada aciona a via urgente mesmo com os demais dados ausentes." }
    ]
    publicDocs := #[{
      toolId := some calculatorId
      claimIds := #["weights", "probability", "stability", "form"]
      method := "Escore de Genebra para estimar probabilidade pré-teste de TEP."
      population := "Adultos com suspeita de TEP agudo e estabilidade hemodinâmica."
      variant := "Genebra revisado de Le Gal 2006 e revisado simplificado de Klok 2008."
      inputs := #[
        ⟨"Instabilidade hemodinâmica", "sim/não", some "Confirme ausência antes de pontuar. Uma resposta em branco mantém a avaliação incompleta."⟩,
        ⟨"Idade e frequência cardíaca", "anos completos e bpm", none⟩,
        ⟨"TEP/TVP prévia, cirurgia ou fratura, neoplasia, dor unilateral, hemoptise, palpação e edema", "sim/não", none⟩]
      calculation := "Some os pesos da versão selecionada. Para frequência cardíaca <75, 75–94 e ≥95 bpm, use 0/3/5 na revisada ou 0/1/2 na simplificada."
      thresholds := "Revisado: baixa 0–3, intermediária 4–10, alta 11–22, TEP provável ≥6. Simplificado: baixa 0–1, intermediária 2–4, alta 5–9, TEP provável ≥3."
      interpretation := "As apresentações em duas e três faixas estimam probabilidade pré-teste e devem ser integradas ao fluxo diagnóstico."
      limitations := "Instabilidade hemodinâmica exige avaliação urgente. A ausência precisa ser confirmada antes de emitir as faixas. O escore isolado não confirma nem exclui TEP."
      sources := #[
        ⟨"legal", .evidence "legal" none none, "definition", #["method", "population"], "abstract-checked", "2026-11-22", "Estudo de desenvolvimento e validação do escore revisado."⟩,
        ⟨"klok", .evidence "klok" none none, "definition", #["variant", "calculation", "thresholds"], "relevant-content-checked", "2026-11-22", "Tabela 1 e resultados definem a simplificação e as duas apresentações."⟩,
        ⟨"esc", .evidence "esc" none none, "definition", #["calculation", "thresholds", "limitations"], "relevant-content-checked", "2026-11-22", "Tabela 5 publica os pesos finais e as faixas."⟩,
        ⟨"sbc", .evidence "sbc" none none, "context", #["thresholds"], "relevant-content-checked", "2026-11-22", "Quadros 4–6 consultados na especificação Wave 4."⟩]
      correspondence := ⟨"matched", "Pesos finais e interpretações reproduzem a Tabela 5 da ESC."⟩
    }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["score-bounds", "exclusive-heart-rate-groups", "three-tier-boundaries", "two-tier-cutoffs"],
    #["A probabilidade e a aplicabilidade dependem dos achados e do contexto clínico."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some (variant, input, unstable) =>
    okEnvelope calculatorId clinicalVersion verification (calculate variant input unstable).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Revise a versão e as entradas para adultos."

def descriptor : CalculatorDescriptor :=
  let intMin n := Value.obj #[("type", .str "integer"), ("minimum", Value.ofNat n)]
  let scoreBands := threeBands .revised ++ twoBands .revised ++ threeBands .simplified ++ twoBands .simplified
  let tierSchema := fun bands : Array ScoreBand =>
    Value.obj #[("enum", .arr ((bands.map fun b => Value.str b.key).push .null))]
  { id := calculatorId, name := "Genebra revisado e simplificado", category := "thrombosis-bleeding"
    description := "Probabilidade pré-teste de TEP em duas ou três faixas, nas versões revisada e simplificada."
    clinicalVersion := clinicalVersion, verification := verification
    references := references.map (·.citation)
    inputSchemaJson := Schema.object #[("variant", Schema.stringEnum #["revised", "simplified"])] (#[
      ("ageYears", intMin 18), ("heartRateBpm", intMin 1), ("hemodynamicallyUnstable", Schema.boolean)
    ] ++ (criterionFields.map fun key => (key, Schema.boolean)))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("status", Schema.stringEnum #["scored", "incomplete", "unstable"]), ("variant", Schema.stringEnum #["revised", "simplified"]),
      ("score", .obj #[("type", .arr #[.str "integer", .str "null"])]),
      ("threeTier", tierSchema (threeBands .revised ++ threeBands .simplified)),
      ("twoTier", tierSchema (twoBands .revised ++ twoBands .simplified))] Schema.string
    scoreBands := scoreBands
    evaluate := evaluateJson }

end MedCalc.Calculators.RevisedGeneva
