# Solana execution

**Status:** PROPOSED (EV-30). No RST Solana program is in this repository. Programs published by the project are [deployed on Mainnet](#deployments) (EV-40), without source code here.

## Purpose

The engine only calculates. Something has to confirm that the payer agreed, and then move the tokens. On Solana, that is a **program**: code stored on-chain that runs when a transaction calls it.

Solana suits this because a transaction is **atomic**. Either all of its instructions take effect or none do, so a payment cannot stop halfway.

## Proposed flow

```mermaid
sequenceDiagram
  participant P as Payer
  participant S as RST Solana program (proposed)
  participant E as RST engine
  participant T as SPL Token program
  P->>S: Signed transaction with rule and debit
  S->>S: Check accounts, mint and authority
  S->>S: Read current balances
  S->>E: Balances, debit, rule
  E-->>S: Amounts, or an error
  S->>S: Check conservation
  S->>T: Transfer to each recipient
  T-->>P: All transfers succeed, or none do
```

The program would recalculate every amount from current balances, and would not trust a result calculated elsewhere.

## What the program must enforce

The engine receives three numbers and cannot tell where they came from. For V1, these rules are decided, but nothing enforces them yet:

- A, B and C are three different token accounts of the same mint.
- A authorized the exact debit, rule, accounts, mint and program.

## Open questions

- whether tokens move directly or through program-owned accounts
- whether Token-2022 is supported, since its transfer fees could break conservation
- how to prevent a signed instruction being used twice, when someone else submits it
- how to protect the payer if a recipient's balance changes before execution

See the [settlement questions](../spec/open-questions.md#blocking-settlement) and the [threat model](../threat-model.md).

## Deployments

Four programs published by the project have been found on Mainnet. Whether any of them follows the design outlined here, or uses the engine in this repository, is not established: see the [evidence register](../evidence-register.md#deployments-and-receipts).
