# Formal verification

What has been proved about RST, what has been tested, and what still has to be trusted. IDs such as EV-05 refer to the [evidence register](evidence-register.md).

## Why use proofs

A test checks some inputs. V1 has far more possible inputs than could ever be tested: each balance alone has 2⁶⁴ possible values. A **formal proof** covers every input that its statement describes, and a computer checks each step of the reasoning.

A proof is about a precise mathematical description, called a **model**. It says nothing about other code unless that code is also connected to the model.

## Three layers of evidence

```mermaid
flowchart LR
  spec["V1 specification<br/>in Lean"] ---|"proved for every input"| model["Lean engine model"]
  model ---|"tested on 4.2 million<br/>generated cases"| rust["Rust engine"]
  classDef proved fill:#dff3e4,stroke:#1b6e3c,color:#10331f
  classDef tested fill:#fff4d6,stroke:#8a6100,color:#3d2b00
  class spec,model proved
  class rust tested
```

| Link | Basis | Entries |
|---|---|---|
| The V1 mathematics conserves value and stays in range | FORMALLY VERIFIED | EV-01 to EV-04 |
| The Lean engine model matches that mathematics and the error rules | FORMALLY VERIFIED | EV-05 to EV-07 |
| The Rust engine matches the Lean engine model | TESTED | EV-13, EV-14 |

**The Rust source is not formally verified.** A difference on an input that was not tested remains possible.

## Lean 4

[Lean 4](https://lean-lang.org) is a programming language and proof assistant. A small program called the *kernel* checks every proof.

RST uses Lean because the specification can be written as ordinary formulas, and properties such as conservation can be proved for all integers, not only for sample values.

| Question | Where to look |
|---|---|
| What exactly is assumed to be the specification? | [Spec.lean](../formal/RstV1/Spec.lean) |
| Which theorems are proved? | [formal/README.md](../formal/README.md#main-theorems) |
| How does the engine model work? | [ENGINE.md](../formal/ENGINE.md) |
| What do the proofs depend on? | [Axiom audit](../formal/audit/README.md) |

## Comparison with Rust

An independent tool gives the same inputs to both engines and compares every balance, every intermediate value and every error. It found no mismatches in the 334 shared vectors, 6,223 boundary cases and 4,200,000 generated cases. The seeds and commands are in the [report](../formal/comparison/REPORT.md).

## What must be trusted

- The Lean specification says what was intended.
- The Lean kernel is correct, and so are its three standard axioms: `propext`, `Classical.choice` and `Quot.sound`.
- For results from the Rust engine: the Rust compiler, and the tests having covered what matters.

The proofs contain no `sorry` (an unfinished proof), no custom axioms and no `native_decide` (which would also trust Lean's compiler). The [audit](../formal/audit/README.md) checks this.

## What is not covered

- V2, because its operators are not defined
- who is allowed to move funds, and whether accounts are the right ones
- a Solana program, its compiled bytecode, or any deployment
- the economic effects of a rule

## Reproduce the results

With Lean 4.37.1, Rust and Python 3 installed:

```
cargo test --locked
cd formal
lake build --wfail
audit/audit.sh
python3 comparison/compare.py --seed 1 --count 200000
```

## Other tools

The project brief also names [AnTT](components/antt.md) and [Rattle](components/rattle.md). No RST proof in either is recorded in this repository.
