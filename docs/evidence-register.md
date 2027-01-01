# Evidence register

Every significant technical claim in the RST documentation points to an entry here. If a claim has no entry, treat it as unsupported. Entry numbers are never reused, so EV-51 to EV-54 are not in use.

Last reviewed: 1 January 2027.

## Classes

| Class | Meaning |
|---|---|
| **FORMALLY VERIFIED** | Supported by an identified formal proof |
| **IMPLEMENTED** | Supported by accessible source code or implementation records |
| **TESTED** | Supported by reproducible test results |
| **SIMULATED** | Supported by recorded simulation results |
| **DEPLOYED** | Supported by identifiable Solana deployment records or transaction receipts |
| **AUDITED** | Supported by a published security review from an identified independent party |
| **REPORTED** | Described in project records but not independently verified |
| **PROPOSED** | Part of the intended architecture, but not established as implemented |
| **OPEN** | Unresolved |

**No entry is classed AUDITED.** The [axiom audit](../formal/audit/README.md) checks what the Lean proofs rely on. It is not a security audit.

These classes describe **what supports a claim**. The specification documents also use labels such as CONFIRMED and DERIVED, which describe **who decided a statement**: see [README.md](README.md#status-labels). A requirement can be CONFIRMED by the project owner and still have no implementation.

## Summary

| Class | V1 mathematics | V2 | Solana, Treasury, DEX, Privacy Rings, Terminal |
|---|---|---|---|
| FORMALLY VERIFIED | Yes, for the Lean model | None | None |
| IMPLEMENTED | Yes, Rust engine | None | None |
| TESTED | Yes | None | Two-of-three rule, for four actions in local simulation (EV-49) |
| SIMULATED | None | None | None |
| DEPLOYED | None | A program the site calls "RST V2" (EV-56) | Treasury and two DEX programs (EV-44 to EV-48, EV-50, EV-55) |
| AUDITED | None | None | None |

## V1: formal proofs

All are theorems about the **Lean model**, not the Rust source. File paths are under [`formal/RstV1/`](../formal/RstV1).

| ID | Claim | Class | Evidence |
|---|---|---|---|
| EV-01 | The total of the three balances never changes | FORMALLY VERIFIED | `transition_total`, `transform_total` in [Transition.lean](../formal/RstV1/Transition.lean) |
| EV-02 | For valid input, every pipeline value stays between 0 and `d` | FORMALLY VERIFIED | `trace_bounds`, `run_bounds` in [Pipeline.lean](../formal/RstV1/Pipeline.lean) |
| EV-03 | For valid input, every closing balance is between 0 and `u64::MAX` | FORMALLY VERIFIED | `transform_nonneg`, `transform_bounds` in [Transition.lean](../formal/RstV1/Transition.lean) |
| EV-04 | For a valid rule, changing B's or C's opening balance alone by `x` changes `q` by at most `x` in size | FORMALLY VERIFIED | `run_sensitivity_b`, `run_sensitivity_c` in [Sensitivity.lean](../formal/RstV1/Sensitivity.lean) |
| EV-05 | For valid input, the Lean engine model returns exactly what the specification defines | FORMALLY VERIFIED | `execute_exact`, `transform_exact` in [Refinement.lean](../formal/RstV1/Refinement.lean) |
| EV-06 | The Lean engine model returns the error that the approved rules require, and no other | FORMALLY VERIFIED | `execute_error_iff`, `transform_error_iff`, `new_error_iff` in [Refinement.lean](../formal/RstV1/Refinement.lean) |
| EV-07 | The Lean engine model never returns an internal-fault error | FORMALLY VERIFIED | `execute_not_internal` in [Refinement.lean](../formal/RstV1/Refinement.lean) |

## V1: implementation and tests

| ID | Claim | Class | Evidence | Limits |
|---|---|---|---|---|
| EV-10 | A V1 engine exists in Rust, with all seven operators | IMPLEMENTED | [`crates/rst-core`](../crates/rst-core) | Written from the recovered V1 specification. It is not the original RST source code, which was not available |
| EV-11 | The engine returns stable error identifiers and codes | IMPLEMENTED | [v1-errors.md](spec/v1-errors.md), [v1-errors.json](spec/v1-errors.json) | V1 only |
| EV-12 | The Rust engine passes its 37 tests | TESTED | `cargo test --locked` | Tests, not proof |
| EV-13 | The Rust engine and the Lean engine model both reproduce all 334 shared vectors | TESTED | [`tests/vectors/v1`](../tests/vectors/v1/README.md), [comparison report](../formal/comparison/REPORT.md) | The listed inputs only |
| EV-14 | The Rust engine and the Lean engine model agree on 4.2 million generated cases and 6,223 boundary cases | TESTED | [comparison report](../formal/comparison/REPORT.md), with seeds and commands | Does not prove agreement on untested inputs |
| EV-15 | The proofs use only Lean's three standard axioms, and pass a kernel recheck | TESTED | [axiom audit](../formal/audit/README.md), [output](../formal/audit/output.txt) | Lean's kernel must still be trusted |
| EV-16 | The comparison detected all 20 faults deliberately placed in copies of the Rust engine | REPORTED | Results in the [comparison report](../formal/comparison/REPORT.md#can-the-harness-find-a-difference) | The script that made the faulty copies is not in the repository, so this cannot be reproduced from it |

## V2

| ID | Claim | Class | Evidence | Limits |
|---|---|---|---|---|
| EV-20 | V2 has one payer, one asset, 2–8 recipients, nine operators, conditional payouts, guaranteed minimums and an automatic remainder | REPORTED | [v2-recovery.md](spec/v2-recovery.md) | Recovered from earlier project conversations. Requirements only |
| EV-21 | The names and definitions of the nine operators | OPEN | [Q-V2-1](spec/open-questions.md#blocking-v2) | Not recovered |
| EV-22 | V2 step limits, execution order, rounding, minimum and condition rules | OPEN | [Open questions](spec/open-questions.md#blocking-v2) | |
| EV-23 | A three-recipient numerical example | REPORTED | [v2-recovery.md](spec/v2-recovery.md#2-recovered-numerical-example) | Its total is 3 units short. It must not be used as a test vector |
| EV-24 | The project's site publishes V2 operator rules and a Lean file | REPORTED | `https://rst.codes` | Found on 1 January 2027. Compared with the other material in [v2-comparison.md](spec/v2-comparison.md). Author unknown. Not adopted into the specification. EV-21 and EV-22 stay OPEN until the project owner decides |

## Other components

"Named in the project brief" means the project owner listed the component as part of RST. The class is that of the component as a whole; a deployment has its own entry. No source code for any of these components is in this repository.

| ID | Claim | Class | Evidence supplied | Missing |
|---|---|---|---|---|
| EV-30 | A Solana program settles RST transformations using the engine in this repository | PROPOSED | Design outline in [architecture.md](architecture.md). Deployed programs exist (EV-40), but their use of this engine is not established | Source code |
| EV-31 | A TypeScript layer builds and validates transformations | PROPOSED | Design outline in [architecture.md](architecture.md) | Code |
| EV-32 | AnTT checks RST proofs | REPORTED | Named in the project brief | AnTT source files, checker version, output |
| EV-33 | RST has Rattle implementation contracts | REPORTED | Named in the project brief | Rattle source files, compiler version, what was proved |
| EV-34 | RST Treasury | REPORTED | Named in the project brief; Mainnet deployment, EV-44 to EV-46 | Specification, source code, verifiable build |
| EV-35 | RST DEX and its AMM infrastructure | REPORTED | Named in the project brief; Mainnet deployment, EV-47 to EV-50 and EV-55 | Pricing formula, source code, verifiable build |
| EV-36 | Helius Privacy Rings integration | REPORTED | Named in the project brief | Design, code, transactions |
| EV-37 | RST Terminal | REPORTED | Named in the project brief | Specification, code, address |

## Deployments and receipts

The project owner supplied the reported deployments on 1 January 2027, recovered from earlier project discussions. The original messages, with their authors and dates, have not been supplied.

The same day, identifiers published on the project's site were checked against a Solana Mainnet node. A claim is classed DEPLOYED only where that check confirmed it. **DEPLOYED means that something is on-chain. It does not mean that the code is correct, audited, or built from this repository.**

| ID | Claim | Class | Evidence |
|---|---|---|---|
| EV-40 | Programs published by the project are deployed on Solana Mainnet | DEPLOYED | Four programs, listed [below](#verified-deployment-records) |
| EV-41 | Mainnet transactions exist for those programs | DEPLOYED | [Receipts](#verified-transaction-receipts) |
| EV-42 | Simulation results recorded by the project for its programs | OPEN | None supplied. The simulation in this repository has its own entry, EV-49 |
| EV-43 | An independent security audit | OPEN | None supplied |

**What was not checked:** the source code of any deployed program, whether any of them uses the engine in this repository, and who controls the keys. None has a verifiable build.

### RST Treasury

| ID | Claim | Class | Evidence |
|---|---|---|---|
| EV-44 | The Treasury is live on Mainnet | DEPLOYED | Program `9ukD4YGk8hMdUU1LR8LUg56nNJ322Hes5QegG4ewco2q` is an executable account. Project endpoint: `https://rst.codes/treasury/mainnet` |
| EV-45 | The wallet `yuNv7CbW9VhA3y8vxMD1hWXmvPjcFSVjVZNWhG3hnRt` deployed it | DEPLOYED | RC-1: the wallet signed the deployment and paid for it |
| EV-46 | The first vault was activated | DEPLOYED | RC-2 created treasury `S69eVCs3CerwfDYysmbdw7UN2nrx8Nb1XbZCxLRGn45` and its USDC vault `Cywn8g3e53MTZcyQ6ga1nbQ7H36tknoQH79KAPKSVa1P`. RC-5 later paid out from that vault |

The address in EV-45 is a *wallet*, not a program ID.

**The Treasury program can still be changed.** `BvxJS6KC82v5kv5pfcJovcPXLtbkeXyG42HLDfxuDcMn` holds its upgrade authority. At the time of the check the vault held no USDC.

"First" in EV-46 rests on the age of the program: the vault was created about eight minutes after deployment. It was not checked against every account the program owns.

### RST DEX

| ID | Claim | Class | Evidence |
|---|---|---|---|
| EV-47 | The DEX is live on Mainnet | DEPLOYED | Program `JE3qiCpGAFbayL6HyY5RrypyF3APQSEYLeo5X4J6o3Va` is an executable account. Project endpoint: `https://rst.codes/terminal/dex/mainnet` |
| EV-48 | The first WSOL/USDC pool was opened | DEPLOYED | RC-8 and RC-9. Pool `2ADzGBnXJ35LT9hLLckwYgreiZk2Czk6CjGFBD3c2T8x` and both token vaults exist. Project file: `https://rst.codes/dex/mainnet/opening.json` |
| EV-49 | In the cases tested, four specific actions each required signatures from two different administrators out of three: opening a DEX pool, opening a DEX V2 pool, changing the Treasury policy and making a Treasury payout | TESTED | [Local simulation](../tests/simulations/admin-threshold/README.md) of the recorded program bytes. **Limited to these four actions**: see [below](#two-of-three-test-results) |
| EV-50 | The program code is permanently locked | DEPLOYED | RC-7 removed the upgrade authority, and the program data account has none |
| EV-55 | A second DEX program, which the site labels "DEX V2", is deployed and locked | DEPLOYED | Program `A8RDHw3KHusSznrEyb9K2Dwn3QU1kehfkjtV2tgsA1tC`; RC-10 to RC-12 |

#### Two-of-three test results

The scripts, recorded inputs and results are in [`tests/simulations/admin-threshold`](../tests/simulations/admin-threshold/README.md). They run locally, without submitting or signing anything. The program files are not included, because **no permission to redistribute them has been found**. Reproducing the results requires obtaining them separately: see [PROVENANCE.md](../tests/simulations/admin-threshold/PROVENANCE.md).

| Administrators listed, all signing | DEX pool opening | DEX V2 pool opening | Treasury policy change | Treasury payout |
|---|---|---|---|---|
| None | Rejected | Rejected | Rejected | Rejected |
| Any one | Rejected | Rejected | Rejected | Rejected |
| Any two, all three pairs | Accepted | Accepted | Accepted | Accepted |
| All three | Rejected | Rejected | Rejected | Rejected |

In the cases tested, the instruction had to list **exactly** two administrator accounts, and both had to sign. Listing all three was rejected even when all three signed. A third administrator who signs without being listed was not tested. Duplicate, non-signing and unknown signers were also rejected.

What this does not show:

- **Proof:** the 636 results and 18 controls are simulation evidence. They are not formal verification, and do not prove how the programs behave in every case on Solana.
- **Other instructions:** only these four actions were tested. It is not established that every Treasury or DEX instruction needs two administrators.
- **Later versions:** the Treasury can be upgraded, and its upgrade authority is a separate address. The result applies to the recorded bytes.
- **Real signatures:** the simulator marks accounts as signing and does not check signatures.
- **Who holds the keys:** this is not known.

#### Notes

The project calls the file in EV-48 an opening *proof*. It is a record published by the project, not a formal proof. Its program hash, deployment slot and the five transactions it lists matched what was found on-chain.

"Locked" means that the code cannot be replaced. It also means that a fault in it cannot be repaired.

"DEX V2" is a version of the DEX. It is not RST V2.

### Settlement program described as RST V2

| ID | Claim | Class | Evidence |
|---|---|---|---|
| EV-56 | A program that the site calls "RST V2" is deployed on Mainnet | DEPLOYED | Program `DwVsUWvky3xU2qXWSvyeUQQ9vZSKVJ5Tun2dwFdCuJLP`; RC-13 to RC-17 |
| EV-57 | The program implements the V2 rules | REPORTED | The site says so. Its source has not been reviewed. RC-17 agrees with the site's `share` rule, which is one case of one operator |

This was not among the deployments the project owner reported. It was found on the project's site. It does not settle any open V2 question: see EV-24.

**It can still be changed.** It has the same upgrade authority as the Treasury.

### How the checks were made

All checks were read-only and made on 1 January 2027 through one public node, `https://api.mainnet-beta.solana.com`, whose genesis hash is that of Mainnet. They have not been repeated through a second provider.

1. Identifiers were read from the project's endpoints, its published JSON files and the public code of its site.
2. Each program account was read for its executable flag, program data account, deployment slot and upgrade authority. The SHA-256 hash was calculated over the full program data after its 45-byte header.
3. Each transaction was read at `finalized` commitment for its result, signers and instructions.

Steps performed by the project's own programs are described from their effects and accounts. Their instruction data was decoded only for RC-3, RC-5 and RC-16, using the layout in the public code of the site.

Several unrelated Solana tokens use the ticker "RST". This register makes no claim about any token.

### What a DEPLOYED claim needs

| Claim | On-chain evidence needed |
|---|---|
| A program is live | Its program ID, shown on Mainnet as an executable account |
| A wallet deployed it | The deployment transaction, signed by that wallet |
| A vault or pool was opened | The successful transaction, and the account it created |
| Two of three signatures are required for other actions, beyond the four in EV-49 | A test of each action, or reviewed source. Two signatures on a transaction do not show that two were required |
| The code is locked | A program data account with no upgrade authority |

A page or file on the project's own website cannot promote a claim by itself. It can supply the identifiers to check.

### Verified deployment records

All four are on Mainnet and were checked on 1 January 2027. No source commit or verifiable build is known for any of them.

| Component | Program ID | Upgrade authority | Deployed at slot | SHA-256 of program data |
|---|---|---|---|---|
| Settlement program, "RST V2" | `DwVsUWvky3xU2qXWSvyeUQQ9vZSKVJ5Tun2dwFdCuJLP` | `BvxJS6KC82v5kv5pfcJovcPXLtbkeXyG42HLDfxuDcMn` | 487512099 | `23565e62b2766974819bb7ec299b597b292594d21fe2f13aec984cac8cb74fc8` |
| Treasury | `9ukD4YGk8hMdUU1LR8LUg56nNJ322Hes5QegG4ewco2q` | `BvxJS6KC82v5kv5pfcJovcPXLtbkeXyG42HLDfxuDcMn` | 487954815 | `4b74532a85c43fd8dea6ce635c2686821437ca426be8e25323843febdbbcdff1` |
| DEX | `JE3qiCpGAFbayL6HyY5RrypyF3APQSEYLeo5X4J6o3Va` | None: locked | 488266090 | `7df7680d603d90439f484206e09d1958956bc53d447bb981c9b3b3c61715786d` |
| DEX, labelled "DEX V2" | `A8RDHw3KHusSznrEyb9K2Dwn3QU1kehfkjtV2tgsA1tC` | None: locked | 488312776 | `ae71752605280a3c8a087653e1c4c1bab990d3a5cc0ca5fdb5b0988aa25fdfa3` |

### Verified transaction receipts

All succeeded on Mainnet and were checked on 1 January 2027. Times are UTC. Each receipt shows only that transaction. It does not show that others behave correctly.

| ID | Component | Slot | Time | What it shows | Signature |
|---|---|---|---|---|---|
| RC-1 | Treasury | 487954815 | 30 Dec 2026, 22:07 | The program was deployed. Signed by the wallet in EV-45 | `pybsnXukwkHFgtF2T91WLjHCmMwkDjKTi8eXX6uuebJbaqSGR9p4zwZfCaVJmnhVfCYHbqKF93KqsdQcEYxPmg2` |
| RC-2 | Treasury | 487957106 | 30 Dec 2026, 22:15 | First transaction of the treasury and vault accounts | `5jw761FBrSUP7LuWUrC4c4vDAJMbA19xPeLrpiwaRF452DnwT3GzLRPd1FrAqdm2PCVc7TZbZrFvJapJ1P3uu1Ds` |
| RC-3 | Treasury | 487957166 | 30 Dec 2026, 22:15 | Set the Treasury's three approvers, a threshold of two, and its spending limits: 1 USDC for each payout, 1 USDC a day and one payout a day. Signed by two administrators | `ys4c8JWyB3DwbsqjusPD7DFDNA3YrFghWiVvTu2g8YhFSMMwL6uyjanauXC941AX5MT5eFY8HRkaz1aX2cyQq5c` |
| RC-4 | Treasury | 487982262 | 30 Dec 2026, 23:46 | 1 USDC was paid into the vault | `5dm7o7YCkrdHHH5F17vxCSLbtbEaEjiy6oQaBo3pWeqsuUCEF7AyUmHbUseCZVQ4Lnc1GzKUqzEWZki4iooWzJn1` |
| RC-5 | Treasury | 487982316 | 30 Dec 2026, 23:46 | The program paid 0.8 and 0.2 USDC from the vault to two accounts. Signed by two administrators | `3rtzFuREFSW8tFfDs6CiM78j8WJGvPF32T52Wj9tDfjBKVqogpLPpZyEui3P4WPKBcnH7ecnvuJv2LBftdEwBxyJ` |
| RC-6 | DEX | 488266090 | 31 Dec 2026, 16:49 | The program was deployed | `35Tpp7zPQ8EGvfPmeVycgbiodZ9Dx5qJh4EhZ5rbnbfW6wCTc1K95ZLsZHQA5CvMfujaw22NprEsztn4uMjLkrXq` |
| RC-7 | DEX | 488266169 | 31 Dec 2026, 16:49 | The upgrade authority was removed | `2q3vzpR9gLrqHfpZEqE4P9HA3RC19h1ee1UiLPGg1sCAm9BBigchYnvCWWU4xCBy8oJEdABNXZ5xJugqcJ61GZnQ` |
| RC-8 | DEX | 488266312 | 31 Dec 2026, 16:50 | The pool account and its WSOL and USDC vaults were created | `7Y74TjRsN4TTbph1bWjeHgcU5Pw8GxUZH9ZE8vEdpDouxoRESbY3RRgHtXLTQAc6z5DE7i7zVWiVon2Swb685Sb` |
| RC-9 | DEX | 488266507 | 31 Dec 2026, 16:50 | The program was called to open the pool. Signed by two administrators and the paying wallet | `3nVBMQk2HbMmqJo2bRoZPHvSMGKePYGobXFrdDYrTq6cjD3mxvV8J9DFJjBp4Qc8bU1ZwTZuPJP7C2JCrxatJtPo` |
| RC-10 | DEX V2 | 488312776 | 31 Dec 2026, 19:37 | The program was deployed | `26xvqJBbdPXH3qHBY5t4fA6Dp3MzpoB5wousdqsR2hniXfk4VjwkeT36tbSiDJf5D5ftgigCCMvWvkeHTPQ4yYuS` |
| RC-11 | DEX V2 | 488312815 | 31 Dec 2026, 19:37 | The upgrade authority was removed | `38FTb87CzF1NAQgCH3A3VSJYwr8ww15hTB39REFvTXwnpMN1wwM1AbzaWYNTeuusGaR2sbd5GUZL9E2TkFqyxgeR` |
| RC-12 | DEX V2 | 488313273 | 31 Dec 2026, 19:39 | The program was called twice with new WSOL and USDC accounts. Signed by two administrators and the paying wallet | `2xw5RUKhqjVd2qUDFgjfRFnnAwBGBkBWpsrA3PLsa6vjzhKGFi6SYUxKgeyxKodaA6EogySQJvdp1YGCbpSfCwNx` |
| RC-13 | "RST V2" | 487512099 | 29 Dec 2026, 19:31 | The program was deployed | `4XptyQ8Xe2jAStB446DRqxfzypTdtY9aJQ71tKFcVHWcX7MubDvccPoTTn6v4gdWMSAPqk2MZyxkPccsToxHQBU5` |
| RC-14 | "RST V2" | 487515960 | 29 Dec 2026, 19:45 | The program was called. The site describes this as setting spending limits | `2C1mZXGcZ8kf37oz7S6akvBSJFz7c6kiQQWDUX4HAsGao2xBxHy1vGRpaNVb47FTRLkXKQDvbLzqRogQA2M6C42Q` |
| RC-15 | "RST V2" | 487516016 | 29 Dec 2026, 19:45 | The program was called, signed by two administrators. The site describes this as activating a USDC pilot | `3BXmfAsxZmJEG8EsPVdH68MxsurZ7FAVpETtHoF5ZNP7rNUQTa6W69bzHZRxaX22JhGMKrL3KbYfR3mJZXx11Sao` |
| RC-16 | "RST V2" | 487589005 | 30 Dec 2026, 00:08 | The payer staged a rule to pay out 1 USDC, half by `share` and the rest to the final recipient | `ptRZ9mHbCEdRtLtuJuuWfU9PpkMh5SAmXqSWqgmKqwByGsFebCCuSMwVxVtunDuMbDpccVJHB883JauRCytohUd` |
| RC-17 | "RST V2" | 487589021 | 30 Dec 2026, 00:09 | 1 USDC passed through a vault to two accounts, 0.5 USDC each. Signed by the payer and two other wallets | `46tbxTTPJDurMSXaV4ErXZY9zuwLSe8mrejyRaXUueRYfM5cKdak9tvT99mtyBgkMqDdMZUuwnA8YB586714pFxG` |

"Administrators" are the three keys that the project's site lists as such.

### What each kind of record proves

| Record | Shows | Does not show |
|---|---|---|
| Program ID | A program exists at that address | Who controls it, or what its source is |
| Verifiable build | The deployed program was built from a given source commit | That the source is correct |
| Successful transaction | Those instructions ran and changed those accounts | That other transactions behave correctly |
| Simulation | The result a node predicted at one moment | That anything was executed or settled |
| Test | The result for the tested inputs | The result for other inputs |
| Formal proof | A property of a model, for every input it covers | That other code matches the model |

## External technology

Facts about third-party projects, not about RST. They were taken from search summaries on 1 January 2027, and the pages themselves could not be opened at that time. Check the source before relying on any of them.

| ID | Statement | Source |
|---|---|---|
| EX-1 | Rattle is a Rust-like, dependently typed systems language released by Anthropic as a research preview in December 2026 | [anthropics/rattle](https://github.com/anthropics/rattle/) |
| EX-2 | AnTT is a separate proof assistant in the same repository. Rattle contracts and proofs are written in it. It is based on cubical type theory | [anthropics/rattle](https://github.com/anthropics/rattle/), [QEDIT overview](https://qed-it.com/blog/rattle-antt-verified-rust-like-language/) |
| EX-3 | Rattle is not security audited, and the project says not to use it for deployment | [anthropics/rattle](https://github.com/anthropics/rattle/) |
| EX-4 | Rattle compiles for x86-64 and has no backend for Solana's bytecode. At least one third-party repository claims otherwise; that claim is unverified | [percolator-rattle](https://github.com/TheTradoor/percolator-rattle), [svm-antt](https://github.com/aeyakovenko/svm-antt) |
| EX-5 | Solana Privacy Rings are shielded pools from Helius. The Default Ring launched on Mainnet in November 2026 | [Helius](https://www.helius.dev/blog/solana-privacy-rings), [Solana Foundation](https://solana.com/news/solana-privacy-rings-bring-programmable-privacy-onchain) |
| EX-6 | The Default Ring hides amounts and assets. Sender and recipient addresses stay public | [Solana documentation](https://solana.com/developers/docs/finance/privacy) |
| EX-7 | Custom Rings add controls such as auditor access. Sources disagree on whether they are live | [Helius](https://www.helius.dev/docs/privacy/integration/enterprise), [Solana documentation](https://solana.com/developers/docs/tokenization/design/deployment-options) |

## Adding evidence

1. Supply the record itself: a file, a commit, an address or a transaction signature.
2. State which claim it supports and what it does not show.
3. Another person checks it against the source, and records the date.
4. Only then is the class changed. A stronger class needs the evidence named in its definition.
