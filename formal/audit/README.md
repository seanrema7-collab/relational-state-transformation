# Axiom audit

Checks what the proofs rest on, and saves the answer in [output.txt](output.txt): every theorem, with the axioms it depends on.

## Run

Requires Lean 4.37.1 (the exact version is pinned in `lean-toolchain`) and Bash. From `formal/`:

```
audit/audit.sh
```

It succeeds only if every check passes and the output is identical to `output.txt`. To save new output after adding theorems, use `audit/audit.sh --update` and review the difference.

The script runs these commands:

| Command | Purpose |
|---|---|
| `lake build --wfail --quiet RstV1 CatalogueCheck CompareRunner` | Builds everything; any warning is an error |
| `lake env leanchecker <modules>` | Rechecks the compiled proofs with Lean's kernel |
| `lake env lean audit/Audit.lean` | Lists axioms and looks for problems |

## What is checked

`Audit.lean` reads the compiled project, so it does not depend on how the source is written. It covers every declaration in `RstV1/`, `CatalogueCheck.lean` and `CompareRunner.lean`, including those Lean generates. It fails on:

- `sorry`, which appears as the axiom `sorryAx`
- a custom axiom, used or not
- `native_decide`, which adds an axiom that trusts Lean's compiler
- a file in `RstV1/` that is not part of the build, and so would escape the audit

The audit was tested by adding each of these four problems to a copy of the project. It failed every time. A false proof added with the kernel check turned off passed the axiom list but was rejected by `leanchecker`, which is why both are used.

## The axioms

| Axiom | Meaning |
|---|---|
| `propext` | Two statements that imply each other are equal |
| `Quot.sound` | Related elements are equal in a quotient type |
| `Classical.choice` | An element can be chosen from any non-empty type. It gives the law of excluded middle |

These are Lean's three standard axioms. Most enter through Lean's own tactics and library, such as `omega`, and not through an RST assumption.

## Counting theorems

The total includes structure fields that are themselves statements, such as `ValidDebit.pos`, because Lean stores them as theorems. There are 13: nine in `Spec.lean` and four in `Refinement.lean`. They are parts of definitions, not results, so the number of proved results is the total less 13.
