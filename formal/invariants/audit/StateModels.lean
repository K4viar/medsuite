import Std
namespace Policy

inductive Status where
  | authorized
  | cancelled
  | failed
  | queued
  | restored
  | running
  | succeeded
  deriving DecidableEq, Repr

inductive Event where
  | JobQueued
  | JobStarted
  | JobProgressed
  | JobSucceeded
  | JobFailed
  | JobCancelled
  | JobRecoveredAfterRestore
  | JobContinuedAfterRestore
  deriving DecidableEq, Repr

def nextStatus (s : Status) : Event → Option Status
  | .JobQueued => if s == .authorized then some .queued else none
  | .JobStarted => if s == .queued || s == .running then some .running else none
  | .JobProgressed => if s == .running then some .running else none
  | .JobSucceeded => if s == .running then some .succeeded else none
  | .JobFailed => if s == .running then some .failed else none
  | .JobCancelled => if s == .queued || s == .running then some .cancelled else none
  | .JobRecoveredAfterRestore => if s == .restored then some .succeeded else none
  | .JobContinuedAfterRestore => if s == .restored then some .running else none

def terminal (s : Status) := s == .succeeded || s == .failed || s == .cancelled

theorem no_event_after_terminal (s : Status) (e : Event) (h : terminal s = true) :
    nextStatus s e = none := by cases s <;> cases e <;> first | rfl | contradiction | decide

inductive Run : Status → Status → Prop where
  | empty (s) : Run s s
  | step {s t u} (event : Event) (h : nextStatus s event = some t) (rest : Run t u) : Run s u

theorem terminal_absorbing (s t : Status) (done : terminal s = true) (trace : Run s t) : t = s := by
  cases trace with
  | empty => rfl
  | step e h _ => rw [no_event_after_terminal _ e done] at h; contradiction

theorem ordinary_success_requires_running (s : Status) (next : nextStatus s .JobSucceeded = some .succeeded) :
    s = .running := by cases s <;> first | rfl | contradiction

theorem progress_requires_running (s t : Status) (h : nextStatus s .JobProgressed = some t) :
    s = .running ∧ t = .running := by
  cases s <;> simp_all [nextStatus]

theorem restore_continuation_only (s t : Status) (h : nextStatus s .JobContinuedAfterRestore = some t) :
    s = .restored ∧ t = .running := by cases s <;> simp_all [nextStatus]

inductive Role where
  | admin
  | clinician
  | viewer
  deriving DecidableEq, Repr

inductive Perm where
  | audit_read
  | clinical_write
  | patients_write
  | records_read
  | settings_manage
  | settings_read
  | users_manage
  deriving DecidableEq, Repr

def grants (r : Role) (p : Perm) : Bool :=
  match r with
  | .admin => p == .records_read || p == .patients_write || p == .clinical_write || p == .audit_read || p == .settings_read || p == .settings_manage || p == .users_manage
  | .clinician => p == .records_read || p == .patients_write || p == .clinical_write || p == .settings_read
  | .viewer => p == .records_read || p == .settings_read

theorem admin_all (p : Perm) : grants .admin p = true := by cases p <;> rfl

theorem clinician_subset_admin (p : Perm) (_ : grants .clinician p = true) : grants .admin p = true := admin_all p

theorem viewer_subset_clinician (p : Perm) (h : grants .viewer p = true) : grants .clinician p = true := by
  cases p <;> first | rfl | contradiction

theorem viewer_exact (p : Perm) : grants .viewer p = true ↔ p = .records_read ∨ p = .settings_read := by
  cases p <;> decide

theorem admin_only (r : Role) : grants r .users_manage = true ↔ r = .admin := by cases r <;> decide

#print axioms no_event_after_terminal
#print axioms terminal_absorbing
#print axioms ordinary_success_requires_running
#print axioms progress_requires_running
#print axioms restore_continuation_only
#print axioms admin_all
#print axioms clinician_subset_admin
#print axioms viewer_subset_clinician
#print axioms viewer_exact
#print axioms admin_only
end Policy
