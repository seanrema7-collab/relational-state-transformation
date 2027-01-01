# AnTT proof checking

**Status:** REPORTED (EV-32). No AnTT file, version or output for RST is in this repository.

## What AnTT is

AnTT is a proof assistant: a program in which mathematical statements are written and their proofs are checked. It is published together with [Rattle](rattle.md), and Rattle's contracts and proofs are written in it (EX-2). It is separate from Lean, and is based on a different foundation, cubical type theory.

It is part of a research preview. See the [sources and their limits](../evidence-register.md#external-technology).

## Why RST could use it

Every Lean proof depends on Lean's kernel being correct. Proving the same statements in a separate system means that a fault in one checker is unlikely to go unnoticed in the other.

That benefit depends on two things: the AnTT statements must mean the same as the Lean ones, and they must be proved again, not only translated without checking.

## Relation to existing work

| | Lean 4 | AnTT |
|---|---|---|
| RST proofs in this repository | Yes | No |
| Role | Current source of all V1 proofs | OPEN |
| Checked by | Lean's kernel | AnTT's own kernel |

The current [audit](../../formal/audit/README.md) rechecks the Lean proofs with Lean's own kernel. It does not use AnTT.

## Evidence needed

- the AnTT source files for the RST statements and proofs
- the exact AnTT version, the command used and its output
- a comparison of each statement with its Lean equivalent
- a list of axioms or assumptions used
