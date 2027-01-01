# Open questions

Each item is missing from the confirmed specification. Labels are defined in [../README.md](../README.md).

The quickest way to close most of these is to supply existing RST material: V1 source code, a written specification, example rules, or recorded inputs and outputs.

## Blocking: V1

| ID | Question |
|---|---|
| Q-V1-1 | What are the three wallets called, and what role does each have? Which can be debited or credited? |
| Q-V1-2 | What is the exact mathematical definition of each of the seven operators? |
| Q-V1-3 | What value does the pipeline carry between steps, and how does its final value become the three new balances? |
| Q-V1-4 | Where do base units left over from floor rounding go? Must conservation hold after every step, or only at the end? |
| Q-V1-5 | Is an empty pipeline valid? May an operator repeat? Are any orderings forbidden? |
| Q-V1-6 | What happens when a step cannot be satisfied: error, or limit to what is available? |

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
