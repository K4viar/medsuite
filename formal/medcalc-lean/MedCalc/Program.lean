module

public import MedCalc.Catalog

public section

namespace MedCalc.Program

open MedCalc.Catalog
open MedCalc.Json
open MedCalc.Types

def evaluateJson (calculatorId : String) (inputJson : String) : String :=
  (evaluateCalculator calculatorId inputJson).stringify

def engineInfoJson : String :=
  (Value.obj #[
    ("engineVersion", .str engineVersion),
    ("calculatorsCount", Value.ofNat allCalculators.size)
  ]).stringify

end MedCalc.Program
