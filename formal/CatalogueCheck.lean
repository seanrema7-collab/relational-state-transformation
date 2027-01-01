import Lean.Data.Json
import RstV1.Engine

/-!
# The model's errors match `docs/spec/v1-errors.json`

The build fails if an identifier, code, order or step-index rule differs. This is
a test, not a theorem: it runs Lean's interpreter and JSON parser.
-/

open Lean RstV1.Engine

/-- Each error, built with every kind of step index it can have. -/
def modelErrors : List (List Error) :=
  [[.stepCountOutOfRange], [.parameterMissing 3], [.parameterNotPermitted 3],
   [.parameterOutOfRange 3], [.balanceSumOverflow], [.debitZero], [.debitExceedsBalance],
   [.arithmeticOverflow (some 3), .arithmeticOverflow none],
   [.arithmeticUnderflow (some 3), .arithmeticUnderflow none],
   [.allocationOutOfRange (some 3), .allocationOutOfRange none],
   [.conservationViolated]]

def describe (errors : List Error) : String × Nat × String :=
  let first := errors.headD .debitZero
  let index := match errors.map Error.stepIndex with
    | [none] => "never"
    | [some 3] => "always"
    | [some 3, none] => "sometimes"
    | _ => "unexpected"
  (first.id, first.code, index)

def catalogue : Except String (List (String × Nat × String)) := do
  let json ← Json.parse (include_str "../docs/spec/v1-errors.json")
  let errors ← (← json.getObjVal? "errors").getArr?
  errors.toList.mapM fun e => return (
    ← (← e.getObjVal? "id").getStr?,
    ← (← e.getObjVal? "code").getNat?,
    ← (← e.getObjVal? "stepIndex").getStr?)

#guard catalogue.toOption == some (modelErrors.map describe)
