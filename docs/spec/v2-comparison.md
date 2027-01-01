# V2 comparison

**THIS DOCUMENT IS NOT A SPECIFICATION.** It compares V2 rules published on `rst.codes` with the recovered V2 material and with V1. The website rules are **not adopted**, and nothing here may be implemented.

- **Source:** every V2 rule in sections 2 to 4 comes from the website and is REPORTED (EV-24 in the [evidence register](../evidence-register.md#v2)).
- **Authorship:** UNKNOWN.
- **Relationship to the original approved design:** UNKNOWN.
- **V2 questions:** Q-V2-1 to Q-V2-9 keep the status given in [open-questions.md](open-questions.md#blocking-v2). A website answer does not resolve a question.

The V2 specification is [v2.md](v2.md). The V1 specification is [v1.md](v1.md). Both take precedence over this document.

Labels: DERIVED is defined in [../README.md](../README.md#status-labels), and REPORTED in the [evidence register](../evidence-register.md#classes). INFERENCE means a likely explanation that the evidence does not establish. UNKNOWN means that no evidence was found.

## 1. Sources

Read on 1 January 2027.

| Material | Location | SHA-256 |
|---|---|---|
| Written rules and worked example | `https://rst.codes/#architecture` | Part of the page code below |
| Lean file `Allocation.lean`, shown at `https://rst.codes/#proofs` | Text inside the page code, `https://rst.codes/assets/index-DAicQ-oF.js` | Page code: `644764b4c05ff8492c6ca3e3d8c5cf1193c99a8a20f178c45a3378fc4e21dde4`. Extracted file: `fe47f4aa31c5455c3ba47601b1466b745c5f8a06cc392e7325719d79b9f078ec` |
| Executable rules in JavaScript | `https://rst.codes/assets/rst-sdk-QkYjWNu9.js` | `ff0973fedcefb399a0822f1f4443039e655929ba9785cdfbaa86d2bac4518a5b` |
| Operator descriptions | `https://rst.codes/assets/allocationOperators-gSinlwIG.js` | `c3f1c5acba9f5e66927ea99c8bd7bbdd1f3242fb340a5b721d91e73b381e9c31` |
| Recovered V2 material | [v2-recovery.md](v2-recovery.md) | |
| V1 | [v1.md](v1.md) | |

The website's file names may change when it is rebuilt. The hashes identify the versions compared here. Its Lean and JavaScript files were read separately and give the same rules.

## 2. Website: execution rules

### Symbols

| Symbol | Meaning |
|---|---|
| `d` | The fixed amount that the payer pays out |
| `F` | The original free pool: `d` minus all minimums, including the final recipient's |
| `r` | The free pool left when a recipient's turn starts. It does not change during that turn |
| `q`, `q'` | The recipient's running extra credit, before and after a step |
| `o`, `m` | The recipient's opening balance and minimum |
| `c` | The final recipient's opening balance plus its minimum |
| `p` | The step's parameter |
| `x ⊖ y` | `x − y`, or 0 if `y` is larger, as in V1 |

### Process

1. Validate the whole rule.
2. Reserve every minimum, leaving `F`. Set `r = F`.
3. For each recipient except the last, in listed order:
   1. Set `q = r`.
   2. Run its steps in order.
   3. Credit it with `m + q`, and reduce `r` by `q`.
4. Credit the final recipient with its minimum plus `r`.

### Conditions for a valid rule

| Topic | Website rule |
|---|---|
| Recipients | 2 to 8, using one classic SPL token |
| Steps | 1 to 8 for each recipient except the last, so at most 56. The last has none |
| Debit | `0 < d ≤` the payer's balance |
| Balances | All balances together are at most `u64::MAX` |
| Minimums | Together at most `d`. Otherwise the whole rule is rejected |
| Final remainder | May be zero |

## 3. Website: the nine operators

`u64` means 0 to `u64::MAX`. Code is the number that identifies the operator in the site's transaction format.

| Code | Operator | Reported formula | Range of `p` | Values read |
|---|---|---|---|---|
| 1 | `scale` | `q' = floor(q × p / 10000)` | 0–10000 basis points | `q` |
| 2 | `fillTo` | `q' = min(q, p ⊖ (o + m))` | `u64` | `q`, `o`, `m` |
| 3 | `cap` | `q' = min(q, p)` | `u64` | `q` |
| 4 | `floor` | `q' = max(q, min(p, r))` | `u64` | `q`, `r` |
| 5 | `subtract` | `q' = q ⊖ p` | `u64` | `q` |
| 6 | `complement` | `q' = r − q` | Must be 0 | `q`, `r` |
| 7 | `reserveC` | `q' = min(q, r ⊖ (p ⊖ c))` | `u64` | `q`, `r`, `c` |
| 8 | `share` | `q' = min(r, floor(F × p / 10000))` | 0–10000 basis points | `F`, `r` |
| 9 | `ifBelow` | `q' = q` if `o < p`, otherwise `0` | `u64` | `q`, `o` |

### Execution behaviour

Each description is DERIVED from the reported formulas.

| Operator | Behaviour | Can a later step undo it? |
|---|---|---|
| `scale` | Takes a fraction of the **current** credit. Repeated use rounds down each time | Yes |
| `fillTo` | Limits the extra credit to the gap between `p` and the opening balance plus minimum. If there is no gap, the extra credit becomes 0. It never raises the credit, so the recipient may finish below `p` | Yes |
| `cap` | Limits the extra credit to `p`. The minimum is paid on top | Yes |
| `floor` | Raises the extra credit to `p`, or to the remaining pool if that is smaller | Yes |
| `subtract` | Lowers the credit by `p`, stopping at zero | Yes |
| `complement` | Swaps the credit with the rest of the **remaining** pool | Yes. Repeating it immediately restores the value |
| `reserveC` | Limits the credit to leave room for the final recipient to reach `p`. Later recipients can still use that room | Yes |
| `share` | Takes a fraction of the **original** free pool, limited by what remains. It **replaces** the current credit, so earlier steps in the same turn have no effect | Yes |
| `ifBelow` | Keeps the credit only if the opening balance is strictly below `p`. An equal balance fails | Yes. A later `floor`, `complement` or `share` can raise the credit from zero |

When `ifBelow` fails and nothing later raises the credit, the recipient still receives its minimum, and its extra credit stays in the pool.

With `p` in range, every operator keeps `0 ≤ q' ≤ r`. The website's Lean file states and proves this as `operator_bounded`.

## 4. V1 operators and how V2 differs

### V1, unchanged

These are the seven definitions in [v1.md](v1.md#3-operators). V1 has one pipeline, which starts from `q₀ = d`. `b` and `c` are the opening balances of B and C. In the last column, V2 means the **website's** rules.

| Operator | V1 definition | V1 range of `p` | Website's V2 formula | Difference |
|---|---|---|---|---|
| `scale` | `floor(q × p / 10000)` | 0–10000 | `floor(q × p / 10000)` | None |
| `fillTo` | `min(q, p ⊖ b)` | `u64` | `min(q, p ⊖ (o + m))` | V2 counts the minimum |
| `cap` | `min(q, p)` | `u64` | `min(q, p)` | None |
| `floor` | `max(q, min(p, d))` | `u64` | `max(q, min(p, r))` | V2 is limited by the remaining pool, not the debit |
| `subtract` | `q ⊖ p` | `u64` | `q ⊖ p` | None |
| `complement` | `d − q` | No parameter permitted | `r − q` | V2 uses the remaining pool, and requires a parameter of 0 |
| `reserveC` | `min(q, d ⊖ (p ⊖ c))` | `u64` | `min(q, r ⊖ (p ⊖ c))` | V2 uses the remaining pool, and its `c` includes the final recipient's minimum |
| `share` | Not in V1 | | `min(r, floor(F × p / 10000))` | New |
| `ifBelow` | Not in V1 | | `q` if `o < p`, otherwise `0` | New |

**The same name does not always mean the same formula.** Four of the seven shared names differ in general.

### Structure

| | V1 | Website's V2 |
|---|---|---|
| Recipients | Two: B and C | 2 to 8 |
| Pipelines | One, for B | One for each recipient except the last |
| Starting value | `q₀ = d` | `q = r` |
| Minimums | None | One for each recipient, reserved first |
| Conditions | None | `ifBelow` |
| Final recipient | C receives `d − q` | Its minimum plus the remaining pool |
| Steps | 1–8 | 1–8 for each recipient except the last, at most 56 |
| Rounding | Floor | Floor |

### When the two agree

DERIVED: with one recipient before the last and every minimum zero, `F = r = d`, `o = b`, `m = 0`, and `c` is C's opening balance. Each of the seven V2 formulas then becomes the V1 formula.

A check on 1 January 2027 agreed: applied this way, the website's formulas gave the same final result and the same intermediate values for all 308 successful [V1 vectors](../../tests/vectors/v1/README.md). The script is not in this repository, so this result is REPORTED.

**This does not show V1 compatibility.** The [compatibility baseline](v1.md#compatibility-baseline) also requires identical error results. The 26 error vectors were not compared. The website's parameter rule for `complement` and its error names already differ from V1's.

## 5. Website compared with the recovered material

"Consistent" means that the two do not conflict. It does not confirm either one. Labels are those in [v2-recovery.md](v2-recovery.md#1-recovered-design-information) and [v2.md](v2.md), and are unchanged.

| Recovered or recorded statement | Current label | Website | Result |
|---|---|---|---|
| R-1: one payer, one asset, 2–8 recipients | CONFIRMED | Same | Consistent |
| R-2: nine operators | CONFIRMED | Nine | Consistent |
| R-3, V2-3: up to eight ordered steps for each non-final recipient | OPEN | 1–8, in order | Consistent |
| R-4: conditions, minimums and automatic remainder exist | CONFIRMED that they exist | All three | Consistent |
| R-5: minimums are reserved first | PARTIAL | Same | Consistent |
| R-6, V2-8: the final recipient gets its minimum plus the remainder | PARTIAL | Same | Consistent |
| V2-4: at most 56 steps | OPEN | 56 | Consistent |
| The names "Share" and "Scale" | PARTIAL | Both are operators | Consistent |
| The example's total of 17 | PARTIAL | 20 in both configurations | **Contradiction**: see section 6 |

### What the website says about each open question

| Question | Website's answer | Still missing |
|---|---|---|
| Q-V2-1 | Nine names and formulas, in section 3 | Whether they are the original nine |
| Q-V2-2 | V1's seven names plus `share` and `ifBelow` | Whether changing four formulas under V1 names was intended |
| Q-V2-3 | A fixed amount, `d` | |
| Q-V2-4 | Minimums are added to the calculated amount. Zero remainder is allowed. Unaffordable minimums are rejected | |
| Q-V2-5 | `ifBelow` tests the recipient's opening balance when its step runs. The minimum is still paid. The final recipient has no condition | |
| Q-V2-6 | V1 and V2 use separate programs. The site mentions a compatibility proof | The proof was not found on the site. Error results and V1 encoding |
| Q-V2-7 | Sequential, in listed order, rounding down. Earlier recipients affect later ones only through `r` | |
| Q-V2-8 | One mint, classic SPL Token only | |
| Q-V2-9 | 1–8 for each recipient except the last, and 56 in total | |

All nine questions stay OPEN. The website's authority is unknown, so even a complete answer is only a candidate.

## 6. The three-recipient example

### As recovered

The recovered text is in [v2-recovery.md](v2-recovery.md#2-recovered-numerical-example). It reserves 2, 1 and 2, leaving 15. It then gives B = 9, C = 5 and D = 3.

```
9 + 5 + 3 = 17
5 reserved + 15 remaining = 20
20 − 17 = 3 units unaccounted for
```

### The website's two configurations

The website's example has the same minimums and the same 15 free units. The payer, A, has 60 and pays 20. B, C and D open with 10, 20 and 10. B uses `share(5000)`. **A switch on the page sets C's operator to Share or Scale.** The page opens with Share selected.

| | C uses Share | C uses Scale |
|---|---|---|
| B's extra credit | `floor(15 × 5000 / 10000) = 7` | `7` |
| B receives | 2 + 7 = **9** | 2 + 7 = **9** |
| Remaining pool | 15 − 7 = 8 | 8 |
| C's extra credit | `min(8, floor(15 × 5000 / 10000)) = 7` | `floor(8 × 5000 / 10000) = 4` |
| C receives | 1 + 7 = **8** | 1 + 4 = **5** |
| Remaining pool | 8 − 7 = 1 | 8 − 4 = 4 |
| D receives | 2 + 1 = **3** | 2 + 4 = **6** |
| Total | **20** | **20** |
| Closing balances A, B, C, D | 40, 19, 28, 13 | 40, 19, 25, 16 |

### The discrepancy

| | B | C | D | Total |
|---|---|---|---|---|
| Recovered | 9 | 5 | 3 | 17 |
| Website, Share | 9 | 8 | **3** | 20 |
| Website, Scale | **9** | **5** | 6 | 20 |

INFERENCE: the recovered example may combine C from the Scale configuration with D from the Share configuration. Every recovered number appears in one of the two, but no single configuration gives all three.

This has not been established. The recovered text describes Scale for C, and it is not known whether its author used this page or an earlier version of it. The original message is needed.

Until then, the recovered example keeps its PARTIAL label and its recorded value. Under the existing rule, **neither 17 nor 20 may be used in an official V2 test vector**. That includes both website results above.

## 7. Other evidence, and its limits

These results come from a local review on 1 January 2027. The scripts are not in this repository, so the results cannot be reproduced from it and are REPORTED.

| Observation | What it does not show |
|---|---|
| The website's Lean file compiles with Lean 4.37.1. Its 18 theorems contain no `sorry` and use only Lean's three standard axioms | That the model is the intended design, or that any program matches it |
| The [Treasury program](../evidence-register.md#rst-treasury)'s Mainnet bytes, run in a local simulator, matched the website's formulas on 1,500 random payouts using all nine operators | That it matches for every input. Debits were at most 1 USDC |
| One settlement by the program called "RST V2" agrees with `share` (RC-16, RC-17) | That it implements the other eight operators |

None of this shows a link to the V1 engine in this repository.

DERIVED: the Treasury program was deployed on 30 December 2026 and its code has not been replaced since. Rules matching the website's were therefore in use by that date. That is the earliest date found for all nine, not the date they were designed.

## 8. Unresolved

### Provenance

| ID | Question | Status |
|---|---|---|
| PV-1 | Who wrote the website's rules and Lean file? | UNKNOWN. No author, licence or repository link was found |
| PV-2 | When were they written? | UNKNOWN. The site's files are all dated 1 January 2027, 00:43 UTC, which appears to be a build or upload time |
| PV-3 | Are they the original approved V2 design, a later version, or a separate design? | UNKNOWN |
| PV-4 | Did the project owner approve them? | UNKNOWN |
| PV-5 | What source code were the deployed programs built from? | UNKNOWN |
| PV-6 | Where did the recovered example come from, and why does it total 17? | UNKNOWN. See the inference in section 6 |

### Assumptions that must not be made

- That the website is authoritative because it is the project's site.
- That agreement with the recovered material proves a common origin. One could have been derived from the other.
- That a deployed program settles what the specification should be.
- That V1's approved decisions, DD-1 to DD-8, apply to V2.
- That an operator with a V1 name behaves as it does in V1.

### Technical points to decide if the rules are ever proposed for adoption

- Whether V1 names may carry different formulas in V2.
- Whether `reserveC` should keep its name when the final recipient is not C.
- How V2 reproduces V1's error results, as the compatibility baseline requires.
- V2's error identifiers and validation order.
- Whether recipients must be distinct accounts, distinct owners, or both.

## 9. What would change this

The website's rules can be considered for adoption only if the project owner identifies them as authoritative, or explicitly decides to adopt them as a new specification. Either needs a separate, approved change to [v2.md](v2.md).
