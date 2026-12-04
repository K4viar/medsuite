import Lake
open Lake DSL

package medcalc_core

lean_lib MedCalc where
  globs := #[.submodules `MedCalc]

@[default_target]
lean_exe medcalc_native where
  root := `NativeMain

lean_exe medcalc_check_axioms where
  root := `CheckAxioms
