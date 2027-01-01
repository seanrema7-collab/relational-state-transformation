# RST documentation

## Current status

| Part | Location | Status |
|---|---|---|
| Specification | `docs/` | V1 mathematics complete. V2 and settlement have open questions |
| V1 Rust engine | [`crates/rst-core`](../crates/rst-core) | Implemented and tested (Phase 1, accepted) |
| V1 test vectors | [`tests/vectors/v1`](../tests/vectors/v1/README.md) | 334 inputs with expected results |
| V1 Lean model and proofs | [`formal/`](../formal/README.md) | Proved and audited (Phase 2, accepted) |
| Lean and Rust comparison | [`formal/comparison`](../formal/comparison/REPORT.md) | No mismatches in the cases tested |
| Two-of-three administrator test | [`tests/simulations/admin-threshold`](../tests/simulations/admin-threshold/README.md) | Four actions of deployed programs, tested in local simulation |
| V2, command-line tool, SDK, Rule Studio, Solana settlement | | Not started |

The Rust engine and the Lean model are separate things:

- **The Rust engine** is the implementation that other components will use. It checks its inputs and calculates a result. It does not move tokens.
- **The Lean model** is a mathematical description used for proofs. It is not used to run RST.

The proofs are about the Lean model. The Rust engine is linked to it by testing, which is evidence and not proof, so **the Rust engine is not formally verified**.

## Guides

For an introduction, start with the [project README](../README.md).

| Guide | Contents |
|---|---|
| [overview.md](overview.md) | Architecture overview and component inventory |
| [mathematics.md](mathematics.md) | Introduction to the mathematics |
| [formal-verification.md](formal-verification.md) | What is proved, tested and trusted |
| [evidence-register.md](evidence-register.md) | The evidence for every significant claim |
| [status.md](status.md) | Status and roadmap |
| [licensing.md](licensing.md) | Licensing status and third-party material |
| [components/](components) | One document for each component |

The guides explain. The documents below specify, and are correct if the two differ.

## Documents

| Document | Contents |
|---|---|
| [spec/v1.md](spec/v1.md) | V1: state transition, pipeline and the seven operator definitions |
| [spec/v2.md](spec/v2.md) | V2: one payer, 2–8 recipients, nine operators |
| [spec/v2-recovery.md](spec/v2-recovery.md) | V2: partial historical material, and every remaining unknown |
| [spec/v2-comparison.md](spec/v2-comparison.md) | **Research, not a specification.** V2 rules published on rst.codes, compared with the recovered material and V1. Author unknown, not adopted |
| [spec/v1-errors.md](spec/v1-errors.md) | V1 error identifiers, codes and compatibility rules |
| [spec/shared-rules.md](spec/shared-rules.md) | Arithmetic, determinism and conservation rules for both versions |
| [spec/open-questions.md](spec/open-questions.md) | Every missing specification, and what it blocks |
| [architecture.md](architecture.md) | Components, boundaries and roadmap |
| [threat-model.md](threat-model.md) | Security considerations |

## Status labels

Every substantive statement carries one of these labels, either on the statement itself or on the section or table that contains it.

| Label | Meaning |
|---|---|
| **CONFIRMED** | Stated by the project owner. |
| **DERIVED** | Follows logically from confirmed statements. The reasoning is given. |
| **ASSUMPTION** | A stated condition that a derivation relies on. Code must check it, not trust it. |
| **PROPOSED** | A recommendation. Not part of RST until the project owner approves it. |
| **OPEN** | Not specified. Must not be guessed or implemented. |

An OPEN item becomes CONFIRMED only through the project owner's statement, or through existing RST source material that the owner identifies as authoritative.

## Sources

The confirmed statements come from the project owner's project brief, the V1/V2 clarification that followed it, the V1 state-transition model, and the recovered V1 specification.

The **recovered V1 specification** contains the pipeline rules and the seven operator definitions. The project owner recovered it from earlier RST discussions and supplied it as the original specification. It is CONFIRMED on that basis.

The **approved design decisions** (DD-1 to DD-8) are new decisions the project owner approved during Phase 0. They are CONFIRMED, but are not historical V1 specifications.

No earlier RST source code, specification or test data was available when these documents were written.
