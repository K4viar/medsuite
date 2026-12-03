module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.KdigoAki

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "kdigo-aki"
def clinicalVersion := "2.1.0"

private def threeTenths := ExactRat.ofJsonNum (JsonNum.ofScaled 3 1)
private def half := ExactRat.ofJsonNum (JsonNum.ofScaled 5 1)
def oneAndHalf := ExactRat.ofJsonNum (JsonNum.ofScaled 15 1)

structure CreatinineSample where
  mgDl : ExactRat
  collectedAtUnixMinute : Int

def CreatinineSample.parse (json : Value) : Option CreatinineSample := do
  return ⟨← readPositive json "mgDl", ← json.getInt? "collectedAtUnixMinute"⟩

def CreatinineSample.schema : Value := Schema.object #[
  ("mgDl", Schema.positive), ("collectedAtUnixMinute", .obj #[
    ("type", .str "integer"), ("description", .str "Data/hora de coleta em minutos desde 1970-01-01T00:00:00Z.")
  ])]

structure UrineWindow where
  rate : ExactRat
  hours : ExactRat

def UrineWindow.parse (json : Value) : Option UrineWindow := do
  let hours ← readPositive json "hours"
  let rate ← match json.getField? "rateMlKgH", json.getField? "volumeMl", json.getField? "weightKg" with
    | some _, none, none => readNonnegative json "rateMlKgH"
    | none, some _, some _ => do
      let volume ← readNonnegative json "volumeMl"
      let weight ← readPositive json "weightKg"
      volume.div? (weight.mul hours)
    | _, _, _ => none
  return ⟨rate, hours⟩

def UrineWindow.schema : Value := .obj #[("oneOf", .arr #[
  Schema.object #[("hours", Schema.positive), ("rateMlKgH", Schema.nonnegative)],
  Schema.object #[("hours", Schema.positive), ("volumeMl", Schema.nonnegative), ("weightKg", Schema.positive)]
])]

structure Input where
  baseline : Option CreatinineSample
  current : Option CreatinineSample
  recent : Option CreatinineSample
  riseKnownWithinSevenDays : Option Bool
  priorQualifyingCreatinineRise : Option Bool
  urine : List UrineWindow
  startedKrtForAki : Option Bool
  age : Option Nat
  pediatricEgfr : Option ExactRat
  pediatricEgfrDeclined : Option Bool

def parseInput (json : Value) : Option Input := do
  let .obj _ := json | none
  let readSample := fun v k => (Value.getField? v k).bind CreatinineSample.parse
  let baseline ← json.readOptional "baselineCreatinine" readSample
  let current ← json.readOptional "currentCreatinine" readSample
  let recent ← json.readOptional "recentCreatinine" readSample
  if current.any (fun now =>
    baseline.any (fun m => m.collectedAtUnixMinute ≥ now.collectedAtUnixMinute) ||
    recent.any (fun m => m.collectedAtUnixMinute ≥ now.collectedAtUnixMinute)) then none
  else
    let urine ← json.readOptional "urineWindows" fun v k => do
      let .arr windows ← v.getField? k | none
      windows.toList.mapM UrineWindow.parse
    return ⟨baseline, current, recent,
      ← json.readOptional "riseKnownWithinSevenDays" Value.getBool?,
      ← json.readOptional "priorQualifyingCreatinineRise" Value.getBool?,
      urine.getD [],
      ← json.readOptional "startedKrtForAki" Value.getBool?,
      ← json.readOptional "ageYears" Value.getNat?,
      ← json.readOptional "pediatricEgfrMlMin173m2" readNonnegative,
      ← json.readOptional "pediatricEgfrDeclined" Value.getBool?⟩

def inWindow (earlier current : CreatinineSample) (hours : Nat) : Bool :=
  let minutes := current.collectedAtUnixMinute - earlier.collectedAtUnixMinute
  0 < minutes && minutes ≤ Int.ofNat (hours * 60)

def relativeRise (baseline current : ExactRat) (ratio : ExactRat) : Bool :=
  current.ge (baseline.mul ratio)

def absoluteRise (earlier current : ExactRat) : Bool :=
  (current.sub earlier).ge threeTenths

private def timedBaseline (input : Input) (now : CreatinineSample) : Option CreatinineSample :=
  input.baseline.filter fun baseline => inWindow baseline now 168 || input.riseKnownWithinSevenDays == some true

private def timedRatioReference (input : Input) (now : CreatinineSample) : Option CreatinineSample :=
  timedBaseline input now <|> input.recent.filter (inWindow · now 168)

def relativeCriterion (input : Input) : Option Bool := do
  let now ← input.current
  let reference ← timedRatioReference input now
  return relativeRise reference.mgDl now.mgDl oneAndHalf

def absoluteCriterion (input : Input) : Option Bool := do
  let now ← input.current
  let candidates := [input.baseline, input.recent].filterMap id |>.filter (inWindow · now 48)
  if candidates.isEmpty then none
  else some (candidates.any fun earlier => absoluteRise earlier.mgDl now.mgDl)

def creatinineStage (input : Input) : Option Nat := do
  let now ← input.current
  let rel := relativeCriterion input
  let abs := absoluteCriterion input
  let priorRise := input.priorQualifyingCreatinineRise == some true
  let hasAcuteRise := rel == some true || abs == some true
  let documentedRise := hasAcuteRise || priorRise
  let ratioStage (reference : Option CreatinineSample) := (reference.map fun earlier =>
    if relativeRise earlier.mgDl now.mgDl (.ofNat 3) then 3
    else if relativeRise earlier.mgDl now.mgDl (.ofNat 2) then 2
    else if relativeRise earlier.mgDl now.mgDl oneAndHalf then 1 else 0).getD 0
  let timedStage := ratioStage (timedRatioReference input now)
  let stageByRelative := if documentedRise then max timedStage (ratioStage input.baseline) else timedStage
  if documentedRise && now.mgDl.ge (.ofNat 4) then some 3
  else if stageByRelative > 0 then some stageByRelative
  else if abs == some true || (priorRise && input.baseline.any (fun earlier => absoluteRise earlier.mgDl now.mgDl)) then some 1
  else if ((timedBaseline input now).isSome && rel == some false && abs == some false) ||
    (input.baseline.isSome && priorRise) then some 0
  else none

def maxConsecutiveHours (windows : List UrineWindow) (below : UrineWindow → Bool) : ExactRat :=
  (windows.foldl (fun (run, longest) window =>
    if below window then
      let next := run.add window.hours
      (next, if next.gt longest then next else longest)
    else (.ofNat 0, longest)) (ExactRat.ofNat 0, ExactRat.ofNat 0)).2

def stageByUrineHours (oliguria severeOliguria anuria : ExactRat) : Nat :=
  if severeOliguria.ge (.ofNat 24) || anuria.ge (.ofNat 12) then 3
  else if oliguria.ge (.ofNat 12) then 2
  else if oliguria.ge (.ofNat 6) then 1
  else 0

def urineStage (windows : List UrineWindow) : Option Nat :=
  let observed := windows.foldl (fun sum window => ExactRat.add sum window.hours) (ExactRat.ofNat 0)
  let stage := stageByUrineHours
    (maxConsecutiveHours windows (fun window => window.rate.lt half))
    (maxConsecutiveHours windows (fun window => window.rate.lt threeTenths))
    (maxConsecutiveHours windows (fun window => window.rate.num == 0))
  if observed.ge (.ofNat 6) then some stage else none

def pediatricStage (input : Input) : Option Nat := do
  let age ← input.age
  if age ≥ 18 then return 0
  let declined ← input.pediatricEgfrDeclined
  if !declined then return 0
  let value ← input.pediatricEgfr
  return if value.lt (.ofNat 35) then 3 else 0

def worstStage (creatinine urine krt pediatric : Option Nat) : Nat :=
  max (max (creatinine.getD 0) (urine.getD 0)) (max (krt.getD 0) (pediatric.getD 0))

theorem worst_stage_dominates_all_paths (c u k p : Option Nat) :
    c.getD 0 ≤ worstStage c u k p ∧ u.getD 0 ≤ worstStage c u k p ∧
    k.getD 0 ≤ worstStage c u k p ∧ p.getD 0 ≤ worstStage c u k p := by
  unfold worstStage
  omega

theorem exact_urine_duration_boundaries :
    stageByUrineHours (.ofNat 6) (.ofNat 0) (.ofNat 0) = 1 ∧
    stageByUrineHours (.ofNat 12) (.ofNat 0) (.ofNat 0) = 2 ∧
    stageByUrineHours (.ofNat 24) (.ofNat 24) (.ofNat 0) = 3 ∧
    stageByUrineHours (.ofNat 12) (.ofNat 12) (.ofNat 12) = 3 := by decide

theorem stable_creatinine_four_not_a_rise :
    absoluteRise (.ofNat 4) (.ofNat 4) = false ∧
    relativeRise (.ofNat 4) (.ofNat 4) oneAndHalf = false := by decide

theorem four_mg_dl_with_documented_creatinine_rise (input : Input) (now : CreatinineSample)
    (current : input.current = some now) (atLeastFour : now.mgDl.ge (.ofNat 4) = true)
    (rise : relativeCriterion input == some true || absoluteCriterion input == some true ||
      input.priorQualifyingCreatinineRise == some true) :
    creatinineStage input = some 3 := by
  simp [creatinineStage, current, atLeastFour, rise]

def scoreBands : Array ScoreBand := #[
  ⟨"stage-0", "Sem critério nas vias avaliadas", 0, 0, .info, none⟩,
  ⟨"stage-1", "Estágio 1", 1, 1, .warning, none⟩,
  ⟨"stage-2", "Estágio 2", 2, 2, .rose, none⟩,
  ⟨"stage-3", "Estágio 3", 3, 3, .danger, none⟩]

def completedStage (stage : Nat) (complete : Bool) : Option Nat :=
  if stage > 0 || complete then some stage else none

theorem missing_paths_never_imply_zero (complete : Bool) :
    completedStage 0 complete = some 0 ↔ complete = true := by cases complete <;> decide

def calculate (input : Input) : SimpleClinicalResult :=
  let creat := creatinineStage input
  let urine := urineStage input.urine
  let krt := input.startedKrtForAki.map (fun started => if started then 3 else 0)
  let ped := pediatricStage input
  let worst := worstStage creat urine krt ped
  let complete := creat.isSome && urine.isSome && krt.isSome && ped.isSome
  let minimum := worst > 0 && worst < 3 && (!complete || input.baseline.isNone)
  let stage := completedStage worst complete
  let status := if stage.isNone then "indeterminate" else if minimum then "minimum" else "classified"
  let stageLabel (n : Nat) := if n == 0 then "Sem critério nas medições atuais" else s!"Estágio {n}"
  let metric (label : String) (value : Option Nat) : ResultMetric :=
    ⟨label, .str ((value.map stageLabel).getD "Não avaliada"), none⟩
  { title := "KDIGO 2012 · LRA"
    value := .str (if minimum then s!"Pelo menos estágio {worst}" else (stage.map stageLabel).getD "Indeterminado")
    tone := ((scoreBands[worst]?).map (·.tone)).getD .info
    metrics := some #[metric "Via da creatinina" creat, metric "Via da diurese" urine,
      metric "Terapia renal substitutiva por LRA" krt,
      if input.age.any (· ≥ 18) then ⟨"Via pediátrica da TFGe", .str "Não aplicável", none⟩
      else metric "Via pediátrica da TFGe" ped]
    interpretation := {
      severity := if worst == 3 then .high else if worst == 2 then .moderate else if worst == 1 then .low else .none
      summary := if stage.isNone then "Nenhuma via disponível confirmou LRA. Faltam dados para avaliar todas as vias aplicáveis."
        else if minimum then "O maior estágio demonstrado é um mínimo. Dados pendentes podem elevar o estágio."
        else if worst == 0 then "As vias aplicáveis informadas não preencheram critérios de LRA nesta avaliação."
        else "O estágio corresponde ao critério de maior gravidade atingido nas vias avaliadas."
      recommendationLevel := .consider
      recommendations := #["Integre o estadiamento à avaliação clínica e acompanhe a evolução da creatinina e da diurese."]
      warnings := (if input.priorQualifyingCreatinineRise == some true && worst == 0 then
        #[⟨.caution, "Houve LRA neste episódio. O resultado das medições atuais não apaga o estágio anteriormente atingido."⟩] else #[]) ++
        (if !complete then #[⟨.info, "Vias indisponíveis permanecem não avaliadas."⟩] else #[]) }
    extraFields := #[
      ("status", .str status), ("stage", (stage.map Value.ofNat).getD .null),
      ("creatinineStage", (creat.map Value.ofNat).getD .null),
      ("urineStage", (urine.map Value.ofNat).getD .null),
      ("krtStage", (krt.map Value.ofNat).getD .null),
      ("pediatricEgfrStage", (ped.map Value.ofNat).getD .null)
    ] }

def references : Array EvidenceSource := #[
  ⟨"kdigo", "KDIGO Clinical Practice Guideline for Acute Kidney Injury. Kidney Int Suppl. 2012;2:1–138.", "https://kdigo.org/wp-content/uploads/2016/10/KDIGO-2012-AKI-Guideline-English.pdf", "2012", none⟩
]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "creatinine", kind := .classification
        statement := "A definição usa aumento ≥0,3 mg/dL em 48 h ou ≥1,5 vez o basal conhecido ou presumido nos últimos sete dias. Os estágios por razão começam em 1,5, 2 e 3, e elevação aguda para ≥4 mg/dL preenche estágio 3."
        sources := #[⟨"kdigo", "§2.1 e justificativa do estágio 3, Tabela 2 e Capítulo 2.4, Application of AKI definition and staging criteria"⟩]
        declarations := #["MedCalc.Calculators.KdigoAki.relativeCriterion", "MedCalc.Calculators.KdigoAki.absoluteCriterion", "MedCalc.Calculators.KdigoAki.creatinineStage"]
        theorems := #["MedCalc.Calculators.KdigoAki.stable_creatinine_four_not_a_rise", "MedCalc.Calculators.KdigoAki.four_mg_dl_with_documented_creatinine_rise"]
        support := .sourceVerified
        notes := "As janelas definem instalação aguda. Se o basal não estiver disponível para confirmar a elevação em sete dias, use uma creatinina medida nesse intervalo. Após documentar a elevação, o basal histórico pode definir um estágio mais alto. A via de ≥4 mg/dL pressupõe elevação qualificante da creatinina, atual ou já documentada neste episódio." },
      { id := "urine", kind := .classification
        statement := "Diurese <0,5 mL/kg/h por ≥6 h corresponde a estágio 1 e por ≥12 h a estágio 2. Diurese <0,3 por ≥24 h ou anúria por ≥12 h é estágio 3."
        sources := #[⟨"kdigo", "§2.1.1 e Tabela 2, Urine output"⟩]
        declarations := #["MedCalc.Calculators.KdigoAki.stageByUrineHours", "MedCalc.Calculators.KdigoAki.urineStage"]
        theorems := #["MedCalc.Calculators.KdigoAki.exact_urine_duration_boundaries"]
        support := .sourceVerified
        notes := "Durações inclusivas e taxas estritas. Volume informado é dividido por peso e duração na unidade indicada." },
      { id := "worst", kind := .classification
        statement := "Vale o maior estágio. TRS iniciada por LRA e queda da TFGe para <35 em menor de 18 anos são critérios de estágio 3."
        sources := #[⟨"kdigo", "Tabela 2 e Capítulo 2.4, regra do estágio mais alto"⟩]
        declarations := #["MedCalc.Calculators.KdigoAki.pediatricStage", "MedCalc.Calculators.KdigoAki.worstStage", "MedCalc.Calculators.KdigoAki.calculate"]
        theorems := #["MedCalc.Calculators.KdigoAki.worst_stage_dominates_all_paths"]
        support := .sourceVerified
        notes := "A idade limita o critério da TFGe. TRS crônica ou por outro motivo não conta como TRS iniciada por LRA." },
      { id := "missing", kind := .implementation
        statement := "Sem dados suficientes, preserve vias não avaliadas e informe se um estágio positivo pode ser apenas o mínimo."
        sources := #[]
        declarations := #["MedCalc.Calculators.KdigoAki.completedStage", "MedCalc.Calculators.KdigoAki.calculate"]
        theorems := #["MedCalc.Calculators.KdigoAki.missing_paths_never_imply_zero"]
        support := .projectDecision
        notes := "O usuário fornece basal clínico e intervalos consecutivos de diurese, sem lacunas na série informada. O algoritmo acumula durações consecutivas que atendem ao mesmo limite. Não se estima basal ausente." },
      { id := "national", kind := .domain
        statement := "Protocolo brasileiro nacional independente para estadiamento de LRA permanece sem verificação."
        sources := #[]
        declarations := #["MedCalc.Calculators.KdigoAki.clinicalVersion"]
        support := .unverified
        notes := "A ferramenta usa a diretriz internacional KDIGO 2012. O PCDT brasileiro de DRC aborda outra condição." }
    ]
    publicDocs := #[{
      toolId := some calculatorId
      claimIds := #["creatinine", "urine", "worst", "missing", "national"]
      method := "Diagnóstico e estágio da lesão renal aguda segundo KDIGO 2012."
      population := "Pessoas com suspeita ou episódio de LRA em acompanhamento. A variante neonatal modificada fica fora do escopo."
      variant := "KDIGO 2012."
      inputs := #[
        ⟨"Creatinina basal, atual e comparador recente", "mg/dL e data/hora", some "Informe o basal conhecido. O comparador recente avalia o aumento absoluto em 48 h. Para a razão em sete dias, use o comparador medido nesse intervalo se faltar o basal ou se ele for mais antigo e o momento da elevação for incerto."⟩,
        ⟨"Elevação qualificante prévia da creatinina no mesmo episódio", "sim/não", some "Confirme apenas se houve aumento documentado de ≥0,3 mg/dL em 48 h ou ≥1,5 vez em sete dias."⟩,
        ⟨"Janelas consecutivas de diurese", "mL/kg/h e horas", some "Também aceita volume em mL, peso em kg e duração em horas."⟩,
        ⟨"Idade, queda aguda da TFGe e TRS por LRA", "anos, mL/min/1,73 m² e sim/não", none⟩]
      calculation := "Avalie a instalação aguda por creatinina ou diurese. Retorne o maior estágio demonstrado entre as vias. Preserve vias ausentes como não avaliadas."
      thresholds := "Creatinina: ≥0,3 mg/dL em 48 h ou ≥1,5 vez o basal em sete dias. Estágio 2 a partir de duas vezes, estágio 3 a partir de três vezes ou creatinina ≥4 mg/dL com elevação qualificante de creatinina documentada no episódio. Oligúria isolada não satisfaz este último critério. Diurese: <0,5 por ≥6 h e ≥12 h para estágios 1 e 2. Estágio 3 com <0,3 por ≥24 h, anúria ≥12 h, TRS por LRA ou queda de TFGe para <35 em menores de 18 anos."
      interpretation := "Um resultado positivo parcial pode ser o estágio mínimo. Dado ausente não é critério negativo."
      limitations := "Interprete datas, coletas, diurese e estágio prévio no contexto do mesmo episódio. Avalie medições repetidas e não estime o basal automaticamente."
      sources := #[
        ⟨"kdigo", .evidence "kdigo" none none, "definition", #["method", "calculation", "thresholds", "interpretation"], "relevant-content-checked", "2026-11-22", "§2.1, Tabela 2 e Capítulo 2.4 descrevem diagnóstico e estadiamento."⟩]
      correspondence := ⟨"matched", "Os limites e a regra do maior estágio seguem a diretriz KDIGO 2012."⟩
    }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["worst-stage-dominates", "urine-duration-boundaries", "stable-four-is-not-a-rise", "four-requires-documented-creatinine-rise", "missing-is-not-zero"],
    #["O basal, a continuidade da diurese e o vínculo das medições com o episódio exigem avaliação clínica."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
    "Revise as medições e informe data/hora de creatinina basal ou recente anterior à atual."

def descriptor : CalculatorDescriptor :=
  let stageSchema := Value.obj #[("enum", .arr #[.null, Value.ofNat 0, Value.ofNat 1, Value.ofNat 2, Value.ofNat 3])]
  { id := calculatorId, name := "KDIGO 2012 · LRA", category := "renal-electrolytes-acid-base"
    description := "Estadiamento de lesão renal aguda por creatinina, diurese, TRS e TFGe pediátrica."
    clinicalVersion := clinicalVersion, verification := verification
    references := references.map (·.citation)
    inputSchemaJson := Schema.object #[] #[
      ("baselineCreatinine", CreatinineSample.schema), ("currentCreatinine", CreatinineSample.schema),
      ("recentCreatinine", CreatinineSample.schema), ("riseKnownWithinSevenDays", Schema.boolean),
      ("priorQualifyingCreatinineRise", Schema.boolean), ("urineWindows", Schema.array UrineWindow.schema),
      ("startedKrtForAki", Schema.boolean), ("ageYears", .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0)]),
      ("pediatricEgfrMlMin173m2", Schema.nonnegative), ("pediatricEgfrDeclined", Schema.boolean)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("status", Schema.stringEnum #["indeterminate", "minimum", "classified"]),
      ("stage", stageSchema), ("creatinineStage", stageSchema), ("urineStage", stageSchema),
      ("krtStage", stageSchema), ("pediatricEgfrStage", stageSchema)] Schema.string
    scoreBands := scoreBands
    evaluate := evaluateJson }

end MedCalc.Calculators.KdigoAki
