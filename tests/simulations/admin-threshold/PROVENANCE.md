# Provenance of the program files

**No licence or permission to redistribute these files has been found.** Being readable on Solana Mainnet does not grant redistribution rights, and this document does not claim that it does.

This is a record of evidence, not legal advice.

| | |
|---|---|
| Permission status | **NOT FOUND** |
| Retrieved | 1 January 2027 |
| Included in this repository, or in the history of this branch | No |

**Do not add the files to this repository while the permission status is NOT FOUND.**

## The files

| File | `dex.so` | `dex-v2.so` | `treasury.so` |
|---|---|---|---|
| Program ID | `JE3qiCpGAFbayL6HyY5RrypyF3APQSEYLeo5X4J6o3Va` | `A8RDHw3KHusSznrEyb9K2Dwn3QU1kehfkjtV2tgsA1tC` | `9ukD4YGk8hMdUU1LR8LUg56nNJ322Hes5QegG4ewco2q` |
| Size in bytes | 127,440 | 138,872 | 131,952 |
| SHA-256 | `7df7680d603d90439f484206e09d1958956bc53d447bb981c9b3b3c61715786d` | `ae71752605280a3c8a087653e1c4c1bab990d3a5cc0ca5fdb5b0988aa25fdfa3` | `4b74532a85c43fd8dea6ce635c2686821437ca426be8e25323843febdbbcdff1` |
| Read from account | `J2qTHuTtEig1995KZrwuQ223nqSoeaKCubHforP3kpqj` | `DtUkpWkzaAC2C4sN3hEovByWxaexBo77UacKhKv6H6ZQ` | `3uxFbim9cPhFEb5te32AgpDjzNG1n5GvCp41hPNZEK9k` |
| Deployed | Slot 488266090, 31 Dec 2026, 16:49 UTC | Slot 488312776, 31 Dec 2026, 19:37 UTC | Slot 487954815, 30 Dec 2026, 22:07 UTC |
| Can be upgraded | No. Authority removed 31 Dec 2026, 16:49 UTC | No. Authority removed 31 Dec 2026, 19:37 UTC | Yes |

## How they were acquired

- **Source:** the finalized state of Solana Mainnet, read on 1 January 2027 with `getAccountInfo` from `https://api.mainnet-beta.solana.com`, by [`record.py`](record.py).
- **Changes:** the 45-byte account header was removed. The rest is complete and unmodified, including 15 zero bytes at the end.
- **Not obtained from:** the project, its site, a source repository or a build.

## Deployment history

These are the only transactions found for the three program data accounts.

| Program | Event | Signature |
|---|---|---|
| DEX | Deployed | `35Tpp7zPQ8EGvfPmeVycgbiodZ9Dx5qJh4EhZ5rbnbfW6wCTc1K95ZLsZHQA5CvMfujaw22NprEsztn4uMjLkrXq` |
| DEX | Upgrade authority removed | `2q3vzpR9gLrqHfpZEqE4P9HA3RC19h1ee1UiLPGg1sCAm9BBigchYnvCWWU4xCBy8oJEdABNXZ5xJugqcJ61GZnQ` |
| DEX V2 | Deployed | `26xvqJBbdPXH3qHBY5t4fA6Dp3MzpoB5wousdqsR2hniXfk4VjwkeT36tbSiDJf5D5ftgigCCMvWvkeHTPQ4yYuS` |
| DEX V2 | Upgrade authority removed | `38FTb87CzF1NAQgCH3A3VSJYwr8ww15hTB39REFvTXwnpMN1wwM1AbzaWYNTeuusGaR2sbd5GUZL9E2TkFqyxgeR` |
| Treasury | Deployed | `pybsnXukwkHFgtF2T91WLjHCmMwkDjKTi8eXX6uuebJbaqSGR9p4zwZfCaVJmnhVfCYHbqKF93KqsdQcEYxPmg2` |

All three were deployed with the fee payer `yuNv7CbW9VhA3y8vxMD1hWXmvPjcFSVjVZNWhG3hnRt` and the authority `BvxJS6KC82v5kv5pfcJovcPXLtbkeXyG42HLDfxuDcMn`. **Who controls those addresses is not known.** Controlling a deployment key would not by itself prove ownership of the copyright.

## Search for a licence or permission

Made on 1 January 2027.

| Place | Result |
|---|---|
| Text inside the three files | No licence, copyright notice, author, security contact or repository link |
| On-chain interface (IDL), security and verified-build records | None found |
| `rst.codes`: page, 70 script files, and usual addresses for licence and terms | No licence, terms or source link. The usual addresses do not exist |
| GitHub code search for the three program IDs | No results, within what this project's access can search |
| `crates.io` and npm, for likely package names | No packages |
| Web search | Nothing relevant |
| This repository | No licence. It contains no source for these programs |

The `verify.osec.io` verification site could not be reached. Its on-chain records were checked instead.

## What the files may contain

The files name source files such as `src/dex.rs`, `src/market.rs`, `src/orders.rs`, `src/policy.rs` and `src/allocation.rs`. Their authors are unknown.

They also contain compiled parts of the Rust standard library, and may contain other third-party libraries. Those can have their own notice requirements, so permission from the program's author may not be enough by itself. A dependency list from the builder would settle this.

## Obtaining the program files

The files are not in this repository. Use one of these, and keep a record of which:

1. **From the rights holder.** Ask for the three files with the hashes above, and for permission to use them for local testing. Put them in `fixtures/` as `dex.so`, `dex-v2.so` and `treasury.so`.
2. **From Mainnet, if you are satisfied that you are allowed to.** This reads public accounts and saves the files only if their hashes match:

   ```bash
   python3 tests/simulations/admin-threshold/record.py --fetch-programs
   ```

Being able to read the bytes does not settle whether you may copy them. This document does not give permission.

Git ignores `.so` files under `tests/simulations`. Do not force them into a commit.

**The Treasury can be upgraded.** After an upgrade, option 2 will no longer find the recorded bytes, and the Treasury cases can be reproduced only with a copy from elsewhere. Review EV-49 if that happens.

## What would settle it

A written statement from the rights holder that:

1. says who they are and how they hold the rights
2. identifies the files by SHA-256
3. allows public redistribution of the unmodified files
4. lists any third-party components and required notices
