#!/bin/bash
# Scan staged changes (default) or given files for likely secrets. Exit 1 if found. Prints names/locations only, never the value.
set -u
PATTERNS='AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}|aws_secret_access_key[[:space:]]*[=:][[:space:]]*[A-Za-z0-9/+=]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|xox[baprs]-[A-Za-z0-9-]{10,}|sk-[A-Za-z0-9]{32,}|AIza[0-9A-Za-z_-]{35}|(password|passwd|secret|token|api[_-]?key)[[:space:]]*[=:][[:space:]]*["'"'"'][^"'"'"' ]{12,}["'"'"']'
found=0
if [ "$#" -gt 0 ]; then
  for f in "$@"; do
    [ -f "$f" ] && grep -nEI "$PATTERNS" "$f" | cut -d: -f1 | while read -r n; do echo "possible secret: $f:$n"; done
  done
  grep -lEI "$PATTERNS" "$@" >/dev/null 2>&1 && found=1
else
  out=$(git diff --cached -U0 --no-color | grep -E '^\+[^+]' | grep -nEI "$PATTERNS" | cut -d: -f1)
  if [ -n "$out" ]; then
    # shellcheck disable=SC2086 # $out is a short list of line numbers, printed on one line on purpose
    echo "possible secret in staged changes (line numbers in the staged diff):" $out
    found=1
  fi
  # block credential-like file names
  if git diff --cached --name-only | grep -Eiq '(^|/)(\.env(\..*)?|.*\.pem|id_rsa|credentials|.*\.tfstate)$'; then
    echo "credential-like file name staged"; found=1
  fi
fi
[ "$found" -eq 1 ] && { echo "BLOCKED by secret scan. Remove the secret, never commit it." >&2; exit 1; }
exit 0
