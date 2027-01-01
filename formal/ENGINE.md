# RST V1 engine model

What `RstV1/Engine.lean` models, and how. This was written before the model.

The model is a hand-written Lean description of the Rust engine in `crates/rst-core/src/v1`. Lean does not read the Rust code. The proofs are about the model, and **the Rust engine is not formally verified**. The two have been compared by running both: see [comparison/REPORT.md](comparison/REPORT.md).

The model does not import `Spec.lean`. Only the proofs in `Refinement.lean` connect them.

## Values

| Rust | Lean model |
|---|---|
| `u64` | `UInt64`, Lean's 64-bit type, which wraps around on overflow as the hardware does |
| `u128` | `BitVec 128`, which also wraps around |
| `usize` step index and rule length | `Nat` |
| `Option`, `Result` | `Option`, `Except` |
| `checked_add`, `checked_sub`, `checked_mul`, `checked_div` | Functions that return `none` when the exact result does not fit or is undefined |
| `saturating_sub`, `min`, `max` | Functions defined by comparison |

Because the underlying types wrap around, a missing or wrong check would give a wrong number in the model, and the proofs would fail.

## Structure

| Rust | Lean model |
|---|---|
| `Operator`, `Step { operator, parameter: Option<u64> }` | Same. A parameter can be missing or unwanted, so those errors can be expressed |
| `Rule { steps: [Step; 8], len }` | Same: eight slots and a length. A corrupted rule can be expressed |
| `Rule::new`, `Rule::steps` | `Rule.new`, `Rule.steps`, including the empty result when `len` exceeds 8 |
| `validate`, `Checked::from_step` | `validate`, `Checked.fromStep` |
| `Checked::apply`, `scale` | `Checked.apply`, `scale`, including the check that the new value is at most `d` |
| `State::validate_debit`, `transition`, `check_conserved`, `total` | Same names and order of checks |
| `Rule::execute` | `Rule.execute`: validate the rule again, check balances and debit, run the steps, then calculate the closing state |
| `Error` | `Error`, with the identifiers and codes in `docs/spec/v1-errors.json` |

## Differences from the Rust code

- **Validated steps and the trace are lists.** Rust stores them in arrays of 8 and 9 entries. Rust ignores trace values beyond the ninth, and the model has no such limit. `execute_trace_length` proves that a trace never has more than nine values, so the limit is never reached.
- **Loops are recursive functions** with the same order and the same early exit on error.
- **Failure atomicity is represented by the result type.** An `Except` result is either an error or an outcome, never both, and Lean values cannot be modified. This matches the Rust function's signature. It says nothing about memory in the compiled program.

## Assumptions

- The Rust operations listed above behave as their documentation says.
- The Lean description matches the Rust code. This has been checked by reading both and by testing, not by proof.

## What is proved

All four are proved in `RstV1/Refinement.lean`.

| ID | Statement |
|---|---|
| E1 | For any `q` and `p`, `q × p` fits in `u128`. For `p ≤ 10000`, `scale` succeeds with the exact rounded-down result |
| E2 | For valid input, execution succeeds, and the closing state, `q` and the whole trace equal the Spec |
| E3 | Errors 9001–9004 never occur, for any input |
| E4 | Execution fails with error `e` exactly when the catalogue and its precedence require `e` |

Valid input means that the steps correspond to Spec steps satisfying `ValidRule`, and that the state and debit satisfy `ValidState` and `ValidDebit`.

E4 uses a separate description of the required errors, `Rejects`, written from `docs/spec/v1-errors.md` and the Spec's validity conditions, not from the validation code. It covers every possible input, including corrupted rules.
