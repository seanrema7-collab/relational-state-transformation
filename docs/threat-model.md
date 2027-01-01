# Threat model

Initial version. Labels are defined in [README.md](README.md). Every control here is PROPOSED unless marked otherwise, and the settlement design it depends on is OPEN (Q-S-1 to Q-S-8 in [spec/open-questions.md](spec/open-questions.md)).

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
| Debit without permission | CONFIRMED for V1: A authorizes the exact debit, ordered rule, accounts, mint and settlement program. PROPOSED for V2: check the required authority for every debited account |
| Substituted accounts | Check owner, mint and expected address |
| Same account used in two roles | CONFIRMED for V1: reject. Compare account addresses, not owners, because one owner may control several accounts. PROPOSED for V2: reject, unless the specification allows it |
| Balances change between preview and execution | Recalculate on-chain. Further protection is OPEN (Q-S-6, Q-S-8); see below |
| Replay, especially under delegation | OPEN (Q-S-7). PROPOSED: expiry and single-use identifiers where rules are signed separately from transactions |
| Token-2022 transfer fees or hooks break conservation | Exclude until Q-S-4 is answered |
| Malicious token program | Accept only known program IDs |
| Upgrade key compromise | Multisig and verifiable builds |

### Recipient balance changes

DERIVED: `fillTo` reads B's opening balance and `reserveC` reads C's. Whoever controls those accounts can change the result by moving tokens out just before execution. With `a = 60` and `d = 15`:

| Rule | Opening `b`, `c` | `q` | C receives |
|---|---|---|---|
| `fillTo(35)` | 30, 10 | 5 | 10 |
| `fillTo(35)`, after B moves out 30 | 0, 10 | 15 | 0 |
| `reserveC(20)` | 30, 10 | 5 | 10 |
| `reserveC(20)`, after C moves out 10 | 30, 0 | 0 | 15 |

The account owner keeps the tokens they moved and also receives a larger share. A's authorization under DD-4 is still respected, because it does not cover B's and C's opening balances.

Anyone can also send tokens *to* B or C to shift the result.

#### Limit on the effect (O1)

DERIVED, and formally proved for the V1 mathematical model in [Sensitivity.lean](../formal/RstV1/Sensitivity.lean):

- Changing B's opening balance alone by `x` changes the final `q` by at most `|x|` (`run_sensitivity_b`).
- Changing C's opening balance alone by `x` changes the final `q` by at most `|x|` (`run_sensitivity_c`).

This holds for every valid rule, with operators in any order and repeated any number of times within the eight-step limit. The debit `d`, the rule and the other balances are the same in both cases.

The limit on `scale` (`p ≤ 10000`) is essential. With `scale(20000)`, which is invalid, raising B's balance by 1 can change `q` by 2.

O1 **does not**:

- show that a balance change is safe or harmless. The full amount `|x|` can be reached, and `complement` can reverse the direction
- prevent anyone from changing a recipient's balance
- guarantee that execution is accepted. For example, a larger balance can push the total above `u64::MAX`, which is rejected
- cover changes to both balances at once

**O1 is proved, not enforced.** It describes how the calculation behaves. No part of RST checks for a changed balance or blocks one, so the protection below is still needed. For the Rust engine, the bound rests on testing against the Lean model, not on a proof about the Rust code.

#### Protection

OPEN: the protection to use (Q-S-6, Q-S-8). Possible controls are limits on `q`, or requiring the opening balances to match values A approved. Exact matching would also let anyone block a transaction by sending a tiny amount to B or C.

## Interface risks

| Risk | Control |
|---|---|
| Rule Studio shows something different from what is signed | Show the decoded rule and resulting amounts before signing |
| JavaScript loses precision on large amounts | Decimal strings in JSON, `bigint` in code |
| A rule author expects `fillTo` or `reserveC` to guarantee a final balance | PROPOSED: warn when a later `floor` or `complement` can undo it, or when the target cannot be reached |
| A JSON file is mistaken for proof of settlement | State clearly that it verifies the calculation only |

## Before mainnet

An independent security audit should be completed before real funds are used.
