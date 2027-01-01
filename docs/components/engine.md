# RST engine and operators

**Status:** V1 is IMPLEMENTED and TESTED (EV-10 to EV-14). V2 has requirements only (EV-20 to EV-23).

## Purpose

The engine is the part of RST that decides amounts. Given balances, a debit and a rule, it returns the closing balances or an error.

It solves a narrow problem well: making a financial calculation exact, repeatable and easy to check. It knows nothing about wallets, signatures or blockchains, so every other component can share it.

## V1

| | |
|---|---|
| Balances | A pays; B and C receive |
| Operators | `scale`, `fillTo`, `cap`, `floor`, `subtract`, `complement`, `reserveC` |
| Rule length | 1–8 ordered steps |
| Output | Closing balances, the final `q` and every intermediate value |

The formulas are explained in [mathematics.md](../mathematics.md#the-seven-v1-operators) and defined in the [V1 specification](../spec/v1.md).

### How an execution works

1. **Check the rule:** the number of steps, then each parameter.
2. **Check the balances:** the total must fit in 64 bits.
3. **Check the debit:** it must be above zero and no more than A holds.
4. **Run each step,** checking that `q` stays between 0 and `d`.
5. **Calculate the closing balances,** and check that the total has not changed.

If any check fails, the engine returns an error and no balances. When several checks would fail, the first in this order is reported, so every implementation gives the same error. See the [error catalogue](../spec/v1-errors.md).

### Design choices

| Choice | Reason |
|---|---|
| Whole numbers only | Floating-point rounding can differ and can lose value |
| Checked arithmetic | An overflow becomes an error, not a wrong balance |
| No dependencies, no `unsafe` code | Less to review |
| Rules checked at creation and again at execution | A damaged rule is caught before it is used |

## V2

V2 extends RST from two recipients to between two and eight.

| Known | Class |
|---|---|
| One payer, one asset, 2–8 recipients | REPORTED |
| Nine operators exist | REPORTED |
| Conditional payouts, guaranteed minimums and an automatic remainder | REPORTED |
| V1 compatibility; deterministic, exact and conserving | Current project requirements, not yet implemented |

**The names and definitions of the nine operators are OPEN.** The words "Share" and "Scale" appear in one recovered example, but that does not establish them as operator names, or show what they do. V2 may not simply be the V1 operators plus two more.

Also OPEN: step limits, execution order, rounding, how minimums and conditions work, and how the final recipient's amount is calculated. See [v2-recovery.md](../spec/v2-recovery.md) for the evidence and the full list of unknowns.

The project's site publishes nine candidate operators (EV-24). Their author is unknown and they have **not been adopted**. They are recorded as research in the [V2 comparison](../spec/v2-comparison.md).
