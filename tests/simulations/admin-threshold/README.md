# Two-of-three administrator test

**LOCAL SIMULATION ONLY. This is simulation evidence. It is not formal verification, and it does not prove how the programs behave in every case on Solana.** These tests run recorded Solana Mainnet program bytes inside a simulator on your computer. They do not submit transactions, sign anything, move real assets or change any deployed program.

They test one question for four specific actions: **does the program accept the action only when two different administrators, out of three, sign it?**

**The program files are not included.** No permission to redistribute them has been found: see [PROVENANCE.md](PROVENANCE.md).

This supports EV-49 in the [evidence register](../../../docs/evidence-register.md#rst-dex). The programs tested are not built from this repository, and nothing here tests the V1 engine.

## Result

In the cases tested, for all four actions, every pair of administrators was accepted, in either order. Every other combination was rejected.

| Administrators listed in the instruction, all signing | Result for all four actions |
|---|---|
| None | Rejected |
| A1 only, A2 only, or A3 only | Rejected |
| A1 and A2, A1 and A3, or A2 and A3 | **Accepted** |
| A1, A2 and A3 | Rejected |

**In the cases tested, the instruction had to list exactly two administrator accounts, and both had to sign.** Listing all three was rejected, even when all three signed. This is not an "at least two" rule.

Two points about this finding:

- It concerns the administrator accounts listed in the instruction. A third administrator who signs the same transaction without being listed, for example as fee payer, was not tested.
- For the Treasury, the number required equalled the threshold stored in its account, in tests with thresholds of 2 and 3. The recorded value is 2.

Error codes for each case are in [results.md](results.md). All 636 results, with expected and actual outcomes, are in [results.csv](results.csv).

## Reproduce it

You need Python 3.10 or later. From the repository root:

```bash
python3 -m venv /tmp/rst-threshold
/tmp/rst-threshold/bin/pip install -r tests/simulations/admin-threshold/requirements.txt
```

**The three program files are not included.** [Obtain them](PROVENANCE.md#obtaining-the-program-files) before continuing. Both scripts check all three files first, and stop if one is missing or its size or SHA-256 is wrong.

```bash
/tmp/rst-threshold/bin/python tests/simulations/admin-threshold/run.py
```

It takes a few seconds. Expected output:

```text
636 cases and 18 control cases run locally
expected versus actual: all match
results.csv: identical to the recorded results
results.md: identical to the recorded results
```

`run.py` never uses the network. The exit code is 0 only if every result matches.

To compare the files with Mainnet, run this optional check. It only reads public data:

```bash
python3 tests/simulations/admin-threshold/record.py --check
```

It may later report that an account or the Treasury program has changed. That does not affect `run.py`, which uses your verified copies.

## What is tested

| Action | Program | Instruction | Based on |
|---|---|---|---|
| `dex_open` | DEX | Open a WSOL/USDC pool. First data byte `00` | RC-9 |
| `dex_v2_open` | DEX labelled "DEX V2" | Open WSOL/USDC pool 0. First data byte `00` | RC-12, first call |
| `treasury_configure` | Treasury | Replace the policy. First eight data bytes `f5076c755fc436d9` | RC-3 |
| `treasury_execute` | Treasury | Pay 1 USDC to two recipients. First eight data bytes `82ddf29a0dc1bd1d` | RC-5 |

The RC numbers are in the [register](../../../docs/evidence-register.md#verified-transaction-receipts). The Treasury instruction names match the standard Anchor identifiers for `configure` and `execute`. The DEX names here are descriptions, not names from source code.

### Programs

| Program | ID | SHA-256 of the recorded bytes |
|---|---|---|
| DEX | `JE3qiCpGAFbayL6HyY5RrypyF3APQSEYLeo5X4J6o3Va` | `7df7680d603d90439f484206e09d1958956bc53d447bb981c9b3b3c61715786d` |
| DEX V2 | `A8RDHw3KHusSznrEyb9K2Dwn3QU1kehfkjtV2tgsA1tC` | `ae71752605280a3c8a087653e1c4c1bab990d3a5cc0ca5fdb5b0988aa25fdfa3` |
| Treasury | `9ukD4YGk8hMdUU1LR8LUg56nNJ322Hes5QegG4ewco2q` | `4b74532a85c43fd8dea6ce635c2686821437ca426be8e25323843febdbbcdff1` |

Each program was last deployed before the transaction used here, so these are the bytes that processed it. The two DEX programs can no longer be upgraded. **The Treasury can**, so its result applies only to these bytes.

### Administrators

| Name | Address |
|---|---|
| A1 | `BRXmZbZpfJwJiyWk3iQD9KKVZvfX2zNvvTdCodcCA464` |
| A2 | `6V2k1SGCRQgCeRH8h75g6WeMDpuNJNd114ZxMCwcWvEv` |
| A3 | `BRixHKuXzJjPZvE8MxycE7aNzRYgESWDEDCiQnz4SPH1` |
| X1, X2 | Made-up addresses that are not administrators |

### Combinations

Each action was run with every ordered list of:

- no account, one account or two accounts from A1, A2, A3, X1 and X2, each signing or not signing. This includes the same account twice.
- all three administrators, each signing or not signing.

That is 159 lists for each action. In `results.csv`, `A1+` means listed and signing, and `A1-` means listed without signing.

### Expected results

Expected results come from the rule, not from the programs:

- Fewer than two different administrators signing: rejected.
- Exactly two listed, both administrators, both signing: accepted.
- All three listed and at least two signing: **not predicted**, because "two of three" does not say whether the program accepts a third account. These 24 results for each action are recorded as observations.

The first draft of this test predicted that the Treasury would accept all three. It did not. The prediction was withdrawn, and the result is reported as observed.

### How a result is checked

- **Accepted** means that the action also had its effect: the pool opened with the deposits, the policy revision increased by one, or the 1 USDC was paid out correctly.
- **Rejected** means that none of the program's watched accounts changed.

### Control

The Treasury stores its threshold in its account. Changing it from 2 to 3 in a local copy made the program require three signatures, so the test can detect a different threshold. A threshold of 1 was rejected in every case.

## Assumptions and limitations

Three kinds of information are kept apart here:

- **Mainnet observation:** read from Solana Mainnet on 1 January 2027 and used unchanged.
- **Adjusted or rebuilt:** based on Mainnet data, but changed or reconstructed for the test.
- **Simulator assumption:** chosen for the simulation, or supplied by the simulator.

### Instruction execution

| Point | Kind | Detail |
|---|---|---|
| **What runs** | Bytes: Mainnet observation. Execution: simulated | The recorded program bytes execute in LiteSVM, not on Solana, including their calls to the token program and the system program |
| **One instruction at a time** | Simulator assumption | Each case is a transaction with only the tested instruction. RC-3 and RC-5 were also single instructions. RC-9 contained three other instructions that prepared accounts, and RC-12 contained eight others, including a second pool opening. Their effects are set up directly or left out |
| **Instruction data** | Mainnet observation, adjusted for the Treasury | The DEX data is unchanged. For the Treasury, the policy revision, payout sequence number and expiry slot are set to fit the recorded state. Everything else in the data is unchanged |
| **Administrator accounts** | Changed for the test | They are replaced in each case. All other accounts and their order are as recorded |
| **Simulator version** | Simulator assumption | LiteSVM supplies its own token program, network features and rent rules, which differ from Mainnet's. Repeating every case on 1 January 2027 with Mainnet's token program, feature set and rent gave identical results. That check is not in this repository |
| **Clock** | Mainnet observation for DEX, adjusted for the Treasury | DEX cases use the slot and time of the recorded transaction. Treasury cases use the slot of the recorded account and a time on 2 January 2027, because the policy allows one payout a day. The epoch is set to 0 |

### Signer simulation

| Point | Kind | Detail |
|---|---|---|
| **No signatures exist** | Simulator assumption | Transactions are unsigned and the simulator's signature check is off, because nobody here has the keys. Accounts are only *marked* as signing. On Solana, the network checks signatures before a program runs |
| **Fee payer** | Simulator assumption | One wallet, `yuNv7CbW9VhA3y8vxMD1hWXmvPjcFSVjVZNWhG3hnRt`, pays the fee in every case. That matches RC-9 and RC-12. In RC-3 and RC-5 an administrator paid the fee |
| **Blockhash** | Simulator assumption | The blockhash check is off |

### Account state

| Account | Kind | State used |
|---|---|---|
| Treasury | Mainnet observation | Recorded from Mainnet after RC-5. Control cases change only its threshold |
| Treasury vault and recipients | Rebuilt | Their token balances equal those before RC-5: 1, 1.3 and 0.7 USDC |
| Mints and fee collector | Mainnet observation | Recorded from Mainnet with the Treasury, so later than all four transactions |
| DEX pool account | Rebuilt | Set up as an empty 80-byte account, as RC-8 created it |
| DEX V2 pool account | Rebuilt | Absent, so the program creates it |
| Pool vaults | Rebuilt | Empty |
| Payer's token accounts | Rebuilt, partly assumed | Hold 0.02 WSOL and 1 USDC. The USDC matches RC-9. The other amounts do not match the originals, but are enough for the deposits |
| SOL balances of rebuilt accounts | Simulator assumption | Set to the simulator's rent rules, not the original amounts |

Standard Solana nodes do not serve past account state, so the DEX state before each opening cannot be recorded directly.

### What the result does not cover

- **Other instructions.** Only four were tested. This does not show that every DEX or Treasury instruction needs two administrators.
- **Later Treasury versions.** Its upgrade authority is a separate address and can replace the program.
- **Error meanings.** The numbers are the programs' own. No source code was available to define them.
- **Proof.** Only the listed combinations were tried.

A rejected transaction is undone by the simulator itself. The check that no watched account changed therefore confirms the simulator's behaviour, and not a separate property of the program.

Who controls the three administrator keys is not known.

## Files

| File | Contents |
|---|---|
| `PROVENANCE.md` | Where the program files came from, and what is known about rights |
| `programs.py` | The expected hashes, and the check that both scripts run first |
| `run.py` | The tests. No network access and no keys |
| `record.py` | Fetches, records or checks the fixtures with read-only requests |
| `requirements.txt` | Exact versions of the simulator and its dependencies |
| `fixtures/*.so` | **Not included.** You supply these three files. Git ignores them |
| `fixtures/mainnet.json` | Recorded transactions and account state |
| `results.csv`, `results.md` | Recorded results |
