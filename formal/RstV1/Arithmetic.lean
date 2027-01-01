import RstV1.Spec

/-!
# Saturating subtraction and floor division (T1)

These theorems show that `⊖` and `floorDiv` mean what the specification says.
Each operation is also characterised uniquely, so the results do not depend on
how it happens to be defined.
-/

namespace RstV1

/-! ## Saturating subtraction -/

/-- The wording in `docs/spec/v1.md`: `x − y` when `x ≥ y`, and `0` otherwise. -/
theorem monus_eq_ite (x y : Int) : x ⊖ y = if x ≥ y then x - y else 0 := by
  unfold monus; split <;> omega

theorem monus_eq_sub {x y : Int} (h : y ≤ x) : x ⊖ y = x - y := by
  unfold monus; omega

theorem monus_eq_zero {x y : Int} (h : x ≤ y) : x ⊖ y = 0 := by
  unfold monus; omega

theorem monus_nonneg (x y : Int) : 0 ≤ x ⊖ y := by
  unfold monus; omega

/-- Subtracting a non-negative amount never increases a non-negative value. -/
theorem monus_le {x y : Int} (hx : 0 ≤ x) (hy : 0 ≤ y) : x ⊖ y ≤ x := by
  unfold monus; omega

/-- `x ⊖ y` is the least non-negative `r` with `x ≤ y + r`. This determines it
uniquely. -/
theorem monus_le_iff (x y r : Int) : x ⊖ y ≤ r ↔ 0 ≤ r ∧ x ≤ y + r := by
  unfold monus; omega

/-- On natural numbers, `⊖` is Lean's built-in truncated subtraction. -/
theorem monus_natCast (m n : Nat) : (m : Int) ⊖ (n : Int) = ((m - n : Nat) : Int) := by
  unfold monus; omega

/-- `⊖` and `-` really are different operations. -/
theorem monus_ne_sub : (3 : Int) ⊖ 5 = 0 ∧ (3 : Int) - 5 = -2 := by decide

/-! ## Floor division -/

/-- `floorDiv m n` is a lower bound: `n × floor(m / n) ≤ m`. -/
theorem mul_floorDiv_le (m : Int) {n : Int} (hn : 0 < n) : n * floorDiv m n ≤ m := by
  unfold floorDiv
  rw [Int.fdiv_eq_ediv_of_nonneg m (Int.le_of_lt hn)]
  exact Int.mul_ediv_self_le (Int.ne_of_gt hn)

/-- `floorDiv m n` is the largest such integer: `m < n × (floor(m / n) + 1)`. -/
theorem lt_mul_floorDiv_add_one (m : Int) {n : Int} (hn : 0 < n) :
    m < n * (floorDiv m n + 1) := by
  unfold floorDiv
  rw [Int.fdiv_eq_ediv_of_nonneg m (Int.le_of_lt hn), Int.mul_add, Int.mul_one]
  exact Int.lt_mul_ediv_self_add hn

/-- `floorDiv m n` is the only integer `r` with `n × r ≤ m < n × (r + 1)`. -/
theorem floorDiv_eq_iff {m n r : Int} (hn : 0 < n) :
    floorDiv m n = r ↔ n * r ≤ m ∧ m < n * (r + 1) := by
  constructor
  · rintro rfl
    exact ⟨mul_floorDiv_le m hn, lt_mul_floorDiv_add_one m hn⟩
  · intro ⟨lower, upper⟩
    have h₁ : floorDiv m n < r + 1 :=
      Int.lt_of_mul_lt_mul_left (Int.lt_of_le_of_lt (mul_floorDiv_le m hn) upper) (Int.le_of_lt hn)
    have h₂ : r < floorDiv m n + 1 :=
      Int.lt_of_mul_lt_mul_left (Int.lt_of_le_of_lt lower (lt_mul_floorDiv_add_one m hn))
        (Int.le_of_lt hn)
    omega

/-- The case used by `scale`: `r` is the result exactly when
`10000 × r ≤ q × p < 10000 × (r + 1)`. -/
theorem scale_floor_iff (q p r : Int) :
    floorDiv (q * p) 10000 = r ↔ 10000 * r ≤ q * p ∧ q * p < 10000 * (r + 1) :=
  floorDiv_eq_iff (by decide)

theorem floorDiv_nonneg {m n : Int} (hm : 0 ≤ m) (hn : 0 < n) : 0 ≤ floorDiv m n := by
  unfold floorDiv
  rw [Int.fdiv_eq_ediv_of_nonneg m (Int.le_of_lt hn)]
  exact Int.ediv_nonneg hm (Int.le_of_lt hn)

/-- On natural numbers, `floorDiv` is Lean's built-in natural division. -/
theorem floorDiv_natCast (m n : Nat) : floorDiv (m : Int) (n : Int) = ((m / n : Nat) : Int) := by
  unfold floorDiv
  rw [Int.fdiv_eq_ediv_of_nonneg _ (Int.natCast_nonneg n), Int.natCast_ediv]

/-- Rounding is downwards, not towards zero. -/
theorem floorDiv_rounds_down : floorDiv 7 2 = 3 ∧ floorDiv (-7) 2 = -4 := by decide

end RstV1
