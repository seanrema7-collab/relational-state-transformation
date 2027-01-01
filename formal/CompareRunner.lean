import RstV1.Engine

/-!
# Runs comparison cases through the Lean engine model

Usage: `compare-runner CASES RESULTS`. Writes one line per case. See
`comparison/README.md`. This runs compiled code, so it relies on Lean's compiler,
which the proofs do not.
-/

open RstV1.Engine

def number (text : String) : Except String UInt64 :=
  match text.toNat? with
  | some n => if n < 2 ^ 64 then .ok (UInt64.ofNat n) else .error s!"too large: {text}"
  | none => .error s!"not a number: {text}"

def parseStep (text : String) : Except String Step := do
  let [name, parameter] := text.splitOn ":" | .error s!"malformed step: {text}"
  let operator ← match name with
    | "scale" => .ok Operator.scale
    | "fillTo" => .ok .fillTo
    | "cap" => .ok .cap
    | "floor" => .ok .floor
    | "subtract" => .ok .subtract
    | "complement" => .ok .complement
    | "reserveC" => .ok .reserveC
    | _ => .error s!"unknown operator: {name}"
  return ⟨operator, ← if parameter == "-" then pure none else some <$> number parameter⟩

def showError (e : Error) : String :=
  let index := match e.stepIndex with
    | some i => toString i
    | none => "-"
  s!"err {e.id} {e.code} {index}"

def showOutcome : Except Error Outcome → String
  | .error e => showError e
  | .ok o =>
    " ".intercalate ("ok" :: ([o.state.a, o.state.b, o.state.c, o.q] ++ o.trace).map toString)

/-- The operator without parameter validation, for `A` cases. -/
def unchecked (step : Step) : Checked :=
  let p := step.parameter.getD 0
  match step.operator with
  | .scale => .scale p
  | .fillTo => .fillTo p
  | .cap => .cap p
  | .floor => .floor p
  | .subtract => .subtract p
  | .complement => .complement
  | .reserveC => .reserveC p

def runCase (line : String) : Except String String := do
  match line.splitOn " " with
  | "R" :: a :: b :: c :: d :: steps =>
    let s : State := ⟨← number a, ← number b, ← number c⟩
    return showOutcome (transform (← steps.mapM parseStep) s (← number d))
  | "C" :: a :: b :: c :: d :: len :: slots =>
    let s : State := ⟨← number a, ← number b, ← number c⟩
    let slots := (← slots.mapM parseStep).toArray
    if h : slots.size = 8 then
      return showOutcome ((Rule.mk ⟨slots, h⟩ (← number len).toNat).execute s (← number d))
    else .error s!"expected eight slots: {line}"
  | ["A", b, c, d, q, index, step] =>
    let s : State := ⟨0, ← number b, ← number c⟩
    let op := unchecked (← parseStep step)
    return match op.apply s (← number d) (← number q) (← number index).toNat with
      | .ok r => s!"ok {r}"
      | .error e => showError e
  | ["T", a, b, c, d, q] =>
    let s : State := ⟨← number a, ← number b, ← number c⟩
    return match s.transition (← number d) (← number q) with
      | .ok r => s!"ok {r.a} {r.b} {r.c}"
      | .error e => showError e
  | ["K", a, b, c, a', b', c'] =>
    let s : State := ⟨← number a, ← number b, ← number c⟩
    return match s.checkConserved ⟨← number a', ← number b', ← number c'⟩ with
      | .ok () => "ok"
      | .error e => showError e
  | _ => .error s!"malformed case: {line}"

def main (args : List String) : IO UInt32 := do
  let [cases, results] := args | IO.eprintln "usage: CASES RESULTS"; return 2
  let out ← IO.FS.Handle.mk results .write
  for line in ← IO.FS.lines cases do
    match runCase line with
    | .ok result => out.putStrLn result
    | .error e => IO.eprintln e; return 2
  out.flush
  return 0
