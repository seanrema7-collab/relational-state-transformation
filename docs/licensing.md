# Licensing status

What is known about rights in this repository. This is a record, not legal advice, and it grants no permission.

Last reviewed: 1 January 2027.

## This repository

| Question | Status |
|---|---|
| Licence | **None chosen** (Q-N-3 in [open-questions.md](spec/open-questions.md#not-blocking)) |
| Copyright holder | **Not stated.** The project owner has not yet said who holds the rights, so no copyright notice has been added |
| What the commit history shows | All commits except the first are recorded under the name of the AI tool that made them. Git commit attribution does not independently establish copyright ownership |
| Contributions | Not accepted until a licence is chosen: see [CONTRIBUTING.md](../CONTRIBUTING.md#licence) |

## Third-party software

**No third-party source code or compiled program is included in this repository.** The tools below are downloaded from their own publishers when someone builds or tests RST. Their licences apply to them, not to RST.

| Software | Used for | Licence declared by its publisher |
|---|---|---|
| Rust crates in [`Cargo.lock`](../Cargo.lock), such as `proptest`, `serde` and `serde_json` | Tests only. The engine itself has no dependencies | MIT, Apache-2.0 or another permissive licence, in most cases a choice of the two. `unicode-ident` also applies Unicode-3.0 |
| Lean 4.37.1 and its standard library | Proofs | Apache-2.0 |
| `solders` 0.29.0, which contains LiteSVM | Administrator test | Unclear: its licence file is Apache-2.0, but its build file says MIT |
| `jsonalias` 0.1.1 | Needed by `solders` | None found in the published package |
| `typing-extensions` 4.15.0 | Needed by `solders` | PSF-2.0 |

Anyone who distributes a compiled build must check the notices that these licences require.

## Material from other sources

| Material | What is included | Status |
|---|---|---|
| Deployed program files: DEX, DEX V2 and Treasury | **Not included.** Only program IDs, sizes and SHA-256 hashes | No permission to redistribute has been found: see [PROVENANCE.md](../tests/simulations/admin-threshold/PROVENANCE.md) |
| [`mainnet.json`](../tests/simulations/admin-threshold/fixtures/mainnet.json) | Recorded data of four public transactions and five public accounts. No program code | Read from Solana Mainnet. No licence statement was found for this data |
| V2 rules published on `rst.codes` | Formulas and short descriptions written for the [comparison](spec/v2-comparison.md), with hashes of the source files. The site's Lean and JavaScript files are not included | Author and licence unknown. Not adopted |
| Recovered V1 and V2 specifications | Text supplied by the project owner | Original authors and dates not recorded |

## Names

Solana, Helius, Anthropic, Rattle, Lean and other names belong to their owners. They are mentioned to identify those products. No endorsement or partnership is claimed.
