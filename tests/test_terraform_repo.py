"""Checks that keep the repository safe for anyone to use. Nothing here talks to AWS."""
import os
import re
import subprocess
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TF = os.path.join(ROOT, "terraform")


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return handle.read()


def variables_without_default():
    text = read("terraform", "variables.tf")
    blocks = re.findall(r'variable "([a-z_]+)" \{(.*?)\n\}', text, re.S)
    return [name for name, body in blocks if not re.search(r"^\s*default\s*=", body, re.M)]


class TerraformRepoTests(unittest.TestCase):
    def test_every_required_variable_is_in_the_example(self):
        example = read("terraform", "terraform.tfvars.example")
        for name in variables_without_default():
            with self.subTest(variable=name):
                self.assertRegex(example, r"(?m)^%s\s*=" % name)

    def test_the_example_holds_only_placeholders(self):
        example = read("terraform", "terraform.tfvars.example")
        self.assertIn("resume.example.com", example)
        self.assertIn("Z0000000000000000000", example)
        self.assertIn("your-github-user/your-repo", example)
        self.assertNotRegex(example, r"(?<!\d)\d{12}(?!\d)")

    def test_real_settings_and_state_are_ignored_by_git(self):
        for path in ("terraform/terraform.tfvars", "terraform/.terraform/x", "terraform/terraform.tfstate"):
            with self.subTest(path=path):
                result = subprocess.run(["git", "check-ignore", "-q", path], cwd=ROOT)
                self.assertEqual(result.returncode, 0, path + " must be git-ignored")

    def test_no_provider_or_region_is_hard_coded_to_one_person(self):
        for name in os.listdir(TF):
            if name.endswith(".tf"):
                with self.subTest(file=name):
                    text = read("terraform", name)
                    self.assertNotRegex(text, r"(?<!\d)\d{12}(?!\d)")
                    self.assertNotRegex(text, r"(?i)nadir")

    def test_the_removed_tools_are_not_mentioned_as_the_way_to_deploy(self):
        for name in ("README.md",):
            with self.subTest(file=name):
                self.assertNotRegex(read(name), r"(?i)cloudformation stack|ansible-playbook|deploy/cli")


if __name__ == "__main__":
    unittest.main()
