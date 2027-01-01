# Open questions

Each item is missing from the confirmed specification. Labels are defined in [../README.md](../README.md).

The quickest way to close most of these is to supply existing RST material: V1 source code, a written specification, example rules, or recorded inputs and outputs.

## V1

No V1 question blocks the mathematical engine. IDs are kept so that earlier references still work.

| ID | Question | Answer | Source |
|---|---|---|---|
| Q-V1-1 | Wallet names, roles and distinctness | A, B and C are distinct token accounts of one mint; owners may be the same | Roles recovered; distinctness DD-1 |
| Q-V1-2 | Definitions of the seven operators | [v1.md, section 3](v1.md#3-operators) | Recovered |
| Q-V1-3 | Initial value and step semantics | `q₀ = d`; each step reads the current `q` and the opening `b` and `c` | Recovered |
| Q-V1-4 | Rounding and remainder | `scale` rounds down; C receives `d − q` | Recovered |
| Q-V1-5 | Length, repetition and ordering | 1–8 steps; repetition and any order allowed | Length recovered; rest DD-2 |
| Q-V1-6 | Parameter bounds and when they are checked | [v1.md, section 3](v1.md#3-operators); checked at creation and execution | DD-3, DD-7 |
| Q-V1-7 | How `d` is authorized | A authorizes the exact `d` and the complete execution context | DD-4 |
| Q-V1-8 | Out-of-range `q` | Rejected at any step | DD-5 |
| Q-V1-9 | Zero debit | Rejected | DD-6 |

DD decisions are new, approved by the project owner during Phase 0. See [v1.md](v1.md#approved-design-decisions).

## Blocking: V2

All of these remain OPEN. Recovered partial information that bears on them is in [v2-recovery.md](v2-recovery.md).

| ID | Question |
|---|---|
| Q-V2-1 | What are the names and exact definitions of the nine operators? |
| Q-V2-2 | How do the nine relate to the seven V1 operators? If any are shared, do they behave identically? |
| Q-V2-3 | What determines the total distributed: the payer's whole balance, a fixed amount, or something else? |
| Q-V2-4 | For each recipient, including the final one, how does the guaranteed minimum combine with the calculated amount: is it added to it, a lower bound on it, or something else? Is a zero remainder allowed? What happens if the minimums cannot all be met? |
| Q-V2-5 | What can a condition test, and when is it evaluated? If it fails, is the recipient's minimum still paid, and where does the unpaid amount go? Can the final recipient be conditional? |
| Q-V2-6 | What does V1 compatibility mean? See the options below. |
| Q-V2-7 | Do steps execute sequentially, as in V1? In what order are recipients evaluated, and can one pipeline see an earlier recipient's result? Is rounding always floor? |
| Q-V2-8 | Does V2 use exactly one mint? |
| Q-V2-9 | What are the step limits: the maximum, and any minimum, for each recipient and for a whole rule? Can the final recipient have steps? |

### Q-V2-6: possible meanings of compatibility

These may be combined:

- **Side by side:** V1 rules keep running on unchanged V1 logic.
- **Same encoding:** rules already stored or signed in V1 format are accepted unmodified.
- **Expressible:** every V1 rule can be rewritten as a V2 rule with identical results. This cannot be assessed until the V1 and V2 operators are defined.

## Blocking: settlement

These do not block the mathematical engine.

| ID | Question |
|---|---|
| Q-S-1 | Is there an existing V1 program or deployment whose accounts or instruction formats must be preserved? |
| Q-S-2 | Who must sign for V2? (Settled for V1: A authorizes the debit and its context, DD-4. Delegation is Q-S-7.) |
| Q-S-3 | Do tokens move directly between user accounts, or through accounts the program controls? |
| Q-S-4 | Does "SPL token" mean the original Token program only, or Token-2022 as well? |
| Q-S-5 | Are rules stored on-chain, or supplied with each transaction? |
| Q-S-6 | Should limits on the acceptable result, `q_min` and `q_max`, be mandatory, optional or configurable? |
| Q-S-7 | How are authorization and replay protection handled for delegated execution? |
| Q-S-8 | How are users protected if recipient balances change between preview and execution? See [threat-model.md](../threat-model.md#recipient-balance-changes). |

## Not blocking

| ID | Question |
|---|---|
| Q-N-1 | Is there an existing JSON format to preserve? |
| Q-N-2 | Which properties matter most for Lean proofs, beyond conservation? |
| Q-N-3 | What license should the repository use? |
| Q-N-4 | What error identifiers, codes and validation order does V2 use? (Resolved for V1: see [v1-errors.md](v1-errors.md). The first invalid step is reported, and step numbers start at 0.) |
