import RstV1.Engine
import RstV1.Transition

/-!
# The engine model agrees with the specification (E1–E4)

`Engine.lean` describes a program with fixed-width numbers, explicit checks and
errors. This file proves that it computes what `Spec.lean` defines.
-/

namespace RstV1.Engine

/-! ## Meaning of engine values -/

/-- The mathematical integer that a `u64` represents. -/
def val (x : UInt64) : Int := (x.toNat : Int)

def State.toSpec (s : State) : RstV1.State := ⟨val s.a, val s.b, val s.c⟩

/-- The Spec step that a declared step represents, or `none` if its parameter is
missing or not permitted. -/
def Step.toSpec (step : Step) : Option RstV1.Step :=
  match step.operator, step.parameter with
  | .scale, some p      => some (.scale (val p))
  | .fillTo, some p     => some (.fillTo (val p))
  | .cap, some p        => some (.cap (val p))
  | .floor, some p      => some (.floor (val p))
  | .subtract, some p   => some (.subtract (val p))
  | .complement, none   => some .complement
  | .reserveC, some p   => some (.reserveC (val p))
  | _, _                => none

/-- The declared steps represent the Spec steps `spec`, in the same order. -/
def Denotes (steps : List Step) (spec : List RstV1.Step) : Prop :=
  steps.map Step.toSpec = spec.map some

/-- A valid engine input, stated only through the Spec's own conditions. -/
structure ValidInput (steps : List Step) (spec : List RstV1.Step) (s : State) (d : UInt64) :
    Prop where
  denotes : Denotes steps spec
  rule : ValidRule spec
  state : ValidState s.toSpec
  debit : ValidDebit s.toSpec (val d)

/-! ## The errors that the catalogue requires

Written from `docs/spec/v1-errors.md`, not from the engine's validation code.
-/

/-- The step has a parameter error. The error is given as a function of the step
index. -/
inductive StepFault : Step → (Nat → Error) → Prop where
  | missing {op : Operator} (h : op ≠ .complement) :
      StepFault ⟨op, none⟩ .parameterMissing
  | notPermitted (p : UInt64) :
      StepFault ⟨.complement, some p⟩ .parameterNotPermitted
  | outOfRange {p : UInt64} (h : 10000 < val p) :
      StepFault ⟨.scale, some p⟩ .parameterOutOfRange

/-- The step represents a Spec step with a valid parameter. -/
def Step.WellFormed (step : Step) : Prop := ∃ t, step.toSpec = some t ∧ t.Valid

/-- The rule passes validation stages 1 and 2. -/
def RuleOk (steps : List Step) : Prop := ∃ spec, Denotes steps spec ∧ ValidRule spec

/-- Stages 1 and 2: the rule itself requires the error `e`. -/
inductive RuleRejects (steps : List Step) : Error → Prop where
  | stepCount (h : ¬(1 ≤ steps.length ∧ steps.length ≤ 8)) :
      RuleRejects steps .stepCountOutOfRange
  /-- `step` is the first invalid step: every step before it is well formed. -/
  | parameter {before after : List Step} {step : Step} {error : Nat → Error}
      (split : steps = before ++ step :: after)
      (count : 1 ≤ steps.length ∧ steps.length ≤ 8)
      (earlier : ∀ x ∈ before, x.WellFormed)
      (fault : StepFault step error) :
      RuleRejects steps (error before.length)

/-- Stages 1 to 5: the input requires the error `e`. Each stage requires that all
earlier stages pass. -/
inductive Rejects (steps : List Step) (s : State) (d : UInt64) : Error → Prop where
  | rule {e : Error} (h : RuleRejects steps e) : Rejects steps s d e
  | balanceSum (hr : RuleOk steps) (h : u64Max < s.toSpec.total) :
      Rejects steps s d .balanceSumOverflow
  | debitZero (hr : RuleOk steps) (hs : s.toSpec.total ≤ u64Max) (h : val d = 0) :
      Rejects steps s d .debitZero
  | debitExceeds (hr : RuleOk steps) (hs : s.toSpec.total ≤ u64Max) (hd : 0 < val d)
      (h : s.toSpec.a < val d) :
      Rejects steps s d .debitExceedsBalance

/-- The four internal-fault errors, 9001–9004. -/
def Error.IsInternal : Error → Prop
  | arithmeticOverflow _ | arithmeticUnderflow _ | allocationOutOfRange _
  | conservationViolated => True
  | _ => False

/-! ## Fixed-width arithmetic is exact when its checks pass -/

theorem val_nonneg (x : UInt64) : 0 ≤ val x := Int.natCast_nonneg _

theorem val_le_u64Max (x : UInt64) : val x ≤ u64Max := by
  have := x.toNat_lt
  simp only [val, u64Max]; omega

theorem val_inj {x y : UInt64} : val x = val y ↔ x = y := by
  simp only [val, Int.ofNat_inj, UInt64.toNat_inj]

theorem val_lt {x y : UInt64} : val x < val y ↔ x < y := by
  simp only [val, UInt64.lt_iff_toNat_lt]; omega

theorem checkedAdd_some {x y : UInt64} (h : val x + val y ≤ u64Max) :
    ∃ r, checkedAdd x y = some r ∧ val r = val x + val y := by
  simp only [val, u64Max] at h
  have h' : x.toNat + y.toNat < 2 ^ 64 := by omega
  refine ⟨x + y, ite_eq_left h', ?_⟩
  simp only [val, UInt64.toNat_add]; omega

theorem checkedAdd_none {x y : UInt64} (h : u64Max < val x + val y) : checkedAdd x y = none := by
  simp only [val, u64Max] at h
  exact ite_eq_right (by omega)

theorem checkedSub_some {x y : UInt64} (h : val y ≤ val x) :
    ∃ r, checkedSub x y = some r ∧ val r = val x - val y := by
  simp only [val] at h
  have h' : y ≤ x := UInt64.le_iff_toNat_le.mpr (by omega)
  refine ⟨x - y, ite_eq_left h', ?_⟩
  simp only [val, UInt64.toNat_sub_of_le _ _ h']; omega

theorem val_saturatingSub (x y : UInt64) : val (saturatingSub x y) = val x ⊖ val y := by
  simp only [saturatingSub, monus, val]
  split
  · next h =>
    have := UInt64.le_iff_toNat_le.mp h
    rw [UInt64.toNat_sub_of_le _ _ h]; omega
  · next h =>
    have : ¬ y.toNat ≤ x.toNat := fun hn => h (UInt64.le_iff_toNat_le.mpr hn)
    simp only [UInt64.toNat_zero]; omega

theorem val_minU64 (x y : UInt64) : val (minU64 x y) = min (val x) (val y) := by
  simp only [minU64, val]
  split <;> rename_i h <;> rw [UInt64.le_iff_toNat_le] at h <;> omega

theorem val_maxU64 (x y : UInt64) : val (maxU64 x y) = max (val x) (val y) := by
  simp only [maxU64, val]
  split <;> rename_i h <;> rw [UInt64.le_iff_toNat_le] at h <;> omega

theorem toNat_widen (x : UInt64) : (widen x).toNat = x.toNat := by
  have := x.toNat_lt
  simp only [widen, BitVec.toNat_ofNat]; omega

/-! ## E1: `scale` is safe in `u128` -/

/-- The product of any two `u64` values fits in `u128`, whether or not the
parameter is valid. -/
theorem scale_product_fits (q p : UInt64) : q.toNat * p.toNat < 2 ^ 128 := by
  have h : q.toNat * p.toNat < 2 ^ 64 * 2 ^ 64 := Nat.mul_lt_mul'' q.toNat_lt p.toNat_lt
  rwa [← Nat.pow_add] at h

/-- The checked multiplication in `scale` therefore never fails, and is exact. -/
theorem scale_product_exact (q p : UInt64) :
    ∃ m, checkedMul128 (widen q) (widen p) = some m ∧ m.toNat = q.toNat * p.toNat := by
  have h := scale_product_fits q p
  refine ⟨widen q * widen p, ite_eq_left (by simpa only [toNat_widen] using h), ?_⟩
  rw [BitVec.toNat_mul, toNat_widen, toNat_widen, Nat.mod_eq_of_lt h]

/-- With a valid parameter, `scale` succeeds with exactly `floor(q × p / 10000)`. -/
theorem scale_exact {q p : UInt64} (hp : val p ≤ 10000) :
    ∃ r, scale q p = some r ∧ val r = floorDiv (val q * val p) 10000 := by
  obtain ⟨m, hm, hmv⟩ := scale_product_exact q p
  have hw : (widen 10000).toNat = 10000 := by rw [toNat_widen]; rfl
  have hne : widen 10000 ≠ 0 := by decide
  have hdiv : (m / widen 10000).toNat = q.toNat * p.toNat / 10000 := by
    rw [BitVec.toNat_udiv, hw, hmv]
  have hle : q.toNat * p.toNat / 10000 ≤ q.toNat := by
    have hp' : p.toNat ≤ 10000 := by simp only [val] at hp; omega
    exact Nat.div_le_of_le_mul (by rw [Nat.mul_comm 10000]; exact Nat.mul_le_mul_left _ hp')
  have hlt : (m / widen 10000).toNat < 2 ^ 64 := by
    rw [hdiv]; exact Nat.lt_of_le_of_lt hle q.toNat_lt
  refine ⟨UInt64.ofNat (m / widen 10000).toNat, ?_, ?_⟩
  · simp only [scale, hm, checkedDiv128, ite_eq_right hne, narrow, ite_eq_left hlt]
  · simp only [val]
    rw [UInt64.toNat_ofNat', Nat.mod_eq_of_lt hlt, hdiv, ← Int.natCast_mul]
    exact (floorDiv_natCast _ 10000).symm

/-! ## One step -/

/-- The Spec step that a checked operator represents. -/
def Checked.toSpec : Checked → RstV1.Step
  | scale p    => .scale (val p)
  | fillTo p   => .fillTo (val p)
  | cap p      => .cap (val p)
  | floor p    => .floor (val p)
  | subtract p => .subtract (val p)
  | complement => .complement
  | reserveC p => .reserveC (val p)

/-- A step succeeds and gives exactly the Spec value. In particular, its overflow,
underflow and allocation checks do not fail. -/
theorem apply_exact (s : State) {d q : UInt64} (index : Nat) {op : Checked}
    (hv : op.toSpec.Valid) (hqd : val q ≤ val d) :
    ∃ r, op.apply s d q index = .ok r ∧ val r = op.toSpec.apply s.toSpec (val d) (val q) := by
  have next : ∃ r, op.next s d q index = .ok r ∧
      val r = op.toSpec.apply s.toSpec (val d) (val q) := by
    cases op with
    | scale p =>
      obtain ⟨r, hr, hrv⟩ := scale_exact (q := q) hv.2
      exact ⟨r, by simp only [Checked.next, hr], hrv⟩
    | fillTo p => exact ⟨_, rfl, by rw [val_minU64, val_saturatingSub]; rfl⟩
    | cap p => exact ⟨_, rfl, val_minU64 _ _⟩
    | floor p => exact ⟨_, rfl, by rw [val_maxU64, val_minU64]; rfl⟩
    | subtract p => exact ⟨_, rfl, val_saturatingSub _ _⟩
    | complement =>
      obtain ⟨r, hr, hrv⟩ := checkedSub_some hqd
      exact ⟨r, by simp only [Checked.next, hr], hrv⟩
    | reserveC p =>
      exact ⟨_, rfl, by rw [val_minU64, val_saturatingSub, val_saturatingSub]; rfl⟩
  obtain ⟨r, hr, hrv⟩ := next
  have hb := apply_bounds s.toSpec hv (val_nonneg q) hqd
  have hle : ¬ d < r := by rw [← val_lt]; omega
  exact ⟨r, by simp only [Checked.apply, hr, ite_eq_right hle], hrv⟩

/-! ## The pipeline loop -/

theorem runSteps_exact (s : State) {d : UInt64} (ops : List Checked) :
    ∀ (index : Nat) {q : UInt64}, (∀ op ∈ ops, op.toSpec.Valid) → val q ≤ val d →
      ∃ r trace, runSteps s d index q ops = .ok (r, trace) ∧
        val r = runFrom s.toSpec (val d) (val q) (ops.map Checked.toSpec) ∧
        trace.map val = traceFrom s.toSpec (val d) (val q) (ops.map Checked.toSpec) := by
  induction ops with
  | nil => intro _ q _ _; exact ⟨q, [q], rfl, rfl, rfl⟩
  | cons op ops ih =>
    intro index q hv hqd
    have hop := hv op List.mem_cons_self
    obtain ⟨q', hq', hqv⟩ := apply_exact s index hop hqd
    have hb := apply_bounds s.toSpec hop (val_nonneg q) hqd
    obtain ⟨r, trace, hr, hrv, htv⟩ :=
      ih (index + 1) (q := q') (fun o ho => hv o (List.mem_cons_of_mem _ ho)) (by omega)
    refine ⟨r, q :: trace, ?_, ?_, ?_⟩
    · simp only [runSteps, hq', hr]
    · rw [hrv, hqv]; rfl
    · rw [List.map_cons, htv, hqv]; rfl

/-! ## Balances and the closing state -/

theorem total_some {s : State} (h : s.toSpec.total ≤ u64Max) :
    ∃ t, s.total = some t ∧ val t = s.toSpec.total := by
  have hc := val_nonneg s.c
  simp only [State.toSpec, RstV1.State.total] at h ⊢
  obtain ⟨ab, hab, habv⟩ := checkedAdd_some (x := s.a) (y := s.b) (by omega)
  obtain ⟨t, ht, htv⟩ := checkedAdd_some (x := ab) (y := s.c) (by omega)
  exact ⟨t, by simp only [State.total, hab, ht], by omega⟩

theorem total_none {s : State} (h : u64Max < s.toSpec.total) : s.total = none := by
  simp only [State.toSpec, RstV1.State.total] at h
  by_cases hab : val s.a + val s.b ≤ u64Max
  · obtain ⟨ab, hab', habv⟩ := checkedAdd_some hab
    simp only [State.total, hab']
    exact checkedAdd_none (by omega)
  · simp only [State.total, checkedAdd_none (Int.not_le.mp hab)]

theorem validateDebit_ok {s : State} {d : UInt64} (hs : ValidState s.toSpec)
    (hd : ValidDebit s.toSpec (val d)) : s.validateDebit d = .ok () := by
  obtain ⟨t, ht, -⟩ := total_some hs.total_le
  have h₀ : d ≠ 0 := by
    intro h; have := hd.pos; rw [h] at this; exact absurd this (by decide)
  have h₁ : ¬ s.a < d := by
    rw [← val_lt]; have := hd.le_balance; simp only [State.toSpec] at this; omega
  simp [State.validateDebit, ht, h₀, h₁]

theorem transition_exact {s : State} {d q : UInt64} (hs : ValidState s.toSpec)
    (hd : ValidDebit s.toSpec (val d)) (hqd : val q ≤ val d) :
    ∃ closing, s.transition d q = .ok closing ∧
      closing.toSpec = RstV1.transition s.toSpec (val d) (val q) := by
  have hmax := hs.total_le
  have hda := hd.le_balance
  have hb := val_nonneg s.b
  have hc := val_nonneg s.c
  have hq := val_nonneg q
  simp only [State.toSpec, RstV1.State.total] at hmax hda
  obtain ⟨rem, hrem, hremv⟩ := checkedSub_some hqd
  obtain ⟨a', ha', hav⟩ := checkedSub_some hda
  obtain ⟨b', hb', hbv⟩ := checkedAdd_some (x := s.b) (y := q) (by omega)
  obtain ⟨c', hc', hcv⟩ := checkedAdd_some (x := s.c) (y := rem) (by omega)
  have heq : (State.mk a' b' c').toSpec = RstV1.transition s.toSpec (val d) (val q) := by
    simp only [State.toSpec, RstV1.transition, RstV1.State.mk.injEq]
    omega
  have htot : (State.mk a' b' c').toSpec.total = s.toSpec.total := by
    rw [heq, transition_total]
  obtain ⟨t, ht, htv⟩ := total_some hs.total_le
  obtain ⟨t', ht', htv'⟩ := total_some (s := ⟨a', b', c'⟩) (by rw [htot]; exact hs.total_le)
  have htt : t = t' := val_inj.mp (by rw [htv, htv', htot])
  have hdq : ¬ d < q := by rw [← val_lt]; omega
  refine ⟨⟨a', b', c'⟩, ?_, heq⟩
  simp only [State.transition, ite_eq_right hdq, hrem, ha', hb', hc', State.checkConserved, ht, ht',
    ite_eq_left htt]

/-! ## Validation of steps -/

theorem fromStep_ok {step : Step} {t : RstV1.Step} (index : Nat) (h : step.toSpec = some t)
    (hv : t.Valid) : ∃ op, Checked.fromStep step index = .ok op ∧ op.toSpec = t := by
  obtain ⟨operator, parameter⟩ := step
  cases operator <;> cases parameter <;> simp only [Step.toSpec, Option.some.injEq, reduceCtorEq] at h
    <;> subst h
  case scale.some p =>
    have hp : ¬ (10000 : UInt64) < p := by
      rw [← val_lt]; exact Int.not_lt.mpr hv.2
    exact ⟨.scale p, by simp only [Checked.fromStep, ite_eq_right hp], rfl⟩
  all_goals exact ⟨_, rfl, rfl⟩

theorem fromStep_fault {step : Step} {error : Nat → Error} (index : Nat)
    (h : StepFault step error) : Checked.fromStep step index = .error (error index) := by
  cases h with
  | @missing op hop => cases op <;> first | rfl | exact absurd rfl hop
  | notPermitted p => rfl
  | @outOfRange p hp =>
    have hp' : (10000 : UInt64) < p := val_lt.mp hp
    simp only [Checked.fromStep, ite_eq_left hp']

/-- Every step is either well formed or has one of the three parameter errors. -/
theorem wellFormed_or_fault (step : Step) : step.WellFormed ∨ ∃ error, StepFault step error := by
  obtain ⟨operator, parameter⟩ := step
  cases parameter with
  | none =>
    cases operator with
    | complement => exact .inl ⟨_, rfl, trivial⟩
    | _ => exact .inr ⟨_, .missing (by decide)⟩
  | some p =>
    have hp := And.intro (val_nonneg p) (val_le_u64Max p)
    cases operator with
    | complement => exact .inr ⟨_, .notPermitted p⟩
    | scale =>
      by_cases h : val p ≤ 10000
      · exact .inl ⟨_, rfl, hp.1, h⟩
      · exact .inr ⟨_, .outOfRange (Int.not_le.mp h)⟩
    | _ => exact .inl ⟨_, rfl, hp⟩

theorem checkSteps_ok (steps : List Step) :
    ∀ (index : Nat) {spec : List RstV1.Step}, Denotes steps spec → (∀ t ∈ spec, t.Valid) →
      ∃ ops, checkSteps index steps = .ok ops ∧ ops.map Checked.toSpec = spec := by
  induction steps with
  | nil =>
    intro _ spec h _
    cases spec with
    | nil => exact ⟨[], rfl, rfl⟩
    | cons => simp [Denotes] at h
  | cons step steps ih =>
    intro index spec h hv
    cases spec with
    | nil => simp [Denotes] at h
    | cons t spec =>
      simp only [Denotes, List.map_cons, List.cons.injEq] at h
      obtain ⟨op, hop, hopv⟩ := fromStep_ok index h.1 (hv t List.mem_cons_self)
      obtain ⟨ops, hops, hopsv⟩ :=
        ih (index + 1) h.2 (fun u hu => hv u (List.mem_cons_of_mem _ hu))
      exact ⟨op :: ops, by simp only [checkSteps, hop, hops], by rw [List.map_cons, hopv, hopsv]⟩

theorem checkSteps_fault (before after : List Step) {step : Step} {error : Nat → Error}
    (fault : StepFault step error) :
    ∀ index : Nat, (∀ x ∈ before, x.WellFormed) →
      checkSteps index (before ++ step :: after) = .error (error (index + before.length)) := by
  induction before with
  | nil => intro index _; simp only [List.nil_append, checkSteps, fromStep_fault index fault]; rfl
  | cons x before ih =>
    intro index h
    obtain ⟨t, ht, hv⟩ := h x List.mem_cons_self
    obtain ⟨op, hop, -⟩ := fromStep_ok index ht hv
    simp only [List.cons_append, checkSteps, hop,
      ih (index + 1) (fun y hy => h y (List.mem_cons_of_mem _ hy)), List.length_cons]
    rw [Nat.add_assoc, Nat.add_comm 1]

theorem denotes_length {steps : List Step} {spec : List RstV1.Step} (h : Denotes steps spec) :
    steps.length = spec.length := by
  have := congrArg List.length h
  simpa only [List.length_map] using this

theorem validate_ok {steps : List Step} {spec : List RstV1.Step} (h : Denotes steps spec)
    (hr : ValidRule spec) :
    ∃ ops, validate steps = .ok ops ∧ ops.map Checked.toSpec = spec := by
  have hl := denotes_length h
  have h₁ := hr.nonempty
  have h₈ := hr.atMostEight
  have hc : ¬(steps.length = 0 ∨ 8 < steps.length) := by omega
  simp only [validate, ite_eq_right hc]
  exact checkSteps_ok steps 0 h hr.parameters

theorem validate_error {steps : List Step} {e : Error} (h : RuleRejects steps e) :
    validate steps = .error e := by
  cases h with
  | stepCount h => exact ite_eq_left (by omega)
  | @parameter before after step error split count earlier fault =>
    have hc : ¬(steps.length = 0 ∨ 8 < steps.length) := by omega
    simp only [validate, ite_eq_right hc]
    rw [split, checkSteps_fault before after fault 0 earlier, Nat.zero_add]

theorem wellFormed_or_first_fault (steps : List Step) :
    (∃ spec, Denotes steps spec ∧ ∀ t ∈ spec, t.Valid) ∨
    ∃ before step after error, steps = before ++ step :: after ∧
      (∀ x ∈ before, x.WellFormed) ∧ StepFault step error := by
  induction steps with
  | nil => exact .inl ⟨[], rfl, by simp⟩
  | cons step steps ih =>
    rcases wellFormed_or_fault step with hw | ⟨error, hf⟩
    · rcases ih with ⟨spec, hs, hv⟩ | ⟨before, x, after, error, hsplit, he, hf⟩
      · obtain ⟨t, ht, htv⟩ := hw
        refine .inl ⟨t :: spec, ?_, ?_⟩
        · simp only [Denotes, List.map_cons, ht, List.cons.injEq, true_and]; exact hs
        · intro u hu
          cases List.mem_cons.mp hu with
          | inl h => exact h ▸ htv
          | inr h => exact hv u h
      · refine .inr ⟨step :: before, x, after, error, by rw [hsplit]; rfl, ?_, hf⟩
        intro y hy
        cases List.mem_cons.mp hy with
        | inl h => exact h ▸ hw
        | inr h => exact he y h
    · exact .inr ⟨[], step, steps, error, rfl, by simp, hf⟩

/-- Every rule is either acceptable or requires an error. -/
theorem ruleOk_or_rejects (steps : List Step) : RuleOk steps ∨ ∃ e, RuleRejects steps e := by
  by_cases hc : 1 ≤ steps.length ∧ steps.length ≤ 8
  · rcases wellFormed_or_first_fault steps with ⟨spec, hs, hv⟩ | ⟨b, x, a, error, hsplit, he, hf⟩
    · have hl := denotes_length hs
      exact .inl ⟨spec, hs, by omega, by omega, hv⟩
    · exact .inr ⟨_, .parameter hsplit hc he hf⟩
  · exact .inr ⟨_, .stepCount hc⟩

/-! ## E2: valid input succeeds and equals the Spec -/

/-- The closing state, the final value and every intermediate value are exactly
those of the Spec. -/
theorem execute_exact {r : Rule} {spec : List RstV1.Step} {s : State} {d : UInt64}
    (h : ValidInput r.steps spec s d) :
    ∃ o, r.execute s d = .ok o ∧
      o.state.toSpec = RstV1.transform s.toSpec (val d) spec ∧
      val o.q = run s.toSpec (val d) spec ∧
      o.trace.map val = trace s.toSpec (val d) spec := by
  obtain ⟨ops, hops, hopsv⟩ := validate_ok h.denotes h.rule
  have hv : ∀ op ∈ ops, op.toSpec.Valid := fun op ho =>
    h.rule.parameters _ (hopsv ▸ List.mem_map_of_mem ho)
  obtain ⟨q, tr, hq, hqv, htv⟩ := runSteps_exact s ops 0 hv (Int.le_refl (val d))
  rw [hopsv] at hqv htv
  have hb := run_bounds h.rule h.debit
  obtain ⟨closing, hcl, hclv⟩ := transition_exact (q := q) h.state h.debit (by rw [hqv]; exact hb.2)
  refine ⟨⟨closing, q, tr⟩, ?_, ?_, hqv, htv⟩
  · simp only [Rule.execute, hops, validateDebit_ok h.state h.debit, hq, hcl]
  · simp only [hclv, hqv]; rfl

/-! ## E4: invalid input gives exactly the required error -/

theorem execute_error {r : Rule} {s : State} {d : UInt64} {e : Error}
    (h : Rejects r.steps s d e) : r.execute s d = .error e := by
  cases h with
  | rule h => simp only [Rule.execute, validate_error h]
  | balanceSum hr h =>
    obtain ⟨spec, hs, hv⟩ := hr
    obtain ⟨ops, hops, -⟩ := validate_ok hs hv
    simp [Rule.execute, hops, State.validateDebit, total_none h]
  | debitZero hr hs h =>
    obtain ⟨spec, hd, hv⟩ := hr
    obtain ⟨ops, hops, -⟩ := validate_ok hd hv
    obtain ⟨t, ht, -⟩ := total_some hs
    have hz : d = 0 := val_inj.mp h
    simp [Rule.execute, hops, State.validateDebit, ht, hz]
  | debitExceeds hr hs hd h =>
    obtain ⟨spec, hden, hv⟩ := hr
    obtain ⟨ops, hops, -⟩ := validate_ok hden hv
    obtain ⟨t, ht, -⟩ := total_some hs
    have hz : d ≠ 0 := by intro h0; rw [h0] at hd; exact absurd hd (by decide)
    have hlt : s.a < d := val_lt.mp h
    simp [Rule.execute, hops, State.validateDebit, ht, hz, hlt]

/-- Every input is either valid or requires an error. -/
theorem valid_or_rejects (steps : List Step) (s : State) (d : UInt64) :
    (∃ spec, ValidInput steps spec s d) ∨ ∃ e, Rejects steps s d e := by
  rcases ruleOk_or_rejects steps with hr | ⟨e, he⟩
  · by_cases hs : s.toSpec.total ≤ u64Max
    · by_cases hz : val d = 0
      · exact .inr ⟨_, .debitZero hr hs hz⟩
      · have hpos : 0 < val d := by have := val_nonneg d; omega
        by_cases ha : val d ≤ s.toSpec.a
        · obtain ⟨spec, hden, hv⟩ := hr
          exact .inl ⟨spec, hden, hv, ⟨val_nonneg _, val_nonneg _, val_nonneg _, hs⟩, ⟨hpos, ha⟩⟩
        · exact .inr ⟨_, .debitExceeds hr hs hpos (Int.not_le.mp ha)⟩
    · exact .inr ⟨_, .balanceSum hr (Int.not_le.mp hs)⟩
  · exact .inr ⟨e, .rule he⟩

/-- E4: execution fails with `e` exactly when the catalogue requires `e`. This
covers every rule, including a corrupted one, and every state and debit. -/
theorem execute_error_iff (r : Rule) (s : State) (d : UInt64) (e : Error) :
    r.execute s d = .error e ↔ Rejects r.steps s d e := by
  refine ⟨fun h => ?_, execute_error⟩
  rcases valid_or_rejects r.steps s d with ⟨spec, hv⟩ | ⟨e', he'⟩
  · obtain ⟨o, ho, -⟩ := execute_exact hv
    rw [ho] at h; cases h
  · rw [execute_error he'] at h; cases h; exact he'

/-- Execution succeeds exactly when the input is valid. -/
theorem execute_ok_iff (r : Rule) (s : State) (d : UInt64) :
    (∃ o, r.execute s d = .ok o) ↔ ∃ spec, ValidInput r.steps spec s d := by
  constructor
  · rintro ⟨o, ho⟩
    rcases valid_or_rejects r.steps s d with hv | ⟨e, he⟩
    · exact hv
    · rw [execute_error he] at ho; cases ho
  · rintro ⟨spec, hv⟩
    obtain ⟨o, ho, -⟩ := execute_exact hv
    exact ⟨o, ho⟩

/-! ## E3: internal faults never occur -/

theorem not_internal_of_rejects {steps : List Step} {s : State} {d : UInt64} {e : Error}
    (h : Rejects steps s d e) : ¬ e.IsInternal := by
  cases h with
  | rule h =>
    cases h with
    | stepCount => exact id
    | parameter _ _ _ fault => cases fault <;> exact id
  | _ => exact id

/-- E3: errors 9001–9004 are never returned, for any input, valid or not. -/
theorem execute_not_internal {r : Rule} {s : State} {d : UInt64} {e : Error}
    (h : r.execute s d = .error e) : ¬ e.IsInternal :=
  not_internal_of_rejects ((execute_error_iff r s d e).mp h)

/-! ## Creating a rule -/

/-- A created rule stores its steps exactly as declared, in order (DD-2). -/
theorem new_steps {steps : List Step} {r : Rule} (h : Rule.new steps = .ok r) :
    r.steps = steps := by
  have hl : steps.length ≤ 8 := by
    rcases ruleOk_or_rejects steps with ⟨spec, hs, hv⟩ | ⟨e, he⟩
    · rw [denotes_length hs]; exact hv.atMostEight
    · simp only [Rule.new, validate_error he] at h; cases h
  simp only [Rule.new] at h
  split at h
  · cases h
  · cases h
    simp only [Rule.steps, ite_eq_left hl, Vector.toList_ofFn]
    apply List.ext_getElem
    · simp only [List.length_take, List.length_ofFn]; omega
    · intro i h₁ h₂
      simp only [List.getElem_take, List.getElem_ofFn, List.getElem?_eq_getElem h₂,
        Option.getD_some]

/-- Creation fails with `e` exactly when stages 1 and 2 require `e`. -/
theorem new_error_iff (steps : List Step) (e : Error) :
    Rule.new steps = .error e ↔ RuleRejects steps e := by
  constructor
  · intro h
    rcases ruleOk_or_rejects steps with ⟨spec, hs, hv⟩ | ⟨e', he'⟩
    · obtain ⟨ops, hops, -⟩ := validate_ok hs hv
      simp only [Rule.new, hops] at h; cases h
    · simp only [Rule.new, validate_error he'] at h; cases h; exact he'
  · intro h; simp only [Rule.new, validate_error h]

/-! ## Creating and executing together -/

/-- E2 for `Rule::new(steps)?.execute(s, d)`. -/
theorem transform_exact {steps : List Step} {spec : List RstV1.Step} {s : State} {d : UInt64}
    (h : ValidInput steps spec s d) :
    ∃ o, transform steps s d = .ok o ∧
      o.state.toSpec = RstV1.transform s.toSpec (val d) spec ∧
      val o.q = run s.toSpec (val d) spec ∧
      o.trace.map val = trace s.toSpec (val d) spec := by
  have hn : ∃ r, Rule.new steps = .ok r := by
    obtain ⟨ops, hops, -⟩ := validate_ok h.denotes h.rule
    exact ⟨_, by simp only [Rule.new, hops]; rfl⟩
  obtain ⟨r, hr⟩ := hn
  simp only [transform, hr]
  exact execute_exact (by rw [new_steps hr]; exact h)

/-- E4 for `Rule::new(steps)?.execute(s, d)`. -/
theorem transform_error_iff (steps : List Step) (s : State) (d : UInt64) (e : Error) :
    transform steps s d = .error e ↔ Rejects steps s d e := by
  cases hn : Rule.new steps with
  | error e' =>
    have he' := (new_error_iff steps e').mp hn
    simp only [transform, hn]
    constructor
    · intro h; cases h; exact .rule he'
    · intro h
      cases h with
      | rule h => rw [(new_error_iff steps e).mpr h] at hn; cases hn; rfl
      | balanceSum hr | debitZero hr | debitExceeds hr =>
        obtain ⟨spec, hs, hv⟩ := hr
        obtain ⟨ops, hops, -⟩ := validate_ok hs hv
        rw [validate_error he'] at hops; cases hops
  | ok r =>
    simp only [transform, hn]
    rw [execute_error_iff, new_steps hn]

/-- The trace has at most nine values, so Rust's nine-entry array is enough. -/
theorem execute_trace_length {r : Rule} {s : State} {d : UInt64} {o : Outcome}
    (h : r.execute s d = .ok o) :
    o.trace.length = r.steps.length + 1 ∧ o.trace.length ≤ 9 := by
  obtain ⟨spec, hv⟩ := (execute_ok_iff r s d).mp ⟨o, h⟩
  obtain ⟨o', ho', -, -, ht⟩ := execute_exact hv
  rw [ho'] at h; cases h
  have hl := congrArg List.length ht
  rw [List.length_map, trace_length, ← denotes_length hv.denotes] at hl
  have := hv.rule.atMostEight
  rw [← denotes_length hv.denotes] at this
  omega

end RstV1.Engine
