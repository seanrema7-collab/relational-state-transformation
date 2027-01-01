# RST Treasury

**Status:** DEPLOYED on Mainnet (EV-44 to EV-46). No specification or source code is in this repository, so how it works is still REPORTED (EV-34). The program can still be changed by its upgrade authority: see the [register](../evidence-register.md#rst-treasury).

## Purpose

A treasury is a pool of funds managed for a project or group. Payments from one are often decided by hand or by a program written for one purpose. Both make it hard for others to check that an agreed policy was followed.

RST suits this problem because a policy can be written as a rule. Anyone with the opening balances, the debit and the rule can recalculate the amounts.

## How it could relate to the engine

PROPOSED, as an illustration of V1. It does not describe an existing RST Treasury.

A treasury pays 1,000 units. It wants to bring an operations account up to 500, and send the rest to a reserve. Operations holds 200 and the reserve holds 5,000:

| | |
|---|---|
| A, B, C | Treasury, operations, reserve |
| Rule | `fillTo(500)` |
| Result | `q = min(1000, 500 − 200) = 300`. Operations receives 300 and the reserve receives 700 |

V2's recipients, minimums and conditions may suit a treasury with more destinations, but its rules are OPEN.

## Open

- who can approve a payment, and how many approvals are needed
- which assets are held, and in whose accounts
- how rules are changed, and whether there is a delay
- what happens in an emergency
- whether the deployed program uses RST's engine

## Evidence needed

A specification, source code, a verifiable build and an independent audit.
