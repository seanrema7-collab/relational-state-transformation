# V2 specification recovery

**PARTIAL HISTORICAL V2 SPECIFICATION.** The project owner recovered this material from earlier RST conversations. It is not complete enough to implement, and it defines no V2 operator.

Labels in this document:

| Label | Meaning |
|---|---|
| **CONFIRMED** | Explicitly recovered historical information |
| **PARTIAL** | Recovered, but without a complete formal definition. Must not be implemented or treated as a rule |
| **OPEN** | Not recovered, or not established by the recovered wording |
| **DERIVED** | Follows by arithmetic from recovered numbers. The reasoning is given |

Confirmed V2 statements from before this recovery are in [v2.md](v2.md). `Q-` references point to [open-questions.md](open-questions.md).

## 1. Recovered design information

The wording of each statement is as recovered. The labels were set by the project owner's review of the evidence, except R-6, which is explained below.

| ID | Recovered statement | Label | Related in v2.md |
|---|---|---|---|
| R-1 | V2 supports one payer distributing a single asset to between 2 and 8 recipients. | CONFIRMED | V2-1 |
| R-2 | V2 has nine operators. | CONFIRMED | V2-2 |
| R-3 | Each non-final recipient can have an ordered sequence of up to eight steps. | OPEN | V2-3, V2-4 |
| R-4 | V2 includes conditional payouts, guaranteed minimums and automatic remainder allocation. | CONFIRMED that these features exist. How they work is OPEN | V2-5, V2-6, V2-7 |
| R-5 | Minimums are reserved before the remaining amount is distributed. | PARTIAL | None |
| R-6 | The final recipient receives its guaranteed minimum plus the remaining undistributed amount after preceding recipient calculations. | PARTIAL | V2-8 |

Why some statements are not CONFIRMED:

- **R-3, number of steps:** the recovered notes establish up to eight recipients and nine operators. They do not independently establish eight steps for each non-final recipient. OPEN until the original wording is found.
- **R-3, ordered steps:** V1's ordered-pipeline semantics must not be transferred to V2. The original V2 execution model is OPEN.
- **R-5:** the example in section 2 is consistent with reserving minimums first, but one example does not establish a general algorithm. PARTIAL until original material confirms it.
- **R-6:** it is not among the statements the owner listed as supported by the recovered notes, and the only recovered example contradicts it.

### Conflict with v2.md

[v2.md](v2.md) marks three related statements CONFIRMED: V2-3 (up to eight steps for each recipient except the final one), V2-4 (at most 56 steps) and V2-8 (the final recipient's allocation). They come from the owner's V2 clarification during Phase 0, not from recovered historical wording. Whether to relabel them is for the owner to decide. **Until then, the more cautious label in this document applies, and V2-4 is treated as OPEN together with V2-3.**

## 2. Recovered numerical example

PARTIAL. Recorded exactly as recovered:

> A three-recipient example uses recipients B, C and D.
>
> Guaranteed minimums:
>
> - B = 2
> - C = 1
> - D = 2
>
> Total minimum allocation = 5.
>
> Remaining amount after minimum reservations = 15.
>
> The described execution:
>
> - Share allocates half of the original remaining 15 to B: 7.
> - B receives 2 + 7 = 9.
> - The remaining amount becomes 8.
> - Scale allocates half of the remaining 8 to C: 4.
> - C receives 1 + 4 = 5.
> - D receives the remaining 3, including its guaranteed minimum.
>
> Final distribution:
>
> - B = 9
> - C = 5
> - D = 3
> - Total = 17.

### The example is inconsistent

**Neither 17 nor 20 may be used in an official V2 test vector, and the example is not evidence for D's allocation, until the original explanation is recovered.**

DERIVED, from the example's own numbers:

| Quantity | Calculation | Result |
|---|---|---|
| Amount available at the start | 5 reserved + 15 remaining | 20 |
| Remaining after C | 8 − 4 | 4 |
| D, if R-6 is applied | 2 + 4 | 6 |
| Total, if D receives 6 | 9 + 5 + 6 | 20 |
| Total as recorded | 9 + 5 + 3 | 17 |

As recorded, D receives 3 less than R-6 gives, and 3 units are unaccounted for. That conflicts with conservation (V2-10), unless they went somewhere the recovered text does not mention.

The values for B and C are consistent with the rest of the example. The cause of the difference is OPEN. The recovered value has not been corrected.

### What the example does and does not show

Each row is PARTIAL: it describes this one example, not a general rule.

| Observation | What it does not establish |
|---|---|
| The names "Share" and "Scale" appear. | That these are the exact names of two of the nine operators, or what they do in general |
| Scale has the same name as a V1 operator. | That it behaves like V1 `scale` |
| Share is described as using the *original* remaining amount, 15. | That Share always does. It runs first, when the original and current amounts are the same |
| Scale uses 8, the amount left after B's allocation. | That Scale always uses the updated amount, or that other operators do |
| Half of 15 is given as 7. | That V2 always rounds down |
| B and C receive their minimum plus the calculated amount. | That minimums are always added this way, for example when a condition fails |
| B is calculated before C. | That recipients are always processed in listed order |

## 3. Remaining unknowns

All rows are OPEN.

### Operators

| ID | Unknown | Question |
|---|---|---|
| U-1 | The names of all nine operators. "Share" and "Scale" are PARTIAL | Q-V2-1 |
| U-2 | Their exact formulas | Q-V2-1 |
| U-3 | Their parameters, units and allowed ranges | Q-V2-1 |
| U-4 | Which balances or amounts each one reads | Q-V2-1 |
| U-5 | Whether calculations use the original remaining amount, an updated amount, or either, depending on the operator | Q-V2-1, Q-V2-7 |
| U-6 | How the nine relate to V1's seven, and whether shared names mean identical behaviour | Q-V2-2 |

### Amounts and minimums

| ID | Unknown | Question |
|---|---|---|
| U-7 | What determines the total distributed | Q-V2-3 |
| U-8 | Exact minimum-reservation rules, including whether minimums are always reserved first and whether the minimum is always added to the calculated amount | Q-V2-4 |
| U-9 | Validation rules for minimums, and what happens when they cannot all be met | Q-V2-4 |
| U-10 | The final recipient's exact allocation rule and its edge cases, including a remainder of zero | Q-V2-4 |
| U-11 | Why the recovered example gives D 3 and a total of 17 | Q-V2-4 |

### Conditions

| ID | Unknown | Question |
|---|---|---|
| U-12 | What a condition can test, and when it is evaluated | Q-V2-5 |
| U-13 | What happens to the minimum and the unpaid amount when a condition fails | Q-V2-5 |
| U-14 | Whether the final recipient can be conditional | Q-V2-5 |

### Execution

| ID | Unknown | Question |
|---|---|---|
| U-15 | The order in which recipients are processed | Q-V2-7 |
| U-16 | The starting value of each recipient's steps, and how one step passes its result to the next | Q-V2-7 |
| U-17 | Whether a non-final recipient can have no steps | Q-V2-7 |
| U-18 | Rounding rules | Q-V2-7 |
| U-19 | Validation order and error codes | Q-N-4 |
| U-23 | The maximum number of steps for each recipient and for a whole rule | Not yet listed |
| U-24 | The execution model: whether a recipient's steps are ordered, and whether they run in sequence | Q-V2-7 |

### Scope

| ID | Unknown | Question |
|---|---|---|
| U-20 | What V1 compatibility means, beyond the [vector baseline](v1.md#compatibility-baseline) | Q-V2-6 |
| U-21 | Whether "a single asset" (R-1) means exactly one SPL token mint | Q-V2-8 |
| U-22 | Whether the payer and recipients must be distinct accounts. DD-1 settles this for V1 only | Not yet listed |

V2 authorization and settlement are also OPEN, and are listed under [Blocking: settlement](open-questions.md#blocking-settlement).

## 4. Rule for using this document

CONFIRMED by the project owner: PARTIAL information must not be silently promoted into a confirmed mathematical specification, and OPEN questions must not be resolved by assumption. Work on Q-V2-1 continues only once the original nine definitions are recovered, or the owner explicitly decides to design them as new specifications.

The next step is to recover the original conversation about Share, Scale and D's allocation. The aim is the original semantics, not a plausible reconstruction.
