import unittest
from verify_android_signer import signer_digest

CERT = "a" * 64
OTHER = "b" * 64


def report(*lines, count=1):
    return "\n".join(["Verifies", "Verified using v3 scheme (APK Signature Scheme v3): true",
                      f"Number of signers: {count}", *lines])


class AndroidSignerTests(unittest.TestCase):
    def test_legacy_numbered_signer(self):
        self.assertEqual(signer_digest(report(
            f"Signer #1 certificate SHA-256 digest: {CERT}",
            f"Signer #1 public key SHA-256 digest: {OTHER}"), CERT), CERT)

    def test_modern_scheme_qualified_signer(self):
        for prefix in ["V3.0 Signer:", "V3.1 Signer:", "V3.2 Signer:",
                       "V2 Signer #1:", "V2.0 Signer:"]:
            with self.subTest(prefix=prefix):
                self.assertEqual(signer_digest(report(
                    f"{prefix} certificate SHA-256 digest: {CERT.upper()}",
                    f"{prefix} public key SHA-256 digest: {OTHER}"), CERT), CERT)

    def test_same_certificate_reported_by_multiple_schemes(self):
        self.assertEqual(signer_digest(report(
            f"V2 Signer #1: certificate SHA-256 digest: {CERT}",
            f"V3.0 Signer: certificate SHA-256 digest: {CERT}"), CERT), CERT)

    def test_multiple_signers_and_unexpected_indices_rejected(self):
        for text in [
            report(f"Signer #1 certificate SHA-256 digest: {CERT}",
                   f"Signer #2 certificate SHA-256 digest: {CERT}", count=2),
            report(f"V3.0 Signer: certificate SHA-256 digest: {CERT}", count=2),
            report(f"V2 Signer #2: certificate SHA-256 digest: {CERT}"),
            report(f"Signer #2 certificate SHA-256 digest: {CERT}"),
            report(f"Signer #1 certificate SHA-256 digest: {CERT}", count=0),
        ]:
            with self.subTest(text=text), self.assertRaises(ValueError):
                signer_digest(text)

    def test_conflicting_scheme_certificates_rejected(self):
        with self.assertRaises(ValueError):
            signer_digest(report(f"V2 Signer #1: certificate SHA-256 digest: {CERT}",
                                 f"V3.0 Signer: certificate SHA-256 digest: {OTHER}"))

    def test_missing_ambiguous_or_malformed_output_rejected(self):
        for text in [
            f"Signer #1 certificate SHA-256 digest: {CERT}",
            report(f"Signer #1 public key SHA-256 digest: {CERT}"),
            report(f"V3.0 Signer: certificate SHA-256 digest: {CERT[:-1]}"),
            report(f"Arbitrary signer certificate SHA-256 digest: {CERT}"),
            report(f"Signer #1 certificate SHA-256 digest: {CERT} extra"),
            report(f"Signer #1 certificate SHA-256 digest: {CERT}", "Number of signers: 1"),
            report(f"Signer #1 certificate SHA-256 digest: {CERT}", count="one"),
        ]:
            with self.subTest(text=text), self.assertRaises(ValueError):
                signer_digest(text)

    def test_exact_pinned_certificate_is_required(self):
        text = report(f"V3.0 Signer: certificate SHA-256 digest: {CERT}")
        for pin in [OTHER, "", CERT.upper(), CERT[:-1]]:
            with self.subTest(pin=pin), self.assertRaises(ValueError):
                signer_digest(text, pin)


if __name__ == "__main__":
    unittest.main()
