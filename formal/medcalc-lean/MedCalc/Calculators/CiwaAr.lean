module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.CiwaAr

open MedCalc.Json MedCalc.Types

def calculatorId := "ciwa-ar"
def clinicalVersion := "1.0.0"

structure Item where
  key : String
  label : String
  anchors : Array String

private def anchored (zero one four seven : String) : Array String :=
  #[zero, one, "Entre 1 e 4", "Entre 1 e 4", four, "Entre 4 e 7", "Entre 4 e 7", seven]

def items : Array Item := #[
  ⟨"nausea", "Náusea e vômito", anchored "Sem náusea ou vômito" "Náusea leve, sem vômito"
    "Náusea intermitente com ânsia" "Náusea constante, ânsias e vômitos frequentes"⟩,
  ⟨"tremor", "Tremor", anchored "Sem tremor" "Palpável nas pontas dos dedos, sem tremor visível"
    "Tremor moderado com os braços estendidos" "Tremor intenso mesmo com os braços em repouso"⟩,
  ⟨"sweating", "Sudorese paroxística", anchored "Sem suor visível" "Palmas úmidas"
    "Gotas de suor na testa" "Sudorese profusa"⟩,
  ⟨"anxiety", "Ansiedade", anchored "Sem ansiedade" "Ansiedade leve"
    "Ansiedade moderada ou atitude defensiva" "Pânico ou ansiedade intensa"⟩,
  ⟨"agitation", "Agitação", anchored "Atividade habitual" "Atividade ligeiramente aumentada"
    "Inquietação moderada" "Anda quase toda a entrevista ou se debate constantemente"⟩,
  ⟨"tactile", "Alterações táteis", #["Ausentes", "Prurido, formigamento, ardor ou dormência muito leves",
    "Sintomas sensitivos leves", "Sintomas sensitivos moderados", "Alucinações moderadamente intensas",
    "Alucinações intensas", "Alucinações extremamente intensas", "Alucinações contínuas"]⟩,
  ⟨"auditory", "Alterações auditivas", #["Ausentes", "Sons ásperos ou assustadores, muito leves",
    "Alteração leve", "Alteração moderada", "Alucinações moderadamente intensas", "Alucinações intensas",
    "Alucinações extremamente intensas", "Alucinações contínuas"]⟩,
  ⟨"visual", "Alterações visuais", #["Ausentes", "Sensibilidade à luz ou percepção visual alterada, muito leve",
    "Alteração leve", "Alteração moderada", "Alucinações moderadamente intensas", "Alucinações intensas",
    "Alucinações extremamente intensas", "Alucinações contínuas"]⟩,
  ⟨"headache", "Cefaleia ou plenitude cefálica", #["Ausente", "Muito leve", "Leve", "Moderada",
    "Moderadamente intensa", "Intensa", "Muito intensa", "Extremamente intensa"]⟩,
  ⟨"orientation", "Orientação e consciência", #["Orientado, faz adições seriadas",
    "Falha nas adições ou hesita quanto à data", "Erro de data de até dois dias", "Erro de data maior que dois dias",
    "Desorientação quanto ao local ou à pessoa"]⟩
]

def itemSchema (item : Item) : Value :=
  .obj #[("type", .str "integer"), ("title", .str item.label),
    ("oneOf", .arr (item.anchors.mapIdx fun i label =>
      .obj #[("const", Value.ofNat i), ("title", .str s!"{i} — {label}")]))]

def readItem (json : Value) (item : Item) : Option (Option Nat) :=
  json.readOptional item.key fun value key => do
    let points ← value.getNat? key
    if points < item.anchors.size then some points else none

structure Safety where
  canCommunicate : Option Bool
  delirium : Option Bool
  seizure : Option Bool
  newHallucinations : Option Bool

def Safety.complicated (s : Safety) : Bool :=
  s.delirium == some true || s.seizure == some true || s.newHallucinations == some true

def Safety.inapplicable (s : Safety) : Bool :=
  s.delirium == some true || s.canCommunicate == some false

def Safety.canScore (s : Safety) : Bool :=
  s.delirium == some false && s.canCommunicate == some true

theorem delirium_precludes_scoring (s : Safety) (h : s.delirium = some true) :
    s.inapplicable = true ∧ s.complicated = true ∧ s.canScore = false := by
  simp [Safety.inapplicable, Safety.complicated, Safety.canScore, h]

def score (observations : Array (Option Nat)) : Option Nat := do
  let answered ← observations.mapM id
  return answered.foldl (· + ·) 0

private theorem fold_score_bound (values : List Nat) (initial : Nat) (h : ∀ n ∈ values, n ≤ 7) :
    values.foldl (· + ·) initial ≤ initial + values.length * 7 := by
  induction values generalizing initial with
  | nil => simp
  | cons n rest ih =>
    have step := ih (initial + n) (fun k mem => h k (List.mem_cons_of_mem n mem))
    have first := h n (List.mem_cons_self)
    simp only [List.foldl_cons, List.length_cons, Nat.add_mul] at *
    omega

theorem total_at_most_67 (otherItems : List Nat) (orientation : Nat)
    (h : ∀ n ∈ otherItems, n ≤ 7) (count : otherItems.length = 9) (last : orientation ≤ 4) :
    otherItems.foldl (· + ·) 0 + orientation ≤ 67 := by
  have bound := fold_score_bound otherItems 0 h
  omega

def scoreBands : Array ScoreBand := #[
  ⟨"mild", "Leve", 0, 9, .info, none⟩,
  ⟨"moderate", "Moderada", 10, 18, .warning, none⟩,
  ⟨"severe", "Grave", 19, 67, .danger, none⟩
]

def band (n : Nat) : ScoreBand :=
  if n ≥ scoreBands[2].min then scoreBands[2]
  else if n ≥ scoreBands[1].min then scoreBands[1] else scoreBands[0]

theorem asam_boundaries (n : Nat) :
    ((band n).key = "mild" ↔ n < 10) ∧
    ((band n).key = "moderate" ↔ 10 ≤ n ∧ n < 19) ∧
    ((band n).key = "severe" ↔ 19 ≤ n) := by
  by_cases high : 19 ≤ n <;> by_cases middle : 10 ≤ n <;>
    simp [band, scoreBands, high, middle] <;> omega

def calculate (answers : Array (Option Nat)) (safety : Safety) : SimpleClinicalResult :=
  let total := if safety.canScore then score answers else none
  let classification := total.map band
  let status := if safety.inapplicable then "inapplicable" else if total.isSome then "scored" else "incomplete"
  let urgent := safety.complicated
  { title := "CIWA-Ar"
    value := match total with
      | some points => .num (JsonNum.ofNat points)
      | none => .str (if safety.inapplicable then "Não aplicável" else "Incompleto")
    unit := if total.isSome then some "/ 67 pontos" else none
    tone := if urgent then .danger else (classification.map (·.tone)).getD .info
    interpretation := {
      severity := if urgent then .critical else match classification.map (·.key) with
        | some "severe" => .high
        | some "moderate" => .moderate
        | some _ => .low
        | none => .none
      summary := match classification with
        | some b => "Abstinência " ++ b.label.toLower ++ " pela faixa numérica da ASAM 2020."
        | none => if safety.inapplicable then "A escala exige comunicação confiável e ausência de delirium."
          else "Confirme a aplicabilidade e responda aos dez itens para obter a pontuação."
      recommendationLevel := if urgent then .urgent else .consider
      recommendations := if urgent then
          #["Avalie imediatamente possível abstinência complicada e diagnósticos concorrentes."]
        else #["Interprete a gravidade no contexto clínico e avalie outras causas dos sintomas."]
      warnings := (if urgent then #[⟨.danger, "Convulsão, delirium ou alucinações novas exigem avaliação urgente, independentemente da pontuação."⟩]
        else if safety.seizure.isNone || safety.newHallucinations.isNone then
          #[⟨.caution, "O registro de sinais de abstinência complicada está incompleto."⟩] else #[]) ++
        #[⟨.info, "Faixas numéricas da ASAM 2020: 0–9, 10–18, ≥19. Protocolos com outros cortes podem classificar o mesmo total de modo diferente."⟩] }
    breakdown := total.map fun _ => items.mapIdx fun i item =>
      let points := answers[i]?.join.getD 0
      {label := item.label, value := .str (item.anchors[points]?.getD ""), points := some (JsonNum.ofNat points)}
    extraFields := #[
      ("status", .str status), ("score", (total.map Value.ofNat).getD .null),
      ("severityBand", (classification.map fun b => Value.str b.key).getD .null),
      ("urgentAssessment", .bool urgent)
    ] }

def references : Array EvidenceSource := #[
  ⟨"sullivan", "Sullivan JT et al. Br J Addict. 1989;84:1353–1357.", "https://pubmed.ncbi.nlm.nih.gov/2597811/", "1989", none⟩,
  ⟨"form", "Clinical Institute Withdrawal Assessment of Alcohol Scale, Revised (CIWA-Ar). Formulário reproduzido no SAMHSA TIP 42.", "https://www.ncbi.nlm.nih.gov/books/NBK571018/bin/ap2.p305.pdf", "CIWA-Ar (revisão de 1989)", none⟩,
  ⟨"asam", "ASAM Clinical Practice Guideline on Alcohol Withdrawal Management. 2020.", "https://www.asam.org/docs/default-source/quality-science/the_asam_clinical_practice_guideline_on_alcohol-1.pdf", "2020", none⟩,
  ⟨"ms", "Ministério da Saúde. Linha de Cuidado para Transtornos por Uso de Álcool no Adulto.", "https://linhasdecuidado.saude.gov.br/portal/transtornos-por-uso-de-alcool-no-adulto/unidade-hospitalar/avaliacao-conduta/", "Edição web", none⟩
]

def evidence : ScientificEvidence :=
  { sources := references
    claims := #[
      { id := "ordinal-sum", kind := .formula
        statement := "O instrumento soma nove itens de 0 a 7 e orientação de 0 a 4, até 67 pontos."
        sources := #[⟨"form", "Appendix C, pp. 306–307, dez itens e total"⟩]
        declarations := #["MedCalc.Calculators.CiwaAr.items", "MedCalc.Calculators.CiwaAr.score"]
        theorems := #["MedCalc.Calculators.CiwaAr.total_at_most_67"]
        support := .sourceVerified
        notes := "A ficha reproduzida no SAMHSA TIP 42 sustenta as âncoras e seus limites. As opções usam descrições em português e as âncoras intermediárias sem descritor são identificadas como tais." },
      { id := "severity", kind := .classification
        statement := "As faixas numéricas são leve 0–9, moderada 10–18, grave 19–67."
        sources := #[⟨"asam", "Tabela 1, Alcohol Withdrawal Severity"⟩]
        declarations := #["MedCalc.Calculators.CiwaAr.scoreBands", "MedCalc.Calculators.CiwaAr.band"]
        theorems := #["MedCalc.Calculators.CiwaAr.asam_boundaries"]
        support := .sourceVerified
        notes := "Faixas de exemplo da ASAM adotadas explicitamente. A guideline ressalta a variação de limiares entre serviços." },
      { id := "urgent", kind := .recommendation
        statement := "Sinais de abstinência complicada exigem avaliação urgente. Delirium torna o CIWA-Ar inaplicável."
        sources := #[⟨"asam", "Tabela 1 e recomendações I.6, II.12, VI.4 e VI.9"⟩]
        declarations := #["MedCalc.Calculators.CiwaAr.Safety.complicated", "MedCalc.Calculators.CiwaAr.calculate"]
        theorems := #["MedCalc.Calculators.CiwaAr.delirium_precludes_scoring"]
        support := .sourceVerified
        notes := "Conferidos os sinais de complicação e a restrição do CIWA-Ar em delirium, que depende de relato do paciente." },
      { id := "historical-cuts", kind := .classification
        statement := "As atribuições de <8/8–15/>15 e <10/10–19/≥20 ao trabalho original permanecem sem confirmação."
        sources := #[⟨"sullivan", "Resumo do artigo original"⟩]
        declarations := #["MedCalc.Calculators.CiwaAr.scoreBands"]
        support := .unverified
        notes := "O resumo confirma dez itens e não estabelece essas faixas. A nota prática de <10 da ficha não é uma classificação em três níveis." },
      { id := "unanswered", kind := .implementation
        statement := "Um item em branco mantém a pontuação incompleta. O alerta por sinal conhecido independe das respostas em branco."
        sources := #[]
        declarations := #["MedCalc.Calculators.CiwaAr.readItem", "MedCalc.Calculators.CiwaAr.calculate"]
        support := .projectDecision
        notes := "As perguntas começam sem respostas e o total exige aplicabilidade confirmada. Pulso e pressão não somam pontos." }
    ]
    publicDocs := #[{
      claimIds := #["ordinal-sum", "severity", "urgent", "historical-cuts", "unanswered"]
      method := "Clinical Institute Withdrawal Assessment for Alcohol, revisada."
      population := "Adultos em avaliação de abstinência alcoólica, capazes de responder de forma confiável."
      variant := "Dez itens de Sullivan, com faixas numéricas da ASAM 2020."
      inputs := #[
        ⟨"Náusea, tremor, sudorese, ansiedade, agitação, alterações táteis, auditivas e visuais, cefaleia", "0–7 por item", none⟩,
        ⟨"Orientação e consciência", "0–4", none⟩,
        ⟨"Comunicação, delirium, convulsão e alucinações novas", "sim/não", some "Aplicabilidade e alerta clínico, sem pontos."⟩]
      calculation := "Some os dez itens preenchidos, com total de 0 a 67 pontos."
      thresholds := "Leve 0–9, moderada 10–18, grave 19–67 pela ASAM 2020."
      interpretation := "Convulsão, delirium ou alucinações novas requerem avaliação urgente independentemente do total."
      limitations := "Inaplicável no delirium ou com comunicação não confiável. Sintomas concomitantes podem alterar o total. O diagnóstico é clínico."
      sources := #[
        ⟨"form", .evidence "form" none none, "definition", #["inputs", "calculation"], "relevant-content-checked", "2026-11-22", "As opções foram conferidas na ficha de Sullivan no apêndice C do SAMHSA TIP 42."⟩,
        ⟨"asam", .evidence "asam" none none, "definition", #["thresholds", "interpretation", "limitations"], "relevant-content-checked", "2026-11-22", "Tabela 1 e recomendações de avaliação de delirium e convulsão."⟩,
        ⟨"ms", .evidence "ms" none none, "context", #["population"], "relevant-content-checked", "2026-11-22", "A linha de cuidado recomenda o uso em contexto hospitalar."⟩]
      correspondence := ⟨"matched", "O total reproduz a ficha CIWA-Ar e as faixas correspondem à ASAM 2020."⟩
    }] }

def verification : VerificationReport :=
  ⟨.partiallyVerified, #["score-bounded-by-67", "asam-bands", "delirium-inapplicable-and-urgent"],
    #["A escala exige avaliação clínica dos sintomas e da aplicabilidade."]⟩

def safetyFields : Array (String × Value) := #[
  ("canCommunicate", Schema.boolean), ("delirium", Schema.boolean),
  ("seizure", Schema.boolean), ("newHallucinations", Schema.boolean)]

def parseInput (json : Value) : Option (Array (Option Nat) × Safety) := do
  let .obj _ := json | none
  let answers ← items.mapM (readItem json)
  let safety : Safety := ⟨← json.readOptional "canCommunicate" Value.getBool?,
    ← json.readOptional "delirium" Value.getBool?, ← json.readOptional "seizure" Value.getBool?,
    ← json.readOptional "newHallucinations" Value.getBool?⟩
  return (answers, safety)

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some (answers, safety) => okEnvelope calculatorId clinicalVersion verification (calculate answers safety).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe opções válidas dos itens CIWA-Ar."

def descriptor : CalculatorDescriptor :=
  { id := calculatorId, name := "CIWA-Ar", category := "critical-care-sepsis"
    description := "Gravidade dos sintomas de abstinência alcoólica pela CIWA-Ar com faixas ASAM 2020."
    clinicalVersion := clinicalVersion, verification := verification
    references := references.map (·.citation)
    inputSchemaJson := Schema.object #[] (safetyFields ++ (items.map fun item => (item.key, itemSchema item)))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("status", Schema.stringEnum #["scored", "incomplete", "inapplicable"]),
      ("score", .obj #[("type", .arr #[.str "integer", .str "null"])]),
      ("severityBand", .obj #[("enum", .arr #[.str "mild", .str "moderate", .str "severe", .null])]),
      ("urgentAssessment", Schema.boolean)] (.obj #[("type", .arr #[.str "number", .str "string"])])
    scoreBands := scoreBands
    evaluate := evaluateJson }

end MedCalc.Calculators.CiwaAr
