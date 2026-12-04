import Std

namespace ProtocolModels

def appendFrame (next supplied : Nat) (rightLength writeSucceeded : Bool) : Option Nat :=
  if supplied == next && rightLength && writeSucceeded then some (next + 1) else none

inductive Acknowledged : Nat → List Nat → Nat → Prop where
  | empty (n : Nat) : Acknowledged n [] n
  | step {n s k out : Nat} {l w : Bool} {tail : List Nat}
      (ok : appendFrame n s l w = some k) (rest : Acknowledged k tail out) :
      Acknowledged n (s :: tail) out

theorem append_exact (n s k : Nat) (length written : Bool)
    (ok : appendFrame n s length written = some k) :
    s = n ∧ length = true ∧ written = true ∧ k = n + 1 := by
  simp [appendFrame] at ok
  exact ⟨ok.1.1.1, ok.1.1.2, ok.1.2, ok.2.symm⟩

theorem count_acknowledged {n frames last} (h : Acknowledged n frames last) :
    last = n + frames.length := by
  induction h with
  | empty => simp
  | step ok _ ih =>
    obtain ⟨_, _, _, eq⟩ := append_exact _ _ _ _ _ ok
    simp [List.length_cons] at *
    omega

theorem contiguous_acknowledgments {n frames last} (h : Acknowledged n frames last) :
    ∀ (i : Nat) (hi : i < frames.length), frames[i] = n + i := by
  induction h with
  | empty => simp
  | step ok _ ih =>
    obtain ⟨hs, _, _, hk⟩ := append_exact _ _ _ _ _ ok
    intro i hi
    cases i with
    | zero => simpa using hs
    | succ j =>
      have hj := ih j (by simpa using hi)
      simp only [List.getElem_cons_succ]
      omega

def reviseDraft (current submitted : Option Nat) : Option Nat :=
  if current = submitted then some (current.getD 0 + 1) else none

theorem draft_same_lifetime (k : Nat) :
    reviseDraft (some (k + 1)) (some k) = none := by simp [reviseDraft]

theorem draft_after_recreation (stale : Nat) (oldFirst : reviseDraft none none = some stale) :
    reviseDraft (reviseDraft none none) (some stale) = some 2 := by
  simp [reviseDraft] at oldFirst
  subst stale
  decide

def overlap (a b c d : Int) : Prop := a < d ∧ c < b

theorem overlap_symmetric (a b c d : Int) : overlap a b c d ↔ overlap c d a b := by
  unfold overlap
  exact and_comm

theorem touching_slots_do_not_overlap (a b c : Int) : ¬overlap a b b c := by
  simp [overlap]

theorem revision_clock_increases (wall previous : Int) :
    previous < max wall (previous + 1) := by omega

#print axioms append_exact
#print axioms count_acknowledged
#print axioms contiguous_acknowledgments
#print axioms draft_same_lifetime
#print axioms draft_after_recreation
#print axioms overlap_symmetric
#print axioms touching_slots_do_not_overlap
#print axioms revision_clock_increases
end ProtocolModels
