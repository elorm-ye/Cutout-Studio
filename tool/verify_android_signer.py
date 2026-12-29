#!/usr/bin/env python3
"""Read one APK signer's SHA-256 certificate from verified apksigner output.

Call only after `apksigner verify --verbose --print-certs APK` succeeds. The
certificate digest is not the public-key digest. Support both old numbered
signers and current scheme-qualified signers; fail closed on ambiguous output.
"""
import argparse
import re
import sys

_COUNT = re.compile(r"Number of signers: ([0-9]+)")
_DIGEST = re.compile(
    r"(?:Signer #([0-9]+) certificate SHA-256 digest: "
    r"|V(?:2(?:\.0)?|3(?:\.[012])?) Signer(?: #([0-9]+))?: certificate SHA-256 digest: )"
    r"([0-9a-fA-F]{64})"
)
_PIN = re.compile(r"[0-9a-f]{64}")


def signer_digest(report: str, expected: str | None = None) -> str:
    counts = []
    digests = set()
    for raw in report.splitlines():
        line = raw.strip()
        if line.startswith("Number of signers:"):
            match = _COUNT.fullmatch(line)
            if match is None:
                raise ValueError("Invalid signer count")
            counts.append(match.group(1))
        if "certificate SHA-256 digest:" in line:
            match = _DIGEST.fullmatch(line)
            if match is None:
                raise ValueError("Unrecognized signer certificate digest")
            if any(index not in (None, "1") for index in match.group(1, 2)):
                raise ValueError("Unexpected signer index")
            digests.add(match.group(3).lower())
    if counts != ["1"]:
        raise ValueError("Expected exactly one verified APK signer")
    if len(digests) != 1:
        raise ValueError("Missing or conflicting signer certificate SHA-256 digests")
    digest = digests.pop()
    if expected is not None:
        if not _PIN.fullmatch(expected) or digest != expected:
            raise ValueError("Permanent signing certificate does not match the pinned ANDROID_SIGNING_CERT_SHA256 repository variable")
    return digest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--expected", help="Pinned lowercase certificate SHA-256")
    args = parser.parse_args()
    try:
        print(signer_digest(sys.stdin.read(), args.expected))
    except ValueError as error:
        print(f"APK signing verification failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
