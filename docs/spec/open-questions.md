# Open questions

Each item is missing from the confirmed specification. Labels are defined in [../README.md](../README.md).

The quickest way to close most of these is to supply existing RST material: V1 source code, a written specification, example rules, or recorded inputs and outputs.

## Blocking: V1

The V1 state transition, pipeline and seven operator definitions are CONFIRMED: see [v1.md](v1.md). These boundary and failure questions remain OPEN.

| ID | Question | Already settled |
|---|---|---|
| Q-V1-1 | Must A, B and C be three distinct token accounts? | Names and roles of A, B and C |
| Q-V1-5 | May an operator appear more than once? Is any ordering forbidden? | A pipeline has 1–8 steps, so an empty one is invalid; order is significant |
| Q-V1-6 | What range and integer type does each operator's `p` have? In particular, does `scale` accept `p > 10000`? Are invalid parameters rejected when the rule is created, or when it runs? | `⊖` gives zero instead of an error; other overflow and underflow return an error |
| Q-V1-7 | How is `d` supplied: an exact amount A signs, a value fixed in the rule, or an amount up to a limit A approved? | A authorizes `d`; the pipeline starts from `d` and does not calculate it |
| Q-V1-8 | If `q` exceeds `d`, is it rejected or limited to `d`? Is a value above `d` allowed midway if the final `q` is valid? (PROPOSED, preferred: reject an out-of-range `q`. Not confirmed.) | The pipeline generates `q`; only `scale` with `p > 10000` can exceed `d` |
| Q-V1-9 | Is `d = 0` an error, or a valid transition that changes nothing? (PROPOSED: keep rejecting it, unless original V1 accepted it.) | The confirmed constraint `0 < d ≤ a` applies until this is answered |

### Resolved

IDs are kept so that earlier references still work.

| ID | Question | Answer |
|---|---|---|
| Q-V1-2 | Definitions of the seven operators | [v1.md, section 3](v1.md#3-operators) |
| Q-V1-3 | Initial value and step semantics | `q₀ = d`; each step reads the current `q` and the opening `b` and `c` |
| Q-V1-4 | Rounding and remainder | `scale` rounds down; C receives `d − q` |

## Blocking: V2

| ID | Question |
|---|---|
| Q-V2-1 | What are the names and exact definitions of the nine operators? |
| Q-V2-2 | How do the nine relate to the seven V1 operators? If any are shared, do they behave identically? |
| Q-V2-3 | What determines the total distributed: the payer's whole balance, a fixed amount, or something else? |
| Q-V2-4 | For non-final recipients, is the minimum added to the pipeline result, or a lower bound on it? Is a zero remainder allowed? What happens if the minimums cannot all be met? |
| Q-V2-5 | What can a condition test, and when is it evaluated? If it fails, is the recipient's minimum still paid, and where does the unpaid amount go? Can the final recipient be conditional? |
| Q-V2-6 | What does V1 compatibility mean? See the options below. |
| Q-V2-7 | Do steps execute sequentially, as in V1? In what order are recipients evaluated, and can one pipeline see an earlier recipient's result? Is rounding always floor? |
| Q-V2-8 | Does V2 use exactly one mint? |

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
| Q-S-2 | Who must sign: every debited wallet, the rule's creator, or a delegate? |
| Q-S-3 | Do tokens move directly between user accounts, or through accounts the program controls? |
| Q-S-4 | Does "SPL token" mean the original Token program only, or Token-2022 as well? |
| Q-S-5 | Are rules stored on-chain, or supplied with each transaction? |

## Not blocking

| ID | Question |
|---|---|
| Q-N-1 | Is there an existing JSON format to preserve? |
| Q-N-2 | Which properties matter most for Lean proofs, beyond conservation? |
| Q-N-3 | What license should the repository use? |
| Q-N-4 | What are the error codes, and in what order are checks made when more than one would fail? |
