# Helius Privacy Rings integration

**Status:** REPORTED (EV-36). No integration design, source code or transaction is in this repository.

## What Privacy Rings are

Transfers on Solana are public: anyone can see the amount and the accounts. Solana Privacy Rings are **shielded pools** from Helius that hide some of this. Cryptographic proofs show that a transfer is valid without showing its amount.

| | Default Ring |
|---|---|
| Amounts and assets | Hidden |
| Sender and recipient addresses | Public |
| Status | Launched on Mainnet in November 2026 |

Custom Rings add controls such as access for an auditor. Sources disagree on whether they are live. See EX-5 to EX-7 in the [register](../evidence-register.md#external-technology).

Privacy Rings are a Helius product, not an RST one. Their availability does not show that RST is integrated with them.

## Why RST could use them

Payments such as salaries, treasury transfers or supplier invoices can reveal sensitive information. A private settlement option could hide the amounts while keeping the calculation rule-based.

## The central design question

**RST rules read balances, and a shielded pool hides them.**

`fillTo` reads B's balance, and `reserveC` reads C's. In the proposed Solana design, the program also recalculates every amount and checks that the total is conserved. If the amounts are hidden, an ordinary program cannot do either.

There are several possible approaches, each with a cost. None has been chosen:

| Approach | Cost |
|---|---|
| Calculate publicly, then transfer privately | The amounts are visible at the calculation stage |
| Use only rules that do not read B or C | Does not cover `fillTo` or `reserveC`, and the program still cannot recalculate a hidden debit |
| Prove the RST calculation inside a zero-knowledge proof | A new proof system for the engine, which does not exist |

## Open

- what is hidden, and from whom
- who can view amounts for audit or legal reasons
- which Ring type is used
- how a failed private transfer is handled

## Evidence needed

An integration design, source code, the Ring used, and transaction signatures. A signature can show that a Ring was used, but not the hidden amounts.
