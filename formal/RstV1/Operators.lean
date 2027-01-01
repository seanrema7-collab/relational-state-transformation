import RstV1.Arithmetic

/-!
# Individual operators (T2, T10, T11, T12)

Each theorem lists only the conditions its proof needs.
-/

namespace RstV1

/-! ## T2: every operator keeps `0 ≤ q' ≤ d` -/

/-- With `p ≤ 10000`, scaling never increases a non-negative value. -/
theorem scale_le (s : State) (d : Int) {q p : Int} (hq : 0 ≤ q) (hp : p ≤ 10000) :
    (Step.scale p).apply s d q ≤ q := by
  have lower : 10000 * floorDiv (q * p) 10000 ≤ q * p := mul_floorDiv_le _ (by decide)
  have upper : q * p ≤ q * 10000 := Int.mul_le_mul_of_nonneg_left hp hq
  simp only [Step.apply]
  omega

theorem scale_bounds (s : State) {d q p : Int} (hq : 0 ≤ q) (hqd : q ≤ d)
    (hp : 0 ≤ p) (hp' : p ≤ 10000) :
    0 ≤ (Step.scale p).apply s d q ∧ (Step.scale p).apply s d q ≤ d :=
  ⟨floorDiv_nonneg (Int.mul_nonneg hq hp) (by decide),
   Int.le_trans (scale_le s d hq hp') hqd⟩

theorem fillTo_bounds (s : State) {d q : Int} (p : Int) (hq : 0 ≤ q) (hqd : q ≤ d) :
    0 ≤ (Step.fillTo p).apply s d q ∧ (Step.fillTo p).apply s d q ≤ d := by
  simp only [Step.apply, monus]; omega

theorem cap_bounds (s : State) {d q p : Int} (hq : 0 ≤ q) (hqd : q ≤ d) (hp : 0 ≤ p) :
    0 ≤ (Step.cap p).apply s d q ∧ (Step.cap p).apply s d q ≤ d := by
  simp only [Step.apply]; omega

theorem floor_bounds (s : State) {d q : Int} (p : Int) (hq : 0 ≤ q) (hqd : q ≤ d) :
    0 ≤ (Step.floor p).apply s d q ∧ (Step.floor p).apply s d q ≤ d := by
  simp only [Step.apply]; omega

theorem subtract_bounds (s : State) {d q p : Int} (hq : 0 ≤ q) (hqd : q ≤ d) (hp : 0 ≤ p) :
    0 ≤ (Step.subtract p).apply s d q ∧ (Step.subtract p).apply s d q ≤ d := by
  simp only [Step.apply, monus]; omega

theorem complement_bounds (s : State) {d q : Int} (hq : 0 ≤ q) (hqd : q ≤ d) :
    0 ≤ Step.complement.apply s d q ∧ Step.complement.apply s d q ≤ d := by
  simp only [Step.apply]; omega

theorem reserveC_bounds (s : State) {d q : Int} (p : Int) (hq : 0 ≤ q) (hqd : q ≤ d) :
    0 ≤ (Step.reserveC p).apply s d q ∧ (Step.reserveC p).apply s d q ≤ d := by
  simp only [Step.apply, monus]; omega

/-- T2 for any operator with a valid parameter. -/
theorem apply_bounds (s : State) {d q : Int} {step : Step} (hv : step.Valid)
    (hq : 0 ≤ q) (hqd : q ≤ d) : 0 ≤ step.apply s d q ∧ step.apply s d q ≤ d := by
  cases step with
  | scale p => exact scale_bounds s hq hqd hv.1 hv.2
  | fillTo p => exact fillTo_bounds s p hq hqd
  | cap p => exact cap_bounds s hq hqd hv.1
  | floor p => exact floor_bounds s p hq hqd
  | subtract p => exact subtract_bounds s hq hqd hv.1
  | complement => exact complement_bounds s hq hqd
  | reserveC p => exact reserveC_bounds s p hq hqd

/-! ## T10: balance limits immediately after `fillTo` and `reserveC` -/

/-- After `fillTo p`, B would hold at most `max(b, p)`. -/
theorem fillTo_limits_b (s : State) (d q p : Int) :
    s.b + (Step.fillTo p).apply s d q ≤ max s.b p := by
  simp only [Step.apply, monus]; omega

/-- After `reserveC p`, C would hold at least `min(p, c + d)`. -/
theorem reserveC_protects_c (s : State) (d q p : Int) :
    min p (s.c + d) ≤ s.c + d - (Step.reserveC p).apply s d q := by
  simp only [Step.apply, monus]; omega

/-! ## T11: only `floor` and `complement` can increase `q` -/

theorem apply_le_of_not_floor_or_complement (s : State) (d : Int) {q : Int} {step : Step}
    (hv : step.Valid) (hq : 0 ≤ q) (hf : ∀ p, step ≠ .floor p) (hc : step ≠ .complement) :
    step.apply s d q ≤ q := by
  cases step with
  | scale p => exact scale_le s d hq hv.2
  | fillTo p => exact Int.min_le_left _ _
  | cap p => exact Int.min_le_left _ _
  | floor p => exact absurd rfl (hf p)
  | subtract p => exact monus_le hq hv.1
  | complement => exact absurd rfl hc
  | reserveC p => exact Int.min_le_left _ _

/-! ## T12: a zero debit -/

/-- With `d = 0` and `q = 0`, every operator returns 0. -/
theorem apply_zero (s : State) {step : Step} (hv : step.Valid) : step.apply s 0 0 = 0 := by
  have h := apply_bounds s hv (Int.le_refl 0) (Int.le_refl 0)
  omega

end RstV1
