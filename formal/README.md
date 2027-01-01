# RST V1 formal model

Lean 4 formalisation of the V1 mathematics in [docs/spec/v1.md](../docs/spec/v1.md).

**Status: Phase 2 complete and accepted by the project owner.** The mathematical theorems T1–T12 and O1, and the engine model theorems E1–E4, are proved. The Rust engine has been compared with the engine model by testing, with no mismatches: see the [comparison report](comparison/REPORT.md). That is evidence, not proof, so **the Rust engine must not be described as formally verified**.

| Module | Contents | Status |
|---|---|---|
| `RstV1/Spec.lean` | Definitions: arithmetic, state, operators, pipeline, transition, valid inputs | Approved by the project owner |
| `RstV1/Arithmetic.lean` | T1: properties of `⊖` and floor division | Proved |
| `RstV1/Operators.lean` | T2, T10–T12: each operator | Proved |
| `RstV1/Pipeline.lean` | T3, T7, T12: sequences of steps | Proved |
| `RstV1/Transition.lean` | T4–T6, T12: conservation and balance bounds | Proved |
| `RstV1/Examples.lean` | T8, T9, T11: concrete examples | Proved |
| `RstV1/Sensitivity.lean` | O1: effect of opening balances on `q` | Proved |
| `RstV1/Engine.lean` | Executable model of the engine, described in [ENGINE.md](ENGINE.md) | Written |
| `RstV1/Refinement.lean` | E1–E4: agreement with the Spec and the error catalogue | Proved |
| `RstV1/EngineExamples.lean` | Engine results for valid, invalid and corrupted input | Proved |
| `CatalogueCheck.lean` | Compares the model's errors with `docs/spec/v1-errors.json` | Test, passes |
| `CompareRunner.lean`, `comparison/` | Compares the engine model with the Rust engine, including the shared vectors | Test, passes |
| `audit/` | Axioms used by every theorem, with a [reproducible procedure](audit/README.md) | Passes |

## Main theorems

| ID | Theorem | Result | Conditions used |
|---|---|---|---|
| T2 | `apply_bounds` | Every operator keeps `0 ≤ q' ≤ d` | Valid parameter, `0 ≤ q ≤ d` before the step |
| T3 | `trace_bounds`, `run_bounds` | Every pipeline value satisfies `0 ≤ qᵢ ≤ d` | `ValidRule`, `ValidDebit` |
| T4 | `transition_total`, `transform_total` | `a + b + c` is conserved | None |
| T5 | `transform_nonneg` | Every closing balance is at least 0 | `ValidState`, `ValidRule`, `ValidDebit` |
| T6 | `transform_bounds` | Every closing balance is from 0 to `u64::MAX` | `ValidState`, `ValidRule`, `ValidDebit` |
| T7 | `complement_complement`, `run_complement_complement` | `complement` is its own inverse, and an adjacent pair does not affect the final value | None |
| T8 | `worked_example`, `ordering_example`, `order_matters` | Reordering a valid rule can change the result | Concrete values |
| T9 | `repeated_scale_differs` | Repeated `scale` steps cannot be combined | Concrete values |
| T10 | `fillTo_limits_b`, `reserveC_protects_c` | Balance limits immediately after each operator | None |
| T11 | `apply_le_of_not_floor_or_complement`, `reserveC_can_be_undone`, `fillTo_can_be_undone` | Only `floor` and `complement` can increase `q`, and each can undo a limit | Valid parameter, `0 ≤ q`; concrete values |
| T12 | `apply_zero`, `run_zero`, `transform_zero` | A zero debit would change nothing | Valid parameters |
| O1 | `run_sensitivity_b`, `run_add_b` | If only B's opening balance changes, the final `q` changes by at most the same amount | `ValidRule` |
| O1 | `run_sensitivity_c`, `run_add_c` | If only C's opening balance changes, the final `q` changes by at most the same amount | `ValidRule` |

O1 measures the size of an effect. It does not show that a change in a recipient's balance is safe or harmless. The change can go in either direction, and the full amount can be reached.

The condition `0 ≤ q ≤ d` in T2 describes the value *before* a step. T3 does not assume it: it starts from `q₀ = d` and applies T2 once per step.

`Examples.lean` also shows that the `scale` bound, `d ≤ a` and the limit on the opening total are needed, by breaking each one and showing a bound fail.

## Build

Requires Lean 4.37.1, pinned in `lean-toolchain`. There are no other dependencies.

```
cd formal
lake build --wfail
```

## Engine model theorems

| ID | Theorem | Result | Conditions used |
|---|---|---|---|
| E1 | `scale_product_fits`, `scale_product_exact` | `q × p` fits in `u128`, and the checked product is exact | None |
| E1 | `scale_exact` | `scale` succeeds with exactly `floor(q × p / 10000)` | `p ≤ 10000` |
| E2 | `execute_exact`, `transform_exact` | Execution succeeds; the closing state, `q` and the whole trace equal the Spec | `ValidInput` |
| E3 | `execute_not_internal` | Errors 9001–9004 are never returned | None |
| E4 | `execute_error_iff`, `transform_error_iff` | Execution fails with `e` exactly when `Rejects` requires `e` | None |
| E4 | `new_error_iff` | Creating a rule fails with `e` exactly when stages 1 and 2 require `e` | None |
| | `execute_ok_iff` | Execution succeeds exactly when the input is valid | None |
| | `new_steps` | A created rule keeps its steps exactly as declared, in order | Creation succeeded |
| | `execute_trace_length` | A trace has one value more than the number of steps, and at most nine | Execution succeeded |

`ValidInput` combines the Spec's `ValidRule`, `ValidState` and `ValidDebit`. `Rejects` states which error the approved catalogue and its precedence require. It is worth reviewing, because E4 is only as good as that statement.

## Assumptions about inputs

Later theorems may assume only these conditions, defined at the end of `Spec.lean`:

| Condition | Source |
|---|---|
| A rule has 1–8 steps | V1-4, V1-11 |
| Parameters are within their bounds | DD-3 |
| Opening balances are non-negative | Token amounts |
| The opening total is at most `u64::MAX` | AV-1 |
| `0 < d ≤ a` | V1-8, DD-6 |

None of them mentions a pipeline value or a closing balance. Each theorem should use only the conditions it needs.

The Spec also gives results for invalid inputs, because Lean functions must be defined everywhere. Those results have no meaning in RST. They can be negative or out of range, which is why the theorems are not true by construction.

**The engine model enforces `ValidRule`, `ValidState` and `ValidDebit`**, and returns the appropriate error from [v1-errors.md](../docs/spec/v1-errors.md) for an invalid input instead of a result. E4 proves this.

## Trusted foundations

The proofs cannot establish the following, so they have to be trusted:

- `Spec.lean` states the intended formulas. This is why it is reviewed separately.
- `Rejects` and `StepFault` in `Refinement.lean` state the approved error rules.
- Lean's kernel, which checks every proof.
- Lean's standard axioms: `propext`, `Classical.choice` and `Quot.sound`.

Not allowed: `sorry`, custom axioms, `native_decide`, or anything else that adds the Lean compiler to what must be trusted.

## Scope

The proofs are about the Lean Spec and the Lean engine model, not about the Rust engine. The model was written by reading the Rust code, and that correspondence is tested but not proved.

The model works with three numbers. It does not represent, and the proofs do not resolve, these separate protocol and settlement requirements:

- SPL token account identity
- that A, B and C are distinct accounts of the same mint (DD-1)
- that A authorized the debit and its execution context (DD-4)

V2 and Solana settlement are also not covered.
