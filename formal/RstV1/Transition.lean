import RstV1.Pipeline

/-!
# State transition (T4, T5, T6, T12)
-/

namespace RstV1

/-! ## T4: conservation -/

/-- `ΣS₀ = ΣS₁` for any `d` and `q`, valid or not. Conservation alone therefore
does not show that a transition is safe. -/
theorem transition_total (s : State) (d q : Int) : (transition s d q).total = s.total := by
  simp only [transition, State.total]; omega

/-- T4 for a complete transformation. -/
theorem transform_total (s : State) (d : Int) (steps : List Step) :
    (transform s d steps).total = s.total :=
  transition_total s d _

/-! ## T5: non-negative closing balances -/

theorem transform_nonneg {s : State} {d : Int} {steps : List Step}
    (hs : ValidState s) (hr : ValidRule steps) (hd : ValidDebit s d) :
    0 ≤ (transform s d steps).a ∧
    0 ≤ (transform s d steps).b ∧
    0 ≤ (transform s d steps).c := by
  have hq := run_bounds hr hd
  have hb := hs.b_nonneg
  have hc := hs.c_nonneg
  have ha := hd.le_balance
  simp only [transform, transition]
  omega

/-! ## T6: every closing balance is between 0 and `u64::MAX` -/

theorem transform_bounds {s : State} {d : Int} {steps : List Step}
    (hs : ValidState s) (hr : ValidRule steps) (hd : ValidDebit s d) :
    (0 ≤ (transform s d steps).a ∧ (transform s d steps).a ≤ u64Max) ∧
    (0 ≤ (transform s d steps).b ∧ (transform s d steps).b ≤ u64Max) ∧
    (0 ≤ (transform s d steps).c ∧ (transform s d steps).c ≤ u64Max) := by
  have hn := transform_nonneg hs hr hd
  have ht := transform_total s d steps
  have hmax := hs.total_le
  simp only [State.total] at ht hmax
  omega

/-- The closing state is itself a valid opening state. -/
theorem transform_validState {s : State} {d : Int} {steps : List Step}
    (hs : ValidState s) (hr : ValidRule steps) (hd : ValidDebit s d) :
    ValidState (transform s d steps) := by
  have hn := transform_nonneg hs hr hd
  exact ⟨hn.1, hn.2.1, hn.2.2, by rw [transform_total]; exact hs.total_le⟩

/-! ## T12: a zero debit -/

/-- A zero debit would change nothing. V1 rejects it by decision (DD-6), not
because the mathematics requires it. -/
theorem transform_zero (s : State) {steps : List Step} (hv : ∀ step ∈ steps, step.Valid) :
    transform s 0 steps = s := by
  simp [transform, run_zero s hv, transition]

end RstV1
