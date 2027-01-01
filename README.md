# Relational State Transformation (RST)

**A programmable mathematical engine for deterministic asset transformation, designed for settlement on Solana.**

RST turns a financial rule into an exact calculation. Given the opening balances, an amount and a rule, it decides how much each account receives. The same input always gives the same result, and no value is created or lost. For V1, conservation is proved for the Lean model (EV-01), and the Rust engine is tested against that model (EV-14).

> **Project status.** The V1 mathematics is specified, implemented in Rust and proved in a Lean 4 model. V2, Solana settlement and the applications are **not** implemented in this repository. The project has deployed programs on Solana, but it is not established that they use this engine. Nothing here has had an independent security audit, and it should not be used with real funds. See [status and roadmap](docs/status.md).

## The problem

On-chain programs often mix two jobs: working out *how much* to pay, and *moving* the tokens. When these are tangled together, it is hard to check that:

- rounding never loses or creates a token
- the order of rules is handled the same way every time
- an unusual input cannot produce an impossible balance

RST separates the calculation from the settlement, so that the calculation can be specified, proved and tested on its own.

## The core idea

A transformation takes an opening state `S₀` and instructions `θ`, and gives a closing state `S₁`:

```
S₁ = T(S₀, θ)
```

The changes in all balances must add up to zero:

```
Σ Δbᵢ = 0
```

What one account gives, the others receive, to the last base unit.

### Example

A holds 60, B holds 30 and C holds 10. A pays out 15, using a rule with two steps: take 80% of the amount, then cap it at 10.

| Step | Calculation | Value |
|---|---|---|
| Start | the full debit | 15 |
| `scale(8000)` | `floor(15 × 8000 / 10000)` | 12 |
| `cap(10)` | `min(12, 10)` | 10 |

B receives 10, and C receives the remaining 5:

```
S₀ = (60, 30, 10)    total 100
S₁ = (45, 40, 15)    total 100
Δ  = (−15, +10, +5)  total 0
```

With the V1 Rust engine:

```rust
use rst_core::v1::{Operator, Rule, State, Step};

let rule = Rule::new(&[
    Step::new(Operator::Scale, 8000),
    Step::new(Operator::Cap, 10),
])?;
let outcome = rule.execute(&State { a: 60, b: 30, c: 10 }, 15)?;

assert_eq!(outcome.state(), State { a: 45, b: 40, c: 15 });
assert_eq!(outcome.trace(), &[15, 12, 10]);
```

The [mathematical foundations](docs/mathematics.md) explain all seven V1 operators.

## What exists today

The classes in capitals are defined in the [evidence register](docs/evidence-register.md#classes).

| Part | Class | Evidence |
|---|---|---|
| V1 specification, seven operators | Complete, and approved by the project owner | [Specification](docs/spec/v1.md) |
| V1 Rust engine | IMPLEMENTED, TESTED | EV-10 to EV-13: [source](crates/rst-core), [334 shared vectors](tests/vectors/v1/README.md) |
| V1 Lean 4 model | FORMALLY VERIFIED | EV-01 to EV-07: [proofs](formal/README.md), [axiom audit](formal/audit/README.md) |
| Rust compared with Lean | TESTED: 4.2 million generated cases, no mismatches | EV-14: [report](formal/comparison/REPORT.md) |
| V2, with nine operators | OPEN. Requirements only; no operator is defined | EV-20 to EV-24: [V2 status](docs/components/engine.md#v2), [research comparison](docs/spec/v2-comparison.md) |
| Solana program, TypeScript SDK | PROPOSED | [Solana](docs/components/solana-execution.md), [SDK](docs/components/implementation-layers.md#typescript) |
| AnTT, Rattle, Privacy Rings, Terminal | REPORTED. No evidence in this repository | EV-32, EV-33, EV-36, EV-37: [overview](docs/overview.md#component-inventory) |
| Treasury and DEX on Solana Mainnet | DEPLOYED, checked on-chain. No source here, and no audit recorded | EV-44 to EV-48, EV-50, EV-55: [register](docs/evidence-register.md#deployments-and-receipts) |
| Two-of-three administrator rule, for four actions of those programs | TESTED, in local simulation only | EV-49: [test and limits](tests/simulations/admin-threshold/README.md) |

**What "formally verified" covers.** The proofs are about the Lean model. The Rust engine was compared with that model by testing, which is strong evidence but not a proof about the Rust code.

Every significant claim has an entry in the [evidence register](docs/evidence-register.md).

## Documentation

| Start here | |
|---|---|
| [Architecture overview](docs/overview.md) | The parts of RST, why each exists, and a diagram |
| [Mathematical foundations](docs/mathematics.md) | States, conservation, operators and worked examples |
| [Formal verification](docs/formal-verification.md) | What is proved, what is tested, and what must be trusted |
| [Evidence register](docs/evidence-register.md) | The support for each claim, including deployments |
| [Licensing status](docs/licensing.md) | What is known about rights and third-party material |
| [Status and roadmap](docs/status.md) | What is done, what is next, and what is undecided |
| [Contributing](CONTRIBUTING.md) | How to take part, now and later |

| Components | |
|---|---|
| Core | [Engine and operators](docs/components/engine.md) · [Rust and TypeScript](docs/components/implementation-layers.md) · [Solana execution](docs/components/solana-execution.md) |
| Assurance | [Lean 4](docs/formal-verification.md) · [AnTT](docs/components/antt.md) · [Rattle](docs/components/rattle.md) |
| Applications | [Treasury](docs/components/treasury.md) · [DEX and AMM](docs/components/dex.md) · [Privacy Rings](docs/components/privacy-rings.md) · [Terminal](docs/components/terminal.md) |

The [specification documents](docs/README.md) are the authority on behaviour. If a guide and a specification differ, the specification is correct.

## Try the engine

Requires [Rust](https://www.rust-lang.org/tools/install).

```
cargo test --locked
```

The proofs and the comparison also need Lean 4.37.1 and Python 3: see [formal/README.md](formal/README.md#build).

## Licence

**No licence has been chosen yet, so this is not open-source software.** Until one is, you can read the code here, but no permission is given to copy, modify or redistribute it beyond what the law or GitHub's own terms allow. See [licensing status](docs/licensing.md).
