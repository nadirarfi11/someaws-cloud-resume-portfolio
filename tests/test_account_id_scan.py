"""Account ID scan tests. Nothing here talks to AWS."""
import os
import shutil
import subprocess
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return handle.read()


PLANTED = "98765432" + "1098"  # built in two parts so this file holds no 12 digit run


class AccountIdScanTests(unittest.TestCase):
    """The account ID scan runs in a throwaway git repository, never on this one."""

    def make_repo(self, content):
        tmp = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, tmp)
        os.makedirs(os.path.join(tmp, "scripts"))
        shutil.copy(os.path.join(ROOT, "scripts", "account-id-scan.sh"), os.path.join(tmp, "scripts"))
        with open(os.path.join(tmp, "notes.txt"), "w") as handle:
            handle.write(content)
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.org", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.org")
        for command in (["git", "init", "-q"], ["git", "add", "-A"], ["git", "commit", "-q", "-m", "x"]):
            subprocess.run(command, cwd=tmp, env=env, check=True, capture_output=True)
        return tmp

    def scan(self, tmp, *args):
        return subprocess.run(["bash", "scripts/account-id-scan.sh", *args], cwd=tmp, capture_output=True, text=True)

    def test_a_planted_account_id_fails_and_is_masked(self):
        result = self.scan(self.make_repo("account %s here\n" % PLANTED))
        self.assertEqual(result.returncode, 1)
        self.assertIn("98********98", result.stdout)
        self.assertFalse(PLANTED in result.stdout + result.stderr)

    def test_the_documentation_placeholders_pass(self):
        result = self.scan(self.make_repo("arn:aws:iam::111122223333:role/x and 123456789012\n"))
        self.assertEqual(result.returncode, 0, result.stdout)

    def test_longer_and_shorter_numbers_pass(self):
        result = self.scan(self.make_repo("1234567890123 and 12345678901\n"))
        self.assertEqual(result.returncode, 0, result.stdout)

    def test_the_history_is_scanned_after_the_file_is_fixed(self):
        tmp = self.make_repo("account %s\n" % PLANTED)
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.org", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.org")
        with open(os.path.join(tmp, "notes.txt"), "w") as handle:
            handle.write("fixed\n")
        subprocess.run(["git", "commit", "-q", "-am", "fix"], cwd=tmp, env=env, check=True, capture_output=True)
        self.assertEqual(self.scan(tmp, "--no-history").returncode, 0)
        result = self.scan(tmp)
        self.assertEqual(result.returncode, 1)
        self.assertIn("history", result.stdout)

    def test_the_real_allowlist_has_a_reason_on_every_line(self):
        for line in read("scripts", "account-id-allowlist.txt").splitlines():
            if line.strip() and not line.startswith("#"):
                with self.subTest(line=line[:14]):
                    self.assertRegex(line, r"^\d{12} \S+")


if __name__ == "__main__":
    unittest.main()
