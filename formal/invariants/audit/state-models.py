import json
import re
import sys
from pathlib import Path

repo, out = map(Path, sys.argv[1:])
jobs = (repo / "packages/clinical-facts/src/jobs.ts").read_text(encoding="utf-8")
grants = (repo / "packages/contracts/src/permissions.ts").read_text(encoding="utf-8")
assert "!transition.from.includes(previous.job.status)" in jobs
assert "job.status !== transition.status" in jobs
assert "return rolePermissions[role].includes(permission)" in grants
transition_text = jobs.split("const jobTransitions:",1)[1].split("> = {",1)[1].split("};",1)[0]
rows = re.findall(r'"(\w+)\.v1": \{ from: (\[[^\]]+\]), status: "(\w+)" \}', transition_text)
assert len(rows) == len([line for line in transition_text.splitlines() if line.strip()]) == 8
origins = sorted({s for _, f, _ in rows for s in json.loads(f)} | {s for _, _, s in rows})
role_text = grants.split("const rolePermissions:",1)[1].split("= {",1)[1].split("};",1)[0]
roles = dict(re.findall(r'(\w+):\s*\[([^\]]+)\]', role_text))
permissions = sorted(set(re.findall(r'"([\w:]+)"', grants.split("export type Permission =",1)[1].split(";",1)[0])))
assert set(roles) == {"admin","clinician","viewer"}
def name(s):
    return s.replace(":","_")
def enum(label, items):
    return f"inductive {label} where\n" + "".join(f"  | {name(v)}\n" for v in items) + "  deriving DecidableEq, Repr\n"
parts = ["import Std\nnamespace Policy\n", enum("Status", origins), enum("Event", [e for e,_,_ in rows]),
         "def nextStatus (s : Status) : Event → Option Status"]
for event, sources, target in rows:
    allowed = " || ".join("s == ." + s for s in json.loads(sources))
    parts.append(f"  | .{event} => if {allowed} then some .{target} else none")
parts += ["""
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
""", enum("Role", roles), enum("Perm", permissions), "def grants (r : Role) (p : Perm) : Bool :=\n  match r with"]
for role, fields in roles.items():
    enabled = re.findall(r'"([\w:]+)"',fields)
    parts.append("  | ." + role + " => " + " || ".join("p == ." + name(x) for x in enabled))
parts += ["""
theorem admin_all (p : Perm) : grants .admin p = true := by cases p <;> rfl

theorem clinician_subset_admin (p : Perm) (_ : grants .clinician p = true) : grants .admin p = true := admin_all p

theorem viewer_subset_clinician (p : Perm) (h : grants .viewer p = true) : grants .clinician p = true := by
  cases p <;> first | rfl | contradiction

theorem viewer_exact (p : Perm) : grants .viewer p = true ↔ p = .records_read ∨ p = .settings_read := by
  cases p <;> decide

theorem admin_only (r : Role) : grants r .users_manage = true ↔ r = .admin := by cases r <;> decide
"""]
theorems = re.findall(r'^theorem (\w+)', '\n'.join(parts), re.M)
parts += ["#print axioms " + t for t in theorems] + ["end Policy\n"]
out.write_text('\n'.join(parts), encoding="utf-8")
