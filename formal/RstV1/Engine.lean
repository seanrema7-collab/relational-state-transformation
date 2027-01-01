/-!
# Executable model of the V1 engine

A hand-written description of the Rust engine in `crates/rst-core/src/v1`. See
`ENGINE.md` for the correspondence and its limits. This file does not import
`Spec.lean`; the two are connected only by proofs.
-/

namespace RstV1.Engine

/-! ## Errors: `error.rs` and `docs/spec/v1-errors.json` -/

inductive Error where
  | stepCountOutOfRange
  | parameterMissing (step : Nat)
  | parameterNotPermitted (step : Nat)
  | parameterOutOfRange (step : Nat)
  | balanceSumOverflow
  | debitZero
  | debitExceedsBalance
  | arithmeticOverflow (step : Option Nat)
  | arithmeticUnderflow (step : Option Nat)
  | allocationOutOfRange (step : Option Nat)
  | conservationViolated
deriving Repr, DecidableEq

def Error.id : Error → String
  | stepCountOutOfRange     => "RST_V1_STEP_COUNT_OUT_OF_RANGE"
  | parameterMissing _      => "RST_V1_PARAMETER_MISSING"
  | parameterNotPermitted _ => "RST_V1_PARAMETER_NOT_PERMITTED"
  | parameterOutOfRange _   => "RST_V1_PARAMETER_OUT_OF_RANGE"
  | balanceSumOverflow      => "RST_V1_BALANCE_SUM_OVERFLOW"
  | debitZero               => "RST_V1_DEBIT_ZERO"
  | debitExceedsBalance     => "RST_V1_DEBIT_EXCEEDS_BALANCE"
  | arithmeticOverflow _    => "RST_V1_ARITHMETIC_OVERFLOW"
  | arithmeticUnderflow _   => "RST_V1_ARITHMETIC_UNDERFLOW"
  | allocationOutOfRange _  => "RST_V1_ALLOCATION_OUT_OF_RANGE"
  | conservationViolated    => "RST_V1_CONSERVATION_VIOLATED"

def Error.code : Error → Nat
  | stepCountOutOfRange     => 1001
  | parameterMissing _      => 2001
  | parameterNotPermitted _ => 2002
  | parameterOutOfRange _   => 2003
  | balanceSumOverflow      => 3001
  | debitZero               => 4001
  | debitExceedsBalance     => 5001
  | arithmeticOverflow _    => 9001
  | arithmeticUnderflow _   => 9002
  | allocationOutOfRange _  => 9003
  | conservationViolated    => 9004

/-- The zero-based step that caused the error, if any. -/
def Error.stepIndex : Error → Option Nat
  | parameterMissing i | parameterNotPermitted i | parameterOutOfRange i => some i
  | arithmeticOverflow i | arithmeticUnderflow i | allocationOutOfRange i => i
  | _ => none

/-! ## Fixed-width arithmetic -/

/-- `u64::checked_add` -/
def checkedAdd (x y : UInt64) : Option UInt64 :=
  if x.toNat + y.toNat < 2 ^ 64 then some (x + y) else none

/-- `u64::checked_sub` -/
def checkedSub (x y : UInt64) : Option UInt64 :=
  if y ≤ x then some (x - y) else none

/-- `u64::saturating_sub` -/
def saturatingSub (x y : UInt64) : UInt64 :=
  if y ≤ x then x - y else 0

/-- `u64::min` -/
def minU64 (x y : UInt64) : UInt64 := if x ≤ y then x else y

/-- `u64::max` -/
def maxU64 (x y : UInt64) : UInt64 := if x ≤ y then y else x

/-- `u128::from` -/
def widen (x : UInt64) : BitVec 128 := BitVec.ofNat 128 x.toNat

/-- `u128::checked_mul` -/
def checkedMul128 (x y : BitVec 128) : Option (BitVec 128) :=
  if x.toNat * y.toNat < 2 ^ 128 then some (x * y) else none

/-- `u128::checked_div` -/
def checkedDiv128 (x y : BitVec 128) : Option (BitVec 128) :=
  if y = 0 then none else some (x / y)

/-- `u64::try_from(u128).ok()` -/
def narrow (x : BitVec 128) : Option UInt64 :=
  if x.toNat < 2 ^ 64 then some (UInt64.ofNat x.toNat) else none

/-! ## State: `state.rs` -/

structure State where
  a : UInt64
  b : UInt64
  c : UInt64
deriving Repr, DecidableEq

/-- `State::total` -/
def State.total (s : State) : Option UInt64 :=
  match checkedAdd s.a s.b with
  | some ab => checkedAdd ab s.c
  | none    => none

/-- `State::validate_debit`: validation stages 3 to 5. -/
def State.validateDebit (s : State) (d : UInt64) : Except Error Unit :=
  if s.total = none then .error .balanceSumOverflow
  else if d = 0 then .error .debitZero
  else if s.a < d then .error .debitExceedsBalance
  else .ok ()

/-- `State::check_conserved` -/
def State.checkConserved (s closing : State) : Except Error Unit :=
  match s.total, closing.total with
  | some before, some after =>
    if before = after then .ok () else .error .conservationViolated
  | _, _ => .error .conservationViolated

/-- `State::transition` -/
def State.transition (s : State) (d q : UInt64) : Except Error State :=
  if d < q then .error (.allocationOutOfRange none)
  else
    match checkedSub d q with
    | none => .error (.arithmeticUnderflow none)
    | some remainder =>
      match checkedSub s.a d with
      | none => .error (.arithmeticUnderflow none)
      | some a =>
        match checkedAdd s.b q with
        | none => .error (.arithmeticOverflow none)
        | some b =>
          match checkedAdd s.c remainder with
          | none => .error (.arithmeticOverflow none)
          | some c =>
            match s.checkConserved ⟨a, b, c⟩ with
            | .error e => .error e
            | .ok ()   => .ok ⟨a, b, c⟩

/-! ## Operators: `operator.rs` -/

inductive Operator where
  | scale | fillTo | cap | floor | subtract | complement | reserveC
deriving Repr, DecidableEq

/-- A step as declared. Its parameter may be missing or unwanted. -/
structure Step where
  operator : Operator
  parameter : Option UInt64
deriving Repr, DecidableEq

/-- An operator whose parameter has been checked. -/
inductive Checked where
  | scale (p : UInt64)
  | fillTo (p : UInt64)
  | cap (p : UInt64)
  | floor (p : UInt64)
  | subtract (p : UInt64)
  | complement
  | reserveC (p : UInt64)
deriving Repr, DecidableEq

/-- `Checked::from_step` -/
def Checked.fromStep (step : Step) (index : Nat) : Except Error Checked :=
  match step.operator, step.parameter with
  | .scale, some p        => if 10000 < p then .error (.parameterOutOfRange index) else .ok (.scale p)
  | .fillTo, some p       => .ok (.fillTo p)
  | .cap, some p          => .ok (.cap p)
  | .floor, some p        => .ok (.floor p)
  | .subtract, some p     => .ok (.subtract p)
  | .reserveC, some p     => .ok (.reserveC p)
  | .complement, none     => .ok .complement
  | .complement, some _   => .error (.parameterNotPermitted index)
  | _, none               => .error (.parameterMissing index)

/-- The private function `scale`: `floor(q × p / 10000)` through `u128`. -/
def scale (q p : UInt64) : Option UInt64 :=
  match checkedMul128 (widen q) (widen p) with
  | none => none
  | some product =>
    match checkedDiv128 product (widen 10000) with
    | none => none
    | some quotient => narrow quotient

/-- The new value in `Checked::apply`, before the allocation check. -/
def Checked.next (s : State) (d q : UInt64) (index : Nat) : Checked → Except Error UInt64
  | scale p =>
    match Engine.scale q p with
    | none   => .error (.arithmeticOverflow (some index))
    | some r => .ok r
  | fillTo p   => .ok (minU64 q (saturatingSub p s.b))
  | cap p      => .ok (minU64 q p)
  | floor p    => .ok (maxU64 q (minU64 p d))
  | subtract p => .ok (saturatingSub q p)
  | complement =>
    match checkedSub d q with
    | none   => .error (.arithmeticUnderflow (some index))
    | some r => .ok r
  | reserveC p => .ok (minU64 q (saturatingSub d (saturatingSub p s.c)))

/-- `Checked::apply`. `s` is the opening state, of which only `b` and `c` are
read. -/
def Checked.apply (s : State) (d q : UInt64) (index : Nat) (op : Checked) : Except Error UInt64 :=
  match op.next s d q index with
  | .error e => .error e
  | .ok next => if d < next then .error (.allocationOutOfRange (some index)) else .ok next

/-! ## Rules: `rule.rs` -/

/-- `UNUSED` -/
def unused : Step := ⟨.complement, none⟩

/-- Eight slots and a length. `len` may be wrong in a corrupted rule. -/
structure Rule where
  slots : Vector Step 8
  len : Nat

/-- `Rule::steps` -/
def Rule.steps (r : Rule) : List Step :=
  if r.len ≤ 8 then r.slots.toList.take r.len else []

/-- The loop in `validate`, which stops at the first invalid step. -/
def checkSteps (index : Nat) : List Step → Except Error (List Checked)
  | [] => .ok []
  | step :: steps =>
    match Checked.fromStep step index with
    | .error e => .error e
    | .ok op =>
      match checkSteps (index + 1) steps with
      | .error e => .error e
      | .ok ops  => .ok (op :: ops)

/-- `validate`: validation stages 1 and 2. -/
def validate (steps : List Step) : Except Error (List Checked) :=
  if steps.length = 0 ∨ 8 < steps.length then .error .stepCountOutOfRange
  else checkSteps 0 steps

/-- `Rule::new` -/
def Rule.new (steps : List Step) : Except Error Rule :=
  match validate steps with
  | .error e => .error e
  | .ok _    => .ok ⟨Vector.ofFn fun i => steps[i.val]?.getD unused, steps.length⟩

/-! ## Execution: `engine.rs` -/

structure Outcome where
  state : State
  q : UInt64
  trace : List UInt64
deriving Repr, DecidableEq

/-- The pipeline loop. Returns the final value and every value from `q` on. -/
def runSteps (s : State) (d : UInt64) (index : Nat) (q : UInt64) :
    List Checked → Except Error (UInt64 × List UInt64)
  | [] => .ok (q, [q])
  | op :: ops =>
    match op.apply s d q index with
    | .error e => .error e
    | .ok q' =>
      match runSteps s d (index + 1) q' ops with
      | .error e        => .error e
      | .ok (r, trace)  => .ok (r, q :: trace)

/-- `Rule::execute` -/
def Rule.execute (r : Rule) (s : State) (d : UInt64) : Except Error Outcome :=
  match validate r.steps with
  | .error e => .error e
  | .ok ops =>
    match s.validateDebit d with
    | .error e => .error e
    | .ok () =>
      match runSteps s d 0 d ops with
      | .error e => .error e
      | .ok (q, trace) =>
        match s.transition d q with
        | .error e     => .error e
        | .ok closing  => .ok ⟨closing, q, trace⟩

/-- Creates a rule and executes it: `Rule::new(steps)?.execute(s, d)`. -/
def transform (steps : List Step) (s : State) (d : UInt64) : Except Error Outcome :=
  match Rule.new steps with
  | .error e => .error e
  | .ok r    => r.execute s d

end RstV1.Engine
