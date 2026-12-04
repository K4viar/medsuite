import MedCalc.Program
import MedCalc.OrdinalQuestion
import MedCalc.Calculators.Apgar
import MedCalc.Calculators.Chads2

namespace Audit

set_option maxRecDepth 12000

open MedCalc MedCalc.Json MedCalc.Types MedCalc.Catalog

theorem ordinal_floor (q : OrdinalQuestion) (i : Fin q.options.size) :
    q.minimum ≤ q.points i := Nat.le_add_right _ _

theorem ordinal_strict (q : OrdinalQuestion) (positive : 0 < q.step)
    (i j : Fin q.options.size) (order : i.val < j.val) : q.points i < q.points j :=
  Nat.add_lt_add_left (Nat.mul_lt_mul_of_pos_left order positive) _

theorem ordinal_injective (q : OrdinalQuestion) (positive : 0 < q.step)
    (i j : Fin q.options.size) (equal : q.points i = q.points j) : i = j := by
  apply Fin.ext
  rcases Nat.lt_trichotomy i.val j.val with h | h | h
  · exact False.elim ((Nat.ne_of_lt (ordinal_strict q positive i j h)) equal)
  · exact h
  · exact False.elim ((Nat.ne_of_lt (ordinal_strict q positive j i h)) equal.symm)

def flatQuestion : OrdinalQuestion := { key := "q", label := "q", options := #["A", "B"], step := 0 }

def firstChoice : Fin flatQuestion.options.size := ⟨0, by decide⟩
def secondChoice : Fin flatQuestion.options.size := ⟨1, by decide⟩

theorem distinct_choices_collision :
    firstChoice ≠ secondChoice ∧ flatQuestion.points firstChoice = flatQuestion.points secondChoice := by decide

theorem optional_absent (v : Value) (key : String) (read : Value → String → Option α)
    (absent : v.getField? key = none) : v.readOptional key read = some none := by
  simp [Value.readOptional, absent]

theorem optional_present (v field : Value) (key : String) (read : Value → String → Option α)
    (present : v.getField? key = some field) : v.readOptional key read = (read v key).map some := by
  simp [Value.readOptional, present]

theorem dispatch_unknown (id raw : String) (missing : findCalculator? id = none) :
    evaluateCalculator id raw = unknownCalculator id := by
  unfold evaluateCalculator
  rw [missing]

theorem dispatch_parsed (id raw : String) (value : Value) (ok : parse raw = .ok value) :
    evaluateCalculator id raw = evaluateCalculatorValue id value := by
  unfold evaluateCalculator evaluateCalculatorValue
  cases h : findCalculator? id
  · rfl
  · simp only [ok]

theorem dispatch_parse_error (id raw err : String) (d : CalculatorDescriptor)
    (found : findCalculator? id = some d) (bad : parse raw = .error err) :
    evaluateCalculator id raw = errorEnvelope d.id d.clinicalVersion "INVALID_JSON"
      ("JSON de entrada inválido: " ++ err) := by
  unfold evaluateCalculator
  rw [found, bad]

open MedCalc.Calculators

theorem apgar_permutation (a p g m r : Fin 3) :
    Apgar.Components.score ⟨a,p,g,m,r⟩ = Apgar.Components.score ⟨r,g,a,p,m⟩ := by
  simp [Apgar.Components.score, Nat.add_comm, Nat.add_left_comm]

theorem apgar_equal_total_band (x y : Apgar.Components) (h : x.score = y.score) :
    Apgar.classification x.score = Apgar.classification y.score := congrArg _ h

theorem chads_risk_strict :
    ∀ i j : Fin 7, i.val < j.val → Chads2.annualRiskTenths i < Chads2.annualRiskTenths j := by decide

theorem chads_risk_identifies_score :
    ∀ i j : Fin 7, Chads2.annualRiskTenths i = Chads2.annualRiskTenths j → i = j := by decide

#print axioms ordinal_floor
#print axioms ordinal_strict
#print axioms ordinal_injective
#print axioms distinct_choices_collision
#print axioms optional_absent
#print axioms optional_present
#print axioms dispatch_unknown
#print axioms dispatch_parsed
#print axioms dispatch_parse_error
#print axioms apgar_permutation
#print axioms apgar_equal_total_band
#print axioms chads_risk_strict
#print axioms chads_risk_identifies_score
end Audit
