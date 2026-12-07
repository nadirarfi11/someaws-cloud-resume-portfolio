#!/bin/bash
# Fail when a run of exactly 12 digits appears in a tracked or untracked text file, or anywhere in the git history.
# Allowed: the AWS documentation placeholders below, and the numbers in scripts/account-id-allowlist.txt (one per line: digits, a space, the reason).
# Prints a masked number (first two and last two digits), never the whole number.
# Usage: scripts/account-id-scan.sh [--no-history]
set -u
cd "$(dirname "$0")/.." || exit 2
history=1
[ "${1:-}" = "--no-history" ] && history=0

allowed=" 111122223333 123456789012 "
if [ -f scripts/account-id-allowlist.txt ]; then
  while read -r number reason; do
    case "$number" in ''|'#'*) continue ;; esac
    [ -n "$reason" ] || { echo "allowlist entry without a reason: ${number:0:2}..." >&2; exit 2; }
    allowed="$allowed$number "
  done < scripts/account-id-allowlist.txt
fi

found=0
mask() { echo "${1:0:2}********${1:10:2}"; }
runs() { grep -oE '(^|[^0-9])[0-9]{12}([^0-9]|$)' | tr -cd '0-9\n'; }

# 1. every tracked and untracked (not ignored) text file
while IFS= read -r file; do
  [ -f "$file" ] || continue
  for number in $(runs < "$file" | sort -u); do
    case "$allowed" in *" $number "*) continue ;; esac
    echo "12 digit number $(mask "$number") in $file"
    found=1
  done
done < <(git ls-files -co --exclude-standard 2>/dev/null)

# 2. the whole history (added and removed lines)
if [ "$history" -eq 1 ] && git rev-parse --verify HEAD >/dev/null 2>&1; then
  while IFS= read -r line; do
    commit="${line%% *}"
    number="${line##* }"
    case "$allowed" in *" $number "*) continue ;; esac
    echo "12 digit number $(mask "$number") in the history, commit $commit"
    found=1
  done < <(git log --all -p --no-color --format='@@commit %h' |
    awk '/^@@commit /{c=$2; next} /^[+-]/{print c "\t" $0}' |
    while IFS=$'\t' read -r c text; do
      for n in $(printf '%s\n' "$text" | runs); do echo "$c $n"; done
    done | sort -u)
fi

if [ "$found" -eq 1 ]; then
  echo "BLOCKED by the account ID scan. Do not rewrite history: report a hit in the history to the Owner as a publication blocker." >&2
  exit 1
fi
exit 0
