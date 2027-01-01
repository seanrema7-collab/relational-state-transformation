# Rattle implementation contracts

**Status:** REPORTED (EV-33). No RST code or contract written in Rattle is in this repository.

## What Rattle is

Rattle is a systems programming language that resembles Rust, released by Anthropic as a research preview in December 2026 (EX-1). A function can carry a **contract**, which states:

- what must be true before it runs (*requires*)
- what will be true after it finishes (*ensures*)

The contract is written and proved in [AnTT](antt.md).

These are contracts in the sense of "promises about a function". They are **not** smart contracts.

## The problem it addresses

RST has a gap that testing narrows but does not close: the proofs are about a Lean model, while the Rust engine is separate code. An engine written in Rattle could carry its proof with the code.

For example, a contract for V1 could state that the closing total equals the opening total. This is an illustration only. It is not an existing RST contract.

## Limits

| Limit | Effect on RST |
|---|---|
| It is not security audited, and its authors say not to use it for deployment (EX-3) | It is suitable for research, not for handling funds |
| It compiles for x86-64, with no reported backend for Solana's bytecode (EX-4) | A Rattle proof would not by itself cover a deployed Solana program |
| The existing engine is in Rust | It would have to be written again in Rattle. Proofs would be about the new code |

Rattle should therefore be described as **experimental** in RST, whatever evidence is added later, until these limits change.

## Evidence needed

- the Rattle source files and their contracts
- the compiler version, command and output
- a statement of which code was proved, and how it relates to `rst-core`
