import RstV1.Transition

/-!
# Concrete examples (T8, T9, T11)

Every result here is calculated by Lean's kernel.
-/

namespace RstV1.Examples

open Step

/-- The opening state used in `docs/spec/v1.md`. -/
def s₀ : State := ⟨60, 30, 10⟩

/-! ## T8: order matters -/

/-- The recovered worked example. -/
theorem worked_example :
    trace s₀ 15 [scale 8000, cap 10] = [15, 12, 10] ∧
    transform s₀ 15 [scale 8000, cap 10] = ⟨45, 40, 15⟩ := by decide

/-- The recovered ordering example. -/
theorem ordering_example :
    trace s₀ 15 [cap 10, scale 8000] = [15, 10, 8] ∧
    transform s₀ 15 [cap 10, scale 8000] = ⟨45, 38, 17⟩ := by decide

/-- Reordering the steps of a valid rule can change the closing state. -/
theorem order_matters :
    ∃ (s : State) (d : Int) (x y : Step),
      ValidState s ∧ ValidDebit s d ∧ ValidRule [x, y] ∧ ValidRule [y, x] ∧
      transform s d [x, y] ≠ transform s d [y, x] :=
  ⟨s₀, 15, scale 8000, cap 10,
    ⟨by decide, by decide, by decide, by decide⟩,
    ⟨by decide, by decide⟩,
    ⟨by decide, by decide, by simp [Step.Valid, u64Max]⟩,
    ⟨by decide, by decide, by simp [Step.Valid, u64Max]⟩,
    by decide⟩

/-! ## T9: repeated `scale` steps cannot be combined -/

/-- `7000 × 7000 / 10000 = 4900`, but rounding at each step gives 2, not 3. -/
theorem repeated_scale_differs :
    trace ⟨7, 0, 0⟩ 7 [scale 7000, scale 7000] = [7, 4, 2] ∧
    trace ⟨7, 0, 0⟩ 7 [scale 4900] = [7, 3] := by decide

/-! ## T11: a later step can undo a limit -/

/-- `reserveC 20` brings C to 20. A later `floor` leaves it at 13, and a later
`complement` leaves it at 15. -/
theorem reserveC_can_be_undone :
    (transform s₀ 15 [reserveC 20]).c = 20 ∧
    (transform s₀ 15 [reserveC 20, floor 12]).c = 13 ∧
    (transform s₀ 15 [reserveC 20, complement]).c = 15 := by decide

/-- `fillTo 35` limits B to 35. A later `floor` takes it to 42, and a later
`complement` takes it to 40. -/
theorem fillTo_can_be_undone :
    (transform s₀ 15 [fillTo 35]).b = 35 ∧
    (transform s₀ 15 [fillTo 35, floor 12]).b = 42 ∧
    (transform s₀ 15 [fillTo 35, complement]).b = 40 := by decide

/-! ## The input conditions are needed

Each example breaks one condition and shows a bound failing, so T3, T5 and T6
are not true by construction.
-/

/-- A `scale` parameter above 10000 breaks T3 and T5. -/
theorem scale_bound_is_needed :
    run s₀ 15 [scale 20000] = 30 ∧ (transform s₀ 15 [scale 20000]).c = -5 := by decide

/-- A debit above the payer's balance breaks T5. -/
theorem debit_bound_is_needed : (transform s₀ 61 [cap 1]).a = -1 := by decide

/-- An opening total above `u64::MAX` breaks the upper bound in T6, even though
each opening balance fits. -/
theorem total_bound_is_needed :
    (transform ⟨1, u64Max, 0⟩ 1 [cap 1]).b = u64Max + 1 := by decide

end RstV1.Examples
