#!/usr/bin/env python3
"""Record or recheck the fixtures. READ-ONLY, and not needed to run the tests.

    python3 record.py --check    compare the recorded fixtures with Mainnet
    python3 record.py --write    record the transactions and account state again
    python3 record.py --fetch-programs
                                 save the three program files, if their hashes match

The program files are not in this repository. Read PROVENANCE.md before fetching them.
Every command stops or refuses to save if a program is not the exact expected file.

This is the only script here that uses the network. It can call only the three
read methods in READ_METHODS. It has no code to sign, simulate or send a
transaction, and it uses only the Python standard library.
"""
import base64
import hashlib
import json
import sys
import time
import urllib.request

from programs import FIXTURES, load_programs, problem

RPC = "https://api.mainnet-beta.solana.com"
GENESIS = "5eykt4UsFv8P8NJdTREpY1vzqKqZKvdpKuc147dw2N9d"
READ_METHODS = {"getGenesisHash", "getAccountInfo", "getTransaction"}
PROGRAM_DATA_HEADER = 45  # bytes before the code in an upgradeable program data account

PROGRAMS = {  # name: (program ID, program data account)
    "dex": ("JE3qiCpGAFbayL6HyY5RrypyF3APQSEYLeo5X4J6o3Va", "J2qTHuTtEig1995KZrwuQ223nqSoeaKCubHforP3kpqj"),
    "dex-v2": ("A8RDHw3KHusSznrEyb9K2Dwn3QU1kehfkjtV2tgsA1tC", "DtUkpWkzaAC2C4sN3hEovByWxaexBo77UacKhKv6H6ZQ"),
    "treasury": ("9ukD4YGk8hMdUU1LR8LUg56nNJ322Hes5QegG4ewco2q", "3uxFbim9cPhFEb5te32AgpDjzNG1n5GvCp41hPNZEK9k"),
}
ACCOUNTS = {
    "treasury": "S69eVCs3CerwfDYysmbdw7UN2nrx8Nb1XbZCxLRGn45",
    "wsol_mint": "So11111111111111111111111111111111111111112",
    "usdc_mint": "EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v",
    "fee_mint": "FeFTFZAeQNMLHDzuGpWHUzfey87nbxbuxkY2Q1khbond",
    "fee_collector": "53hRvvdENDoG6LSSa8p17WDkmH4Qd5UDjdu6fXVeiAn4",
}
TRANSACTIONS = {  # action: (evidence register ID, program, signature)
    "dex_open": ("RC-9", "dex", "3nVBMQk2HbMmqJo2bRoZPHvSMGKePYGobXFrdDYrTq6cjD3mxvV8J9DFJjBp4Qc8bU1ZwTZuPJP7C2JCrxatJtPo"),
    "dex_v2_open": ("RC-12", "dex-v2", "2xw5RUKhqjVd2qUDFgjfRFnnAwBGBkBWpsrA3PLsa6vjzhKGFi6SYUxKgeyxKodaA6EogySQJvdp1YGCbpSfCwNx"),
    "treasury_configure": ("RC-3", "treasury", "ys4c8JWyB3DwbsqjusPD7DFDNA3YrFghWiVvTu2g8YhFSMMwL6uyjanauXC941AX5MT5eFY8HRkaz1aX2cyQq5c"),
    "treasury_execute": ("RC-5", "treasury", "3rtzFuREFSW8tFfDs6CiM78j8WJGvPF32T52Wj9tDfjBKVqogpLPpZyEui3P4WPKBcnH7ecnvuJv2LBftdEwBxyJ"),
}


def rpc(method, params):
    assert method in READ_METHODS, f"{method} is not a permitted read method"
    body = json.dumps({"jsonrpc": "2.0", "id": 1, "method": method, "params": params}).encode()
    for attempt in range(6):
        try:
            request = urllib.request.Request(RPC, body, {"content-type": "application/json"})
            reply = json.load(urllib.request.urlopen(request, timeout=40))
            if "result" in reply:
                return reply["result"]
            error = reply
        except OSError as caught:
            error = caught
        time.sleep(2 + 2 * attempt)
    sys.exit(f"{method} failed: {error}")


def base58_hex(text):
    alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    number = 0
    for character in text:
        number = number * 58 + alphabet.index(character)
    zeros = len(text) - len(text.lstrip("1"))
    return (b"\0" * zeros + number.to_bytes((number.bit_length() + 7) // 8, "big")).hex()


def read_account(address):
    result = rpc("getAccountInfo", [address, {"encoding": "base64", "commitment": "finalized"}])
    value = result["value"]
    return {"address": address, "slot": result["context"]["slot"], "lamports": value["lamports"],
            "owner": value["owner"], "data_base64": value["data"][0]}


def read_all():
    if rpc("getGenesisHash", []) != GENESIS:
        sys.exit("The node is not on Solana Mainnet")
    code, programs = {}, {}
    for name, (program_id, data_account) in PROGRAMS.items():
        code[name], raw = read_program(data_account)
        programs[name] = {"program_id": program_id, "program_data": data_account,
                          "deployed_slot": int.from_bytes(raw[4:12], "little"),
                          "upgradeable": bool(raw[12]), "bytes": len(code[name]),
                          "sha256": hashlib.sha256(code[name]).hexdigest()}
    transactions = {}
    for action, (register_id, program, signature) in TRANSACTIONS.items():
        found = rpc("getTransaction", [signature, {"encoding": "json", "commitment": "finalized",
                                                   "maxSupportedTransactionVersion": 0}])
        message = found["transaction"]["message"]
        keys, header = message["accountKeys"], message["header"]
        signers = header["numRequiredSignatures"]
        # The first call to the program. RC-12 contains two; the first opens pool 0.
        call = next(i for i in message["instructions"] if keys[i["programIdIndex"]] == PROGRAMS[program][0])

        def writable(index):
            if index < signers:
                return index < signers - header["numReadonlySignedAccounts"]
            return index < len(keys) - header["numReadonlyUnsignedAccounts"]

        transactions[action] = {
            "register_id": register_id, "program": program, "signature": signature, "slot": found["slot"],
            "block_time": found["blockTime"], "succeeded": found["meta"]["err"] is None,
            "data_hex": base58_hex(call["data"]),
            "accounts": [{"address": keys[i], "signer": i < signers, "writable": writable(i)} for i in call["accounts"]],
        }
    accounts = {name: read_account(address) for name, address in ACCOUNTS.items()}
    return code, {"programs": programs, "transactions": transactions, "accounts": accounts}


def read_program(data_account):
    """Return the deployed code and its account header."""
    raw = base64.b64decode(read_account(data_account)["data_base64"])
    return raw[PROGRAM_DATA_HEADER:], raw[:PROGRAM_DATA_HEADER]


def fetch_programs():
    complete = True
    for name, (_, data_account) in PROGRAMS.items():
        data, _ = read_program(data_account)
        wrong = problem(name, data)
        if wrong:
            complete = False
            print(f"NOT saved. {wrong}")
        else:
            (FIXTURES / f"{name}.so").write_bytes(data)
            print(f"{name}.so saved, hash matches")
    sys.exit(0 if complete else 1)


def main():
    if sys.argv[1:] not in (["--check"], ["--write"], ["--fetch-programs"]):
        sys.exit(__doc__)
    if sys.argv[1] == "--fetch-programs":
        fetch_programs()
    local = load_programs()  # stops here if a program file is missing or not exact
    code, recorded = read_all()
    if sys.argv[1] == "--write":
        wrong = [text for text in (problem(name, data) for name, data in code.items()) if text]
        if wrong:
            sys.exit("Nothing written: Mainnet no longer has the recorded programs.\n" + "\n".join(wrong))
        (FIXTURES / "mainnet.json").write_text(json.dumps(recorded, indent=1) + "\n")
        print("transactions and account state written")
        return
    old = json.loads((FIXTURES / "mainnet.json").read_text())
    same = True
    for name, data in code.items():
        equal = local[name] == data and old["programs"][name] == recorded["programs"][name]
        same &= equal
        print(f"program {name}: {'identical to Mainnet' if equal else 'DIFFERENT'}")
    for action in TRANSACTIONS:
        equal = old["transactions"][action] == recorded["transactions"][action]
        same &= equal
        print(f"transaction {action}: {'identical to Mainnet' if equal else 'DIFFERENT'}")
    for name in ACCOUNTS:
        equal = old["accounts"][name]["data_base64"] == recorded["accounts"][name]["data_base64"]
        print(f"account {name}: {'unchanged' if equal else 'has changed since it was recorded (expected over time)'}")
    sys.exit(0 if same else 1)


if __name__ == "__main__":
    main()
