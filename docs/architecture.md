# Architecture

Labels are defined in [README.md](README.md).

## Components

The components and their purposes are CONFIRMED. The V1 parts of the Rust engine, the Lean work and testing exist. The rest has not been started: see [Current status](README.md#current-status).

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

For V1, the Lean model and the Rust engine have been run on the same test inputs, with identical results: see the [comparison report](../formal/comparison/REPORT.md). This is strong evidence of agreement, but not a proof about the Rust code. PROPOSED: require the same for V2.

## Solana limits

V2 has up to nine participants: one payer and eight recipients. Its maximum number of steps is OPEN. Transaction size, account count and compute limits must be measured against the largest rule before the encoding is fixed. OPEN until the operators, their operands and the step limits are defined.

## Directory structure

`docs/`, `crates/rst-core/` (V1 only), `formal/` (V1 only), `tests/vectors/` (V1 only) and `tests/simulations/` exist. The rest is PROPOSED, for later phases:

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
tests/simulations/        local simulations of deployed programs
```

## Roadmap

CONFIRMED: the numbering and scope of Phases 0 to 3. Phases 4 to 7 are PROPOSED. Each phase needs the project owner's explicit approval before it starts.

| Phase | Work | Entry condition | Status |
|---|---|---|---|
| 0 | Specification and repository foundations | | Accepted |
| 1 | V1 Rust engine, all seven operators, V1 test vectors | V1 specification complete | Accepted |
| 2 | V1 Lean formal verification, and comparison of the Lean engine model with the Rust engine | V1 definitions | Accepted |
| 3 | V2 engine, nine operators, compatibility tests | Q-V2-1 to Q-V2-9 answered | Not started, not approved |
| 4 | Solana settlement | Q-S-1 to Q-S-8 answered | Not started |
| 5 | SDK and JSON verification | Engine and encoding stable | Not started |
| 6 | Rule Studio | SDK stable | Not started |
| 7 | Independent audit and release preparation | All components complete | Not started |

OPEN: which phase includes Lean proofs for V2. They need the V2 definitions first.
