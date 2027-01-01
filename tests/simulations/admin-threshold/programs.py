"""The exact program files these tests use, and the check both scripts run first."""
import hashlib
import pathlib
import sys

FIXTURES = pathlib.Path(__file__).resolve().parent / "fixtures"

EXPECTED = {  # name: (size in bytes, SHA-256)
    "dex": (127440, "7df7680d603d90439f484206e09d1958956bc53d447bb981c9b3b3c61715786d"),
    "dex-v2": (138872, "ae71752605280a3c8a087653e1c4c1bab990d3a5cc0ca5fdb5b0988aa25fdfa3"),
    "treasury": (131952, "4b74532a85c43fd8dea6ce635c2686821437ca426be8e25323843febdbbcdff1"),
}


def problem(name, data):
    """Return what is wrong with the bytes of a program, or None if they are exact."""
    size, expected = EXPECTED[name]
    actual = hashlib.sha256(data).hexdigest()
    if actual == expected and len(data) == size:
        return None
    return f"{name}.so: WRONG FILE\n  expected {size} bytes, SHA-256 {expected}\n  found    {len(data)} bytes, SHA-256 {actual}"


def load_programs():
    """Return the bytes of all three files. Stop if any is missing or not exact."""
    found, problems = {}, []
    for name in EXPECTED:
        path = FIXTURES / f"{name}.so"
        if not path.is_file():
            problems.append(f"{name}.so: MISSING")
            continue
        found[name] = path.read_bytes()
        wrong = problem(name, found[name])
        if wrong:
            problems.append(wrong)
    if problems:
        sys.exit("Stopped before running anything.\n" + "\n".join(problems)
                 + "\nThe program files are not included in this repository: see PROVENANCE.md")
    return found
