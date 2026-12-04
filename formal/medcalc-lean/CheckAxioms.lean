import Lean
import Lean.Util.CollectAxioms
import MedCalc.EvidenceCatalog


open Lean
open MedCalc.Types

private def allowedAxioms : List Name :=
  [`propext, `Classical.choice, `Quot.sound]

private def isMedCalcDecl (name : Name) : Bool :=
  match (privateToUserName name).components with
  | `MedCalc :: _ => true
  | _ => false

private def isHttpUrl (url : String) : Bool :=
  url.startsWith "https://" || url.startsWith "http://"

private def requireUnique (label : String) (values : Array String) : CoreM Unit := do
  let mut seen : Array String := #[]
  for value in values do
    if value.trimAscii.toString.isEmpty then
      throwError "Empty identifier in {label}"
    if seen.contains value then
      throwError "Duplicate identifier `{value}` in {label}"
    seen := seen.push value

private def indexPrivateDeclarations (env : Environment) : NameMap (List ConstantInfo) := Id.run do
  let mut index : NameMap (List ConstantInfo) := {}
  for (actual, info) in env.constants.toList do
    if isPrivateName actual && isMedCalcDecl actual then
      let name := privateToUserName actual
      index := index.insert name (info :: (index.find? name).getD [])
  return index

private def findEvidenceDeclaration (env : Environment) (privateDecls : NameMap (List ConstantInfo)) (name : String) : CoreM ConstantInfo := do
  let parsed := name.toName
  if !isMedCalcDecl parsed then
    throwError "Evidence declaration must belong to MedCalc: `{name}`"
  if let some info := env.find? parsed then
    return info
  match (privateDecls.find? parsed).getD [] with
  | [info] => return info
  | [] => throwError "Evidence references a missing Lean declaration: `{name}`"
  | _ => throwError "Evidence declaration is ambiguous: `{name}`"

private def checkPublicDocs (calculatorId : String) (evidence : ScientificEvidence) : CoreM Unit := do
  if evidence.publicDocs.isEmpty then
    throwError "No public documentation registered for `{calculatorId}`"
  let toolIds := evidence.publicDocs.filterMap (·.toolId)
  requireUnique s!"public document tool IDs for {calculatorId}" toolIds
  if evidence.publicDocs.size > toolIds.size + 1 then
    throwError "Duplicate standalone public document for `{calculatorId}`"
  for doc in evidence.publicDocs do
    let label := s!"public document {calculatorId}/{doc.toolId.getD "(standalone)"}"
    requireUnique s!"claims in {label}" doc.claimIds
    for id in doc.claimIds do
      if !evidence.claims.any (·.id == id) then
        throwError "{label} references missing claim `{id}`"
    let sourceIds := doc.sources.map (·.id)
    requireUnique s!"sources in {label}" sourceIds
    for source in doc.sources do
      if source.supports.isEmpty || source.checkNote.trimAscii.toString.isEmpty then
        throwError "Source `{source.id}` in {label} requires supported topics and a technical check note"
      if let .evidence id _ _ := source.reference then
        if !evidence.sources.any (fun entry => entry.id == id && !entry.isInternalRecord) then
          throwError "Source `{source.id}` in {label} references missing or internal evidence source `{id}`"
    for discrepancy in doc.discrepancies do
      for id in discrepancy.sources do
        if !sourceIds.contains id then
          throwError "Discrepancy in {label} references missing public source `{id}`"

private def checkEvidence (env : Environment) (privateDecls : NameMap (List ConstantInfo))
    (documented : DocumentedCalculator) : CoreM MedCalc.Json.Value := do
  let calculator := documented.descriptor
  let evidence := documented.evidence
  let label := s!"evidence for {calculator.id}"
  requireUnique s!"sources in {label}" (evidence.sources.map (·.id))
  requireUnique s!"claims in {label}" (evidence.claims.map (·.id))
  checkPublicDocs calculator.id evidence
  if evidence.claims.isEmpty then
    throwError "No scientific evidence claims registered for `{calculator.id}`"
  let bibliographic := evidence.bibliographicReferences
  if bibliographic.isEmpty then
    throwError "At least one non-internal clinical bibliography source is required for `{calculator.id}`"
  if calculator.references != bibliographic then
    throwError "Bibliography for `{calculator.id}` must match non-internal clinical sources in evidence.sources"
  let mut usedSourceIds : Array String := #[]
  for claim in evidence.claims do
    for link in claim.sources do
      if !usedSourceIds.contains link.sourceId then
        usedSourceIds := usedSourceIds.push link.sourceId
  for source in evidence.sources do
    if source.citation.trimAscii.toString.isEmpty then
      throwError "Empty citation `{source.id}` in {label}"
    if source.isInternalRecord then
      if !source.url.trimAscii.toString.isEmpty then
        throwError "Internal repository record `{source.id}` in {label} must omit external URL and rely on artifact identity"
      match source.artifact with
      | some artifact =>
        if !artifact.path.startsWith "docs/clinical-references/medcalc/references/" then
          throwError "Internal repository record `{source.id}` in {label} must point under docs/clinical-references/medcalc/references/ (`{artifact.path}`)"
      | none =>
        throwError "Internal repository record `{source.id}` in {label} requires an artifact"
      if !usedSourceIds.contains source.id then
        throwError "Unused internal repository record `{source.id}` in {label}; remove or link it to a claim"
    else if !source.url.trimAscii.toString.isEmpty && !isHttpUrl source.url then
      throwError "Source `{source.id}` in {label} has a non-HTTP(S) URL: `{source.url}`"
  let mut theoremNames : Array String := #[]
  let mut statements : Array MedCalc.Json.Value := #[]
  for claim in evidence.claims do
    let claimLabel := s!"{calculator.id}/{claim.id}"
    if claim.statement.trimAscii.toString.isEmpty || claim.declarations.isEmpty then
      throwError "Claim `{claimLabel}` requires a statement and implementation declarations"
    if claim.notes != claim.notes.trimAscii.toString then
      throwError "Claim `{claimLabel}` notes must not contain leading or trailing whitespace"
    requireUnique s!"declarations in {claimLabel}" claim.declarations
    requireUnique s!"theorems in {claimLabel}" claim.theorems
    requireUnique s!"sources in {claimLabel}" (claim.sources.map (·.sourceId))
    for declaration in claim.declarations do
      discard <| findEvidenceDeclaration env privateDecls declaration
    for link in claim.sources do
      let some source := evidence.sources.find? (·.id == link.sourceId)
        | throwError "Claim `{claimLabel}` references missing source `{link.sourceId}`"
      if link.locator.trimAscii.toString.isEmpty then
        throwError "Claim `{claimLabel}` link to `{link.sourceId}` requires a locator"
      if claim.support == .sourceVerified then
        if source.isInternalRecord then
          throwError "Source-verified claim `{claimLabel}` cannot cite internal repository record `{link.sourceId}`"
        if source.version.trimAscii.toString.isEmpty || !isHttpUrl source.url then
          throwError "Source-verified claim `{claimLabel}` needs a source HTTP(S) URL, version and exact locator"
    if claim.support == .sourceVerified && (claim.sources.isEmpty || claim.notes.trimAscii.toString.isEmpty) then
      throwError "Source-verified claim `{claimLabel}` needs source links and a note describing the checked scope"
    if claim.support == .repositoryDocumented && claim.sources.isEmpty then
      throwError "Repository-documented claim `{claimLabel}` needs a source link; otherwise mark it unverified"
    if (claim.support == .unverified || claim.support == .projectDecision) && claim.notes.trimAscii.toString.isEmpty then
      throwError "Claim `{claimLabel}` requires an explanation of the unverified scope or project decision"
    for theoremName in claim.theorems do
      let info ← findEvidenceDeclaration env privateDecls theoremName
      match info with
      | .thmInfo _ => pure ()
      | _ => throwError "Claim `{claimLabel}` labels a non-theorem as a proof: `{theoremName}`"
      if !theoremNames.contains theoremName then
        let statement ← (Meta.ppExpr info.type).run'
        theoremNames := theoremNames.push theoremName
        statements := statements.push <| .obj #[
          ("name", .str theoremName), ("statement", .str statement.pretty)
        ]
  match documented.toCatalogJson with
  | .obj fields => return .obj (fields.push ("formalStatements", .arr statements))
  | _ => throwError "Unexpected calculator descriptor serialization"

def main (args : List String) : IO Unit := do
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := `MedCalc.EvidenceCatalog }] {}
  let (_, _) ← (do
    let mut theoremCount : Nat := 0
    let mut customAxioms : Array Name := #[]
    for (name, cinfo) in env.constants.map₁.toList do
      if isMedCalcDecl name then
        match cinfo with
        | .axiomInfo _ =>
          customAxioms := customAxioms.push name
        | .thmInfo _ =>
          let axioms ← Lean.collectAxioms name
          for ax in axioms do
            if !allowedAxioms.contains ax then
              throwError "Disallowed axiom `{ax}` used in theorem `{name}`!"
          theoremCount := theoremCount + 1
        | _ => pure ()
    if !customAxioms.isEmpty then
      throwError "Custom axioms are forbidden in MedCalc: {customAxioms}"
    if theoremCount == 0 then
      throwError "No MedCalc theorems found to verify!"
    let runtimeIds := MedCalc.Catalog.allCalculators.map (·.id)
    let documentedIds := MedCalc.EvidenceCatalog.allDocumentedCalculators.map (·.descriptor.id)
    requireUnique "clinical catalog" runtimeIds
    if documentedIds != runtimeIds then
      throwError "MedCalc.EvidenceCatalog must match MedCalc.Catalog.allCalculators 1-to-1 in order"
    let mut documents : Array MedCalc.Json.Value := #[]
    let mut claimCount : Nat := 0
    let mut evidenceErrors : Array MessageData := #[]
    let privateDecls := indexPrivateDeclarations env
    for documented in MedCalc.EvidenceCatalog.allDocumentedCalculators do
      try
        documents := documents.push (← checkEvidence env privateDecls documented)
        claimCount := claimCount + documented.evidence.claims.size
      catch error =>
        evidenceErrors := evidenceErrors.push m!"{documented.descriptor.id}: {error.toMessageData}"
    if !evidenceErrors.isEmpty then
      throwError m!"Scientific evidence is invalid:\n{MessageData.joinSep evidenceErrors.toList m!"\n"}"
    match args with
    | [] => pure ()
    | [outputPath] =>
      let document := MedCalc.Json.Value.obj #[
        ("engineVersion", .str engineVersion),
        ("count", MedCalc.Json.Value.ofNat documents.size),
        ("calculators", .arr documents)
      ]
      IO.FS.writeFile outputPath document.stringify
    | _ => throwError "Usage: medcalc_check_axioms [evidence-output.json]"
    IO.println s!"Verified {theoremCount} MedCalc theorems automatically: zero sorryAx, zero custom axioms."
    IO.println s!"Checked {claimCount} evidence links across {documents.size} calculators; source-review states remain explicit."
  : CoreM Unit).toIO { fileName := "<check-axioms>", fileMap := default } { env := env }
