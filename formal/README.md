# RST V1 formal model

Lean 4 formalisation of the V1 mathematics in [docs/spec/v1.md](../docs/spec/v1.md).

**Status: in progress.** The mathematical theorems T1–T12 are proved. The engine model, its error handling and the comparison with the Rust engine are not started.

| Module | Contents | Status |
|---|---|---|
| `RstV1/Spec.lean` | Definitions: arithmetic, state, operators, pipeline, transition, valid inputs | Approved by the project owner |
| `RstV1/Arithmetic.lean` | T1: properties of `⊖` and floor division | Proved |
| `RstV1/Operators.lean` | T2, T10–T12: each operator | Proved |
| `RstV1/Pipeline.lean` | T3, T7, T12: sequences of steps | Proved |
| `RstV1/Transition.lean` | T4–T6, T12: conservation and balance bounds | Proved |
| `RstV1/Examples.lean` | T8, T9, T11: concrete examples | Proved |
| `RstV1/Engine.lean`, `RstV1/Refinement.lean` | E1–E4: executable model and its agreement with the Spec | Planned |
| `Oracle.lean` | Shared reference vectors | Planned |
| `Audit.lean` | Axioms used by every theorem | Planned |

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

The condition `0 ≤ q ≤ d` in T2 describes the value *before* a step. T3 does not assume it: it starts from `q₀ = d` and applies T2 once per step.

`Examples.lean` also shows that the `scale` bound, `d ≤ a` and the limit on the opening total are needed, by breaking each one and showing a bound fail.

## Build

Requires Lean 4.37.1, pinned in `lean-toolchain`. There are no other dependencies.

```
cd formal
lake build --wfail
```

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

**The engine model must enforce `ValidRule`, `ValidState` and `ValidDebit`**, and return the appropriate error from [v1-errors.md](../docs/spec/v1-errors.md) for an invalid input instead of a result.

## Trusted foundations

The proofs cannot establish the following, so they have to be trusted:

- `Spec.lean` states the intended formulas. This is why it is reviewed separately.
- Lean's kernel, which checks every proof.
- Lean's standard axioms: `propext`, `Classical.choice` and `Quot.sound`.

Not allowed: `sorry`, custom axioms, `native_decide`, or anything else that adds the Lean compiler to what must be trusted.

## Scope

The proofs are about this model, not about the Rust engine.

The model works with three numbers. It does not represent, and the proofs do not resolve, these separate protocol and settlement requirements:

- SPL token account identity
- that A, B and C are distinct accounts of the same mint (DD-1)
- that A authorized the debit and its execution context (DD-4)

V2 and Solana settlement are also not covered.
