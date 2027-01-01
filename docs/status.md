# Status and roadmap

Last reviewed: 1 January 2027. The classes are defined in the [evidence register](evidence-register.md).

## Done

| Phase | Result | Class |
|---|---|---|
| 0 | Specification and repository foundations | Accepted by the project owner |
| 1 | V1 Rust engine, seven operators, 334 shared vectors | IMPLEMENTED, TESTED |
| 2 | V1 Lean proofs, axiom audit and comparison with Rust | FORMALLY VERIFIED for the Lean model; TESTED for Rust |

## Next

| Phase | Work | Waiting for | Status |
|---|---|---|---|
| 3 | V2 engine | The V2 questions, including all nine operator definitions | Not started, not approved |
| 4 | Solana settlement | The settlement questions | PROPOSED |
| 5 | SDK and JSON verification | A stable engine and encoding | PROPOSED |
| 6 | Rule Studio | A stable SDK | PROPOSED |
| 7 | Independent audit and release preparation | All components | PROPOSED |

The full roadmap is in [architecture.md](architecture.md#roadmap). Each phase needs the project owner's approval before it starts. No dates have been set.

## Not yet on the roadmap

These components are named as part of RST, but have no specification or phase: AnTT checking, Rattle contracts, Treasury, DEX and AMM, Privacy Rings and Terminal. The phase for V2 formal proofs is also undecided.

## Main open questions

| Question | Details |
|---|---|
| What are the nine V2 operators? | [V2 questions](spec/open-questions.md#blocking-v2) |
| How are funds authorized and protected on Solana? | [Settlement questions](spec/open-questions.md#blocking-settlement) |
| Who controls the deployed programs, and what source were they built from? | [Deployment register](evidence-register.md#deployments-and-receipts) |
| Who wrote the V2 rules published on `rst.codes`, and were they approved? | [V2 comparison](spec/v2-comparison.md#8-unresolved) |
| How can RST conserve value across two assets? | [DEX](components/dex.md#one-asset-is-not-enough-for-a-swap) |
| How can a rule read a private balance? | [Privacy Rings](components/privacy-rings.md#the-central-design-question) |
| Which licence applies, and who holds the rights? | [Licensing status](licensing.md) |

## Before use with real funds

None of these is on record: a settlement specification, published source for the [deployed programs](evidence-register.md#verified-deployment-records), verifiable builds, and an independent security audit.
