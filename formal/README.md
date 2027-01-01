# RST V1 formal model

Lean 4 formalisation of the V1 mathematics in [docs/spec/v1.md](../docs/spec/v1.md).

**Status: in progress.** Only the arithmetic theorems (T1) are proved. The allocation invariant, conservation, non-negativity and pipeline theorems are not proved yet, so RST V1 must not be described as formally verified.

| Module | Contents | Status |
|---|---|---|
| `RstV1/Spec.lean` | Definitions: arithmetic, state, operators, pipeline, transition, valid inputs | Written, awaiting project owner review |
| `RstV1/Arithmetic.lean` | T1: properties of `⊖` and floor division | Proved |
| `RstV1/Operators.lean` | T2, T10–T12: each operator | Planned |
| `RstV1/Pipeline.lean` | T3, T7: sequences of steps | Planned |
| `RstV1/Transition.lean` | T4–T6: conservation and balance bounds | Planned |
| `RstV1/Examples.lean` | T8, T9: concrete examples | Planned |
| `RstV1/Engine.lean`, `RstV1/Refinement.lean` | E1–E4: executable model and its agreement with the Spec | Planned |
| `Oracle.lean` | Shared reference vectors | Planned |
| `Audit.lean` | Axioms used by every theorem | Planned |

T6 must prove, for every valid input, that **each** closing balance is at least 0 and at most `u64::MAX`.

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

The Spec also gives results for invalid inputs, because Lean functions must be defined everywhere. Those results have no meaning in RST. They can be negative or out of range, which is why the later theorems are not true by construction.

## Trusted foundations

The proofs cannot establish the following, so they have to be trusted:

- `Spec.lean` states the intended formulas. This is why it is reviewed separately.
- Lean's kernel, which checks every proof.
- Lean's standard axioms: `propext`, `Classical.choice` and `Quot.sound`.

Not allowed: `sorry`, custom axioms, `native_decide`, or anything else that adds the Lean compiler to what must be trusted.

## Scope

The proofs are about this model, not about the Rust engine. V2, Solana settlement and authorization are not covered.
