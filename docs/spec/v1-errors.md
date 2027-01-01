# RST V1 error catalogue

This document resolves [Q-N-4](open-questions.md) for V1. V2 errors remain OPEN.

CONFIRMED: the project owner approved the identifiers, codes, zero-based step numbering and compatibility rules below after Phase 1. They are design decisions, not historical V1 specifications.

The canonical catalogue is [v1-errors.json](v1-errors.json). Every implementation, in any language, must use its identifiers and codes. If this document and the JSON file differ, the JSON file is correct.

## Identifiers

| Stage | Identifier | Code | Step index | Meaning |
|---|---|---|---|---|
| 1 | `RST_V1_STEP_COUNT_OUT_OF_RANGE` | 1001 | Never | The rule does not have 1–8 steps |
| 2 | `RST_V1_PARAMETER_MISSING` | 2001 | Always | A required parameter is absent |
| 2 | `RST_V1_PARAMETER_NOT_PERMITTED` | 2002 | Always | `complement` was given a parameter |
| 2 | `RST_V1_PARAMETER_OUT_OF_RANGE` | 2003 | Always | A parameter is outside its bounds |
| 3 | `RST_V1_BALANCE_SUM_OVERFLOW` | 3001 | Never | `a + b + c > u64::MAX` |
| 4 | `RST_V1_DEBIT_ZERO` | 4001 | Never | `d = 0` |
| 5 | `RST_V1_DEBIT_EXCEEDS_BALANCE` | 5001 | Never | `d > a` |
| 6 | `RST_V1_ARITHMETIC_OVERFLOW` | 9001 | Sometimes | A calculated value exceeds `u64::MAX` |
| 6 | `RST_V1_ARITHMETIC_UNDERFLOW` | 9002 | Sometimes | An ordinary subtraction would be negative |
| 6 | `RST_V1_ALLOCATION_OUT_OF_RANGE` | 9003 | Sometimes | A pipeline value is outside `0 ≤ qᵢ ≤ d` |
| 6 | `RST_V1_CONSERVATION_VIOLATED` | 9004 | Never | The opening and closing sums differ |

`Sometimes` means the index is present when the fault occurs in a pipeline step, and absent when it occurs while calculating the closing balances.

## Precedence

Stages 1–5 are the validation order approved as DD-8. An error from an earlier stage is always reported before one from a later stage.

Within stage 2, the **first invalid step in declared execution order** is reported, whatever kind of parameter error it has. One step cannot have two stage 2 errors.

Stage 6 covers the calculation itself and can be reached only after stages 1–5 pass. The bounds in [v1.md](v1.md#3-operators) make these errors impossible in a correct implementation, so one of them indicates a bug, not a bad rule.

## Rules for implementations

- **Stability:** identifiers and codes are permanent. Never rename, renumber, reuse or redefine one, even if it is no longer used.
- **Additions:** new errors get new identifiers and codes, and must preserve backward compatibility. An input that already has a defined result or error must keep it.
- **Step index:** permanently zero-based, so the first step is 0.
- **Identity:** two errors are the same if their identifier and step index match.
- **Presentation is separate:** the engine returns an identifier and, where applicable, a step index. It does not return user-facing messages. Wording and translation belong to the application. `meaning` in the JSON file is a definition, not a message to display.
- **Decoding is separate:** unknown operator names, malformed numbers and values outside `u64` cannot reach the engine. Errors for them belong to the future encoding layer and need their own identifiers.
