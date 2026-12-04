module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.TraumaImagingRules

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "trauma-imaging-rules"
def clinicalVersion := "2.0.0"

private def ageRange := NumberRange.fromNats 0 130
private def gcsRange := NumberRange.fromNats 3 15
private def vomitingRange := NumberRange.fromNats 0 50
private def amnesiaRange := NumberRange.fromNats 0 10080
private def injuryDaysRange := NumberRange.fromNats 0 3650

inductive Mode where
  | canadianCtHead | canadianCSpine | nexusCSpine | ottawaAnkle | ottawaKnee
  deriving DecidableEq

def Mode.key : Mode → String
  | .canadianCtHead => "canadian-ct-head"
  | .canadianCSpine => "canadian-c-spine"
  | .nexusCSpine => "nexus-c-spine"
  | .ottawaAnkle => "ottawa-ankle"
  | .ottawaKnee => "ottawa-knee"

structure CanadianCtHeadInput where
  ageYears : Nat
  gcsAtPresentation : Nat
  minorHeadInjuryWithin24Hours : Bool
  traumaIsPrimaryEvent : Bool
  witnessedLocAmnesiaOrDisorientation : Bool
  gcsLessThan15At2Hours : Bool
  suspectedOpenOrDepressedSkullFracture : Bool
  basalSkullSigns : Bool
  vomitingEpisodes : Nat
  retrogradeAmnesiaMinutes : Nat
  dangerousMechanism : Bool
  anticoagulantOrRelevantAntiplatelet : Bool
  knownCoagulopathy : Bool
  postTraumaticSeizure : Bool
  penetratingSkullInjury : Bool
  acuteFocalNeurologicDeficit : Bool
  unstableVitalSignsOrMajorTrauma : Bool
  returningForReassessment : Bool
  pregnant : Bool

structure CanadianCSpineInput where
  ageYears : Nat
  bluntCervicalTrauma : Bool
  gcs15 : Bool
  stableVitalSigns : Bool
  injuryWithin48Hours : Bool
  neckPain : Bool
  visibleInjuryAboveClavicles : Bool
  dangerousMechanism : Bool
  paresthesiasInExtremities : Bool
  simpleRearEndMvc : Bool
  sittingInEd : Bool
  ambulatoryAnyTime : Bool
  delayedNeckPain : Bool
  midlineTenderness : Bool
  canRotate45LeftAndRight : Bool
  acuteParalysis : Bool
  knownVertebralDiseaseOrPreviousSurgery : Bool
  penetratingNeckTrauma : Bool
  returningForReassessment : Bool
  pregnant : Bool

structure NexusCSpineInput where
  bluntCervicalTrauma : Bool
  penetratingTrauma : Bool
  midlineTenderness : Bool
  focalNeurologicDeficit : Bool
  alteredAlertness : Bool
  intoxication : Bool
  painfulDistractingInjury : Bool

structure OttawaAnkleInput where
  ageYears : Nat
  injuryAgeDays : JsonNum
  acuteAnkleOrMidfootTrauma : Bool
  malleolarZonePain : Bool
  midfootZonePain : Bool
  lateralMalleolusTenderness : Bool
  medialMalleolusTenderness : Bool
  navicularTenderness : Bool
  fifthMetatarsalTenderness : Bool
  unableFourStepsImmediately : Bool
  unableFourStepsInEd : Bool
  returningForReassessment : Bool
  priorImagingForThisInjury : Bool
  multipleTrauma : Bool
  obviousDeformity : Bool
  alteredLevelOfConsciousness : Bool
  unreliableExamOrUnableToCommunicate : Bool
  neurovascularOrPeripheralNerveDeficit : Bool
  pregnant : Bool
  isolatedSkinInjury : Bool

structure OttawaKneeInput where
  ageYears : Nat
  injuryAgeDays : JsonNum
  acuteKneeInjury : Bool
  isolatedPatellarTenderness : Bool
  fibularHeadTenderness : Bool
  unableFlex90 : Bool
  unableFourStepsImmediately : Bool
  unableFourStepsInEd : Bool
  returningForReassessment : Bool
  referredWithRadiographs : Bool
  otherFracture : Bool
  isolatedSkinInjury : Bool
  multipleTrauma : Bool
  pregnant : Bool
  paraplegia : Bool
  alteredLevelOfConsciousness : Bool

inductive Input where
  | canadianCtHead (input : CanadianCtHeadInput)
  | canadianCSpine (input : CanadianCSpineInput)
  | nexusCSpine (input : NexusCSpineInput)
  | ottawaAnkle (input : OttawaAnkleInput)
  | ottawaKnee (input : OttawaKneeInput)

private def parseCanadianCtHead (json : Value) : Option CanadianCtHeadInput := do
  let ageYears ← ((ageRange.read json "ageYears").bind JsonNum.toInt?).map Int.toNat
  let gcsAtPresentation ← ((gcsRange.read json "gcsAtPresentation").bind JsonNum.toInt?).map Int.toNat
  let minorHeadInjuryWithin24Hours ← json.getBool? "minorHeadInjuryWithin24Hours"
  let traumaIsPrimaryEvent ← json.getBool? "traumaIsPrimaryEvent"
  let witnessedLocAmnesiaOrDisorientation ← json.getBool? "witnessedLocAmnesiaOrDisorientation"
  let gcsLessThan15At2Hours ← json.getBool? "gcsLessThan15At2Hours"
  let suspectedOpenOrDepressedSkullFracture ← json.getBool? "suspectedOpenOrDepressedSkullFracture"
  let basalSkullSigns ← json.getBool? "basalSkullSigns"
  let vomitingEpisodes ← ((vomitingRange.read json "vomitingEpisodes").bind JsonNum.toInt?).map Int.toNat
  let retrogradeAmnesiaMinutes ← ((amnesiaRange.read json "retrogradeAmnesiaMinutes").bind JsonNum.toInt?).map Int.toNat
  let dangerousMechanism ← json.getBool? "dangerousMechanism"
  let anticoagulantOrRelevantAntiplatelet ← json.getBool? "anticoagulantOrRelevantAntiplatelet"
  let knownCoagulopathy ← json.getBool? "knownCoagulopathy"
  let postTraumaticSeizure ← json.getBool? "postTraumaticSeizure"
  let penetratingSkullInjury ← json.getBool? "penetratingSkullInjury"
  let acuteFocalNeurologicDeficit ← json.getBool? "acuteFocalNeurologicDeficit"
  let unstableVitalSignsOrMajorTrauma ← json.getBool? "unstableVitalSignsOrMajorTrauma"
  let returningForReassessment ← json.getBool? "returningForReassessment"
  let pregnant ← json.getBool? "pregnant"
  return {
    ageYears, gcsAtPresentation, minorHeadInjuryWithin24Hours,
    traumaIsPrimaryEvent, witnessedLocAmnesiaOrDisorientation, gcsLessThan15At2Hours,
    suspectedOpenOrDepressedSkullFracture, basalSkullSigns, vomitingEpisodes,
    retrogradeAmnesiaMinutes, dangerousMechanism, anticoagulantOrRelevantAntiplatelet,
    knownCoagulopathy, postTraumaticSeizure, penetratingSkullInjury,
    acuteFocalNeurologicDeficit, unstableVitalSignsOrMajorTrauma, returningForReassessment,
    pregnant }

private def parseCanadianCSpine (json : Value) : Option CanadianCSpineInput := do
  let ageYears ← ((ageRange.read json "ageYears").bind JsonNum.toInt?).map Int.toNat
  let bluntCervicalTrauma ← json.getBool? "bluntCervicalTrauma"
  let gcs15 ← json.getBool? "gcs15"
  let stableVitalSigns ← json.getBool? "stableVitalSigns"
  let injuryWithin48Hours ← json.getBool? "injuryWithin48Hours"
  let neckPain ← json.getBool? "neckPain"
  let visibleInjuryAboveClavicles ← json.getBool? "visibleInjuryAboveClavicles"
  let dangerousMechanism ← json.getBool? "dangerousMechanism"
  let paresthesiasInExtremities ← json.getBool? "paresthesiasInExtremities"
  let simpleRearEndMvc ← json.getBool? "simpleRearEndMvc"
  let sittingInEd ← json.getBool? "sittingInEd"
  let ambulatoryAnyTime ← json.getBool? "ambulatoryAnyTime"
  let delayedNeckPain ← json.getBool? "delayedNeckPain"
  let midlineTenderness ← json.getBool? "midlineTenderness"
  let canRotate45LeftAndRight ← json.getBool? "canRotate45LeftAndRight"
  let acuteParalysis ← json.getBool? "acuteParalysis"
  let knownVertebralDiseaseOrPreviousSurgery ← json.getBool? "knownVertebralDiseaseOrPreviousSurgery"
  let penetratingNeckTrauma ← json.getBool? "penetratingNeckTrauma"
  let returningForReassessment ← json.getBool? "returningForReassessment"
  let pregnant ← json.getBool? "pregnant"
  return {
    ageYears, bluntCervicalTrauma, gcs15,
    stableVitalSigns, injuryWithin48Hours, neckPain,
    visibleInjuryAboveClavicles, dangerousMechanism, paresthesiasInExtremities,
    simpleRearEndMvc, sittingInEd, ambulatoryAnyTime,
    delayedNeckPain, midlineTenderness, canRotate45LeftAndRight,
    acuteParalysis, knownVertebralDiseaseOrPreviousSurgery, penetratingNeckTrauma,
    returningForReassessment, pregnant }

private def parseNexusCSpine (json : Value) : Option NexusCSpineInput := do
  let bluntCervicalTrauma ← json.getBool? "bluntCervicalTrauma"
  let penetratingTrauma ← json.getBool? "penetratingTrauma"
  let midlineTenderness ← json.getBool? "midlineTenderness"
  let focalNeurologicDeficit ← json.getBool? "focalNeurologicDeficit"
  let alteredAlertness ← json.getBool? "alteredAlertness"
  let intoxication ← json.getBool? "intoxication"
  let painfulDistractingInjury ← json.getBool? "painfulDistractingInjury"
  return {
    bluntCervicalTrauma, penetratingTrauma, midlineTenderness,
    focalNeurologicDeficit, alteredAlertness, intoxication,
    painfulDistractingInjury }

private def parseOttawaAnkle (json : Value) : Option OttawaAnkleInput := do
  let ageYears ← ((ageRange.read json "ageYears").bind JsonNum.toInt?).map Int.toNat
  let injuryAgeDays ← injuryDaysRange.read json "injuryAgeDays"
  let acuteAnkleOrMidfootTrauma ← json.getBool? "acuteAnkleOrMidfootTrauma"
  let malleolarZonePain ← json.getBool? "malleolarZonePain"
  let midfootZonePain ← json.getBool? "midfootZonePain"
  let lateralMalleolusTenderness ← json.getBool? "lateralMalleolusTenderness"
  let medialMalleolusTenderness ← json.getBool? "medialMalleolusTenderness"
  let navicularTenderness ← json.getBool? "navicularTenderness"
  let fifthMetatarsalTenderness ← json.getBool? "fifthMetatarsalTenderness"
  let unableFourStepsImmediately ← json.getBool? "unableFourStepsImmediately"
  let unableFourStepsInEd ← json.getBool? "unableFourStepsInEd"
  let returningForReassessment ← json.getBool? "returningForReassessment"
  let priorImagingForThisInjury ← json.getBool? "priorImagingForThisInjury"
  let multipleTrauma ← json.getBool? "multipleTrauma"
  let obviousDeformity ← json.getBool? "obviousDeformity"
  let alteredLevelOfConsciousness ← json.getBool? "alteredLevelOfConsciousness"
  let unreliableExamOrUnableToCommunicate ← json.getBool? "unreliableExamOrUnableToCommunicate"
  let neurovascularOrPeripheralNerveDeficit ← json.getBool? "neurovascularOrPeripheralNerveDeficit"
  let pregnant ← json.getBool? "pregnant"
  let isolatedSkinInjury ← json.getBool? "isolatedSkinInjury"
  return {
    ageYears, injuryAgeDays, acuteAnkleOrMidfootTrauma,
    malleolarZonePain, midfootZonePain, lateralMalleolusTenderness,
    medialMalleolusTenderness, navicularTenderness, fifthMetatarsalTenderness,
    unableFourStepsImmediately, unableFourStepsInEd, returningForReassessment,
    priorImagingForThisInjury, multipleTrauma, obviousDeformity,
    alteredLevelOfConsciousness, unreliableExamOrUnableToCommunicate, neurovascularOrPeripheralNerveDeficit,
    pregnant, isolatedSkinInjury }

private def parseOttawaKnee (json : Value) : Option OttawaKneeInput := do
  let referredWithRadiographs ← json.getBool? "referredWithRadiographs"
  let otherFracture ← json.getBool? "otherFracture"
  let ageYears ← ((ageRange.read json "ageYears").bind JsonNum.toInt?).map Int.toNat
  let injuryAgeDays ← injuryDaysRange.read json "injuryAgeDays"
  let acuteKneeInjury ← json.getBool? "acuteKneeInjury"
  let isolatedPatellarTenderness ← json.getBool? "isolatedPatellarTenderness"
  let fibularHeadTenderness ← json.getBool? "fibularHeadTenderness"
  let unableFlex90 ← json.getBool? "unableFlex90"
  let unableFourStepsImmediately ← json.getBool? "unableFourStepsImmediately"
  let unableFourStepsInEd ← json.getBool? "unableFourStepsInEd"
  let returningForReassessment ← json.getBool? "returningForReassessment"
  let isolatedSkinInjury ← json.getBool? "isolatedSkinInjury"
  let multipleTrauma ← json.getBool? "multipleTrauma"
  let pregnant ← json.getBool? "pregnant"
  let paraplegia ← json.getBool? "paraplegia"
  let alteredLevelOfConsciousness ← json.getBool? "alteredLevelOfConsciousness"
  return {
    ageYears, injuryAgeDays, acuteKneeInjury,
    isolatedPatellarTenderness, fibularHeadTenderness, unableFlex90,
    unableFourStepsImmediately, unableFourStepsInEd, returningForReassessment,
    referredWithRadiographs, otherFracture, isolatedSkinInjury, multipleTrauma, pregnant,
    paraplegia, alteredLevelOfConsciousness }

def parseInput (json : Value) : Option Input :=
  match json.getStr? "mode" with
  | some "canadian-ct-head" => (parseCanadianCtHead json).map Input.canadianCtHead
  | some "canadian-c-spine" => (parseCanadianCSpine json).map Input.canadianCSpine
  | some "nexus-c-spine" => (parseNexusCSpine json).map Input.nexusCSpine
  | some "ottawa-ankle" => (parseOttawaAnkle json).map Input.ottawaAnkle
  | some "ottawa-knee" => (parseOttawaKnee json).map Input.ottawaKnee
  | _ => none

theorem ottawa_knee_requires_explicit_exclusion_answers (json : Value)
    (mode : json.getStr? "mode" = some "ottawa-knee")
    (missing : json.getBool? "referredWithRadiographs" = none ∨ json.getBool? "otherFracture" = none) :
    parseInput json = none := by
  rcases missing with referral | fracture
  · simp [parseInput, mode, parseOttawaKnee, referral]
  · cases h : json.getBool? "referredWithRadiographs" <;> simp [parseInput, mode, parseOttawaKnee, h, fracture]

inductive Recommendation where
  | image | noImage | notApplicable
  deriving DecidableEq

private def Recommendation.key : Recommendation → String
  | .image => "image"
  | .noImage => "no-image"
  | .notApplicable => "not-applicable"

structure Assessment where
  exclusions : List String
  criteria : List String
  negativeSummary : String
  limitations : List String

def Assessment.recommendation (assessment : Assessment) : Recommendation :=
  if !assessment.exclusions.isEmpty then .notApplicable
  else if assessment.criteria.isEmpty then .noImage
  else .image

theorem an_excluded_patient_never_receives_a_negative_rule (assessment : Assessment)
    (excluded : assessment.exclusions ≠ []) : assessment.recommendation = .notApplicable := by
  rcases assessment with ⟨exclusions, criteria, summary, limitations⟩
  cases exclusions <;> simp_all [Assessment.recommendation]

theorem no_image_requires_eligibility_and_no_trigger (assessment : Assessment) :
    assessment.recommendation = .noImage ↔ assessment.exclusions = [] ∧ assessment.criteria = [] := by
  rcases assessment with ⟨exclusions, criteria, summary, limitations⟩
  cases exclusions <;> cases criteria <;> simp [Assessment.recommendation]

private def reported (findings : List (Bool × String)) : List String :=
  findings.filterMap fun (present, reason) => if present then some reason else none

private theorem reported_mem (label : String) (findings : List (Bool × String)) :
    label ∈ reported findings ↔ (true, label) ∈ findings := by
  rw [reported, List.mem_filterMap]
  constructor
  · rintro ⟨⟨present, reason⟩, existsInFindings, selected⟩
    cases present <;> simp at selected
    simpa [selected] using existsInFindings
  · intro selected
    exact ⟨(true, label), selected, rfl⟩

def headCriteria (input : CanadianCtHeadInput) : List String :=
  reported [
    (input.gcsLessThan15At2Hours, "GCS < 15 após 2 horas"),
    (input.suspectedOpenOrDepressedSkullFracture, "Suspeita de fratura aberta/deprimida de crânio"),
    (input.basalSkullSigns, "Sinais de fratura de base de crânio"),
    (decide (2 ≤ input.vomitingEpisodes), "Vômitos >= 2 episódios"),
    (decide (65 ≤ input.ageYears), "Idade >= 65 anos"),
    (decide (30 < input.retrogradeAmnesiaMinutes), "Amnésia retrógrada > 30 minutos"),
    (input.dangerousMechanism, "Mecanismo perigoso: pedestre atingido por veículo motorizado, ocupante ejetado ou queda > 3 pés/5 degraus")]

theorem head_vomiting_age_and_amnesia_source_thresholds (input : CanadianCtHeadInput) :
    ("Vômitos >= 2 episódios" ∈ headCriteria input ↔ 2 ≤ input.vomitingEpisodes) ∧
    ("Idade >= 65 anos" ∈ headCriteria input ↔ 65 ≤ input.ageYears) ∧
    ("Amnésia retrógrada > 30 minutos" ∈ headCriteria input ↔ 30 < input.retrogradeAmnesiaMinutes) := by
  simp [headCriteria, reported_mem]

def assessCanadianCtHead (input : CanadianCtHeadInput) : Assessment :=
  { exclusions := reported [
      (!input.minorHeadInjuryWithin24Hours, "não é trauma craniano menor e contuso nas primeiras 24 horas"),
      (!input.traumaIsPrimaryEvent, "o trauma não é claramente o evento primário"),
      (decide (input.ageYears < 16), "idade abaixo de 16 anos"),
      (decide (input.gcsAtPresentation < 13), "GCS abaixo de 13"),
      (!input.witnessedLocAmnesiaOrDisorientation, "sem perda de consciência testemunhada, amnésia definida ou desorientação testemunhada"),
      (input.anticoagulantOrRelevantAntiplatelet, "uso de anticoagulante ou antiagregante relevante"),
      (input.knownCoagulopathy, "coagulopatia ou distúrbio hemorrágico conhecido"),
      (input.postTraumaticSeizure, "convulsão após o trauma e antes da avaliação"),
      (input.penetratingSkullInjury, "lesão craniana penetrante"),
      (input.acuteFocalNeurologicDeficit, "déficit neurológico focal agudo"),
      (input.unstableVitalSignsOrMajorTrauma, "sinais vitais instáveis ou trauma maior/politrauma"),
      (input.returningForReassessment, "retorno para reavaliação do mesmo trauma craniano"),
      (input.pregnant, "gestação atual")]
    criteria := headCriteria input
    negativeSummary := "Sem critério CCHR de TC nos dados informados."
    limitations := [
      "Aplica-se a trauma craniano menor e contuso nas primeiras 24 horas, idade >= 16 anos, GCS 13-15 e perda de consciência testemunhada, amnésia definida ou desorientação testemunhada.",
      "Fratura craniana aberta ou deprimida evidente exige avaliação direta.",
      "Sinais de base incluem hemotímpano, olhos de guaxinim, otorreia/rinorreia liquórica e sinal de Battle.",
      "Evento primário não traumático, lesão penetrante, déficit focal agudo, instabilidade/trauma maior, anticoagulação/coagulopatia, convulsão antes da avaliação, reavaliação e gestação tornam esta implementação da CCHR não aplicável."] }

theorem head_eligibility_matches_recorded_findings (input : CanadianCtHeadInput) :
    (assessCanadianCtHead input).exclusions = [] ↔
      input.minorHeadInjuryWithin24Hours = true ∧ input.traumaIsPrimaryEvent = true ∧
      16 ≤ input.ageYears ∧ 13 ≤ input.gcsAtPresentation ∧ input.witnessedLocAmnesiaOrDisorientation = true ∧
      input.anticoagulantOrRelevantAntiplatelet = false ∧ input.knownCoagulopathy = false ∧
      input.postTraumaticSeizure = false ∧ input.penetratingSkullInjury = false ∧
      input.acuteFocalNeurologicDeficit = false ∧ input.unstableVitalSignsOrMajorTrauma = false ∧
      input.returningForReassessment = false ∧ input.pregnant = false := by
  simp [assessCanadianCtHead, reported, List.filterMap_eq_nil_iff]

theorem head_gcs_above_fifteen_is_not_parsed (json : Value) (gcs : JsonNum)
    (mode : json.getStr? "mode" = some "canadian-ct-head")
    (provided : json.getNum? "gcsAtPresentation" = some gcs)
    (above : ¬(ExactRat.ofJsonNum gcs).leProp (.ofNat 15)) : parseInput json = none := by
  have upper : (ExactRat.ofJsonNum gcs).le (ExactRat.ofJsonNum gcsRange.maximum) = false := by
    change (ExactRat.ofJsonNum gcs).le (.ofNat 15) = false
    exact Bool.eq_false_iff.mpr fun h => above ((ExactRat.le_iff_leProp _ _).mp h)
  have rejected : gcsRange.read json "gcsAtPresentation" = none := by
    simp [NumberRange.read, provided, upper]
  simp [parseInput, mode, parseCanadianCtHead, rejected]

def eligibleCervicalPresentation (input : CanadianCSpineInput) : Bool :=
  input.neckPain || (input.visibleInjuryAboveClavicles && !input.ambulatoryAnyTime && input.dangerousMechanism)

theorem cervical_without_neck_pain_requires_the_other_three_findings (input : CanadianCSpineInput)
    (painless : input.neckPain = false) : eligibleCervicalPresentation input = true ↔
      input.visibleInjuryAboveClavicles = true ∧ input.ambulatoryAnyTime = false ∧ input.dangerousMechanism = true := by
  simp [eligibleCervicalPresentation, painless, and_assoc]

def cervicalCriteria (highRisk : List String) (lowRiskAllowsRotation canRotate : Bool) : List String :=
  if !highRisk.isEmpty then highRisk
  else if !lowRiskAllowsRotation then ["Nenhum fator de baixo risco que permita avaliar rotação"]
  else if canRotate then []
  else ["Incapaz de rodar o pescoço 45 graus para ambos os lados"]

theorem cervical_high_risk_precedes_rotation (highRisk : List String) (lowRisk rotates : Bool)
    (risk : highRisk ≠ []) : cervicalCriteria highRisk lowRisk rotates = highRisk := by
  cases highRisk <;> simp_all [cervicalCriteria]

theorem cervical_clearance_requires_low_risk_and_rotation (highRisk : List String) (lowRisk rotates : Bool) :
    cervicalCriteria highRisk lowRisk rotates = [] ↔ highRisk = [] ∧ lowRisk = true ∧ rotates = true := by
  cases highRisk <;> cases lowRisk <;> cases rotates <;> simp [cervicalCriteria]

private def assessCanadianCSpine (input : CanadianCSpineInput) : Assessment :=
  let highRisk := reported [
    (decide (65 ≤ input.ageYears), "Idade >= 65 anos"),
    (input.dangerousMechanism, "Mecanismo perigoso: queda >= 3 pés/5 degraus, carga axial, colisão >100 km/h/capotamento/ejeção, veículo recreativo motorizado ou bicicleta"),
    (input.paresthesiasInExtremities, "Parestesias em extremidades")]
  let lowRisk := input.simpleRearEndMvc || input.sittingInEd || input.ambulatoryAnyTime ||
    input.delayedNeckPain || !input.midlineTenderness
  { exclusions := reported [
      (!input.bluntCervicalTrauma, "não há trauma contuso de cabeça ou pescoço"),
      (decide (input.ageYears < 16), "idade abaixo de 16 anos"),
      (!input.gcs15, "paciente não está alerta com GCS 15"),
      (!input.stableVitalSigns, "sinais vitais instáveis"),
      (!input.injuryWithin48Hours, "lesão ocorrida há mais de 48 horas"),
      (!eligibleCervicalPresentation input, "sem dor cervical e sem a combinação de lesão visível acima das clavículas, ausência de deambulação e mecanismo perigoso"),
      (input.acuteParalysis, "paralisia aguda"),
      (input.knownVertebralDiseaseOrPreviousSurgery, "doença vertebral conhecida ou cirurgia cervical prévia"),
      (input.penetratingNeckTrauma, "trauma cervical penetrante"),
      (input.returningForReassessment, "retorno para reavaliação da mesma lesão"),
      (input.pregnant, "gestação atual")]
    criteria := cervicalCriteria highRisk lowRisk input.canRotate45LeftAndRight
    negativeSummary := "Regra apoia não realizar imagem cervical."
    limitations := [
      "Aplica-se até 48 horas após trauma contuso de cabeça ou pescoço em paciente com idade >= 16 anos, GCS 15 e sinais vitais estáveis.",
      "Sem dor cervical, exige simultaneamente lesão visível acima das clavículas, ausência de deambulação e mecanismo perigoso.",
      "Colisão traseira simples exclui capotamento, impacto por ônibus/caminhão grande ou veículo em alta velocidade e empurrão para tráfego oposto.",
      "Dor cervical tardia é a dor que não começou imediatamente após o trauma."] }

def assessNexus (input : NexusCSpineInput) : Assessment :=
  { exclusions := reported [
      (!input.bluntCervicalTrauma, "não há trauma cervical contuso"),
      (input.penetratingTrauma, "trauma penetrante")]
    criteria := reported [
      (input.midlineTenderness, "Dor à palpação em linha média cervical"),
      (input.focalNeurologicDeficit, "Déficit neurológico focal"),
      (input.alteredAlertness, "Alteração do nível de alerta"),
      (input.intoxication, "Intoxicação"),
      (input.painfulDistractingInjury, "Lesão dolorosa distrativa")]
    negativeSummary := "NEXUS negativo; imagem cervical não indicada pela regra."
    limitations := [
      "Regra de baixa probabilidade para trauma cervical contuso; não substitui julgamento em idosos, dor persistente ou alto risco."] }

theorem nexus_negative_requires_blunt_trauma_and_all_five_negative (input : NexusCSpineInput) :
    (assessNexus input).recommendation = .noImage ↔ input.bluntCervicalTrauma = true ∧
      input.penetratingTrauma = false ∧ input.midlineTenderness = false ∧ input.focalNeurologicDeficit = false ∧
      input.alteredAlertness = false ∧ input.intoxication = false ∧ input.painfulDistractingInjury = false := by
  rcases input with ⟨blunt, penetrating, midline, focal, alertness, intoxicated, distraction⟩
  cases blunt <;> cases penetrating <;> cases midline <;> cases focal <;> cases alertness <;>
    cases intoxicated <;> cases distraction <;> simp [assessNexus, Assessment.recommendation, reported]

def unableToBearWeight (immediately atAssessment : Bool) : Bool := immediately && atAssessment

theorem ottawa_weight_bearing_requires_inability_at_both_times (immediately atAssessment : Bool) :
    unableToBearWeight immediately atAssessment = true ↔ immediately = true ∧ atAssessment = true := by
  simp [unableToBearWeight]

def ankleCriteria (input : OttawaAnkleInput) : List String :=
  reported [
    (input.malleolarZonePain && input.lateralMalleolusTenderness, "Dor maleolar + dor óssea nos 6 cm posteriores/ponta do maléolo lateral"),
    (input.malleolarZonePain && input.medialMalleolusTenderness, "Dor maleolar + dor óssea nos 6 cm posteriores/ponta do maléolo medial"),
    (input.midfootZonePain && input.navicularTenderness, "Dor no mediopé + dor óssea no navicular"),
    (input.midfootZonePain && input.fifthMetatarsalTenderness, "Dor no mediopé + dor óssea na base do 5º metatarso"),
    ((input.malleolarZonePain || input.midfootZonePain) && unableToBearWeight input.unableFourStepsImmediately input.unableFourStepsInEd,
      "Incapaz de dar 4 passos imediatamente após a lesão e na avaliação atual")]

theorem ottawa_ankle_malleolar_and_navicular_tenderness_are_zone_specific (input : OttawaAnkleInput) :
    ("Dor maleolar + dor óssea nos 6 cm posteriores/ponta do maléolo lateral" ∈ ankleCriteria input ↔
      input.malleolarZonePain = true ∧ input.lateralMalleolusTenderness = true) ∧
    ("Dor no mediopé + dor óssea no navicular" ∈ ankleCriteria input ↔
      input.midfootZonePain = true ∧ input.navicularTenderness = true) := by
  simp [ankleCriteria, reported_mem]

def isOlderThanDays (window : Nat) (elapsed : JsonNum) : Bool :=
  (ExactRat.ofNat window).lt (ExactRat.ofJsonNum elapsed)

theorem injury_windows_are_inclusive (window : Nat) (elapsed : JsonNum) :
    isOlderThanDays window elapsed = false ↔ (ExactRat.ofJsonNum elapsed).leProp (ExactRat.ofNat window) := by
  rw [← Bool.not_eq_true, isOlderThanDays, ExactRat.lt_iff_ltProp]
  simp [ExactRat.ltProp, ExactRat.leProp]

private def assessOttawaAnkle (input : OttawaAnkleInput) : Assessment :=
  { exclusions := reported [
      (decide (input.ageYears < 18), "idade abaixo de 18 anos na implementação adulta"),
      (!input.acuteAnkleOrMidfootTrauma, "não há trauma agudo de tornozelo ou mediopé"),
      (isOlderThanDays 10 input.injuryAgeDays, "lesão ocorrida há mais de 10 dias"),
      (!input.malleolarZonePain && !input.midfootZonePain, "sem dor na zona maleolar ou do mediopé"),
      (input.returningForReassessment, "retorno para reavaliação da mesma lesão"),
      (input.priorImagingForThisInjury, "já foi realizada ou solicitada radiografia desta lesão em outro serviço"),
      (input.multipleTrauma, "politrauma ou múltiplas lesões dolorosas"),
      (input.obviousDeformity, "deformidade óbvia ou suspeita de fratura/luxação"),
      (input.alteredLevelOfConsciousness, "alteração do nível de consciência"),
      (input.unreliableExamOrUnableToCommunicate, "exame não confiável ou incapacidade de comunicar/seguir instruções"),
      (input.neurovascularOrPeripheralNerveDeficit, "déficit neurovascular ou doença/deficiência de nervo periférico"),
      (input.pregnant, "gestação atual"),
      (input.isolatedSkinInjury, "lesão isolada da pele sem lesão musculoesquelética subjacente")]
    criteria := ankleCriteria input
    negativeSummary := "Ottawa tornozelo/pé negativo; radiografia não indicada pela regra."
    limitations := [
      "Esta implementação adulta aplica-se a idade >= 18 anos e trauma agudo de tornozelo ou mediopé ocorrido há no máximo 10 dias.",
      "Palpe a borda posterior dos 6 cm distais e a ponta de cada maléolo, não a região ligamentar anterior.",
      "O critério funcional exige incapacidade de dar 4 passos tanto imediatamente após a lesão quanto na avaliação atual.",
      "Gestação, lesão isolada da pele, politrauma, deformidade óbvia, reavaliação ou radiografia prévia ou exame não confiável tornam esta implementação não aplicável.",
      "Déficit neurovascular, doença/deficiência de nervo periférico ou alteração de consciência exigem avaliação de trauma e imagem conforme protocolo, não uma regra de exclusão de radiografia."] }

def kneeCriteria (input : OttawaKneeInput) : List String :=
  reported [
    (decide (55 ≤ input.ageYears), "Idade >= 55 anos"),
    (input.isolatedPatellarTenderness, "Dor isolada à palpação da patela"),
    (input.fibularHeadTenderness, "Dor à palpação da cabeça da fíbula"),
    (input.unableFlex90, "Incapaz de flexionar o joelho a 90 graus"),
    (unableToBearWeight input.unableFourStepsImmediately input.unableFourStepsInEd,
      "Incapaz de dar 4 passos imediatamente após a lesão e na avaliação atual")]

theorem ottawa_knee_age_threshold_is_inclusive (input : OttawaKneeInput) :
    "Idade >= 55 anos" ∈ kneeCriteria input ↔ 55 ≤ input.ageYears := by
  simp [kneeCriteria, reported_mem]

def assessOttawaKnee (input : OttawaKneeInput) : Assessment :=
  { exclusions := reported [
      (decide (input.ageYears < 18), "idade abaixo de 18 anos na implementação adulta"),
      (!input.acuteKneeInjury, "ausência de trauma contuso agudo do joelho"),
      (isOlderThanDays 7 input.injuryAgeDays, "lesão ocorrida há mais de 7 dias"),
      (input.returningForReassessment, "retorno para reavaliação da mesma lesão"),
      (input.referredWithRadiographs, "encaminhamento de outro serviço com radiografia desta lesão do joelho"),
      (input.otherFracture, "outra fratura identificada no mesmo trauma"),
      (input.isolatedSkinInjury, "lesão isolada da pele sem lesão musculoesquelética subjacente"),
      (input.multipleTrauma, "politrauma ou múltiplas lesões"),
      (input.pregnant, "gestação atual"),
      (input.paraplegia, "paraplegia"),
      (input.alteredLevelOfConsciousness, "alteração do nível de consciência")]
    criteria := kneeCriteria input
    negativeSummary := "Ottawa joelho negativo; radiografia não indicada pela regra."
    limitations := [
      "A regra foi derivada em adultos a partir de 18 anos avaliados até 7 dias após trauma contuso do joelho.",
      "O critério funcional exige incapacidade de dar 4 passos tanto imediatamente após a lesão quanto na avaliação atual."] }

theorem ottawa_knee_referral_or_other_fracture_excludes (input : OttawaKneeInput)
    (excluded : input.referredWithRadiographs = true ∨ input.otherFracture = true) :
    (assessOttawaKnee input).recommendation = .notApplicable := by
  apply an_excluded_patient_never_receives_a_negative_rule
  intro empty
  rcases excluded with referral | fracture
  · have reason : "encaminhamento de outro serviço com radiografia desta lesão do joelho" ∈
        (assessOttawaKnee input).exclusions := by simp [assessOttawaKnee, reported_mem, referral]
    simp [empty] at reason
  · have reason : "outra fratura identificada no mesmo trauma" ∈ (assessOttawaKnee input).exclusions := by
      simp [assessOttawaKnee, reported_mem, fracture]
    simp [empty] at reason

private def calculate : Input → Mode × Assessment
  | .canadianCtHead input => (.canadianCtHead, assessCanadianCtHead input)
  | .canadianCSpine input => (.canadianCSpine, assessCanadianCSpine input)
  | .nexusCSpine input => (.nexusCSpine, assessNexus input)
  | .ottawaAnkle input => (.ottawaAnkle, assessOttawaAnkle input)
  | .ottawaKnee input => (.ottawaKnee, assessOttawaKnee input)

private def Assessment.toJson (mode : Mode) (assessment : Assessment) : Value :=
  let decision := assessment.recommendation
  let exclusions := String.intercalate "; " assessment.exclusions
  let (summary, severity, level, recommendation) := match decision with
    | .image => ("Imagem indicada pela regra.", Severity.high, RecommendationLevel.recommend,
        s!"Critérios acionados: {String.intercalate ", " assessment.criteria}.")
    | .noImage => (assessment.negativeSummary, .low, .none,
        "Nenhum critério de imagem foi acionado pela regra selecionada.")
    | .notApplicable => (s!"Regra não aplicável: {exclusions}.", .moderate, .notApplicable,
        s!"Motivos de não aplicabilidade: {exclusions}. Use outra estratégia diagnóstica.")
  let interpretation : ClinicalInterpretation := {
    severity := severity
    summary := summary
    recommendationLevel := level
    recommendations := #[recommendation]
    warnings := assessment.limitations.toArray.map fun message => { level := .caution, message := message }
  }
  .obj #[
    ("mode", .str mode.key), ("isApplicable", .bool (decide (decision ≠ .notApplicable))),
    ("recommendation", .str decision.key), ("summary", .str summary),
    ("triggeredCriteria", .arr (assessment.criteria.toArray.map Value.str)),
    ("inapplicabilityReasons", .arr (assessment.exclusions.toArray.map Value.str)),
    ("limitations", .arr (assessment.limitations.toArray.map Value.str)), ("interpretation", interpretation.toJson)
  ]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "nonapplicability_always_precedes_imaging_recommendation", "negative_requires_eligibility_and_no_trigger",
      "cchr_vomiting_age_and_amnesia_boundaries", "cchr_recorded_eligibility_and_gcs_upper_bound",
      "ccr_alternative_eligibility_and_rotation_order",
      "nexus_blunt_and_all_five_low_risk_criteria", "ottawa_zone_specific_tenderness_and_dual_weight_bearing",
      "inclusive_ottawa_injury_windows_and_knee_age_threshold", "ottawa_knee_referral_or_other_fracture_excludes",
      "ottawa_knee_requires_explicit_exclusion_answers"
    ]
    unverifiedScope := #[
      "Exam findings, injury mechanism, safety exclusions and timing are explicit caller assertions. The rules support imaging decisions only within their respective study and implementation populations.",
      "The Canadian head rule combines its high-risk and medium-risk CT criteria into one imaging outcome. Its operational exclusions include relevant antiplatelet exposure and other locally scoped applicability restrictions.",
      "Canadian C-Spine requires a valid low-risk condition before assessing rotation. NEXUS is scoped here to blunt injury, with caution in older adults and high-risk patients.",
      "The Ottawa branches are adult implementations. Ankle includes a 10-day window and extra exam/reassessment exclusions. Knee includes day 7 and requires acute blunt knee trauma. The initial and current inability to walk four steps must both be reported."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none =>
    let message := if json.getStr? "mode" == some "ottawa-knee" &&
        ((json.getBool? "referredWithRadiographs").isNone || (json.getBool? "otherFracture").isNone) then
        "Ottawa joelho requer respostas booleanas para encaminhamento com radiografia desta lesão (referredWithRadiographs) e outra fratura no mesmo trauma (otherFracture)."
      else "Entrada inválida para regras de imagem no trauma."
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" message
  | some input =>
    let (mode, assessment) := calculate input
    okEnvelope calculatorId clinicalVersion verification (assessment.toJson mode)

private def literalString (string : String) : Value :=
  Value.obj #[("type", .str "string"), ("const", .str string)]

private def describedFinding (description : String) : Value :=
  .obj #[("type", .str "boolean"), ("description", .str description)]

private def modeSchema (mode : Mode) (typedFields : Array (String × Value)) (findings : Array String) : Value :=
  Schema.object (#[("mode", literalString mode.key)] ++ typedFields ++
    findings.map (fun field => (field, Schema.boolean)))

private def inputSchema : Value :=
  .obj #[("type", .str "object"), ("oneOf", .arr #[
    modeSchema .canadianCtHead #[("ageYears", ageRange.schema true), ("gcsAtPresentation", gcsRange.schema true), ("vomitingEpisodes", vomitingRange.schema true), ("retrogradeAmnesiaMinutes", amnesiaRange.schema true)] #[
      "minorHeadInjuryWithin24Hours", "traumaIsPrimaryEvent", "witnessedLocAmnesiaOrDisorientation",
      "gcsLessThan15At2Hours", "suspectedOpenOrDepressedSkullFracture", "basalSkullSigns",
      "dangerousMechanism", "anticoagulantOrRelevantAntiplatelet", "knownCoagulopathy",
      "postTraumaticSeizure", "penetratingSkullInjury", "acuteFocalNeurologicDeficit",
      "unstableVitalSignsOrMajorTrauma", "returningForReassessment", "pregnant"],
    modeSchema .canadianCSpine #[("ageYears", ageRange.schema true)] #[
      "bluntCervicalTrauma", "gcs15", "stableVitalSigns",
      "injuryWithin48Hours", "neckPain", "visibleInjuryAboveClavicles",
      "dangerousMechanism", "paresthesiasInExtremities", "simpleRearEndMvc",
      "sittingInEd", "ambulatoryAnyTime", "delayedNeckPain",
      "midlineTenderness", "canRotate45LeftAndRight", "acuteParalysis",
      "knownVertebralDiseaseOrPreviousSurgery", "penetratingNeckTrauma", "returningForReassessment",
      "pregnant"],
    modeSchema .nexusCSpine #[] #[
      "bluntCervicalTrauma", "penetratingTrauma", "midlineTenderness",
      "focalNeurologicDeficit", "alteredAlertness", "intoxication",
      "painfulDistractingInjury"],
    modeSchema .ottawaAnkle #[("ageYears", ageRange.schema true), ("injuryAgeDays", injuryDaysRange.schema)] #[
      "acuteAnkleOrMidfootTrauma", "malleolarZonePain", "midfootZonePain",
      "lateralMalleolusTenderness", "medialMalleolusTenderness", "navicularTenderness",
      "fifthMetatarsalTenderness", "unableFourStepsImmediately", "unableFourStepsInEd",
      "returningForReassessment", "priorImagingForThisInjury", "multipleTrauma",
      "obviousDeformity", "alteredLevelOfConsciousness", "unreliableExamOrUnableToCommunicate",
      "neurovascularOrPeripheralNerveDeficit", "pregnant", "isolatedSkinInjury"],
    modeSchema .ottawaKnee #[("ageYears", ageRange.schema true), ("injuryAgeDays", injuryDaysRange.schema),
      ("acuteKneeInjury", describedFinding "Trauma contuso agudo do joelho."),
      ("referredWithRadiographs", describedFinding "Encaminhamento de outro serviço com radiografia desta lesão do joelho."),
      ("otherFracture", describedFinding "Outra fratura identificada no mesmo trauma.")] #[
      "isolatedPatellarTenderness", "fibularHeadTenderness",
      "unableFlex90", "unableFourStepsImmediately", "unableFourStepsInEd",
      "returningForReassessment", "isolatedSkinInjury", "multipleTrauma",
      "pregnant", "paraplegia", "alteredLevelOfConsciousness"],
  ])]

private def resultSchema : Value :=
  let modes := #[Mode.canadianCtHead, .canadianCSpine, .nexusCSpine, .ottawaAnkle, .ottawaKnee]
  let recommendations := #[Recommendation.image, .noImage, .notApplicable]
  .obj #[("type", .str "object"), ("oneOf", .arr (recommendations.map fun recommendation => Schema.object #[
    ("mode", Schema.stringEnum (modes.map Mode.key)),
    ("isApplicable", .obj #[("type", .str "boolean"), ("const", .bool (decide (recommendation ≠ .notApplicable)))]),
    ("recommendation", literalString recommendation.key), ("summary", Schema.string),
    ("triggeredCriteria", Schema.array Schema.string), ("inapplicabilityReasons", Schema.array Schema.string),
    ("limitations", Schema.array Schema.string), ("interpretation", ClinicalInterpretation.schema)
  ]))]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Stiell IG, et al. Canadian CT Head Rule. Lancet. 2001;357:1391–1396. https://pubmed.ncbi.nlm.nih.gov/11356436/"
        url := "https://pubmed.ncbi.nlm.nih.gov/11356436/"
        version := "2001; PMID 11356436" },
      { id := "ref-2"
        citation := "Stiell IG, et al. Canadian C-Spine Rule. JAMA. 2001;286:1841–1848. https://doi.org/10.1001/jama.286.15.1841"
        url := "https://pubmed.ncbi.nlm.nih.gov/11597285/"
        version := "2001; PMID 11597285" },
      { id := "ref-3"
        citation := "Hoffman JR, et al. NEXUS. N Engl J Med. 2000;343:94–99. https://pubmed.ncbi.nlm.nih.gov/10891516/"
        url := "https://pubmed.ncbi.nlm.nih.gov/10891516/"
        version := "2000; PMID 10891516" },
      { id := "ref-4"
        citation := "Stiell IG, et al. Ottawa Ankle derivation. Ann Emerg Med. 1992;21(4):384–390. https://www.stepwards.com/wp-content/uploads/2016/08/1-s2.0-S0196064405826563-main.pdf"
        url := "https://www.stepwards.com/wp-content/uploads/2016/08/1-s2.0-S0196064405826563-main.pdf"
        version := "1992; PMID 1554175" },
      { id := "ref-5"
        citation := "Stiell IG, et al. Ottawa Ankle refinement and validation. JAMA. 1993;269:1127–1132. https://pubmed.ncbi.nlm.nih.gov/8433468/"
        url := "https://pubmed.ncbi.nlm.nih.gov/8433468/"
        version := "1993; PMID 8433468" },
      { id := "ref-6"
        citation := "Stiell IG, et al. Ottawa Knee derivation. Ann Emerg Med. 1995;26:405–413. https://doi.org/10.1016/S0196-0644(95)70106-0"
        url := "https://pubmed.ncbi.nlm.nih.gov/7574120/"
        version := "1995; PMID 7574120" },
      { id := "ref-7"
        citation := "NSW Agency for Clinical Innovation. Ottawa ankle rules (adult). https://aci.health.nsw.gov.au/ecat/appendices/ottawa-ankle-adult"
        url := "https://aci.health.nsw.gov.au/ecat/appendices/ottawa-ankle-adult"
        version := "ECAT appendix, published December 2023" },
      { id := "ref-8"
        citation := "NSW Agency for Clinical Innovation. Ottawa knee rules (adult). https://aci.health.nsw.gov.au/ecat/appendices/ottawa-knee"
        url := "https://aci.health.nsw.gov.au/ecat/appendices/ottawa-knee"
        version := "ECAT appendix, published December 2023" },
      { id := "ref-9"
        citation := "Secretaria de Estado da Saúde do Espírito Santo. Atendimento de Urgência ao Paciente Vítima de Trauma. https://saude.es.gov.br/Media/sesa/Protocolo/Diretriz%20Trauma.pdf"
        url := "https://saude.es.gov.br/Media/sesa/Protocolo/Diretriz%20Trauma.pdf"
        version := "Versão 2018; aprovação em 30/09/2018" },
      { id := "ref-10"
        citation := "Stiell IG, et al. CCHR prospective validation. JAMA. 2005;294:1511–1518. https://jamanetwork.com/journals/jama/fullarticle/201596"
        url := "https://jamanetwork.com/journals/jama/fullarticle/201596"
        version := "2005; PMID 16189364" },
      { id := "ref-11"
        citation := "BC Guidelines. Appropriate Use of CT for Minor Head Injury in Adults and Children. https://www2.gov.bc.ca/assets/gov/health/practitioner-pro/bc-guidelines/appropriate_imaging_full_guideline.pdf"
        url := "https://www2.gov.bc.ca/assets/gov/health/practitioner-pro/bc-guidelines/appropriate_imaging_full_guideline.pdf"
        version := "2019" },
      { id := "ref-12"
        citation := "Hoffman JR, et al. NEXUS study methodology. Ann Emerg Med. 1998;32:461–469. https://sinaiem.org/wp-content/uploads/2016/11/Hoffman-Selective-cervical-spine-radiography-in-blunt-trauma-NEXUS.pdf"
        url := "https://sinaiem.org/wp-content/uploads/2016/11/Hoffman-Selective-cervical-spine-radiography-in-blunt-trauma-NEXUS.pdf"
        version := "1998; PMID 9774931" },
      { id := "ref-13"
        citation := "Stiell IG, et al. Ottawa Knee derivation, full-text reproduction. Ann Emerg Med. 1995;26:405–413. https://citeseerx.ist.psu.edu/document?doi=cba8a95565dea657c073a551d7ac9ac66268c459&repid=rep1&type=pdf"
        url := "https://citeseerx.ist.psu.edu/document?doi=cba8a95565dea657c073a551d7ac9ac66268c459&repid=rep1&type=pdf"
        version := "1995; PMID 7574120" },
      { id := "ref-14"
        citation := "ACEP Clinical Policy on Mild Traumatic Brain Injury. Ann Emerg Med. 2023;81:e63–e105. https://pmc.ncbi.nlm.nih.gov/articles/PMC10617828/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC10617828/"
        version := "2023; PMC10617828" },
      { id := "ref-15"
        citation := "Stiell IG, et al. Canadian C-Spine Rule, full text. JAMA. 2001;286:1841–1848. https://jamanetwork.com/journals/jama/fullarticle/194296"
        url := "https://jamanetwork.com/journals/jama/fullarticle/194296"
        version := "2001; PMID 11597285" },
      { id := "ref-16"
        citation := "Verbeek PR, et al. Ankle Radiograph Utilization after Learning a Decision Rule: A 12-month Follow-up. Acad Emerg Med. 1997;4:776–779. https://onlinelibrary.wiley.com/doi/10.1111/j.1553-2712.1997.tb03783.x"
        url := "https://onlinelibrary.wiley.com/doi/10.1111/j.1553-2712.1997.tb03783.x"
        version := "1997; estudo de implementação" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Trauma Imaging Rules. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/trauma-imaging-rules.md", sha256 := "407d2ac2ed22d10b891a2571243375e7948b9339d1548155678774a87c51db8f" } }
    ]
    claims := #[
      { id := "head-rule"
        kind := .formula
        statement := "CCHR combina critérios de risco alto e médio no trauma craniano menor elegível, incluindo idade ≥65, ≥2 vômitos e amnésia retrógrada >30 minutos."
        sources := #[{ sourceId := "ref-10", locator := "Tabela 2, sete critérios da CCHR" }, { sourceId := "ref-11", locator := "p. 3, seção Canadian CT Head Rule: sete critérios e definições" }, { sourceId := "ref-14", locator := "Questão 1, Tabela 1: mais de um vômito e idade ≥65" }]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.headCriteria", "MedCalc.Calculators.TraumaImagingRules.evaluateJson"]
        theorems := #["MedCalc.Calculators.TraumaImagingRules.head_vomiting_age_and_amnesia_source_thresholds"]
        support := .sourceVerified
        notes := "Os sete critérios foram comparados com a validação de Stiell de 2005 e o apêndice oficial da Colúmbia Britânica. A Tabela 2 e a diretriz da Colúmbia Britânica usam amnésia >30 min. O quadro da validação usa 30 min ou mais e descreve queda de 3 pés ou mais. Os limiares inclusivos de vômitos e idade constam também na política ACEP de 2023." },
      { id := "cervical-rules"
        kind := .formula
        statement := "Canadian C-Spine aplica risco alto (≥65 anos, mecanismo perigoso ou parestesias) antes dos cinco fatores de baixo risco e rotação ativa de 45°; NEXUS só permite resultado negativo com trauma contuso e os cinco achados de risco ausentes."
        sources := #[
          { sourceId := "ref-2", locator := "Resumo PubMed (PMID 11597285), Results: três perguntas da regra Canadian C-Spine, idade ≥65, cinco fatores de baixo risco e rotação de 45° bilateral" },
          { sourceId := "ref-3", locator := "Resumo PubMed (PMID 10891516), Methods: cinco critérios NEXUS para baixa probabilidade em trauma cervical contuso" }
        ]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.eligibleCervicalPresentation", "MedCalc.Calculators.TraumaImagingRules.cervicalCriteria", "MedCalc.Calculators.TraumaImagingRules.assessNexus"]
        theorems := #["MedCalc.Calculators.TraumaImagingRules.cervical_high_risk_precedes_rotation", "MedCalc.Calculators.TraumaImagingRules.cervical_clearance_requires_low_risk_and_rotation", "MedCalc.Calculators.TraumaImagingRules.nexus_negative_requires_blunt_trauma_and_all_five_negative"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 nos resumos PubMed originais de Stiell 2001 (PMID 11597285) e Hoffman 2000 (PMID 10891516). Subdefinições de mecanismo perigoso, colisão traseira simples, janela de 48 h e exclusões completas do CCR não constam integralmente no resumo e permanecem rastreadas em rule-specific-eligibility." },
      { id := "ottawa-ankle"
        kind := .formula
        statement := "Ottawa tornozelo/pé vincula dor por zona aos pontos ósseos pertinentes; incapacidade para quatro passos exige ambos os momentos, após trauma e na emergência."
        sources := #[
          { sourceId := "ref-7", locator := "Request an x-ray: blocos ankle pain e midfoot pain (adaptado de Stiell 1994)" },
          { sourceId := "ref-5", locator := "Resumo PubMed (PMID 8433468): refinamento e validação prospectiva em duas etapas das regras de tornozelo e mediopé" },
          { sourceId := "ref-16", locator := "Figura 1, p. 777: reprodução autorizada das zonas, pontos de palpação e incapacidade de apoio nos dois momentos" }
        ]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.ankleCriteria", "MedCalc.Calculators.TraumaImagingRules.unableToBearWeight"]
        theorems := #["MedCalc.Calculators.TraumaImagingRules.ottawa_weight_bearing_requires_inability_at_both_times", "MedCalc.Calculators.TraumaImagingRules.ottawa_ankle_malleolar_and_navicular_tenderness_are_zone_specific"]
        support := .sourceVerified
        notes := "Critérios anatômicos e condição de apoio nos dois momentos conferidos na publicação oficial NSW em 2026-11-21 e no resumo PubMed de Stiell 1993 (PMID 8433468). A derivação de 1992 (PMID 1554175) ainda incluía idade ≥55 e cuboide antes do refinamento de 1993; o apêndice NSW não confirma todas as exclusões adicionais do fluxo." },
      { id := "ottawa-knee"
        kind := .formula
        statement := "Ottawa joelho aciona imagem com idade ≥55, dor na cabeça da fíbula ou patela isolada, flexão <90 graus ou incapacidade de quatro passos em ambos os momentos."
        sources := #[
          { sourceId := "ref-6", locator := "Resumo PubMed (PMID 7574120), Results: cinco variáveis exatas (idade ≥55, cabeça da fíbula, patela isolada, flexão a 90° e 4 passos nos dois momentos)" },
          { sourceId := "ref-8", locator := "A patient with knee pain qualifies for knee radiographs, lista de critérios" }
        ]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.kneeCriteria", "MedCalc.Calculators.TraumaImagingRules.unableToBearWeight"]
        theorems := #["MedCalc.Calculators.TraumaImagingRules.ottawa_knee_age_threshold_is_inclusive", "MedCalc.Calculators.TraumaImagingRules.ottawa_weight_bearing_requires_inability_at_both_times"]
        support := .sourceVerified
        notes := "Cinco critérios conferidos em 2026-11-21 no resumo original de Stiell 1995 (PMID 7574120) e no apêndice oficial NSW (2023). A população adulta e as exclusões são descritas separadamente a partir dos métodos da derivação." },
      { id := "head-study-population"
        kind := .domain
        statement := "O estudo de validação da CCHR incluiu idade ≥16, TCE contuso em até 24 h, GCS 13–15 e perda de consciência, amnésia ou desorientação."
        sources := #[{ sourceId := "ref-10", locator := "Methods, Study Setting and Population" }]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.assessCanadianCtHead"]
        theorems := #["MedCalc.Calculators.TraumaImagingRules.head_eligibility_matches_recorded_findings", "MedCalc.Calculators.TraumaImagingRules.head_gcs_above_fifteen_is_not_parsed"]
        support := .sourceVerified
        notes := "A validação excluiu evento primário não traumático, fratura deprimida óbvia ou lesão penetrante, déficit focal, instabilidade no trauma maior, convulsão antes da avaliação, anticoagulantes orais ou distúrbio de coagulação, retorno e gestação. O formulário agrupa instabilidade ou trauma maior e aplica a restrição moderna a certos antiagregantes. Fratura deprimida óbvia deve seguir avaliação direta, mesmo quando o campo de suspeita indica TC." },
      { id := "cervical-study-populations"
        kind := .domain
        statement := "Canadian C-Spine foi derivada em trauma contuso agudo de cabeça ou pescoço em pacientes estáveis com GCS 15 e idade ≥16. NEXUS recrutou pacientes submetidos a radiografia cervical por trauma contuso."
        sources := #[{ sourceId := "ref-15", locator := "Methods, Study Setting and Population, e Figura 1" }, { sourceId := "ref-12", locator := "Methods, Study Population" }]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.eligibleCervicalPresentation", "MedCalc.Calculators.TraumaImagingRules.assessCanadianCSpine", "MedCalc.Calculators.TraumaImagingRules.assessNexus"]
        theorems := #["MedCalc.Calculators.TraumaImagingRules.cervical_without_neck_pain_requires_the_other_three_findings"]
        support := .sourceVerified
        notes := "Canadian C-Spine requer dor cervical ou a tríade de lesão visível acima das clavículas, ausência de deambulação e mecanismo perigoso. O estudo excluiu trauma penetrante, paralisia, doença vertebral, reavaliação, gestação e lesão há mais de 48 h. A estabilidade pressupõe PAS >90 mmHg e FR de 10 a 24/min. NEXUS não incluiu trauma penetrante nem radiografias sem indicação traumática." },
      { id := "ottawa-study-populations"
        kind := .domain
        statement := "Ottawa Knee foi derivada em adultos com trauma contuso do joelho em até sete dias. O refinamento de Ottawa Ankle avaliou adultos com lesão aguda do tornozelo."
        sources := #[{ sourceId := "ref-13", locator := "Materials and Methods, p. 406, critérios de seleção" }, { sourceId := "ref-5", locator := "Resumo, Patients: coortes adultas com lesão aguda" }, { sourceId := "ref-7", locator := "Request an x-ray: zonas de dor maleolar e do mediopé" }, { sourceId := "ref-4", locator := "Materials and Methods, Patient Population, p. 385" }, { sourceId := "ref-16", locator := "Methods, Population and Setting, e Figura 1, p. 777" }]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.assessOttawaKnee", "MedCalc.Calculators.TraumaImagingRules.assessOttawaAnkle", "MedCalc.Calculators.TraumaImagingRules.isOlderThanDays"]
        theorems := #["MedCalc.Calculators.TraumaImagingRules.injury_windows_are_inclusive", "MedCalc.Calculators.TraumaImagingRules.ottawa_knee_referral_or_other_fracture_excludes", "MedCalc.Calculators.TraumaImagingRules.ottawa_knee_requires_explicit_exclusion_answers"]
        support := .sourceVerified
        notes := "Ottawa Knee exige avaliação inicial e exclui gestação, lesão cutânea isolada, alteração de consciência, paraplegia, politrauma, outra fratura no mesmo trauma e encaminhamento de outro serviço com radiografias desta lesão. Cada exclusão é avaliada antes dos critérios de radiografia. A derivação de Ottawa Ankle incluiu trauma contuso e confirma a faixa etária e a janela. O estudo posterior de implementação excluiu lesão há mais de dez dias, menores de 18, gestação, lesão de pele isolada, encaminhamento com radiografia e retorno pela mesma lesão." },
      { id := "ses-es-trauma-context"
        kind := .recommendation
        statement := "A SESA-ES recomenda TC de crânio com ECG 13 ou 14 e avaliação individualizada em uso de antitrombóticos ou coagulopatia. Na suspeita de TRM cervical, ECG <15 ou achados clínicos no fluxo indicam TC cervical."
        sources := #[{ sourceId := "ref-9", locator := "Seções 13.3.2–13.3.3, pp. 21, 23–25, Fluxos 04 e 05 e texto adjacente" }]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.evaluateJson"]
        theorems := #[]
        support := .sourceVerified
        notes := "Os fluxos estaduais contextualizam o atendimento e não determinam a saída das regras internacionais." },
      { id := "rule-specific-eligibility"
        kind := .domain
        statement := "O avaliador retorna não aplicável se houver uma exclusão coletada. O escopo operacional inclui exclusões adicionais para Ottawa Ankle e restringe CCHR em uso de antiagregante relevante."
        sources := #[{ sourceId := "documentation-1", locator := "Rule definitions represented in the implementation" }, { sourceId := "ref-14", locator := "Questão 1, recomendação nível C sobre anticoagulantes e antiagregantes, com exceção da aspirina isolada" }]
        declarations := #["MedCalc.Calculators.TraumaImagingRules.Assessment.recommendation", "MedCalc.Calculators.TraumaImagingRules.assessCanadianCtHead", "MedCalc.Calculators.TraumaImagingRules.assessOttawaAnkle"]
        theorems := #["MedCalc.Calculators.TraumaImagingRules.an_excluded_patient_never_receives_a_negative_rule", "MedCalc.Calculators.TraumaImagingRules.no_image_requires_eligibility_and_no_trigger"]
        support := .projectDecision
        notes := "O retorno e as exclusões adicionais de Ottawa Ankle são escolhas operacionais do MedCalc." }
    ]
    publicDocs := #[
      { toolId := some "canadian-ct-head"
        claimIds := #["head-rule", "head-study-population", "ses-es-trauma-context", "rule-specific-eligibility"]
        method := "CCHR: elegibilidade primeiro, depois critérios de TC."
        population := "Trauma craniano contuso primário≤24 h,≥16 anos, GCS13–15, com perda de consciência/amnésia/desorientação."
        variant := "CCHR com exclusões conservadoras do runtime; não PECARN."
        calculation := "Qualquer critério alto/intermediário sugere imagem somente se elegível. Exclusão prevalece sobre um critério presente e retorna não aplicável."
        thresholds := "GCS<15 em 2 h, fratura aberta/deprimida ou basal, vômitos≥2, idade≥65, amnésia>30 min ou mecanismo perigoso."
        interpretation := "Ausência de critério não é autorização universal de alta. Aplicar via de trauma se não elegível."
        limitations := "Bloqueia evento não traumático, penetração, déficit focal, instabilidade/politrauma, anticoagulante/antiagregante relevante, coagulopatia, convulsão, retorno e gestação. O resumo PubMed imprime >2 vômitos e >65 anos, enquanto a regra clínica publicada e o runtime usam ≥2 e ≥65."
        inputs := #[
          { label := "Idade, GCS, vômitos, amnésia", unit := "anos/pontos/episódios/minutos" },
          { label := "Trauma, elegibilidade, exclusões e sinais de risco", unit := "respostas explícitas" }
        ]
        sources := #[
          { id := "cchr2001"
            reference := .evidence "ref-1" (some "Stiell IG, et al. The Canadian CT Head Rule. Lancet. 2001;357(9266):1391–1396. DOI: 10.1016/S0140-6736(00)04561-X.") none
            role := "definition"
            supports := #["method", "population", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 11356436) conferido: 3.121 adultos GCS 13–15, cinco fatores altos e dois intermediários (incluindo amnésia >30 min). O resumo grafa >2 vômitos e >65 anos; o texto integral da Lancet permanece sob paywall." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Estrutura primária conferida no resumo; divergência tipográfica do resumo (>2/>65 vs ≥2/≥65 da regra publicada) e exclusões detalhadas exigem conferência do texto integral sob paywall." }
        discrepancies := #[
          { claim := "Os operadores de vômitos e idade no resumo PubMed coincidem literalmente com a regra implementada."
            observed := "O resumo PubMed (PMID 11356436) imprime \"vomiting >2\" e \"age >65\", enquanto a regra clínica CCHR implementada utiliza ≥2 vômitos e ≥65 anos."
            sources := #["cchr2001"]
            nature := "Divergência redacional no resumo frente à regra clínica amplamente adotada; texto integral Lancet 2001 sob paywall."
            humanDecision := "Manter ≥2 e ≥65 (mais sensíveis/conservadores) até conferência direta do quadro original da Lancet." }
        ] },
      { toolId := some "canadian-c-spine"
        claimIds := #["cervical-rules", "cervical-study-populations", "ses-es-trauma-context", "rule-specific-eligibility"]
        method := "CCR em três passos: alto risco, baixo risco para mobilizar, rotação ativa."
        population := "Trauma contuso≤48 h,≥16 anos, GCS15, estável; dor cervical ou combinação lesão supraclavicular+não deambulou+mecanismo perigoso."
        variant := "Canadian C-Spine 2001; não NEXUS."
        calculation := "Alto risco→imagem; nenhum baixo risco→imagem; baixo risco e rotação 45°bilateral preservada→sem critério de imagem."
        thresholds := "Alto risco:≥65, mecanismo perigoso, parestesias. Baixo: senta, deambula, colisão traseira simples, dor tardia ou ausência de dor mediana."
        interpretation := "Só avaliar rotação quando for seguro segundo o caminho; não usar resultado fora da população."
        limitations := "Bloqueia penetração, paralisia aguda, doença vertebral/cirurgia prévia, reavaliação, gestação e demais falhas de elegibilidade. Dor persistente exige julgamento."
        inputs := #[
          { label := "Idade", unit := "anos" },
          { label := "Elegibilidade, exclusões, alto/baixo risco, rotação", unit := "respostas explícitas" }
        ]
        sources := #[
          { id := "ccr2001"
            reference := .publicContext "Stiell IG, et al. The Canadian C-spine rule. JAMA. 2001;286(15):1841–1848. DOI: 10.1001/jama.286.15.1841." (some "https://pubmed.ncbi.nlm.nih.gov/11597285/")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 11597285) conferido: 8.924 adultos alerta/estáveis (GCS 15), três perguntas, alto risco (idade ≥65, mecanismo perigoso, parestesias), cinco fatores de baixo risco e rotação ativa de 45° bilateral. Texto integral JAMA retornou 403; exclusões detalhadas descritas da implementação." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Três passos, fatores de alto/baixo risco e rotação 45° confirmados no resumo; exclusões detalhadas não conferidas no integral (403)." } },
      { toolId := some "nexus-c-spine"
        claimIds := #["cervical-rules", "cervical-study-populations", "ses-es-trauma-context", "rule-specific-eligibility"]
        method := "NEXUS: ausência simultânea de cinco achados para baixa probabilidade de lesão cervical."
        population := "Trauma cervical contuso; penetração é não aplicável."
        variant := "NEXUS2000 para cervical, não regrasNEXUS de crânio/tórax."
        calculation := "Qualquer achado presente sugere imagem; todos ausentes retornam regra negativa se aplicável."
        thresholds := "Não é escore aditivo ou probabilidade percentual; zero critérios significa apenas caminho negativo."
        interpretation := "Julgamento clínico e protocolo local prevalecem em idoso, dor persistente ou alto risco."
        limitations := "Não fornece método para definir lesão distrativa nem interpreta radiografia; sem resposta explícita não produz conclusão."
        inputs := #[
          { label := "Dor mediana, déficit focal, alerta alterado, intoxicação, lesão distrativa", unit := "cinco respostas explícitas" },
          { label := "Trauma contuso/penetrante", unit := "confirmado" }
        ]
        sources := #[
          { id := "nexus2000"
            reference := .evidence "ref-3" (some "Hoffman JR, et al. NEXUS. N Engl J Med. 2000;343(2):94–99. DOI: 10.1056/NEJM200007133430203.") none
            role := "definition"
            supports := #["method", "population", "calculation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 10891516) conferido: 34.069 pacientes com trauma contuso e cinco critérios negativos necessários (sensibilidade 99,0% / 99,6%). Texto integral NEJM retornou 403." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Cinco critérios e trauma contuso confirmados diretamente no resumo primário." } },
      { toolId := some "ottawa-ankle"
        claimIds := #["ottawa-ankle", "ottawa-study-populations", "rule-specific-eligibility"]
        method := "Ottawa tornozelo/pé separa a zona dolorosa e critérios ósseos/funcionais."
        population := "Runtime:≥18 anos, trauma agudo≤10 dias e dor maleolar ou mediopé; exclui situações de exame não confiável/trauma complexo."
        variant := "Implementação para adultos a partir de 18 anos, com os critérios anatômicos da NSW ACI e a janela de até 10 dias dos estudos."
        calculation := "Dor maleolar+dor nos 6 cm posteriores/ponta de um maléolo ou incapacidade bilateral temporal de 4 passos→tornozelo. Dor mediopé+navicular/base 5ºmetatarso ou mesma incapacidade→pé."
        thresholds := "Incapaz de 4 passos precisa ser verdadeiro nos dois momentos, não só um. Janela 10 dias é o gate atual."
        interpretation := "Regra negativa não elimina outras lesões ou necessidade de reavaliação se persistência."
        limitations := "Gestação, retorno, imagem prévia, politrauma, deformidade, pele isolada, alteração mental/exame, nervo/perfusão excluem uso. O registro anterior da diretriz BC informa ≥19 anos. A página estava indisponível na conferência citada."
        inputs := #[
          { label := "Idade/tempo", unit := "anos/dias" },
          { label := "Zona dolorosa e pontos ósseos", unit := "Sim/Não" },
          { label := "Quatro passos logo após e no PS", unit := "duas respostas" },
          { label := "Exclusões", unit := "respostas explícitas" }
        ]
        sources := #[
          { id := "ottawa-ankle1993"
            reference := .evidence "ref-5" (some "Stiell IG, et al. Decision rules for the use of radiography in acute ankle injuries: refinement and prospective validation. JAMA. 1993;269(9):1127–1132. PMID: 8433468.") none
            role := "definition"
            supports := #["method", "population", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 8433468) conferido: refinamento e validação prospectiva em adultos (sensibilidade 100% para tornozelo e mediopé). Derivação de 1992 (PMID 1554175) ainda continha idade ≥55 e cuboide antes do refinamento." },
          { id := "ottawa-ankle1992"
            reference := .evidence "ref-4" (some "Stiell IG, et al. Ann Emerg Med. 1992;21(4):384–390.") none
            role := "definition"
            supports := #["population"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Materials and Methods, p. 385, descreve a idade mínima de 18 anos e a janela de 10 dias." },
          { id := "verbeek1997"
            reference := .evidence "ref-16" (some "Verbeek PR, et al. Acad Emerg Med. 1997;4:776–779.") none
            role := "context"
            supports := #["population"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Em Methods e na Figura 1, p. 777, o estudo exclui menores de 18 anos e lesões há mais de 10 dias." },
          { id := "nsw-ankle2023"
            reference := .evidence "ref-7" (some "NSW Agency for Clinical Innovation. Ottawa ankle rules (adult). December 2023.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Página oficial ECAT conferida: zonas de dor maleolar e mediopé, borda posterior dos 6 cm distais/ponta dos maléolos, navicular/base do 5º metatarso e quatro passos nos dois momentos." },
          { id := "bc-ankle2014"
            reference := .publicContext "Province of British Columbia. Ankle Injury: X-Ray for Acute Injury of the Ankle or Mid-Foot. 2014." (some "https://www2.gov.bc.ca/gov/content/health/practitioner-professional-resources/bc-guidelines/ankle-injury")
            role := "definition"
            supports := #["population", "limitations", "variant"]
            checkStatus := "unavailable"
            checkedOn := "2026-11-21"
            checkNote := "Página oficial da BC Guidelines esteve indisponível nesta consulta de 2026-11-21; o registro prévio de 2026-10-02 anotou população ≥19 anos, divergente do gate ≥18 do produto." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "A derivação de Stiell e a implementação de Verbeek sustentam idade ≥18 anos e lesão há até 10 dias. A NSW ACI detalha as zonas e os critérios de radiografia." }
        discrepancies := #[
          { claim := "Todas as fontes citadas sustentam a mesma idade mínima."
            observed := "Os estudos de Stiell e Verbeek incluem adultos a partir de 18 anos. O registro anterior da diretriz BC informa ≥19 anos."
            sources := #["ottawa-ankle1992", "verbeek1997", "bc-ankle2014"]
            nature := "Diferença de escopo populacional."
            humanDecision := "O aplicativo segue a idade mínima de 18 anos e a janela de até 10 dias descritas nos métodos dos estudos." }
        ] },
      { toolId := some "ottawa-knee"
        claimIds := #["ottawa-knee", "ottawa-study-populations", "rule-specific-eligibility"]
        method := "Regra de Ottawa para indicar radiografia do joelho após trauma contuso agudo."
        population := "Pacientes com 18 anos ou mais avaliados até sete dias após trauma contuso do joelho."
        variant := "Ottawa Knee para adultos, conforme a coorte de derivação de Stiell e colaboradores."
        calculation := "Qualquer critério: idade≥55, dor isolada patelar, dor cabeça fíbula, flexão<90° ou incapacidade 4 passos imediatamente E agora."
        thresholds := "Flexão 90° preservada não pontua. Incapacidade em só um momento não atende o item."
        interpretation := "Apoio à decisão de radiografia; não descarta todas as lesões ligamentares ou necessidade de seguimento."
        limitations := "A regra é inaplicável em caso de retorno pela mesma lesão, encaminhamento de outro serviço com radiografia desta lesão, outra fratura no mesmo trauma, lesão cutânea isolada, politrauma, gestação, paraplegia ou alteração da consciência."
        inputs := #[
          { label := "Idade/tempo", unit := "anos/dias" },
          { label := "Patela, fíbula, flexão, quatro passos em dois momentos", unit := "respostas explícitas" },
          { label := "Exclusões da coorte, incluindo encaminhamento com radiografia desta lesão e outra fratura no mesmo trauma", unit := "Sim/Não" }
        ]
        sources := #[
          { id := "ottawa-knee1995"
            reference := .publicContext "Stiell IG, et al. Derivation of a decision rule for the use of radiography in acute knee injuries. Ann Emerg Med. 1995;26(4):405–413. PMID: 7574120." (some "https://citeseerx.ist.psu.edu/document?doi=cba8a95565dea657c073a551d7ac9ac66268c459&repid=rep1&type=pdf")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "O artigo original descreve os cinco critérios na p. 405. Materials and Methods, p. 406, delimita o trauma contuso agudo, a janela de sete dias e as exclusões, inclusive encaminhamento com radiografias e outras fraturas." },
          { id := "nsw-knee2023"
            reference := .evidence "ref-8" (some "NSW Agency for Clinical Innovation. Ottawa knee rules (adult). December 2023.") none
            role := "definition"
            supports := #["method", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Página oficial ECAT conferida: cinco critérios, idade ≥55, flexão 90° e incapacidade de quatro passos nos dois momentos." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os cinco critérios coincidem com a derivação de 1995 e o apêndice da NSW. A triagem de elegibilidade segue as exclusões do estudo original antes de avaliar se há indicação de radiografia." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Regras de imagem no trauma"
    category := "emergency-trauma"
    description := "Canadian CT Head, Canadian C-Spine, NEXUS, Ottawa Ankle e Ottawa Knee para suporte de imagem"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Stiell IG, et al. Canadian CT Head Rule. Lancet. 2001;357:1391–1396. https://pubmed.ncbi.nlm.nih.gov/11356436/",
      "Stiell IG, et al. Canadian C-Spine Rule. JAMA. 2001;286:1841–1848. https://doi.org/10.1001/jama.286.15.1841",
      "Hoffman JR, et al. NEXUS. N Engl J Med. 2000;343:94–99. https://pubmed.ncbi.nlm.nih.gov/10891516/",
      "Stiell IG, et al. Ottawa Ankle derivation. Ann Emerg Med. 1992;21(4):384–390. https://www.stepwards.com/wp-content/uploads/2016/08/1-s2.0-S0196064405826563-main.pdf",
      "Stiell IG, et al. Ottawa Ankle refinement and validation. JAMA. 1993;269:1127–1132. https://pubmed.ncbi.nlm.nih.gov/8433468/",
      "Stiell IG, et al. Ottawa Knee derivation. Ann Emerg Med. 1995;26:405–413. https://doi.org/10.1016/S0196-0644(95)70106-0",
      "NSW Agency for Clinical Innovation. Ottawa ankle rules (adult). https://aci.health.nsw.gov.au/ecat/appendices/ottawa-ankle-adult",
      "NSW Agency for Clinical Innovation. Ottawa knee rules (adult). https://aci.health.nsw.gov.au/ecat/appendices/ottawa-knee",
      "Secretaria de Estado da Saúde do Espírito Santo. Atendimento de Urgência ao Paciente Vítima de Trauma. https://saude.es.gov.br/Media/sesa/Protocolo/Diretriz%20Trauma.pdf",
      "Stiell IG, et al. CCHR prospective validation. JAMA. 2005;294:1511–1518. https://jamanetwork.com/journals/jama/fullarticle/201596",
      "BC Guidelines. Appropriate Use of CT for Minor Head Injury in Adults and Children. https://www2.gov.bc.ca/assets/gov/health/practitioner-pro/bc-guidelines/appropriate_imaging_full_guideline.pdf",
      "Hoffman JR, et al. NEXUS study methodology. Ann Emerg Med. 1998;32:461–469. https://sinaiem.org/wp-content/uploads/2016/11/Hoffman-Selective-cervical-spine-radiography-in-blunt-trauma-NEXUS.pdf",
      "Stiell IG, et al. Ottawa Knee derivation, full-text reproduction. Ann Emerg Med. 1995;26:405–413. https://citeseerx.ist.psu.edu/document?doi=cba8a95565dea657c073a551d7ac9ac66268c459&repid=rep1&type=pdf",
      "ACEP Clinical Policy on Mild Traumatic Brain Injury. Ann Emerg Med. 2023;81:e63–e105. https://pmc.ncbi.nlm.nih.gov/articles/PMC10617828/",
      "Stiell IG, et al. Canadian C-Spine Rule, full text. JAMA. 2001;286:1841–1848. https://jamanetwork.com/journals/jama/fullarticle/194296",
      "Verbeek PR, et al. Ankle Radiograph Utilization after Learning a Decision Rule: A 12-month Follow-up. Acad Emerg Med. 1997;4:776–779. https://onlinelibrary.wiley.com/doi/10.1111/j.1553-2712.1997.tb03783.x"
    ]
    inputSchemaJson := inputSchema
    resultSchemaJson := resultSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.TraumaImagingRules
