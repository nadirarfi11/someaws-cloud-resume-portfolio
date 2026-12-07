"""Tests for scripts/secret-scan.sh, run on throwaway files. Nothing here talks to AWS."""
import os
import subprocess
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
SCAN = os.path.join(os.path.dirname(HERE), "scripts", "secret-scan.sh")

# Built from pieces so this file does not trip the scan itself.
FAKE_KEY = "AK" + "IA" + "ABCDEFGHIJKLMNOP"
FAKE_PEM = "-----BEGIN " + "RSA PRIVATE KEY-----"


class SecretScanTests(unittest.TestCase):
    def scan(self, text):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "sample.txt")
            with open(path, "w") as handle:
                handle.write(text)
            return subprocess.run(["bash", SCAN, path], capture_output=True, text=True)

    def test_an_access_key_id_blocks_and_the_value_is_not_printed(self):
        result = self.scan("key = %s\n" % FAKE_KEY)
        self.assertEqual(result.returncode, 1)
        self.assertIn("possible secret", result.stdout)
        self.assertNotIn(FAKE_KEY, result.stdout + result.stderr)

    def test_a_private_key_header_blocks(self):
        self.assertEqual(self.scan(FAKE_PEM + "\n").returncode, 1)

    def test_a_quoted_password_assignment_blocks(self):
        self.assertEqual(self.scan("pass" + "word = " + '"' + "x" * 14 + '"\n').returncode, 1)

    def test_plain_text_and_documentation_placeholders_pass(self):
        text = "Deploy with deploy.sh. Account 111122223333 is a placeholder.\nRegion: eu-west-1\n"
        result = self.scan(text)
        self.assertEqual(result.returncode, 0)
        self.assertEqual(result.stdout, "")


if __name__ == "__main__":
    unittest.main()
