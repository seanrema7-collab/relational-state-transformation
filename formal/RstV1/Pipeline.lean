import RstV1.Operators

/-!
# Pipelines (T3, T7, T12)

The theorems hold for any number of steps, so they cover the 1–8 that V1 allows.
-/

namespace RstV1

/-! ## T3: every pipeline value satisfies `0 ≤ qᵢ ≤ d` -/

theorem runFrom_bounds (s : State) {d : Int} (steps : List Step) :
    ∀ {q : Int}, (∀ step ∈ steps, step.Valid) → 0 ≤ q → q ≤ d →
      0 ≤ runFrom s d q steps ∧ runFrom s d q steps ≤ d := by
  induction steps with
  | nil => intro q _ hq hqd; exact ⟨hq, hqd⟩
  | cons step steps ih =>
    intro q hv hq hqd
    have h := apply_bounds s (hv step List.mem_cons_self) hq hqd
    exact ih (fun t ht => hv t (List.mem_cons_of_mem _ ht)) h.1 h.2

theorem traceFrom_bounds (s : State) {d : Int} (steps : List Step) :
    ∀ {q : Int}, (∀ step ∈ steps, step.Valid) → 0 ≤ q → q ≤ d →
      ∀ v ∈ traceFrom s d q steps, 0 ≤ v ∧ v ≤ d := by
  induction steps with
  | nil =>
    intro q _ hq hqd v hmem
    cases List.mem_singleton.mp hmem
    exact ⟨hq, hqd⟩
  | cons step steps ih =>
    intro q hv hq hqd v hmem
    cases List.mem_cons.mp hmem with
    | inl h => subst h; exact ⟨hq, hqd⟩
    | inr h =>
      have hb := apply_bounds s (hv step List.mem_cons_self) hq hqd
      exact ih (fun t ht => hv t (List.mem_cons_of_mem _ ht)) hb.1 hb.2 v h

/-- T3: every value in the pipeline, from `q₀ = d` to the last, is in range. -/
theorem trace_bounds {s : State} {d : Int} {steps : List Step}
    (hr : ValidRule steps) (hd : ValidDebit s d) :
    ∀ v ∈ trace s d steps, 0 ≤ v ∧ v ≤ d :=
  traceFrom_bounds s steps hr.parameters (Int.le_of_lt hd.pos) (Int.le_refl d)

/-- T3 for the final value `q`. -/
theorem run_bounds {s : State} {d : Int} {steps : List Step}
    (hr : ValidRule steps) (hd : ValidDebit s d) :
    0 ≤ run s d steps ∧ run s d steps ≤ d :=
  runFrom_bounds s steps hr.parameters (Int.le_of_lt hd.pos) (Int.le_refl d)

/-! ## The trace and the final value agree -/

theorem traceFrom_getLast? (s : State) (d : Int) (steps : List Step) :
    ∀ q : Int, (traceFrom s d q steps).getLast? = some (runFrom s d q steps) := by
  induction steps with
  | nil => intro q; rfl
  | cons step steps ih =>
    intro q
    simp [traceFrom, runFrom, List.getLast?_cons, ih]

/-- The last value in the trace is the final pipeline value. -/
theorem trace_getLast? (s : State) (d : Int) (steps : List Step) :
    (trace s d steps).getLast? = some (run s d steps) :=
  traceFrom_getLast? s d steps d

theorem traceFrom_length (s : State) (d : Int) (steps : List Step) :
    ∀ q : Int, (traceFrom s d q steps).length = steps.length + 1 := by
  induction steps with
  | nil => intro q; rfl
  | cons step steps ih => intro q; simp [traceFrom, ih]

/-- The trace has one value for the start and one for every step. -/
theorem trace_length (s : State) (d : Int) (steps : List Step) :
    (trace s d steps).length = steps.length + 1 :=
  traceFrom_length s d steps d

/-- Steps run in sequence: the second part starts where the first part ended. -/
theorem runFrom_append (s : State) (d : Int) (xs ys : List Step) :
    ∀ q : Int, runFrom s d q (xs ++ ys) = runFrom s d (runFrom s d q xs) ys := by
  induction xs with
  | nil => intro q; rfl
  | cons x xs ih => intro q; exact ih _

/-! ## T7: `complement` is its own inverse -/

/-- `d − (d − q) = q` -/
theorem complement_complement (s : State) (d q : Int) :
    Step.complement.apply s d (Step.complement.apply s d q) = q := by
  simp only [Step.apply]; omega

/-- Two adjacent `complement` steps, anywhere in a rule, do not affect the final
value. They are still two executed steps: see `trace_length`. -/
theorem run_complement_complement (s : State) (d : Int) (xs ys : List Step) :
    run s d (xs ++ .complement :: .complement :: ys) = run s d (xs ++ ys) := by
  simp only [run, runFrom_append, runFrom, complement_complement]

/-! ## T12: a zero debit -/

theorem run_zero (s : State) {steps : List Step} (hv : ∀ step ∈ steps, step.Valid) :
    run s 0 steps = 0 := by
  have h := runFrom_bounds s steps hv (Int.le_refl 0) (Int.le_refl 0)
  simp only [run]
  omega

end RstV1
