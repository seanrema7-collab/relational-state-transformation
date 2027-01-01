#!/usr/bin/env python3
"""Test the two-of-three administrator rule. LOCAL SIMULATION ONLY.

    python3 run.py            run every case and compare with results.csv
    python3 run.py --write    run every case and write results.csv and results.md

The recorded Mainnet program bytes run inside LiteSVM, a simulator in this
process. This script does not use the network, holds no private key, and signs
nothing. It cannot affect Solana Mainnet. See README.md for the limitations.
"""
import base64
import csv
import hashlib
import io
import itertools
import json
import pathlib
import re
import struct
import sys

from solders.account import Account
from solders.clock import Clock
from solders.instruction import AccountMeta, Instruction
from solders.litesvm import LiteSVM
from solders.message import Message
from solders.pubkey import Pubkey
from solders.transaction import Transaction
from solders.transaction_metadata import FailedTransactionMetadata

from programs import load_programs

HERE = pathlib.Path(__file__).resolve().parent
RECORDED = json.loads((HERE / "fixtures" / "mainnet.json").read_text())
CODE = load_programs()  # stops here if a program file is missing or not exact
key = Pubkey.from_string

SYSTEM = key("11111111111111111111111111111111")
TOKEN = key("TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA")
WSOL = key(RECORDED["accounts"]["wsol_mint"]["address"])
USDC = key(RECORDED["accounts"]["usdc_mint"]["address"])
PAYER = key("yuNv7CbW9VhA3y8vxMD1hWXmvPjcFSVjVZNWhG3hnRt")
TREASURY = key(RECORDED["accounts"]["treasury"]["address"])
TREASURY_VAULT = key("Cywn8g3e53MTZcyQ6ga1nbQ7H36tknoQH79KAPKSVa1P")

# A1-A3 are the three administrators. X1 and X2 are made-up addresses that are not.
PEOPLE = {
    "A1": key("BRXmZbZpfJwJiyWk3iQD9KKVZvfX2zNvvTdCodcCA464"),
    "A2": key("6V2k1SGCRQgCeRH8h75g6WeMDpuNJNd114ZxMCwcWvEv"),
    "A3": key("BRixHKuXzJjPZvE8MxycE7aNzRYgESWDEDCiQnz4SPH1"),
    "X1": Pubkey(hashlib.sha256(b"rst admin-threshold test: unknown signer 1").digest()),
    "X2": Pubkey(hashlib.sha256(b"rst admin-threshold test: unknown signer 2").digest()),
}
ADMINISTRATORS = ("A1", "A2", "A3")

# Offsets in the 458-byte Treasury account.
THRESHOLD, REVISION, SEQUENCE = 264, 370, 378


def u64(value):
    return struct.pack("<Q", value)


def read_u64(data, offset):
    return struct.unpack_from("<Q", data, offset)[0]


# ---------------------------------------------------------------- local accounts


def token_account(mint, owner, amount, native=False):
    """A made-up SPL token account. Its balance exists only in the simulator."""
    data = bytearray(165)
    data[0:32], data[32:64], data[64:72], data[108] = bytes(mint), bytes(owner), u64(amount), 1
    lamports = 2_039_280
    if native:  # WSOL: marks the account as native and records its rent reserve
        data[109:113], data[113:121] = struct.pack("<I", 1), u64(lamports)
        lamports += amount
    return Account(lamports, bytes(data), TOKEN, False, 0)


def recorded_account(name):
    entry = RECORDED["accounts"][name]
    return Account(entry["lamports"], base64.b64decode(entry["data_base64"]), key(entry["owner"]), False, 0)


def new_simulator(program, slot, unix_time):
    details = RECORDED["programs"][program]
    # sigverify is off because nobody here has the administrators' keys. The
    # program still sees which accounts are marked as signers.
    simulator = LiteSVM().with_sigverify(False).with_blockhash_check(False)
    simulator.add_program(key(details["program_id"]), CODE[program])
    simulator.set_clock(Clock(slot, 0, 0, 0, unix_time))
    simulator.set_account(PAYER, Account(1_000_000_000, b"", SYSTEM, False, 0))
    return simulator


def balance(simulator, address):
    return read_u64(simulator.get_account(address).data, 64)


# ------------------------------------------------------------------- the actions


class Action:
    """One recorded instruction. Only the administrator accounts vary between cases."""

    def __init__(self, name):
        self.name = name
        self.recorded = RECORDED["transactions"][name]
        self.program_id = key(RECORDED["programs"][self.recorded["program"]]["program_id"])
        self.data = bytes.fromhex(self.recorded["data_hex"])
        self.metas = [AccountMeta(key(a["address"]), a["signer"], a["writable"]) for a in self.recorded["accounts"]]
        self.addresses = [meta.pubkey for meta in self.metas]
        admins = [PEOPLE[name] for name in ADMINISTRATORS]
        places = [i for i, address in enumerate(self.addresses) if address in admins]
        assert places == [places[0], places[0] + 1], "expected two adjacent administrator accounts"
        self.before, self.after = self.metas[:places[0]], self.metas[places[1] + 1:]

    def instruction(self, people):
        middle = [AccountMeta(PEOPLE[name], signs, False) for name, signs in people]
        return Instruction(self.program_id, self.data, self.before + middle + self.after)


class OpenPool(Action):
    """Opening a WSOL/USDC pool. The state before the opening is reconstructed."""

    def start(self):
        simulator = new_simulator(self.recorded["program"], self.recorded["slot"], self.recorded["block_time"])
        _, self.pool, authority, self.wsol_vault, self.usdc_vault, _, _, payer_wsol, payer_usdc = self.addresses[:9]
        simulator.set_account(WSOL, recorded_account("wsol_mint"))
        simulator.set_account(USDC, recorded_account("usdc_mint"))
        if self.name == "dex_open":  # RC-8 had already created this empty 80-byte account
            simulator.set_account(self.pool, Account(1_447_680, bytes(80), self.program_id, False, 0))
        simulator.set_account(self.wsol_vault, token_account(WSOL, authority, 0, native=True))
        simulator.set_account(self.usdc_vault, token_account(USDC, authority, 0))
        simulator.set_account(payer_wsol, token_account(WSOL, PAYER, 20_000_000, native=True))
        simulator.set_account(payer_usdc, token_account(USDC, PAYER, 1_000_000))
        return simulator

    def watched(self):
        return [self.pool, self.wsol_vault, self.usdc_vault]

    def took_effect(self, simulator):
        # The deposits are in the instruction data: DEX at bytes 9 and 17, DEX V2 at 10 and 18.
        at = 9 if self.name == "dex_open" else 10
        return (simulator.get_account(self.pool).data[:7] == b"RSTDEXM"
                and balance(simulator, self.wsol_vault) == read_u64(self.data, at)
                and balance(simulator, self.usdc_vault) == read_u64(self.data, at + 8))


class TreasuryAction(Action):
    """A Treasury instruction, run against the recorded Treasury account."""

    threshold = None  # the control experiment overrides the stored threshold

    def start(self):
        treasury = RECORDED["accounts"]["treasury"]
        # The next day, because the recorded policy allows one payout a day.
        simulator = new_simulator("treasury", treasury["slot"], 1_798_761_600 + 86_400)
        account = recorded_account("treasury")
        if self.threshold is not None:
            data = bytearray(account.data)
            data[THRESHOLD] = self.threshold
            account = Account(account.lamports, bytes(data), account.owner, False, 0)
        simulator.set_account(TREASURY, account)
        self.revision, self.sequence = read_u64(account.data, REVISION), read_u64(account.data, SEQUENCE)
        for name in ("usdc_mint", "fee_mint", "fee_collector"):
            simulator.set_account(key(RECORDED["accounts"][name]["address"]), recorded_account(name))
        return simulator


class Configure(TreasuryAction):
    """The Treasury policy change. Only the policy revision differs from RC-3."""

    def start(self):
        simulator = super().start()
        self.data = self.data[:8] + u64(self.revision) + self.data[16:]
        return simulator

    def watched(self):
        return [TREASURY]

    def took_effect(self, simulator):
        return read_u64(simulator.get_account(TREASURY).data, REVISION) == self.revision + 1


class Execute(TreasuryAction):
    """The Treasury payout. Sequence, expiry slot and revision differ from RC-5."""

    def start(self):
        simulator = super().start()
        slot = RECORDED["accounts"]["treasury"]["slot"]
        # Layout: 8 selector, 8 revision, 1 version, 1 count, 8 sequence, 8 expiry slot, 8 amount, ...
        self.data = self.data[:8] + u64(self.revision) + self.data[16:18] + u64(self.sequence) + u64(slot + 100) + self.data[34:]
        self.recipients = self.addresses[-2:]
        owners = [key("AiwCkyr9CEGN1X8D3bHzYkH7DyHotvBEJeahyGmvJFMd"), key("Fg39bgeATMdw4tUALrcDH4NwrtcNY6A4ad6M2JEaRnGc")]
        simulator.set_account(TREASURY_VAULT, token_account(USDC, TREASURY, 1_000_000))
        for address, owner, opening in zip(self.recipients, owners, (1_300_000, 700_000)):
            simulator.set_account(address, token_account(USDC, owner, opening))
        return simulator

    def watched(self):
        return [TREASURY, TREASURY_VAULT, *self.recipients]

    def took_effect(self, simulator):
        return [balance(simulator, a) for a in (TREASURY_VAULT, *self.recipients)] == [0, 2_100_000, 900_000]


ACTIONS = {"dex_open": OpenPool, "dex_v2_open": OpenPool, "treasury_configure": Configure, "treasury_execute": Execute}


# --------------------------------------------------------------------- the cases


def label(people):
    """A1+ means listed and signing. A1- means listed without signing."""
    return " ".join(name + ("+" if signs else "-") for name, signs in people) or "none"


def all_cases():
    """Every ordered list of 0, 1 or 2 accounts from A1, A2, A3, X1 and X2, each
    signing or not, and every ordered list of all three administrators."""
    entries = [(name, signs) for name in PEOPLE for signs in (True, False)]
    for count in (0, 1, 2):
        yield from itertools.product(entries, repeat=count)
    for order in itertools.permutations(ADMINISTRATORS):
        for signs in itertools.product((True, False), repeat=3):
            yield tuple(zip(order, signs))


def expected(people):
    """What the two-of-three rule predicts: True, False, or None if it does not decide.

    It is written from the rule alone, not from what the programs do. The rule does
    not say what happens when all three are listed and at least two of them sign."""
    signing = {name for name, signs in people if signs and name in ADMINISTRATORS}
    if len(signing) < 2:
        return False
    return True if len(people) == 2 else None


WORDS = {True: "accepted", False: "rejected", None: "not predicted"}


def run_case(action, people):
    """Return (accepted, detail). Stop if the outcome and the account state disagree."""
    simulator = action.start()
    before = [simulator.get_account(a) for a in action.watched()]
    message = Message.new_with_blockhash([action.instruction(people)], PAYER, simulator.latest_blockhash())
    result = simulator.send_transaction(Transaction.new_unsigned(message))  # to the local simulator
    if isinstance(result, FailedTransactionMetadata):
        unchanged = before == [simulator.get_account(a) for a in action.watched()]
        assert unchanged, "a rejected transaction changed an account"
        code = re.search(r"InstructionErrorCustom\((\d+)\)", str(result.err()))
        return False, f"error {code.group(1)}" if code else str(result.err())
    assert action.took_effect(simulator), "an accepted transaction did not have the expected effect"
    return True, "accepted"


def run_all():
    rows, failures = [], []
    for people in all_cases():
        row = {"administrator_accounts": label(people)}
        for name, kind in ACTIONS.items():
            accepted, detail = run_case(kind(name), people)
            want = expected(people)
            row[f"{name}_expected"] = WORDS[want]
            row[f"{name}_actual"] = detail
            if want is not None and accepted != want:
                failures.append(f"{name}: {label(people)}: expected {WORDS[want]}, got {detail}")
        rows.append(row)
    return rows, failures


def control():
    """Show that the test can detect a different threshold, by changing it locally.

    Expected: fewer signers than the threshold are rejected, and exactly as many are
    accepted. A threshold of 1 is observed only, since the site permits only 2 or 3."""
    signers = {"one": ["A1"], "two": ["A1", "A2"], "three": ["A1", "A2", "A3"]}
    table, failures = [], []
    for threshold in (1, 2, 3):
        for name in ("treasury_configure", "treasury_execute"):
            row = [str(threshold), name]
            for count, names in enumerate(signers.values(), 1):
                action = ACTIONS[name](name)
                action.threshold = threshold
                accepted, detail = run_case(action, [(n, True) for n in names])
                row.append(detail)
                if threshold > 1 and count <= threshold and accepted != (count == threshold):
                    failures.append(f"control: threshold {threshold}, {name}, {count} signing: {detail}")
            table.append(row)
    return table, failures


# --------------------------------------------------------------------- reporting


def differs(row, name):
    want, actual = row[f"{name}_expected"], row[f"{name}_actual"]
    return want != "not predicted" and (want == "accepted") != (actual == "accepted")


def markdown(rows, table):
    by_label = {row["administrator_accounts"]: row for row in rows}
    names = list(ACTIONS)
    out = ["# Results", "", "Generated by `python3 run.py --write`. Do not edit. All results are local simulations.", "",
           "They are simulation evidence for the listed cases only. They are not formal verification, and do not prove how the programs behave in every case on Solana.", "",
           "A1, A2 and A3 are the three administrators. An error number is the program's own error code.", "",
           "## Every combination of signing administrators", "",
           "Each row shows the administrator accounts listed in the instruction, all signing. \"Not predicted\" means that the two-of-three rule alone does not decide the case.", "",
           "| Listed and signing | " + " | ".join(f"`{n}`" for n in names) + " | As expected |", "|---|" + "---|" * (len(names) + 1)]

    def line(title, text):
        row = by_label[text]
        states = {row[f"{n}_expected"] for n in names}
        good = "Not predicted" if states == {"not predicted"} else "No" if any(differs(row, n) for n in names) else "Yes"
        cells = [f"{'Accepted' if row[f'{n}_actual'] == 'accepted' else 'Rejected, ' + row[f'{n}_actual']}" for n in names]
        out.append(f"| {title} | " + " | ".join(cells) + f" | {good} |")

    for count in range(4):
        for group in itertools.combinations(ADMINISTRATORS, count):
            line(", ".join(group) or "None", label([(n, True) for n in group]))
    out += ["", "## Attempts to get round the rule", "", "| Accounts supplied | " + " | ".join(f"`{n}`" for n in names) + " | As expected |",
            "|---|" + "---|" * (len(names) + 1)]
    for title, text in [("A1 signs, A2 listed but does not sign", "A1+ A2-"), ("A1 and A2 listed, neither signs", "A1- A2-"),
                        ("A1 twice", "A1+ A1+"), ("A1 and an unknown signer", "A1+ X1+"), ("An unknown signer and A1", "X1+ A1+"),
                        ("Two unknown signers", "X1+ X2+"), ("All three listed, A3 does not sign", "A1+ A2+ A3-")]:
        line(title, text)
    out += ["", "## All cases", "", f"{len(rows)} account lists for each of {len(names)} actions, {len(rows) * len(names)} results in total. Each is in [results.csv](results.csv).", "",
            "| Action | Accepted | Rejected | Not predicted by the rule (observed only) | Different from expected |", "|---|---|---|---|---|"]
    for n in names:
        yes = sum(r[f"{n}_actual"] == "accepted" for r in rows)
        open_cases = sum(r[f"{n}_expected"] == "not predicted" for r in rows)
        wrong = sum(differs(r, n) for r in rows)
        out.append(f"| `{n}` | {yes} | {len(rows) - yes} | {open_cases} | {wrong} |")
    out += ["", "## Control: changing the stored Treasury threshold", "",
            "The Treasury stores its threshold in its account. The recorded value is 2. Here a local copy was changed, to show that the test notices.", "",
            "| Stored threshold | Action | One signs | Two sign | Three sign |", "|---|---|---|---|---|"]
    out += [f"| {r[0]} | `{r[1]}` | " + " | ".join(c[0].upper() + c[1:] if c == "accepted" else f"Rejected, {c}" for c in r[2:]) + " |" for r in table]
    return "\n".join(out) + "\n"


def main():
    if sys.argv[1:] not in ([], ["--write"]):
        sys.exit(__doc__)
    if sys.flags.optimize:
        sys.exit("Run without -O: the checks use assert")
    rows, failures = run_all()
    table, control_failures = control()
    failures += control_failures
    text = io.StringIO()
    writer = csv.DictWriter(text, rows[0].keys(), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    outputs = {HERE / "results.csv": text.getvalue(), HERE / "results.md": markdown(rows, table)}
    print(f"{len(rows) * len(ACTIONS)} cases and {len(table) * 3} control cases run locally")
    for failure in failures:
        print("UNEXPECTED", failure)
    print("expected versus actual:", "all match" if not failures else f"{len(failures)} differ")
    if sys.argv[1:]:
        for path, content in outputs.items():
            path.write_text(content)
        print("results.csv and results.md written")
    else:
        for path, content in outputs.items():
            same = path.exists() and path.read_text() == content
            print(f"{path.name}: {'identical to the recorded results' if same else 'DIFFERENT from the recorded results'}")
            if not same:
                failures.append(path.name)
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
