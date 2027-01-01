# Mathematical foundations

An introduction to the mathematics of RST. The authority is the [V1 specification](spec/v1.md); this guide changes nothing in it. IDs such as EV-01 refer to the [evidence register](evidence-register.md).

## States and transformations

A **state** is a list of balances. A **transformation** `T` takes an opening state and some instructions `θ`, and gives a closing state:

```
S₁ = T(S₀, θ)
```

In V1, the state has three balances and `θ` has two parts:

| Symbol | Meaning |
|---|---|
| `S₀ = (a, b, c)` | Opening balances of A, who pays, and B and C, who receive |
| `θ = (d, rule)` | The debit `d`, and an ordered rule of 1–8 steps |
| `q` | The amount the rule allocates to B |
| `S₁` | Closing balances |

```
S₁ = (a − d, b + q, c + d − q)
```

`T` has a result only for valid input. For invalid input the engine returns a defined [error](spec/v1-errors.md) and changes nothing.

All amounts are whole numbers of **base units**, the smallest unit of a token. There are no fractions and no floating-point numbers.

## Conservation

Write `Δbᵢ` for the change in balance `i`. Conservation means that the changes add up to zero:

```
Σ Δbᵢ = 0
```

In V1:

```
Δa + Δb + Δc = (−d) + (q) + (d − q) = 0
```

This holds whatever `q` is, because C receives exactly what B does not. It is proved for the Lean model (EV-01), and the Rust engine also recalculates both totals on every execution.

Conservation alone is not enough. If `q` were larger than `d`, the total would still balance, but C could be left with less than it started with. So V1 also requires:

```
0 < d ≤ a        0 ≤ q ≤ d
```

For valid input, every value of `q`, including each intermediate one, stays in this range (EV-02).

The equation applies to **one asset at a time**. Adding amounts of two different tokens has no meaning. This matters for the [DEX](components/dex.md#one-asset-is-not-enough-for-a-swap).

## The pipeline

The rule calculates `q` step by step. It starts with the full debit, and each step takes the value from the step before:

```
q₀ = d  →  q₁  →  q₂  →  …  →  q
```

Steps may also read the **opening** balances of B and C. They never see partly updated balances.

## The seven V1 operators

`q` is the current value, `q'` the next, and `p` the step's parameter. `x ⊖ y` is subtraction that stops at zero.

| Operator | Definition | In plain words |
|---|---|---|
| `scale` | `q' = floor(q × p / 10000)` | Keep a percentage, in hundredths of a percent, rounded down |
| `fillTo` | `q' = min(q, p ⊖ b)` | Give B no more than it needs to reach `p` |
| `cap` | `q' = min(q, p)` | Give B at most `p` |
| `floor` | `q' = max(q, min(p, d))` | Give B at least `p`, as far as the debit allows |
| `subtract` | `q' = q ⊖ p` | Take `p` off B's amount |
| `complement` | `q' = d − q` | Swap B's amount and C's amount |
| `reserveC` | `q' = min(q, d ⊖ (p ⊖ c))` | Leave enough for C to reach `p`, as far as the debit allows |

Descriptions apply immediately after the step. A later step can undo its effect. `scale` accepts `p` from 0 to 10000, `complement` takes no parameter, and the others accept any `u64`.

These are the **V1** operators. V2 has nine operators whose definitions have not been recovered, and nothing here should be read as describing them.

## Worked examples

All use `S₀ = (60, 30, 10)` and `d = 15`.

**Order matters.** The same two steps in a different order give a different result:

| Rule | Values | `S₁` |
|---|---|---|
| `scale(8000)`, `cap(10)` | 15 → 12 → 10 | `(45, 40, 15)` |
| `cap(10)`, `scale(8000)` | 15 → 10 → 8 | `(45, 38, 17)` |

**Topping up an account.** `fillTo(35)` gives B the 5 it needs to reach 35, and C receives the other 10.

**A limit can be undone.** After `fillTo(35)`, `floor(12)` raises B's amount to 12, so B finishes at 42, not 35.

**Rounding loses nothing.** `scale(5000)` takes half of 15, which rounds down to 7. C receives 8, so the spare unit is not lost.

## Sensitivity to balances

Because `fillTo` and `reserveC` read B's and C's balances, someone could change the result by moving tokens beforehand. For a valid rule, changing **one** of those balances by `x` changes `q` by at most `|x|` (EV-04).

This is a fact about the mathematics, not a safeguard. It does not stop anyone changing a balance, does not show that doing so is harmless, and does not cover changing both balances at once. See the [threat model](threat-model.md#recipient-balance-changes).

## V2

V2 is required to be deterministic, to use exact integer arithmetic and to conserve value. For `n` recipients, conservation means:

```
payer debit = credit₁ + credit₂ + … + creditₙ
```

How each credit is calculated is OPEN. See [engine.md](components/engine.md#v2).
