# Architecture overview

How the parts of RST fit together, and how much of each exists today. IDs such as EV-10 refer to the [evidence register](evidence-register.md). The more detailed design is in [architecture.md](architecture.md).

## The idea

Most financial programs mix two jobs: deciding **how much** each account should receive, and **moving** the tokens. RST separates them.

- The **engine** decides amounts. It is pure mathematics: the same input always gives the same result, and nothing is created or lost.
- The **settlement layer** checks permission and moves tokens, using the engine's result.

Because the calculation is separate, it can be specified exactly, proved in a formal model, and tested without a blockchain.

## Diagram

Solid boxes exist in this repository. Dashed boxes do not, even where a program has been deployed.

```mermaid
flowchart TB
  subgraph apps["Applications"]
    terminal["RST Terminal<br/>REPORTED"]
    treasury["RST Treasury<br/>program DEPLOYED, design REPORTED"]
    dex["RST DEX and AMM<br/>programs DEPLOYED, design REPORTED"]
  end
  subgraph interface["Interface"]
    sdk["TypeScript SDK<br/>PROPOSED"]
  end
  subgraph settle["Settlement"]
    program["Solana program<br/>PROPOSED"]
    rings["Helius Privacy Rings<br/>REPORTED integration"]
  end
  subgraph core["Mathematical core"]
    v1["V1 Rust engine<br/>IMPLEMENTED, TESTED"]
    v2["V2 engine<br/>nine operators OPEN"]
  end
  subgraph assurance["Assurance"]
    lean["Lean 4 model and proofs<br/>FORMALLY VERIFIED"]
    antt["AnTT checking<br/>REPORTED"]
    rattle["Rattle contracts<br/>REPORTED"]
  end

  terminal -.-> sdk
  treasury -.-> sdk
  dex -.-> sdk
  sdk -.-> program
  program -.-> v1
  program -.-> rings
  lean -->|"compared by testing"| v1
  antt -.-> lean
  rattle -.-> v1

  classDef exists fill:#dff3e4,stroke:#1b6e3c,stroke-width:2px,color:#10331f
  classDef absent fill:#f5f5f5,stroke:#777,stroke-dasharray:5 4,color:#333
  class v1,lean exists
  class v2,terminal,treasury,dex,sdk,program,rings,antt,rattle absent
```

Dotted arrows show an intended or assumed relationship. Except for the links between the SDK, the Solana program and the engine, which are PROPOSED in [architecture.md](architecture.md), the relationships are OPEN: the project brief names the components, but does not say how they connect.

## Component inventory

| Component | Why it exists | In this repository | Strongest class | Document |
|---|---|---|---|---|
| V1 engine | Calculates a three-balance transformation | Rust source and tests | IMPLEMENTED, TESTED | [engine.md](components/engine.md) |
| V2 engine | Extends the idea to 2–8 recipients | Requirements only | REPORTED | [engine.md](components/engine.md#v2) |
| Lean 4 model | Proves properties for every valid input | Model, proofs, audit | FORMALLY VERIFIED | [formal-verification.md](formal-verification.md) |
| AnTT | A second, separate proof checker | Nothing | REPORTED | [antt.md](components/antt.md) |
| Rattle | Contracts attached to executable code | Nothing | REPORTED | [rattle.md](components/rattle.md) |
| Rust layer | Runs the engine | V1 engine | IMPLEMENTED | [implementation-layers.md](components/implementation-layers.md) |
| TypeScript layer | Lets applications build transformations | Nothing | PROPOSED | [implementation-layers.md](components/implementation-layers.md#typescript) |
| Solana program | Checks permission and moves tokens | Nothing | PROPOSED | [solana-execution.md](components/solana-execution.md) |
| Treasury | Manages pooled funds by rule | Nothing | DEPLOYED | [treasury.md](components/treasury.md) |
| DEX and AMM | Exchanges one asset for another | Nothing | DEPLOYED | [dex.md](components/dex.md) |
| Privacy Rings | Hides transferred amounts | Nothing | REPORTED | [privacy-rings.md](components/privacy-rings.md) |
| Terminal | Gives people an interface | Nothing | REPORTED | [terminal.md](components/terminal.md) |

## Implementation and deployment status

| Component | Actual implementation | Proposed architecture | Research or experiment | Reported deployment | Verifiable deployment |
|---|---|---|---|---|---|
| V1 engine | Yes | Yes | | No record | No |
| V2 engine | No evidence | OPEN | No record | Found on the project's site | A program called "RST V2" (EV-56). Its source is not available, and that it implements V2 is only REPORTED (EV-57) |
| AnTT | No evidence | OPEN | AnTT itself is part of a research preview | No record | Not applicable |
| Rattle | No evidence | OPEN | Rattle itself is a research preview | No record | No |
| Treasury | No evidence | OPEN | No record | Yes, Mainnet | Yes (EV-44 to EV-46) |
| DEX and AMM | No evidence | OPEN | No record | Yes, Mainnet | Yes (EV-47, EV-48, EV-50, EV-55) |
| Privacy Rings | No evidence | OPEN | No record | Not specified | No |
| Terminal | No evidence | OPEN | No record | Not specified | No |

"Actual implementation" refers to source code in this repository. "Not specified" means no deployment of that component has been reported or ruled out.

## Design questions this raises

These follow from what is already known. None has been answered.

1. **A DEX needs two assets. V1 and V2 handle one.** See [dex.md](components/dex.md#one-asset-is-not-enough-for-a-swap).
2. **Private amounts cannot be read by a public program, but RST rules read balances.** See [privacy-rings.md](components/privacy-rings.md#the-central-design-question).
3. **Rattle has no reported Solana backend.** A Rattle proof would therefore not automatically cover the deployed program. See [rattle.md](components/rattle.md).
4. **RST Terminal and Rule Studio may overlap.** Rule Studio is in the earlier design. See [terminal.md](components/terminal.md).
