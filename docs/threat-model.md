# Threat model

Initial version. Labels are defined in [README.md](README.md). Every control here is PROPOSED unless marked otherwise, and the settlement design it depends on is OPEN (Q-S-1 to Q-S-5 in [spec/open-questions.md](spec/open-questions.md)).

## What must be protected

- Tokens belonging to every participating wallet
- The correctness of calculated amounts
- The match between what a signer approved and what executes

## Mathematical risks

| Risk | Control |
|---|---|
| Overflow or underflow | CONFIRMED: checked arithmetic with deterministic errors. PROPOSED: tests at 0, 1 and `u64::MAX` |
| A failure leaves partly changed balances | CONFIRMED: failure atomicity in the engine |
| Rounding creates or loses value | Exact conservation check on every execution |
| V2 work changes V1 results | Frozen V1 test vectors |
| Implementations disagree | One Rust engine; comparison with the Lean model |
| Minimums exceed available funds | Defined failure behaviour (Q-V2-4) |
| Ambiguous conditions | Defined inputs and evaluation order (Q-V2-5) |

## Settlement risks

| Risk | Control |
|---|---|
| Debit without permission | Check the required authority for every debited account |
| Substituted accounts | Check owner, mint and expected address |
| Same account used in two roles | Reject, unless the specification allows it |
| Balances change between preview and execution | Recalculate on-chain; let the signer set limits on the outcome |
| Replay | Expiry and single-use identifiers where rules are signed separately from transactions |
| Token-2022 transfer fees or hooks break conservation | Exclude until Q-S-4 is answered |
| Malicious token program | Accept only known program IDs |
| Upgrade key compromise | Multisig and verifiable builds |

## Interface risks

| Risk | Control |
|---|---|
| Rule Studio shows something different from what is signed | Show the decoded rule and resulting amounts before signing |
| JavaScript loses precision on large amounts | Decimal strings in JSON, `bigint` in code |
| A JSON file is mistaken for proof of settlement | State clearly that it verifies the calculation only |

## Before mainnet

An independent security audit should be completed before real funds are used.
