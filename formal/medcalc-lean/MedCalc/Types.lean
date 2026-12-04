module

public import MedCalc.Json

@[expose] public section

namespace MedCalc.Types

open MedCalc.Json

def engineVersion : String := "1.0.0"

inductive Tone where
  | neutral | sage | periwinkle | rose | warning | danger | info | success
  deriving DecidableEq

def Tone.toString : Tone → String
  | .neutral => "neutral"
  | .sage => "sage"
  | .periwinkle => "periwinkle"
  | .rose => "rose"
  | .warning => "warning"
  | .danger => "danger"
  | .info => "info"
  | .success => "success"

inductive Severity where
  | none | low | moderate | high | critical
  deriving DecidableEq

def Severity.toString : Severity → String
  | .none => "none"
  | .low => "low"
  | .moderate => "moderate"
  | .high => "high"
  | .critical => "critical"

inductive RecommendationLevel where
  | none | consider | recommend | urgent | notApplicable
  deriving DecidableEq

def RecommendationLevel.toString : RecommendationLevel → String
  | .none => "none"
  | .consider => "consider"
  | .recommend => "recommend"
  | .urgent => "urgent"
  | .notApplicable => "not-applicable"

inductive WarningLevel where
  | info | caution | danger
  deriving DecidableEq

def WarningLevel.toString : WarningLevel → String
  | .info => "info"
  | .caution => "caution"
  | .danger => "danger"

structure ClinicalWarning where
  level : WarningLevel
  message : String
  deriving DecidableEq

structure ClinicalInterpretation where
  severity : Severity
  summary : String
  recommendationLevel : RecommendationLevel
  recommendations : Array String
  warnings : Array ClinicalWarning
  deriving DecidableEq

inductive DisplayValue where
  | str (s : String)
  | num (n : JsonNum)
  deriving DecidableEq

def DisplayValue.toJson : DisplayValue → Value
  | .str s => .str s
  | .num n => .num n

structure ResultMetric where
  label : String
  value : DisplayValue
  unit : Option String := none
  deriving DecidableEq

structure BreakdownItem where
  label : String
  value : DisplayValue
  unit : Option String := none
  points : Option JsonNum := none
  deriving DecidableEq

inductive VerificationStatus where
  | compiledOnly
  | partiallyVerified
  | domainVerified
  deriving DecidableEq

def VerificationStatus.toString : VerificationStatus → String
  | .compiledOnly => "compiled-only"
  | .partiallyVerified => "partially-verified"
  | .domainVerified => "domain-verified"

structure VerificationReport where
  status : VerificationStatus
  provenProperties : Array String
  unverifiedScope : Array String
  deriving DecidableEq

/-- The identity of preserved source bytes; checking it does not establish scientific validity. -/
structure EvidenceArtifact where
  path : String
  sha256 : String
  deriving DecidableEq

/-- Bibliographic information is distinct from the support of any particular clinical claim. -/
structure EvidenceSource where
  id : String
  citation : String
  url : String
  version : String
  artifact : Option EvidenceArtifact := none
  deriving DecidableEq

structure EvidenceLink where
  sourceId : String
  locator : String
  deriving DecidableEq

inductive EvidenceKind where
  | formula | domain | classification | recommendation | implementation
  deriving DecidableEq

def EvidenceKind.toString : EvidenceKind → String
  | .formula => "formula"
  | .domain => "domain"
  | .classification => "classification"
  | .recommendation => "recommendation"
  | .implementation => "implementation"

/-- These states describe the source review, not the truth or clinical validity of a claim. -/
inductive EvidenceSupport where
  | sourceVerified | repositoryDocumented | unverified | projectDecision
  deriving DecidableEq

def EvidenceSupport.toString : EvidenceSupport → String
  | .sourceVerified => "source-verified"
  | .repositoryDocumented => "repository-documented"
  | .unverified => "unverified"
  | .projectDecision => "project-decision"

/-- A source passage supports a specific rule, with explicit implementation and proof links. -/
structure EvidenceClaim where
  id : String
  kind : EvidenceKind
  statement : String
  sources : Array EvidenceLink
  declarations : Array String
  theorems : Array String := #[]
  support : EvidenceSupport
  notes : String := ""
  deriving DecidableEq

structure PublicDocInput where
  label : String
  unit : String
  notes : Option String := none
  deriving DecidableEq

/-- A public citation may preserve alternate wording and the URL used in its technical review. -/
inductive PublicDocReference where
  | evidence (sourceId : String) (citation href : Option String)
  | publicContext (citation : String) (href : Option String)
  deriving DecidableEq

structure PublicDocSource where
  id : String
  reference : PublicDocReference
  role : String
  supports : Array String
  checkStatus : String
  checkedOn : String
  checkNote : String
  deriving DecidableEq

structure PublicDocDiscrepancy where
  claim : String
  observed : String
  sources : Array String
  nature : String
  humanDecision : String
  deriving DecidableEq

structure PublicDocCorrespondence where
  status : String
  summary : String
  deriving DecidableEq

structure PublicInstrumentDoc where
  toolId : Option String := none
  claimIds : Array String := #[]
  method : String
  population : String
  variant : String
  inputs : Array PublicDocInput
  calculation : String
  thresholds : String
  interpretation : String
  limitations : String
  sources : Array PublicDocSource
  correspondence : PublicDocCorrespondence
  discrepancies : Array PublicDocDiscrepancy := #[]
  deriving DecidableEq

structure ScientificEvidence where
  sources : Array EvidenceSource
  claims : Array EvidenceClaim
  publicDocs : Array PublicInstrumentDoc := #[]
  deriving DecidableEq

def EvidenceSource.isInternalRecord (source : EvidenceSource) : Bool :=
  match source.artifact with
  | some artifact => artifact.path.startsWith "docs/" && artifact.path.endsWith ".md"
  | none => false

def ScientificEvidence.bibliographicReferences (evidence : ScientificEvidence) : Array String :=
  (evidence.sources.filter fun source => !source.isInternalRecord).map (·.citation)

def EvidenceArtifact.toJson (artifact : EvidenceArtifact) : Value :=
  .obj #[("path", .str artifact.path), ("sha256", .str artifact.sha256)]

def EvidenceSource.toJson (source : EvidenceSource) : Value :=
  .obj (#[
    ("id", .str source.id), ("citation", .str source.citation),
    ("url", .str source.url), ("version", .str source.version)
  ] ++ (source.artifact.map fun artifact => #[("artifact", artifact.toJson)]).getD #[])

def EvidenceLink.toJson (link : EvidenceLink) : Value :=
  .obj #[("sourceId", .str link.sourceId), ("locator", .str link.locator)]

def EvidenceClaim.toJson (claim : EvidenceClaim) : Value :=
  .obj #[
    ("id", .str claim.id), ("kind", .str claim.kind.toString),
    ("statement", .str claim.statement),
    ("sources", .arr (claim.sources.map EvidenceLink.toJson)),
    ("declarations", .arr (claim.declarations.map Value.str)),
    ("theorems", .arr (claim.theorems.map Value.str)),
    ("support", .str claim.support.toString), ("notes", .str claim.notes)
  ]

structure SimpleClinicalResult where
  title : String
  value : DisplayValue
  unit : Option String := none
  tone : Tone
  interpretation : ClinicalInterpretation
  metrics : Option (Array ResultMetric) := none
  breakdown : Option (Array BreakdownItem) := none
  extraFields : Array (String × Value) := #[]

def ClinicalWarning.toJson (w : ClinicalWarning) : Value :=
  .obj #[("level", .str w.level.toString), ("message", .str w.message)]

def ClinicalInterpretation.toJson (interp : ClinicalInterpretation) : Value :=
  .obj #[
    ("severity", .str interp.severity.toString),
    ("summary", .str interp.summary),
    ("recommendationLevel", .str interp.recommendationLevel.toString),
    ("recommendations", .arr (interp.recommendations.map Value.str)),
    ("warnings", .arr (interp.warnings.map ClinicalWarning.toJson))
  ]

def ResultMetric.toJson (m : ResultMetric) : Value :=
  let base := #[("label", .str m.label), ("value", m.value.toJson)]
  let withUnit := match m.unit with
    | some u => base.push ("unit", .str u)
    | none => base
  .obj withUnit

def BreakdownItem.toJson (b : BreakdownItem) : Value :=
  let base := #[("label", .str b.label), ("value", b.value.toJson)]
  let withUnit := match b.unit with
    | some u => base.push ("unit", .str u)
    | none => base
  let withPoints := match b.points with
    | some p => withUnit.push ("points", .num p)
    | none => withUnit
  .obj withPoints

def VerificationReport.toJson (v : VerificationReport) : Value :=
  .obj #[
    ("status", .str v.status.toString),
    ("provenProperties", .arr (v.provenProperties.map Value.str)),
    ("unverifiedScope", .arr (v.unverifiedScope.map Value.str))
  ]

def SimpleClinicalResult.toJson (r : SimpleClinicalResult) : Value := Id.run do
  let mut fields : Array (String × Value) := #[
    ("title", .str r.title),
    ("value", r.value.toJson)
  ]
  if let some u := r.unit then
    fields := fields.push ("unit", .str u)
  fields := fields.push ("tone", .str r.tone.toString)
  for pair in r.extraFields do
    fields := fields.push pair
  if let some ms := r.metrics then
    fields := fields.push ("metrics", .arr (ms.map ResultMetric.toJson))
  if let some bs := r.breakdown then
    fields := fields.push ("breakdown", .arr (bs.map BreakdownItem.toJson))
  fields := fields.push ("interpretation", r.interpretation.toJson)
  return .obj fields

def okEnvelope
    (calculatorId : String)
    (clinicalVersion : String)
    (verification : VerificationReport)
    (valueJson : Value) : Value :=
  .obj #[
    ("ok", .bool true),
    ("calculatorId", .str calculatorId),
    ("clinicalVersion", .str clinicalVersion),
    ("engineVersion", .str engineVersion),
    ("verification", verification.toJson),
    ("value", valueJson)
  ]

def errorEnvelope
    (calculatorId : String)
    (clinicalVersion : String)
    (code : String)
    (reason : String)
    (fieldErrors : Array (String × String) := #[]) : Value :=
  .obj (#[
    ("ok", .bool false),
    ("calculatorId", .str calculatorId),
    ("clinicalVersion", .str clinicalVersion),
    ("engineVersion", .str engineVersion),
    ("code", .str code),
    ("reason", .str reason)
  ] ++ (if fieldErrors.isEmpty then #[] else
    #[("fieldErrors", .obj (fieldErrors.map fun (key, text) => (key, .str text)))]))

theorem okEnvelope_getBool_ok (id version : String) (verification : VerificationReport)
    (value : Value) : (okEnvelope id version verification value).getBool? "ok" = some true := rfl

theorem errorEnvelope_getBool_ok (id version code reason : String)
    (fieldErrors : Array (String × String)) :
    (errorEnvelope id version code reason fieldErrors).getBool? "ok" = some false := by
  cases empty : fieldErrors.isEmpty <;> simp only [errorEnvelope, empty, Bool.false_eq_true, ite_false, ite_true] <;> rfl

namespace Schema

def primitive (name : String) : Value := .obj #[("type", .str name)]
def string : Value := primitive "string"
def number : Value := primitive "number"
def integer : Value := primitive "integer"
def boolean : Value := primitive "boolean"

def nonnegative : Value := .obj #[("type", .str "number"), ("minimum", Value.ofNat 0)]
def positive : Value := .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]

def boundedNat (min max : Nat) : Value :=
  .obj #[("type", .str "integer"), ("minimum", Value.ofNat min), ("maximum", Value.ofNat max)]

def stringEnum (choices : Array String) : Value :=
  .obj #[("type", .str "string"), ("enum", .arr (choices.map Value.str))]

def array (items : Value) : Value :=
  .obj #[("type", .str "array"), ("items", items)]

def object (required : Array (String × Value)) (optional : Array (String × Value) := #[]) : Value :=
  .obj #[
    ("type", .str "object"),
    ("required", .arr (required.map fun (name, _) => .str name)),
    ("properties", .obj (required ++ optional))
  ]

end Schema

def ClinicalInterpretation.schema : Value :=
  let severities : Array Severity := #[.none, .low, .moderate, .high, .critical]
  let recommendations : Array RecommendationLevel := #[.none, .consider, .recommend, .urgent, .notApplicable]
  let warningLevels : Array WarningLevel := #[.info, .caution, .danger]
  let warningSchema := Schema.object #[
    ("level", Schema.stringEnum (warningLevels.map WarningLevel.toString)),
    ("message", Schema.string)
  ]
  Schema.object #[
    ("severity", Schema.stringEnum (severities.map Severity.toString)),
    ("summary", Schema.string),
    ("recommendationLevel", Schema.stringEnum (recommendations.map RecommendationLevel.toString)),
    ("recommendations", Schema.array Schema.string),
    ("warnings", Schema.array warningSchema)
  ]

def SimpleClinicalResult.schema
    (extraFields : Array (String × Value))
    (valueSchema : Value := Schema.number)
    (optionalFields : Array (String × Value) := #[]) : Value :=
  let displayValue := Value.obj #[("type", .arr #[.str "number", .str "string"])]
  let itemFields := #[("label", Schema.string), ("value", displayValue)]
  let unitFields := #[("unit", Schema.string)]
  let tones : Array Tone := #[.neutral, .sage, .periwinkle, .rose, .warning, .danger, .info, .success]
  Schema.object (#[
    ("title", Schema.string),
    ("value", valueSchema),
    ("tone", Schema.stringEnum (tones.map Tone.toString)),
    ("interpretation", ClinicalInterpretation.schema)
  ] ++ extraFields) (unitFields ++ #[
    ("metrics", Schema.array (Schema.object itemFields unitFields)),
    ("breakdown", Schema.array (Schema.object itemFields (unitFields.push ("points", Schema.number))))
  ] ++ optionalFields)

structure ScoreBand where
  key : String
  label : String
  min : Nat
  max : Nat
  tone : Tone
  shortLabel : Option String := none

def ScoreBand.toJson (band : ScoreBand) : Value :=
  .obj (#[
    ("key", .str band.key), ("label", .str band.label),
    ("min", Value.ofNat band.min), ("max", Value.ofNat band.max), ("tone", .str band.tone.toString)
  ] ++ (band.shortLabel.map fun label => #[("shortLabel", Value.str label)]).getD #[])

structure CalculatorDescriptor where
  id : String
  name : String
  category : String
  description : String
  clinicalVersion : String
  verification : VerificationReport
  references : Array String
  inputSchemaJson : Value
  resultSchemaJson : Value
  scoreBands : Array ScoreBand := #[]
  evaluate : Value → Value

def CalculatorDescriptor.catalogFields (d : CalculatorDescriptor) : Array (String × Value) :=
  #[
    ("id", .str d.id),
    ("name", .str d.name),
    ("category", .str d.category),
    ("description", .str d.description),
    ("clinicalVersion", .str d.clinicalVersion),
    ("engineVersion", .str engineVersion),
    ("verification", d.verification.toJson),
    ("references", .arr (d.references.map Value.str)),
    ("inputSchema", d.inputSchemaJson),
    ("resultSchema", d.resultSchemaJson)
  ] ++ if d.scoreBands.isEmpty then #[] else #[("scoreBands", .arr (d.scoreBands.map ScoreBand.toJson))]

def optionalDocString (key : String) (value : Option String) : Array (String × Value) :=
  (value.map fun text => #[(key, .str text)]).getD #[]

def PublicDocInput.toJson (input : PublicDocInput) : Value :=
  .obj (#[("label", .str input.label), ("unit", .str input.unit)] ++ optionalDocString "notes" input.notes)

def PublicDocSource.toJson (sources : Array EvidenceSource) (source : PublicDocSource) : Value :=
  let rendered : String × Option String := match source.reference with
    | .publicContext citation href => (citation, href)
    | .evidence id citation href =>
      let original := sources.find? fun (entry : EvidenceSource) => entry.id == id
      let displayCitation := citation.orElse fun _ => original.map EvidenceSource.citation
      let fallbackHref := (original.map EvidenceSource.url).filter fun url => !url.isEmpty
      (displayCitation.getD "", href.orElse fun _ => fallbackHref)
  let (citation, href) := rendered
  .obj (#[("id", .str source.id), ("citation", .str citation),
    ("role", .str source.role), ("supports", .arr (source.supports.map Value.str)),
    ("technicalCheck", .obj #[("status", .str source.checkStatus), ("checkedOn", .str source.checkedOn),
      ("note", .str source.checkNote)])] ++ optionalDocString "href" href)

def PublicDocDiscrepancy.toJson (item : PublicDocDiscrepancy) : Value :=
  .obj #[("claim", .str item.claim), ("observed", .str item.observed),
    ("sources", .arr (item.sources.map Value.str)), ("nature", .str item.nature),
    ("humanDecision", .str item.humanDecision)]

def PublicInstrumentDoc.toJson (sources : Array EvidenceSource) (doc : PublicInstrumentDoc) : Value :=
  .obj (#[("method", .str doc.method), ("population", .str doc.population), ("variant", .str doc.variant),
    ("inputs", .arr (doc.inputs.map PublicDocInput.toJson)), ("calculation", .str doc.calculation),
    ("thresholds", .str doc.thresholds), ("interpretation", .str doc.interpretation),
    ("limitations", .str doc.limitations), ("sources", .arr (doc.sources.map (PublicDocSource.toJson sources))),
    ("correspondence", .obj #[("status", .str doc.correspondence.status), ("summary", .str doc.correspondence.summary)]),
    ("discrepancies", .arr (doc.discrepancies.map PublicDocDiscrepancy.toJson))]
    ++ optionalDocString "toolId" doc.toolId
    ++ (if doc.claimIds.isEmpty then #[] else #[("claimIds", .arr (doc.claimIds.map Value.str))]))

def ScientificEvidence.toJson (evidence : ScientificEvidence) : Value :=
  .obj (#[
    ("sources", .arr (evidence.sources.map EvidenceSource.toJson)),
    ("claims", .arr (evidence.claims.map EvidenceClaim.toJson))
  ] ++ if evidence.publicDocs.isEmpty then #[] else
    #[("publicDocs", .arr (evidence.publicDocs.map (PublicInstrumentDoc.toJson evidence.sources)))])

/-- Pairs a runtime descriptor with its structured scientific evidence for native API and build-time auditing. -/
structure DocumentedCalculator where
  descriptor : CalculatorDescriptor
  evidence : ScientificEvidence

def DocumentedCalculator.toCatalogJson (d : DocumentedCalculator) : Value :=
  .obj (d.descriptor.catalogFields.push ("evidence", d.evidence.toJson))

end MedCalc.Types
