# Comparing the Lean engine model with the Rust engine

This tool gives the same inputs to both engines and compares every result. It is **testing, not proof**: it can find differences, but agreement on the inputs tried does not prove agreement on all inputs.

## Parts

| Part | Role |
|---|---|
| `compare.py` | Generates inputs, runs both engines, compares results. Contains no RST formulas |
| `rust-runner/` | Runs inputs through the Rust engine |
| `../CompareRunner.lean` | Runs inputs through the Lean engine model |

Each engine reads the same input file and writes its own results file. Neither sees the other's results.

`rst-core` is not modified. The Rust runner uses it in two ways:

1. **The crate itself**, through its public API, for every `R` case.
2. **The same source files**, compiled inside the runner with one added constructor and access to private functions; no line of them is changed. This is needed for `C`, `A`, `T` and `K` cases, which the public API cannot express. Every `R` case also runs through this build, and any difference from the crate is a mismatch.

## Case kinds

| Kind | Exercises |
|---|---|
| `R` | `Rule::new(steps)?.execute(state, d)` |
| `C` | `execute` on a corrupted rule: any eight slots and any length |
| `A` | One operator, without parameter validation |
| `T` | The closing-balance calculation, without validation |
| `K` | The conservation check alone, on any two states |

`A`, `T` and `K` cases reach the internal-fault errors 9001–9004, which valid use cannot.

## What is compared

- Success: closing balances, final `q`, and every trace value.
- Failure: identifier, numeric code and zero-based step index.
- A panic in Rust is recorded as a result, so it counts as a mismatch.

For the shared vectors, both engines are also compared with the recorded expected results. For generated cases with deliberate faults, `compare.py` also checks that the reported validation stage, and the step index where one applies, is the one the approved precedence requires. It knows this from the faults it inserted, not from either engine.

Every mismatch is written to `mismatches.txt` with its input and both results, and the run fails. Nothing is skipped: each engine must return exactly one result per input.

## Generator

Random numbers come from SplitMix64, written out in `compare.py`, so a seed gives the same cases on every Python version. The SHA-256 of the input file is reported.

Values are drawn from a mixture of small numbers, powers of two, uniform 64-bit values, and the boundaries 0, 1, 9999–10001, `2^32`, `2^63`, `2^64 − 1` and `floor((2^64 − 1) / 10000)`, each with its neighbours.

| Group | Share | Cases |
|---|---|---|
| `valid-small` | 16% | Small balances, with parameters near where each limit takes effect |
| `valid-wide` | 18% | Balances and parameters across the `u64` range |
| `scale-rounding` | 10% | `d × p` at, just below or just above a multiple of 10000 |
| `sum-boundary` | 8% | `a + b + c` within 2 of `2^64 − 1` |
| `debit-boundary` | 8% | `d` of 0, 1, `a − 1`, `a` or `a + 1` |
| `step-count` | 5% | 0, 1, 8, 9 or 10–20 steps |
| `bad-parameter` | 8% | One or more invalid steps |
| `several-faults` | 10% | Faults in at least two validation stages at once |
| `corrupted-rule` | 7% | `C` cases |
| `operator-only` | 5% | `A` cases, including `scale` products near `2^128` and quotients near `2^64` |
| `transition-only` | 3% | `T` cases |
| `conservation-only` | 2% | `K` cases: equal sums, and sums that differ slightly |

Two fixed sets run before the generated cases, whatever the seed:

- the 334 shared vectors in `tests/vectors/v1`
- a grid of `A` cases with every combination of seven boundary values for each operator

## Run

Requires Lean 4.37.1, Cargo and Python 3.

```
cd formal
python3 comparison/compare.py --seed 1 --count 200000
```

Files are written to `comparison/out/`. The exit status is 0 only if there are no mismatches and every error, operator and group has been covered.
