#!/bin/bash
# Run every offline check. Never calls AWS. The network is used only by --setup and by `terraform init`, which downloads the provider.
#   scripts/check.sh --setup   install checkov into .venv
#   scripts/check.sh           run all checks; exit 1 if any fails, exit 3 if a tool is missing
# Needs bash 3.2 or newer, Terraform 1.6 or newer, Python 3.9 or newer, git, and shellcheck on your PATH.
set -u
cd "$(dirname "$0")/.." || exit 2

if [ "${1:-}" = "--setup" ]; then
  command -v python3 >/dev/null 2>&1 || { echo "python3 is missing. Install Python 3.9 or newer." >&2; exit 3; }
  [ -d .venv ] || python3 -m venv .venv || exit 1
  .venv/bin/python -m pip install --quiet -r requirements-dev.txt || exit 1
  echo "Setup done. Run scripts/check.sh next."
  exit 0
fi

[ -d .venv/bin ] && PATH="$PWD/.venv/bin:$PATH"
export NO_COLOR=1

missing=0
need() { # tool, install hint
  command -v "$1" >/dev/null 2>&1 && return 0
  echo "missing tool: $1. Install it with: $2" >&2
  missing=1
}
need terraform "https://developer.hashicorp.com/terraform/install"
need checkov "scripts/check.sh --setup"
need shellcheck "brew install shellcheck (macOS) or sudo apt install shellcheck (Debian, Ubuntu)"
need python3 "your system package manager"
need git "https://git-scm.com/downloads"
[ "$missing" -eq 0 ] || exit 3

failed=0
run() { # name, command...
  local name="$1"; shift
  local log
  log=$(mktemp)
  if "$@" >"$log" 2>&1; then
    echo "PASS  $name"
  else
    echo "FAIL  $name"
    sed 's/^/      /' "$log"
    failed=1
  fi
  rm -f "$log"
}

# The functions below are only called through run(), which shellcheck cannot see.
# shellcheck disable=SC2329
tf_fmt() { terraform -chdir=terraform fmt -check -recursive; }
# shellcheck disable=SC2329
tf_validate() { terraform -chdir=terraform init -backend=false -input=false >/dev/null && terraform -chdir=terraform validate; }
# shellcheck disable=SC2329
shell_files() { git ls-files -co --exclude-standard '*.sh' | grep -v '^showcase/'; }
# shellcheck disable=SC2329
bash_syntax() { shell_files | while IFS= read -r f; do bash -n "$f" || exit 1; done; }
# shellcheck disable=SC2329
shellcheck_all() { shell_files | xargs shellcheck -x; }
# shellcheck disable=SC2329
checkov_all() {
  checkov -d terraform --framework terraform --quiet --compact &&
    checkov -d .github --framework github_actions --quiet --compact
}
# shellcheck disable=SC2329
unit_tests() { python3 -I -m unittest discover -s tests; }
# shellcheck disable=SC2329
secret_scan() { git ls-files -co --exclude-standard | grep -v '^showcase/' | xargs scripts/secret-scan.sh; }

run "terraform fmt" tf_fmt
run "terraform validate" tf_validate
run "checkov on the Terraform and the workflows" checkov_all
run "bash -n on every shell script" bash_syntax
run "shellcheck on every shell script" shellcheck_all
run "unit tests (nothing touches AWS)" unit_tests
run "secret scan" secret_scan
run "account ID scan (files and history)" scripts/account-id-scan.sh

if [ "$failed" -eq 0 ]; then echo "All checks passed."; exit 0; fi
echo "Some checks failed." >&2
exit 1
