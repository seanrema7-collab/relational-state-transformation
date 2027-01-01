import RstV1.Arithmetic

/-!
# Sensitivity to opening balances (O1)

If only B's opening balance changes, by some amount, the final `q` changes by at
most that amount. The same holds for C. The two results are proved separately.

The reason is that no single step can enlarge a difference in `q`, and the limit
set by `fillTo` or `reserveC` moves by at most the change in the balance. So a
difference that starts at zero never exceeds that change, in any order of steps.

This describes the size of the effect only. It does not show that a change in a
recipient's balance is safe or harmless.
-/

namespace RstV1

/-- `x.natAbs` is the absolute value `|x|`. -/
theorem natAbs_le_iff {x n : Int} : (x.natAbs : Int) ≤ n ↔ -n ≤ x ∧ x ≤ n := by omega

/-! ## Scale

The only step whose effect on a difference is not immediate, because of rounding.
-/

/-- Scaling keeps order, and does not enlarge the gap between two values. -/
theorem scale_gap {q q' p : Int} (h : q ≤ q') (hp : 0 ≤ p) (hp' : p ≤ 10000) :
    floorDiv (q * p) 10000 ≤ floorDiv (q' * p) 10000 ∧
      floorDiv (q' * p) 10000 - floorDiv (q * p) 10000 ≤ q' - q := by
  have l : 10000 * floorDiv (q * p) 10000 ≤ q * p := mul_floorDiv_le _ (by decide)
  have u : q * p < 10000 * (floorDiv (q * p) 10000 + 1) := lt_mul_floorDiv_add_one _ (by decide)
  have l' : 10000 * floorDiv (q' * p) 10000 ≤ q' * p := mul_floorDiv_le _ (by decide)
  have u' : q' * p < 10000 * (floorDiv (q' * p) 10000 + 1) := lt_mul_floorDiv_add_one _ (by decide)
  have low : 0 ≤ (q' - q) * p := Int.mul_nonneg (by omega) hp
  have high : (q' - q) * p ≤ (q' - q) * 10000 := Int.mul_le_mul_of_nonneg_left hp' (by omega)
  rw [Int.sub_mul] at low high
  omega

theorem scale_difference {q q' p n : Int} (h : ((q' - q).natAbs : Int) ≤ n)
    (hp : 0 ≤ p) (hp' : p ≤ 10000) :
    ((floorDiv (q' * p) 10000 - floorDiv (q * p) 10000).natAbs : Int) ≤ n := by
  rcases Int.le_total q q' with order | order
  · have := scale_gap order hp hp'; omega
  · have := scale_gap order hp hp'; omega

/-! ## Changing B -/

/-- One step, when B's balance differs by at most `n` and `q` differs by at most `n`. -/
theorem apply_sensitivity_b (s : State) (b' d : Int) {q q' n : Int} {step : Step}
    (hv : step.Valid) (hb : ((b' - s.b).natAbs : Int) ≤ n) (hq : ((q' - q).natAbs : Int) ≤ n) :
    ((step.apply { s with b := b' } d q' - step.apply s d q).natAbs : Int) ≤ n := by
  cases step with
  | scale p => exact scale_difference hq hv.1 hv.2
  | _ => simp only [Step.apply, monus]; omega

theorem runFrom_sensitivity_b (s : State) (b' d : Int) {n : Int} {steps : List Step}
    (hv : ∀ step ∈ steps, step.Valid) (hb : ((b' - s.b).natAbs : Int) ≤ n) :
    ∀ {q q' : Int}, ((q' - q).natAbs : Int) ≤ n →
      ((runFrom { s with b := b' } d q' steps - runFrom s d q steps).natAbs : Int) ≤ n := by
  induction steps with
  | nil => exact fun hq => hq
  | cons step steps ih =>
    intro q q' hq
    exact ih (fun t ht => hv t (List.mem_cons_of_mem _ ht))
      (apply_sensitivity_b s b' d (hv step List.mem_cons_self) hb hq)

/-- O1 for B: `|q_new − q_old| ≤ |b' − b|`, for an increase or a decrease. -/
theorem run_sensitivity_b (s : State) (b' d : Int) {steps : List Step} (h : ValidRule steps) :
    (run { s with b := b' } d steps - run s d steps).natAbs ≤ (b' - s.b).natAbs := by
  have := runFrom_sensitivity_b s b' d h.parameters (Int.le_refl _) (q := d) (q' := d) (by omega)
  exact Int.ofNat_le.mp this

/-- O1 for B, for an increase of `x`: `|q_new − q_old| ≤ x`. -/
theorem run_add_b (s : State) (d : Int) {x : Int} {steps : List Step} (h : ValidRule steps)
    (hx : 0 ≤ x) :
    ((run { s with b := s.b + x } d steps - run s d steps).natAbs : Int) ≤ x := by
  have : (run { s with b := s.b + x } d steps - run s d steps).natAbs ≤ (s.b + x - s.b).natAbs :=
    run_sensitivity_b s (s.b + x) d h
  omega

/-! ## Changing C -/

/-- One step, when C's balance differs by at most `n` and `q` differs by at most `n`. -/
theorem apply_sensitivity_c (s : State) (c' d : Int) {q q' n : Int} {step : Step}
    (hv : step.Valid) (hc : ((c' - s.c).natAbs : Int) ≤ n) (hq : ((q' - q).natAbs : Int) ≤ n) :
    ((step.apply { s with c := c' } d q' - step.apply s d q).natAbs : Int) ≤ n := by
  cases step with
  | scale p => exact scale_difference hq hv.1 hv.2
  | _ => simp only [Step.apply, monus]; omega

theorem runFrom_sensitivity_c (s : State) (c' d : Int) {n : Int} {steps : List Step}
    (hv : ∀ step ∈ steps, step.Valid) (hc : ((c' - s.c).natAbs : Int) ≤ n) :
    ∀ {q q' : Int}, ((q' - q).natAbs : Int) ≤ n →
      ((runFrom { s with c := c' } d q' steps - runFrom s d q steps).natAbs : Int) ≤ n := by
  induction steps with
  | nil => exact fun hq => hq
  | cons step steps ih =>
    intro q q' hq
    exact ih (fun t ht => hv t (List.mem_cons_of_mem _ ht))
      (apply_sensitivity_c s c' d (hv step List.mem_cons_self) hc hq)

/-- O1 for C: `|q_new − q_old| ≤ |c' − c|`, for an increase or a decrease. -/
theorem run_sensitivity_c (s : State) (c' d : Int) {steps : List Step} (h : ValidRule steps) :
    (run { s with c := c' } d steps - run s d steps).natAbs ≤ (c' - s.c).natAbs := by
  have := runFrom_sensitivity_c s c' d h.parameters (Int.le_refl _) (q := d) (q' := d) (by omega)
  exact Int.ofNat_le.mp this

/-- O1 for C, for an increase of `x`: `|q_new − q_old| ≤ x`. -/
theorem run_add_c (s : State) (d : Int) {x : Int} {steps : List Step} (h : ValidRule steps)
    (hx : 0 ≤ x) :
    ((run { s with c := s.c + x } d steps - run s d steps).natAbs : Int) ≤ x := by
  have : (run { s with c := s.c + x } d steps - run s d steps).natAbs ≤ (s.c + x - s.c).natAbs :=
    run_sensitivity_c s (s.c + x) d h
  omega

/-! ## Examples -/

namespace Examples

/-- The bound can be reached: raising B by 3 lowers `q` by 3. -/
theorem sensitivity_b_is_tight :
    run ⟨10, 0, 0⟩ 10 [.fillTo 10] = 10 ∧ run ⟨10, 3, 0⟩ 10 [.fillTo 10] = 7 := by decide

/-- `complement` can reverse the direction: raising B by 3 raises `q` by 3. -/
theorem sensitivity_b_can_reverse :
    run ⟨10, 0, 0⟩ 10 [.fillTo 10, .complement] = 0 ∧
      run ⟨10, 3, 0⟩ 10 [.fillTo 10, .complement] = 3 := by decide

/-- The bound can be reached: raising C by 3 raises `q` by 3. -/
theorem sensitivity_c_is_tight :
    run ⟨10, 0, 0⟩ 10 [.reserveC 10] = 0 ∧ run ⟨10, 0, 3⟩ 10 [.reserveC 10] = 3 := by decide

/-- The `scale` bound is needed. With `p = 20000`, which is not valid, raising B by
1 changes `q` by 2. -/
theorem sensitivity_needs_scale_bound :
    run ⟨10, 0, 0⟩ 10 [.fillTo 5, .scale 20000] = 10 ∧
      run ⟨10, 1, 0⟩ 10 [.fillTo 5, .scale 20000] = 8 := by decide

end Examples

end RstV1
