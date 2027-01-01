# RST documentation

Phase 0: specification only. This repository contains no RST implementation, tests or proofs yet.

| Document | Contents |
|---|---|
| [spec/v1.md](spec/v1.md) | V1: three wallets, one mint, seven operators |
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
| **PROPOSED** | A recommendation. Not part of RST until the project owner approves it. |
| **OPEN** | Not specified. Must not be guessed or implemented. |

An OPEN item becomes CONFIRMED only through the project owner's statement, or through existing RST source material that the owner identifies as authoritative.

## Sources

The confirmed statements come from the project owner's project brief and the V1/V2 clarification that followed it. No earlier RST source code, specification or test data was available when these documents were written.
