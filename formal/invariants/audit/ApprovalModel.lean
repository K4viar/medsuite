import Std

namespace ApprovalModel

inductive Status where
  | absent | pending (reviewBase : Nat) | approved | rejected
  deriving DecidableEq

structure State where
  chartRevision : Nat
  status : Status
  appendedFacts : Nat

inductive Action where
  | edit | emit | reject | direct
  | approve (proposal clinician : String) (reviewedRevision : Nat)

def eligible (key owner : String) (s : State) : Action → Bool
  | .approve id actor rev =>
    s.status == .pending s.chartRevision && id == key && actor == owner && rev == s.chartRevision
  | _ => false

def step (key owner : String) (s : State) (a : Action) : State :=
  if eligible key owner s a then {s with status := .approved, appendedFacts := s.appendedFacts + 1}
  else match a, s.status with
    | .edit, _ => {s with chartRevision := s.chartRevision + 1}
    | .emit, .absent => {s with status := .pending s.chartRevision}
    | .reject, .pending _ => {s with status := .rejected}
    | _, _ => s

def coherent (s : State) : Prop :=
  s.appendedFacts = if s.status = .approved then 1 else 0

def initial : State := ⟨0, .absent, 0⟩

theorem increments_exactly_when_eligible (key owner : String) (s : State) (a : Action) :
    (step key owner s a).appendedFacts = s.appendedFacts + 1 ↔ eligible key owner s a = true := by
  cases s with
  | mk rev st n =>
    cases a <;> cases st <;> simp [step, eligible] <;> split <;> simp_all

theorem preserve (key owner : String) (s : State) (a : Action) (h : coherent s) :
    coherent (step key owner s a) := by
  cases s with
  | mk rev st n =>
    cases a <;> cases st <;> simp_all [coherent, step, eligible] <;> split <;> simp_all

theorem all_traces (key owner : String) (s : State) (trace : List Action) (h : coherent s) :
    coherent (trace.foldl (step key owner) s) := by
  induction trace generalizing s with
  | nil => exact h
  | cons a tail ih => exact ih _ (preserve key owner s a h)

theorem at_most_once (key owner : String) (trace : List Action) :
    (trace.foldl (step key owner) initial).appendedFacts ≤ 1 := by
  have h := all_traces key owner initial trace (by rfl)
  unfold coherent at h
  split at h <;> omega

#print axioms increments_exactly_when_eligible
#print axioms preserve
#print axioms all_traces
#print axioms at_most_once
end ApprovalModel
