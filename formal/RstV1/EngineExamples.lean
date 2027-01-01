import RstV1.Refinement

/-!
# Engine model: tests and counterexamples

Every result is calculated by Lean's kernel. Expected values are written out,
not taken from the Rust engine.
-/

namespace RstV1.Engine.Examples

-- Lets Lean decide whether two results are equal.
deriving instance DecidableEq for Except

def s₀ : State := ⟨60, 30, 10⟩
def max : UInt64 := 18446744073709551615

def scale (p : UInt64) : Step := ⟨.scale, some p⟩
def fillTo (p : UInt64) : Step := ⟨.fillTo, some p⟩
def cap (p : UInt64) : Step := ⟨.cap, some p⟩
def floor (p : UInt64) : Step := ⟨.floor, some p⟩
def subtract (p : UInt64) : Step := ⟨.subtract, some p⟩
def complement : Step := ⟨.complement, none⟩
def reserveC (p : UInt64) : Step := ⟨.reserveC, some p⟩

/-! ## Valid input -/

/-- The recovered worked example. -/
theorem worked_example :
    transform [scale 8000, cap 10] s₀ 15 = .ok ⟨⟨45, 40, 15⟩, 10, [15, 12, 10]⟩ := by decide

/-- The recovered ordering example. -/
theorem ordering_example :
    transform [cap 10, scale 8000] s₀ 15 = .ok ⟨⟨45, 38, 17⟩, 8, [15, 10, 8]⟩ := by decide

/-- The worked example satisfies `ValidInput`, so E2 is not vacuous. -/
theorem worked_example_valid :
    ValidInput [scale 8000, cap 10] [.scale 8000, .cap 10] s₀ 15 where
  denotes := by unfold Denotes; decide
  rule := ⟨by decide, by decide, by simp [RstV1.Step.Valid, u64Max]⟩
  state := ⟨by decide, by decide, by decide, by decide⟩
  debit := ⟨by decide, by decide⟩

/-- All seven operators in one rule. -/
theorem all_operators :
    transform [scale 7500, fillTo 480, cap 250, floor 100, subtract 30, complement, reserveC 300]
      ⟨1000, 200, 50⟩ 400 =
    .ok ⟨⟨600, 350, 300⟩, 150, [400, 300, 280, 250, 250, 220, 180, 150]⟩ := by decide

/-- Steps that change nothing are still executed and recorded. -/
theorem steps_are_not_removed :
    transform [complement, complement, scale 10000, subtract 0] s₀ 15 =
    .ok ⟨⟨45, 45, 10⟩, 15, [15, 0, 15, 15, 15]⟩ := by decide

/-- `fillTo` reads the opening balance of B both times. -/
theorem opening_balances_are_used :
    transform [fillTo 40, fillTo 40] s₀ 15 = .ok ⟨⟨45, 40, 15⟩, 10, [15, 10, 10]⟩ := by decide

/-- The largest debit: `q × p` is far above `u64::MAX`, and the result is exact. -/
theorem largest_scale :
    transform [scale 9999] ⟨max, 0, 0⟩ max =
    .ok ⟨⟨0, 18444899399302180659, 1844674407370956⟩, 18444899399302180659,
      [max, 18444899399302180659]⟩ := by decide

/-! ## Invalid input -/

theorem no_steps : transform [] s₀ 15 = .error .stepCountOutOfRange := by decide

theorem nine_steps :
    transform (List.replicate 9 (cap 1)) s₀ 15 = .error .stepCountOutOfRange := by decide

theorem eight_steps_are_accepted :
    transform (List.replicate 8 (cap 1)) s₀ 15 =
    .ok ⟨⟨45, 31, 24⟩, 1, [15, 1, 1, 1, 1, 1, 1, 1, 1]⟩ := by decide

theorem missing_parameter :
    ∀ op ∈ [Operator.scale, .fillTo, .cap, .floor, .subtract, .reserveC],
      transform [cap 1, ⟨op, none⟩] s₀ 15 = .error (.parameterMissing 1) := by decide

theorem complement_with_parameter :
    transform [⟨.complement, some 0⟩] s₀ 15 = .error (.parameterNotPermitted 0) := by decide

theorem scale_above_bound :
    transform [scale 10001] s₀ 15 = .error (.parameterOutOfRange 0) := by decide

/-- A later step cannot repair an invalid one. -/
theorem no_repair :
    transform [scale 20000, cap 10] s₀ 15 = .error (.parameterOutOfRange 0) := by decide

theorem sum_overflow :
    transform [cap 1] ⟨max, 1, 0⟩ 15 = .error .balanceSumOverflow ∧
    transform [cap 1] ⟨max - 1, 1, 1⟩ 15 = .error .balanceSumOverflow := by decide

theorem largest_sum_is_accepted :
    transform [cap 1] ⟨max - 1, 1, 0⟩ 15 =
    .ok ⟨⟨max - 16, 2, 14⟩, 1, [15, 1]⟩ := by decide

theorem zero_debit : transform [cap 1] s₀ 0 = .error .debitZero := by decide

theorem excess_debit : transform [cap 1] s₀ 61 = .error .debitExceedsBalance := by decide

theorem whole_balance_is_accepted :
    transform [cap 1] s₀ 60 = .ok ⟨⟨0, 31, 69⟩, 1, [60, 1]⟩ := by decide

/-! ## Precedence

Each example removes one error from the one before, so the next error appears.
-/

theorem precedence :
    transform (List.replicate 9 (scale 10001)) ⟨1, max, max⟩ 0 = .error .stepCountOutOfRange ∧
    transform [scale 10001] ⟨1, max, max⟩ 0 = .error (.parameterOutOfRange 0) ∧
    transform [cap 1] ⟨1, max, max⟩ 0 = .error .balanceSumOverflow ∧
    transform [cap 1] ⟨1, max, max⟩ 2 = .error .balanceSumOverflow ∧
    transform [cap 1] ⟨1, 0, 0⟩ 0 = .error .debitZero ∧
    transform [cap 1] ⟨1, 0, 0⟩ 2 = .error .debitExceedsBalance ∧
    transform [cap 1] ⟨1, 0, 0⟩ 1 = .ok ⟨⟨0, 1, 0⟩, 1, [1, 1]⟩ := by decide

/-- The first invalid step is reported, whatever kind of error it has. -/
theorem first_invalid_step :
    ∀ first ∈ [(scale 10001, Error.parameterOutOfRange 2),
               (⟨.complement, some 0⟩, .parameterNotPermitted 2),
               (⟨.floor, none⟩, .parameterMissing 2)],
    ∀ second ∈ [scale 10001, ⟨.complement, some 0⟩, ⟨.floor, none⟩],
      transform [cap 1, complement, first.1, second] s₀ 15 = .error first.2 := by decide

/-! ## Corrupted rules

`Rule.new` cannot produce these. Execution validates again (DD-7) and rejects
them, before it looks at the balances.
-/

theorem corrupted_length :
    (Rule.mk (Vector.replicate 8 (cap 1)) 0).execute s₀ 15 = .error .stepCountOutOfRange ∧
    (Rule.mk (Vector.replicate 8 (cap 1)) 9).execute s₀ 15 = .error .stepCountOutOfRange := by
  decide

theorem corrupted_parameter :
    (Rule.mk (Vector.replicate 8 (scale 10001)) 1).execute ⟨max, 1, 0⟩ 0 =
    .error (.parameterOutOfRange 0) := by decide

/-! ## The internal checks work

These examples bypass validation. They show that each internal check can fail,
so E3 is a fact about valid rules and not about checks that do nothing.
-/

theorem allocation_check_works :
    Checked.apply s₀ 15 15 3 (.scale 20000) = .error (.allocationOutOfRange (some 3)) ∧
    s₀.transition 15 16 = .error (.allocationOutOfRange none) := by decide

theorem underflow_checks_work :
    Checked.apply s₀ 15 16 2 .complement = .error (.arithmeticUnderflow (some 2)) ∧
    s₀.transition 61 0 = .error (.arithmeticUnderflow none) := by decide

theorem overflow_checks_work :
    Checked.apply s₀ max max 1 (.scale max) = .error (.arithmeticOverflow (some 1)) ∧
    State.transition ⟨1, max, 0⟩ 1 1 = .error (.arithmeticOverflow none) ∧
    State.transition ⟨1, 0, max⟩ 1 0 = .error (.arithmeticOverflow none) := by decide

theorem conservation_check_works :
    s₀.checkConserved ⟨45, 40, 15⟩ = .ok () ∧
    s₀.checkConserved ⟨45, 40, 14⟩ = .error .conservationViolated := by decide

end RstV1.Engine.Examples
