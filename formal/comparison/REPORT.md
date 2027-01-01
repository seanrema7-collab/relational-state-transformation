# Comparison report: Lean engine model and Rust engine

**Result: no mismatches.** The method is described in [README.md](README.md).

## What this shows, and what it does not

| Claim | Basis |
|---|---|
| The Lean engine model matches the Spec and the approved error rules, for every input | **Formal proof** (E1–E4) |
| The Rust engine gives the same results as the Lean engine model | **Testing**, on the inputs below only |

The Rust engine is **not formally verified**. Agreement on these inputs is strong evidence, but a difference on an untested input remains possible.

The Lean runner is compiled code, so these results also rely on Lean's compiler. The proofs do not.

## Versions

| | |
|---|---|
| Rust engine | `crates/rst-core` as accepted in Phase 1, unchanged |
| Lean | 4.37.1 |
| Rust compiler | 1.100.1, release build with overflow checks |
| Python | 3.13 |

## Runs

Every run also includes the 334 shared vectors and the 6,223-case boundary grid. Both had no mismatches.

| Seed | Generated cases | Mismatches | SHA-256 of the input file |
|---|---|---|---|
| 1 | 200,000 | 0 | `77a111d787b8eb8f9f30d03cb03158eef078631c35b128173186d4f84e42fb95` |
| 2 | 1,000,000 | 0 | `3ddd4a49ec855e1a7754409629a8f5a13de7f9e56e39cbdc02b903d1a172db5e` |
| 3 | 1,000,000 | 0 | `f910ee66d050073381fc8159ca2a951bbb968471f5debe0b4d0ecb76d15a681c` |
| 4 | 1,000,000 | 0 | `b1b1b53e524cd2c3f3599a88dc4173ee201783dd2e5cde962e2192aab4d3d827` |
| 5 | 1,000,000 | 0 | `d464b21e616306e93e86e12414c62b53ace06cdf2c21171219617754b3f41bb2` |

Total: 4,200,000 generated cases, of which 4,149,256 are distinct. Seed 1 has 199,404 distinct cases. Repeats come mostly from small inputs.

The check that the correct validation stage was reported, which uses the faults that the generator inserted, also had no mismatches.

To reproduce a run, from `formal/`:

```
python3 comparison/compare.py --seed 1 --count 200000
python3 comparison/compare.py --seed 2 --count 1000000
```

## Can the harness find a difference?

Twenty deliberate faults were put into copies of the Rust engine, one at a time, and each was compared with the Lean model at seed 1. **All 20 were detected.**

| Fault in the Rust copy | Mismatches |
|---|---|
| `fillTo` reads C instead of B | 27,485 |
| `floor` ignores the limit `d` | 20,825 |
| `reserveC` subtracts from `q` instead of `d` | 21,250 |
| `subtract` wrong only when `q` and `p` are both `u64::MAX` | 7 |
| `scale` product one too large | 174 |
| `scale` quotient truncated instead of reported as overflow | 1,910 |
| `scale` accepts 10001 | 4,033 |
| Allocation check skipped at step index 8 | 224 |
| `cap` panics when `p` is 9999 | 159 |
| Balance-sum check removed | 18,050 |
| Excess debit checked before zero debit, with the wrong error | 8,130 |
| Conservation check accepts different sums | 1,940 |
| Conservation check accepts an overflowing closing sum | 129 |
| Conservation check never fails | 2,399 |
| Corrupted length limited to 8 instead of rejected | 4,284 |
| Nine steps accepted | 3,039 |
| Balances checked before the rule on execution | 1,549 |
| `reserveC` given B's balance | 25,480 |
| Error code 4001 changed to 4002 | 4,077 |
| Step indexes start at 1 | 46,338 |

An earlier version of the harness missed three of these: the `subtract` fault and two of the conservation faults. The boundary grid and the `K` cases were added to close those gaps. No expected result was changed.

## Full output for seed 1

```
shared vectors: 334, mismatches: 0
boundary grid: 6,223, mismatches: 0
generated cases: 200,000, seed 1
input SHA-256: 77a111d787b8eb8f9f30d03cb03158eef078631c35b128173186d4f84e42fb95
engine mismatches: 0
precedence mismatches: 0

Groups
  bad-parameter                        16,001    8.0%
  conservation-only                     3,943    2.0%
  corrupted-rule                       13,992    7.0%
  debit-boundary                       16,042    8.0%
  operator-only                         9,921    5.0%
  scale-rounding                       19,906   10.0%
  several-faults                       19,977   10.0%
  step-count                           10,056    5.0%
  sum-boundary                         16,002    8.0%
  transition-only                       6,119    3.1%
  valid-small                          32,070   16.0%
  valid-wide                           35,971   18.0%

Case kinds
  A                                     9,921    5.0%
  C                                    13,992    7.0%
  K                                     3,943    2.0%
  R                                   166,025   83.0%
  T                                     6,119    3.1%

Results
  error                                74,259   37.1%
  success                             125,741   62.9%

Errors returned
  RST_V1_ALLOCATION_OUT_OF_RANGE        3,452
  RST_V1_ARITHMETIC_OVERFLOW            1,855
  RST_V1_ARITHMETIC_UNDERFLOW             944
  RST_V1_BALANCE_SUM_OVERFLOW           9,130
  RST_V1_CONSERVATION_VIOLATED          2,399
  RST_V1_DEBIT_EXCEEDS_BALANCE          4,395
  RST_V1_DEBIT_ZERO                     4,075
  RST_V1_PARAMETER_MISSING              8,380
  RST_V1_PARAMETER_NOT_PERMITTED        8,258
  RST_V1_PARAMETER_OUT_OF_RANGE         8,053
  RST_V1_STEP_COUNT_OUT_OF_RANGE       23,318

Steps executed in successful R cases
  cap                                  68,014
  complement                           67,631
  fillTo                               67,832
  floor                                67,983
  reserveC                             67,909
  scale                                87,576
  subtract                             67,990

Rule lengths in successful R cases
  1 steps                              15,074
  2 steps                              13,188
  3 steps                              13,368
  4 steps                              13,217
  5 steps                              13,172
  6 steps                              13,278
  7 steps                              13,167
  8 steps                              15,352

Simultaneous faults
  stages 1 + 2                            797
  stages 1 + 2 + 3                        801
  stages 1 + 2 + 3 + 4                  1,253
  stages 1 + 2 + 3 + 5                  1,168
  stages 1 + 2 + 4                      1,188
  stages 1 + 2 + 5                      1,217
  stages 1 + 3                            834
  stages 1 + 3 + 4                      1,108
  stages 1 + 3 + 5                      1,112
  stages 1 + 4                          1,242
  stages 1 + 5                          1,232
  stages 2 + 3                            773
  stages 2 + 3 + 4                      1,247
  stages 2 + 3 + 5                      1,201
  stages 2 + 4                          1,184
  stages 2 + 5                          1,226
  stages 3 + 4                          1,196
  stages 3 + 5                          1,198

Other coverage
  A: scale products within 2^67 of 2^128    1,029
  A: scale quotients within 1 of 2^64       45
  precedence or validity checked      166,025
  scale products above u64             15,663
  scale steps that are exact           22,744
  scale steps that round               64,832

not covered: nothing
TOTAL MISMATCHES: 0
```
