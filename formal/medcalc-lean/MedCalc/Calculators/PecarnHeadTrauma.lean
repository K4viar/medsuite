module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.PecarnHeadTrauma

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "pecarn-head-trauma"
def clinicalVersion := "1.1.0"

private def exclusionFields : Array (String × String) := #[
  ("penetratingInjury", "Trauma penetrante"),
  ("trivialInjury", "Mecanismo trivial com apenas escoriação ou laceração do couro cabeludo"),
  ("brainTumor", "Tumor cerebral conhecido"),
  ("neurologicalDisorder", "Condição neurológica que compromete o exame"),
  ("priorNeuroimaging", "Neuroimagem prévia no hospital de origem"),
  ("ventricularShunt", "Derivação ventricular"),
  ("bleedingDisorder", "Distúrbio hemorrágico")]

private def findingFields : Array String := #[
  "alteredMentalStatus", "palpableSkullFracture", "basilarSkullFractureSigns",
  "nonFrontalScalpHematoma", "lossOfConsciousness", "notActingNormally", "vomiting", "severeHeadache"]

inductive Mechanism where
  | fall | severe | other

private def mechanismOptions : Array String := #["fall", "severe", "other"]

private def readMechanism (json : Value) (key : String) : Option Mechanism := do
  match ← json.getStr? key with
  | "fall" => some .fall
  | "severe" => some .severe
  | "other" => some .other
  | _ => none

structure Input where
  ageMonths : Nat
  hours : ExactRat
  gcs : Nat
  blunt : Option Bool
  suspectedAbuse : Option Bool
  exclusions : Array (String × Option Bool)
  findings : Array (String × Option Bool)
  mechanism : Option Mechanism
  fallHeight : Option ExactRat
  lossSeconds : Option ExactRat

def parseInput (json : Value) : Option Input := do
  let age ← json.getNat? "ageMonths"
  let hours ← readNonnegative json "hoursSinceInjury"
  let gcs ← json.getNat? "gcs"
  if gcs < 3 || gcs > 15 then none else
    return ⟨age, hours, gcs, ← json.readOptional "bluntInjury" Value.getBool?,
      ← json.readOptional "suspectedAbuse" Value.getBool?,
      ← exclusionFields.mapM (fun (key, label) => do return (label, ← json.readOptional key Value.getBool?)),
      ← findingFields.mapM (fun key => do return (key, ← json.readOptional key Value.getBool?)),
      ← json.readOptional "mechanism" readMechanism,
      ← json.readOptional "fallHeightMeters" readNonnegative,
      ← json.readOptional "lossOfConsciousnessSeconds" readPositive⟩

private def Input.finding (input : Input) (key : String) : Option Bool :=
  (input.findings.find? (·.1 == key)).bind (·.2)

def isYoung (ageMonths : Nat) : Bool := decide (ageMonths < 24)

def fallCutoff (young : Bool) : ExactRat :=
  if young then ⟨9, 10, by decide⟩ else ⟨15, 10, by decide⟩

def severeMechanism (input : Input) : Option Bool :=
  match input.mechanism with
  | some .severe => some true
  | some .other => some false
  | some .fall => input.fallHeight.map (·.gt (fallCutoff (isYoung input.ageMonths)))
  | none => none

def lossCriterion (young : Bool) (lost : Option Bool) (seconds : Option ExactRat) : Option Bool :=
  match lost with
  | some true => if young then seconds.map (·.ge (.ofNat 5)) else some true
  | other => other

def exclusionReasons (input : Input) : Array String :=
  (if input.ageMonths ≥ 216 then #["Idade de 18 anos ou mais"] else #[]) ++
  (if input.hours.gt (.ofNat 24) then #["Avaliação mais de 24 horas após o trauma"] else #[]) ++
  (if input.gcs < 14 then #["Glasgow ≤13: fora da regra de TCE menor. Avaliação urgente pelo protocolo de trauma."] else #[]) ++
  (if input.blunt == some false then #["Trauma craniano contuso não confirmado"] else #[]) ++
  (if input.suspectedAbuse == some true then #["Suspeita de violência ou trauma abusivo"] else #[]) ++
  input.exclusions.filterMap (fun (label, answer) => if answer == some true then some label else none)

def eligibilityKnown (input : Input) : Bool :=
  input.blunt == some true && input.suspectedAbuse == some false && input.exclusions.all (·.2 == some false)

inductive Risk where
  | notApplicable | incomplete | veryLow | intermediate | high
  deriving DecidableEq

def Risk.key : Risk → String
  | .notApplicable => "not-applicable"
  | .incomplete => "incomplete"
  | .veryLow => "very-low"
  | .intermediate => "intermediate"
  | .high => "high"

def Risk.label : Risk → String
  | .notApplicable => "Não aplicável"
  | .incomplete => "Dados incompletos"
  | .veryLow => "Risco muito baixo"
  | .intermediate => "Risco intermediário"
  | .high => "Alto risco"

def classifyFindings (high intermediate : List (Option Bool)) : Risk :=
  if high.contains (some true) then .high
  else if !high.all (· == some false) then .incomplete
  else if intermediate.contains (some true) then .intermediate
  else if intermediate.all (· == some false) then .veryLow else .incomplete

private def highFindings (input : Input) : List (String × Option Bool) :=
  [("Glasgow 14", some (input.gcs == 14)), ("Alteração do estado mental", input.finding "alteredMentalStatus"),
    if isYoung input.ageMonths then ("Fratura palpável ou palpação prejudicada por edema ou deformação do couro cabeludo", input.finding "palpableSkullFracture")
    else ("Sinais de fratura de base", input.finding "basilarSkullFractureSigns")]

private def intermediateFindings (input : Input) : List (String × Option Bool) :=
  let young := isYoung input.ageMonths
  let loss := lossCriterion young (input.finding "lossOfConsciousness") input.lossSeconds
  [("Mecanismo grave", severeMechanism input),
    (if young then "Perda de consciência ≥5 s" else "Perda de consciência", loss)] ++
  if young then
    [("Hematoma occipital, parietal ou temporal", input.finding "nonFrontalScalpHematoma"),
      ("Comportamento fora do habitual", input.finding "notActingNormally")]
  else [("Vômito", input.finding "vomiting"), ("Cefaleia intensa", input.finding "severeHeadache")]

def classify (input : Input) : Risk :=
  if !(exclusionReasons input).isEmpty then .notApplicable
  else if !eligibilityKnown input then .incomplete
  else classifyFindings ((highFindings input).map (·.2)) ((intermediateFindings input).map (·.2))

theorem younger_branch (months : Nat) : isYoung months = true ↔ months < 24 := by
  simp [isYoung]

theorem serious_fall_is_strict (young : Bool) (height : ExactRat) :
    height.gt (fallCutoff young) = true ↔ (fallCutoff young).ltProp height :=
  ExactRat.gt_iff_ltProp _ _

theorem younger_loss_cutoff (seconds : ExactRat) :
    lossCriterion true (some true) (some seconds) = some true ↔ (ExactRat.ofNat 5).leProp seconds := by
  simp [lossCriterion, ExactRat.ge, ExactRat.le_iff_leProp]

theorem confirmed_high_finding_suffices (high intermediate : List (Option Bool))
    (present : high.contains (some true) = true) :
    classifyFindings high intermediate = .high := by
  simp only [classifyFindings, present, ite_true]

theorem unknown_high_finding_blocks_low_risk (high intermediate : List (Option Bool))
    (missing : high.all (· == some false) = false) :
    classifyFindings high intermediate ≠ .veryLow := by
  unfold classifyFindings
  split <;> try decide
  simp [missing]

theorem unknown_intermediate_finding_blocks_low_risk (high intermediate : List (Option Bool))
    (missing : intermediate.all (· == some false) = false) :
    classifyFindings high intermediate ≠ .veryLow := by
  unfold classifyFindings
  split <;> try decide
  split <;> try decide
  split <;> simp [missing]

def calculate (input : Input) : SimpleClinicalResult :=
  let risk := classify input
  let reasons := exclusionReasons input
  let young := isYoung input.ageMonths
  let findings := highFindings input ++ intermediateFindings input
  let prior := "A regra estima risco de TCE clinicamente importante após trauma craniano contuso."
  let summary := match risk with
    | .notApplicable => "O caso está fora da população de aplicação desta regra."
    | .incomplete => if eligibilityKnown input then "Complete os preditores relevantes para a idade." else "Confirme o trauma contuso e responda aos critérios de exclusão."
    | .veryLow => "Os preditores relevantes foram avaliados e estão ausentes."
    | .intermediate => "Há preditor intermediário sem preditor de alto risco."
    | .high => "Há pelo menos um preditor de alto risco."
  { title := "PECARN · TC no TCE pediátrico"
    value := .str risk.label
    tone := match risk with
      | .high => .danger
      | .intermediate | .notApplicable => .warning
      | .veryLow => .success
      | .incomplete => .neutral
    metrics := if risk = .notApplicable then none else
      some #[⟨"Faixa etária da regra", .str (if young then "Menor de 2 anos" else "De 2 a 17 anos"), none⟩]
    breakdown := if risk = .notApplicable || !eligibilityKnown input then none else
      some (findings.toArray.map fun (label, answer) =>
        { label := label, value := .str (match answer with | some true => "Presente" | some false => "Ausente" | none => "Não avaliado") })
    interpretation :=
      { severity := match risk with
          | .high => .high
          | .intermediate => .moderate
          | .veryLow => .low
          | _ => .none
        summary
        recommendationLevel := match risk with
          | .high => .recommend
          | .intermediate => .consider
          | .notApplicable => .notApplicable
          | _ => .none
        recommendations := match risk with
          | .high => #["TC de crânio recomendada pela regra PECARN.", prior]
          | .intermediate => #["Considere observação clínica ou TC de crânio conforme exame, evolução, idade e presença de múltiplos achados.", prior]
          | .veryLow => #["A TC de crânio geralmente é dispensável pela regra PECARN.", prior]
          | .notApplicable => #["Conduza a avaliação pelo protocolo apropriado ao contexto clínico."]
          | .incomplete => #[]
        warnings := reasons.map (fun reason => ⟨.caution, reason⟩) ++
          (if input.suspectedAbuse == some true
            then #[⟨.danger, "Suspeita de trauma abusivo requer avaliação clínica e protocolo de proteção à criança."⟩] else #[]) ++
          (if risk = .intermediate && input.ageMonths < 3 then
            #[⟨.caution, "Em lactentes com menos de 3 meses, tenha cautela especial ao decidir entre observação e TC."⟩] else #[]) }
    extraFields := #[("risk", .str risk.key),
      ("ageBranch", .str (if young then "under-2" else "2-and-older")),
      ("inapplicabilityReasons", .arr (reasons.map Value.str))] }

def references : Array EvidenceSource := #[
  ⟨"pecarn", "Kuppermann N et al. Lancet. 2009;374:1160–1170.", "https://www.pecarn.org/studyDatasets/documents/Kuppermann_2009_The-Lancet_000.pdf", "2009", none⟩,
  ⟨"ebserh", "HU-UFGD/Ebserh. Traumatismo cranioencefálico em pediatria: condutas médicas (PRT.UTIP.006).", "https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-centro-oeste/hu-ufgd/acesso-a-informacao/pops-protocolos-e-processos/gad/prt-utip-006-traumatismo-cranioencefalico-em-pediatria-condutas-medicas.pdf", "PRT.UTIP.006, versão 01, 2024", none⟩]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "population", kind := .domain
        statement := "A regra aplica-se ao trauma craniano contuso em menores de 18 anos, avaliados em até 24 h, com Glasgow 14–15 e sem as condições excluídas ou analisadas à parte."
        sources := #[⟨"pecarn", "Métodos, Inclusion and exclusion criteria, p. 1162"⟩]
        declarations := #["MedCalc.Calculators.PecarnHeadTrauma.exclusionReasons", "MedCalc.Calculators.PecarnHeadTrauma.eligibilityKnown"]
        support := .sourceVerified
        notes := "Shunt, distúrbio hemorrágico e Glasgow <14 foram analisados separadamente. Os demais critérios de exclusão estão no parágrafo de inclusão." },
      { id := "predictors", kind := .classification
        statement := "A Figura 3 distingue as faixas abaixo e a partir de 24 meses, com preditores altos e intermediários próprios, e recomenda TC, observação versus TC ou dispensa usual de TC conforme o risco."
        sources := #[⟨"pecarn", "Painel 1, p. 1161, Figura 2, pp. 1165–1166, e Figura 3, p. 1168"⟩]
        declarations := #["MedCalc.Calculators.PecarnHeadTrauma.classify", "MedCalc.Calculators.PecarnHeadTrauma.severeMechanism", "MedCalc.Calculators.PecarnHeadTrauma.calculate"]
        theorems := #["MedCalc.Calculators.PecarnHeadTrauma.younger_branch", "MedCalc.Calculators.PecarnHeadTrauma.serious_fall_is_strict", "MedCalc.Calculators.PecarnHeadTrauma.younger_loss_cutoff", "MedCalc.Calculators.PecarnHeadTrauma.confirmed_high_finding_suffices"]
        support := .sourceVerified
        notes := "Conferidos os limites de queda e de perda de consciência e a ordem de decisão. O Painel 1 e a Figura 2 incluem palpação inconclusiva por edema ou deformação do couro cabeludo no preditor de fratura palpável." },
      { id := "applicability-policy", kind := .implementation
        statement := "Ausências requerem respostas explícitas. A ferramenta encaminha suspeita de trauma abusivo para avaliação específica."
        sources := #[]
        declarations := #["MedCalc.Calculators.PecarnHeadTrauma.parseInput", "MedCalc.Calculators.PecarnHeadTrauma.classifyFindings", "MedCalc.Calculators.PecarnHeadTrauma.exclusionReasons"]
        theorems := #["MedCalc.Calculators.PecarnHeadTrauma.unknown_high_finding_blocks_low_risk", "MedCalc.Calculators.PecarnHeadTrauma.unknown_intermediate_finding_blocks_low_risk"]
        support := .projectDecision
        notes := "A política preserva achados desconhecidos e impede que uma regra negativa substitua a avaliação de suspeita de violência." }]
    publicDocs := #[{
      toolId := some calculatorId
      claimIds := #["population", "predictors", "applicability-policy"]
      method := "Regra PECARN de apoio à indicação de TC após TCE pediátrico menor."
      population := "Menores de 18 anos após trauma craniano contuso, avaliados em até 24 horas, Glasgow 14–15."
      variant := "Kuppermann et al., 2009, algoritmo para menores de 2 anos e para 2 a 17 anos."
      inputs := #[
        ⟨"Idade e tempo desde a lesão", "meses completos e horas", none⟩,
        ⟨"Glasgow, mecanismo e exclusões", "escore e respostas explícitas", none⟩,
        ⟨"Preditores do ramo etário", "respostas explícitas", some "Para queda, informe altura em metros. Em menores de dois anos, informe a duração da perda de consciência em segundos se houve perda."⟩]
      calculation := "Glasgow 14 ou alteração mental indica alto risco. Abaixo de 2 anos, fratura palpável ou palpação prejudicada por edema ou deformação do couro cabeludo também indica alto risco. Reserve a resposta desconhecida para exame não realizado. A partir de 2 anos, sinais de fratura de base indicam alto risco. Sem critério alto, avalie os quatro critérios intermediários do ramo etário."
      thresholds := "Abaixo de 2 anos, hematoma não frontal, perda de consciência ≥5 s, mecanismo grave ou comportamento alterado. A partir de 2 anos, perda de consciência, vômito, mecanismo grave ou cefaleia intensa. Queda grave acima de 0,9 m ou 1,5 m, respectivamente."
      interpretation := "Alto risco indica TC. No risco intermediário, pondere observação versus TC. Com todos os preditores relevantes negativos, a TC geralmente é dispensável."
      limitations := "Fora da regra em mecanismo trivial descrito no estudo, trauma penetrante, tumor cerebral, exame neurológico comprometido por doença prévia, neuroimagem antes de transferência, shunt ventricular, distúrbio hemorrágico, Glasgow ≤13 ou suspeita de violência. Tenha cautela especial abaixo de três meses."
      sources := #[
        ⟨"pecarn", .evidence "pecarn" none none, "definition", #["population", "calculation", "thresholds"], "relevant-content-checked", "2026-11-22", "Métodos, Painel 1 e Figuras 2 e 3 confirmam a população, os preditores e as condutas."⟩,
        ⟨"ebserh", .evidence "ebserh" none none, "context", #["interpretation"], "relevant-content-checked", "2026-11-22", "Seção 7 situa a indicação de imagem no protocolo pediátrico brasileiro."⟩]
      correspondence := ⟨"matched", "Usa os preditores por idade e exige elegibilidade confirmada antes de emitir um estrato de risco."⟩ }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["age-branch", "strict-fall-height", "inclusive-young-loss-duration", "high-risk-priority", "low-risk-requires-known-predictors"],
    #["A regra não confirma lesão. Exame, história e evolução exigem avaliação clínica."]⟩

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input =>
    if input.finding "lossOfConsciousness" == some false && input.lossSeconds.isSome then
      let message := "A duração positiva é incompatível com perda de consciência marcada como ausente."
      errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" message
        #[("lossOfConsciousness", message), ("lossOfConsciousnessSeconds", message)]
    else okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Revise a idade, o tempo desde o trauma, Glasgow e os achados informados."

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "PECARN · TC no TCE pediátrico", category := "emergency-trauma"
    description := "Estratifica o risco de TCE clinicamente importante e apoia a decisão de TC em menores de 18 anos."
    clinicalVersion, verification, references := references.map (·.citation)
    inputSchemaJson := match Schema.object #[
      ("ageMonths", .obj #[("type", .str "integer"), ("minimum", Value.ofNat 0)]),
      ("hoursSinceInjury", Schema.nonnegative), ("gcs", Schema.boundedNat 3 15)
    ] (#[
      ("bluntInjury", Schema.boolean), ("suspectedAbuse", Schema.boolean), ("mechanism", Schema.stringEnum mechanismOptions),
      ("fallHeightMeters", Schema.nonnegative), ("lossOfConsciousnessSeconds", Schema.positive)
    ] ++ exclusionFields.map (fun (key, _) => (key, Schema.boolean)) ++ findingFields.map (fun key =>
      (key, if key == "palpableSkullFracture" then .obj #[
          ("type", .str "boolean"),
          ("description", .str "Em menores de 2 anos, marque sim se houver fratura palpável ou se edema ou deformação do couro cabeludo impedir a palpação. Omita apenas se o exame não foi realizado.")
        ] else Schema.boolean))) with
      | .obj fields => .obj (fields.push ("not", .obj #[
        ("required", .arr #[.str "lossOfConsciousness", .str "lossOfConsciousnessSeconds"]),
        ("properties", .obj #[("lossOfConsciousness", .obj #[("const", .bool false)])])
      ]))
      | schema => schema
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("risk", Schema.stringEnum #["not-applicable", "incomplete", "very-low", "intermediate", "high"]),
      ("ageBranch", Schema.stringEnum #["under-2", "2-and-older"]),
      ("inapplicabilityReasons", Schema.array Schema.string)
    ] Schema.string
    scoreBands := #[⟨"very-low", "Risco muito baixo", 0, 0, .success, none⟩,
      ⟨"intermediate", "Risco intermediário", 1, 1, .warning, none⟩, ⟨"high", "Alto risco", 2, 2, .danger, none⟩]
    evaluate := evaluateJson }

end MedCalc.Calculators.PecarnHeadTrauma
