# RST documentation

Phase 0: specification only. This repository contains no RST implementation, tests or proofs yet.

| Document | Contents |
|---|---|
| [spec/v1.md](spec/v1.md) | V1: state transition, pipeline and the seven operator definitions |
| [spec/v2.md](spec/v2.md) | V2: one payer, 2–8 recipients, nine operators |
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
