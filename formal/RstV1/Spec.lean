/-!
# RST V1 mathematical specification

Written from `docs/spec/v1.md`, not from the Rust engine. This file contains
definitions only. Every later theorem is about these definitions, so if one of
them is wrong, the proofs are about the wrong thing.

All quantities are `Int`, which is unbounded and can be negative. This is
deliberate: with natural numbers, subtraction would stop at zero, so an
underflow would be hidden and "no balance is negative" would be true by
construction instead of needing a proof.
-/

namespace RstV1

/-! ## Arithmetic -/

/-- The largest value of an unsigned 64-bit integer. -/
def u64Max : Int := 2 ^ 64 - 1

/-- Saturating subtraction: `x − y`, or `0` if that would be negative.

Ordinary subtraction is written `-` and can give a negative result. -/
def monus (x y : Int) : Int := max (x - y) 0

@[inherit_doc] infixl:65 " ⊖ " => monus

/-- `floor(m / n)`: division rounded down, towards negative infinity. -/
def floorDiv (m n : Int) : Int := Int.fdiv m n

/-! ## State -/

/-- The three balances, in base units of one mint. -/
structure State where
  /-- Balance of A, which is debited. -/
  a : Int
  /-- Balance of B, which receives `q`. -/
  b : Int
  /-- Balance of C, which receives `d − q`. -/
  c : Int
deriving Repr, DecidableEq

/-- `a + b + c` -/
def State.total (s : State) : Int := s.a + s.b + s.c

/-! ## Operators -/

/-- One step of a rule: an operator and its parameter `p`, if it takes one. -/
inductive Step where
  | scale (p : Int)
  | fillTo (p : Int)
  | cap (p : Int)
  | floor (p : Int)
  | subtract (p : Int)
  | complement
  | reserveC (p : Int)
deriving Repr, DecidableEq

/-- The value `q'` after one step.

`s` is the opening state, `d` the debit and `q` the current pipeline value. -/
def Step.apply (s : State) (d q : Int) : Step → Int
  | scale p    => floorDiv (q * p) 10000
  | fillTo p   => min q (p ⊖ s.b)
  | cap p      => min q p
  | floor p    => max q (min p d)
  | subtract p => q ⊖ p
  | complement => d - q
  | reserveC p => min q (d ⊖ (p ⊖ s.c))

/-! ## Pipeline -/

/-- The result of running `steps` in order, starting from the value `q`.

Every step receives the same opening state `s`. -/
def runFrom (s : State) (d q : Int) : List Step → Int
  | []            => q
  | step :: steps => runFrom s d (step.apply s d q) steps

/-- Every pipeline value in order: `q`, then the value after each step. -/
def traceFrom (s : State) (d q : Int) : List Step → List Int
  | []            => [q]
  | step :: steps => q :: traceFrom s d (step.apply s d q) steps

/-- The final pipeline value `q`, starting from `q₀ = d`. -/
def run (s : State) (d : Int) (steps : List Step) : Int := runFrom s d d steps

/-- Every pipeline value, starting from `q₀ = d`. -/
def trace (s : State) (d : Int) (steps : List Step) : List Int := traceFrom s d d steps

/-! ## State transition -/

/-- `S₁ = (a − d, b + q, c + d − q)` -/
def transition (s : State) (d q : Int) : State where
  a := s.a - d
  b := s.b + q
  c := s.c + d - q

/-- The complete V1 transformation. -/
def transform (s : State) (d : Int) (steps : List Step) : State :=
  transition s d (run s d steps)

/-! ## Valid inputs

These are the only conditions that later theorems may assume about an input.
They do not mention pipeline values or closing balances, because facts about
those must be proved.
-/

/-- The parameter bounds approved as DD-3. -/
def Step.Valid : Step → Prop
  | scale p    => 0 ≤ p ∧ p ≤ 10000
  | fillTo p   => 0 ≤ p ∧ p ≤ u64Max
  | cap p      => 0 ≤ p ∧ p ≤ u64Max
  | floor p    => 0 ≤ p ∧ p ≤ u64Max
  | subtract p => 0 ≤ p ∧ p ≤ u64Max
  | complement => True
  | reserveC p => 0 ≤ p ∧ p ≤ u64Max

/-- A rule has 1–8 steps, each with a valid parameter. -/
structure ValidRule (steps : List Step) : Prop where
  nonempty : 1 ≤ steps.length
  atMostEight : steps.length ≤ 8
  parameters : ∀ step ∈ steps, step.Valid

/-- Opening balances are non-negative and their total fits in `u64`. -/
structure ValidState (s : State) : Prop where
  a_nonneg : 0 ≤ s.a
  b_nonneg : 0 ≤ s.b
  c_nonneg : 0 ≤ s.c
  total_le : s.total ≤ u64Max

/-- `0 < d ≤ a` -/
structure ValidDebit (s : State) (d : Int) : Prop where
  pos : 0 < d
  le_balance : d ≤ s.a

end RstV1
