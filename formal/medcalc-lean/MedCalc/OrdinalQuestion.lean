module

public import MedCalc.Types

@[expose] public section

namespace MedCalc

open MedCalc.Json MedCalc.Types

structure OrdinalQuestion where
  key : String
  label : String
  options : Array String
  minimum : Nat := 0
  step : Nat := 1
  description : Option String := none

namespace OrdinalQuestion

def points (question : OrdinalQuestion) (choice : Fin question.options.size) : Nat :=
  question.minimum + question.step * choice.val

def read (json : Value) (question : OrdinalQuestion) : Option (Fin question.options.size) := do
  let score ← json.getNat? question.key
  (List.finRange question.options.size).find? (fun choice => question.points choice == score)

def readOptional (json : Value) (question : OrdinalQuestion) : Option (Option (Fin question.options.size)) :=
  json.readOptional question.key fun value _ => question.read value

def field (question : OrdinalQuestion) : String × Value :=
  (question.key, .obj (#[("type", .str "integer"), ("title", .str question.label),
    ("oneOf", .arr (Array.ofFn fun choice =>
      .obj #[("const", Value.ofNat (question.points choice)), ("title", .str question.options[choice])]))] ++
    (question.description.map fun text => #[("description", .str text)]).getD #[]))

def breakdown (question : OrdinalQuestion) (choice : Fin question.options.size) : BreakdownItem :=
  ⟨question.label, .str question.options[choice], none, some (JsonNum.ofNat (question.points choice))⟩

def twoWeekFrequency (key label : String) : OrdinalQuestion :=
  { key, label, options := #["Nenhum dia", "Vários dias", "Mais da metade dos dias", "Quase todos os dias"] }

def functionalImpact : OrdinalQuestion :=
  { key := "functionalImpact"
    label := "Quanto os sintomas dificultaram o trabalho, as tarefas em casa ou a convivência? (opcional)"
    options := #["Nenhuma dificuldade", "Alguma dificuldade", "Muita dificuldade", "Dificuldade extrema"] }

end OrdinalQuestion

end MedCalc
