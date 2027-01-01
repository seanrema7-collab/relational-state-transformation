# Architecture

Labels are defined in [README.md](README.md).

## Components

The components and their purposes are CONFIRMED. None exists in this repository yet.

| Component | Purpose |
|---|---|
| Rust engine | Shared mathematical execution layer |
| TypeScript SDK | Construct and validate transformations |
| Lean 4 | Formally verify critical properties |
| Solana program | On-chain validation, authorization and settlement |
| Rule Studio | Define and preview rules |
| JSON verification | Inspect transformation inputs and outputs |
| Testing | Check consistency between implementations and edge cases |

## Boundary between transformation and settlement

CONFIRMED: the two are separate. PROPOSED detail:

| | Engine | Solana program |
|---|---|---|
| Handles | Balances, rules, arithmetic, conservation | Accounts, signatures, token transfers |
| Knows about Solana | No | Yes |
| Calculates amounts | Yes | No, it calls the engine |
| Moves tokens | No | Yes |

## Interaction

PROPOSED:

```
Rule Studio ──> TypeScript SDK ──> Rust engine (WASM) ──> preview, JSON
                      │
                      └── signed transaction ──> Solana program
                                                 1. validate accounts and authority
                                                 2. read current balances
                                                 3. run the same Rust engine
                                                 4. check conservation
                                                 5. transfer tokens
```

- The program recalculates results on-chain and does not trust amounts calculated elsewhere.
- The SDK calls the compiled Rust engine and does not reimplement operator arithmetic in TypeScript.
- V1 and V2 are separate, explicitly versioned entry points in the engine, so V2 work cannot silently change V1.
- JSON verification re-runs the engine on the recorded inputs and compares outputs. This checks the calculation. Proving that settlement happened also requires checking the on-chain transaction.

## What Lean proofs will and will not show

DERIVED: a Lean proof applies to the Lean model, not automatically to the Rust code.

PROPOSED: run the Lean model and the Rust engine on the same test inputs and require identical results. This is strong evidence of agreement, but not a proof about the Rust code.

## Solana limits

V2 allows 56 steps and nine participants. Transaction size, account count and compute limits must be measured against the largest rule before the encoding is fixed. OPEN until the operators and their operands are defined.

## Directory structure

PROPOSED, for later phases:

```
docs/                     specification
crates/rst-core/          engine, with v1 and v2 modules
crates/rst-codec/         encoding and JSON
crates/rst-wasm/          WASM bindings
crates/rst-cli/           run and verify JSON
programs/rst-settlement/  Solana program
packages/sdk/             TypeScript SDK
apps/rule-studio/         Rule Studio
formal/                   Lean model and proofs
tests/vectors/            shared expected results for v1 and v2
```

## Roadmap

PROPOSED. Each phase needs the project owner's approval.

CONFIRMED: Phase 1 must not start until the mathematical specification is sufficiently complete and the project owner has explicitly approved it.

| Phase | Work | Entry condition |
|---|---|---|
| 0 | Specification | In progress |
| 1 | V1 engine, all seven operators, V1 test vectors | All open Q-V1 questions answered, and specification approved |
| 2 | V2 engine, nine operators, compatibility tests | Q-V2-1 to Q-V2-8 answered |
| 3 | Lean model and proofs | V1 definitions; V2 definitions for V2 proofs |
| 4 | Solana settlement | Q-S-1 to Q-S-5 answered |
| 5 | SDK and JSON verification | Engine and encoding stable |
| 6 | Rule Studio | SDK stable |
| 7 | Independent audit and release preparation | All components complete |
