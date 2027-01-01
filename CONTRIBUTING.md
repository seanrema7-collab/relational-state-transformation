# Contributing to RST

Thank you for your interest. RST is at an early stage, and some of it is not public, so this guide separates what you can do now from what will be possible later.

## What is and is not available

| | Available here |
|---|---|
| V1 specification, Rust engine, test vectors, Lean proofs | Yes |
| The original RST source code | No. It was not available when this repository was created. The V1 engine here was written from the recovered V1 specification |
| V2, Solana program, TypeScript SDK, AnTT, Rattle, Treasury, DEX, Privacy Rings, Terminal | No source code |

Documentation of a component does not mean that its code exists or will be published.

## Licence

No licence has been chosen. Until there is one, **code contributions cannot be accepted**, because the terms for using them would be unclear. Issues and review comments are welcome.

## What you can do now

- **Reproduce the results.** Follow [the commands](docs/formal-verification.md#reproduce-the-results) and report any difference, with your versions and the full output.
- **Try to break the V1 engine.** An input where the Rust engine and the specification disagree is the most valuable report you can make.
- **Review the Lean specification.** The proofs are only as good as [Spec.lean](formal/RstV1/Spec.lean).
- **Improve the explanations.** Tell us what is unclear or unsupported.

## When more source code becomes available

Once a licence is chosen and a component's code is published, the expected process is:

1. Open an issue and agree on the approach before a large change.
2. Work on a branch, and keep each pull request to one subject.
3. Add tests. For V1, all 334 vectors must still pass unchanged.
4. Update the specification first if behaviour changes, then the code.
5. Update the [evidence register](docs/evidence-register.md) for any claim you add or change.

This process is PROPOSED and may change.

## Rules that always apply

- **V1 is frozen.** Its operators, formulas, errors and vectors do not change. See the [compatibility baseline](docs/spec/v1.md#compatibility-baseline).
- **Do not guess open questions.** In particular, do not propose V2 operator definitions as if they were recovered.
- **Do not overstate evidence.** A passing test is not a proof, and a simulation is not a deployment.
- **Never invent** receipts, addresses, results or proofs.

## Checks for a change

| Change | Run |
|---|---|
| Rust | `cargo test --locked`, `cargo clippy`, `cargo fmt --check` |
| Lean | `lake build --wfail` and `audit/audit.sh`, from `formal/` |
| Either engine | `python3 comparison/compare.py --seed 1 --count 200000`, from `formal/` |
| Vectors | `python3 tests/vectors/v1/generate.py --check` |
| Administrator threshold simulation | `run.py`, as described in [its README](tests/simulations/admin-threshold/README.md#reproduce-it) |

## Security problems

No private contact for security reports has been set up (OPEN). Until it is, do not include details that could put funds at risk in a public issue. Open an issue that asks for a private contact instead.
