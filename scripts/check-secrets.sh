#!/usr/bin/env bash
# Scan the files git would commit for secrets and personal data.
# Run before committing:  scripts/check-secrets.sh  (from any repo root)
#
# Extra, private search terms (project names, domains, your email) can go in
# $DOTFILES_PRIVATE/secret-patterns.txt, one extended regex per line, so the
# terms themselves never end up in this public repo.
set -uo pipefail

DOTFILES_PRIVATE="${DOTFILES_PRIVATE:-$HOME/dotfiles-private}"

patterns=(
  'sk-[A-Za-z0-9_-]{20,}'           # OpenAI / Anthropic style keys
  'AIza[0-9A-Za-z_-]{30,}'          # Google API keys
  'gh[pousr]_[A-Za-z0-9]{30,}'      # GitHub tokens
  'xox[abprs]-[A-Za-z0-9-]{10,}'    # Slack tokens
  'AKIA[0-9A-Z]{16}'                # AWS access key ids
  '-----BEGIN [A-Z ]*PRIVATE KEY'   # private keys
  '(password|passwd|secret)[[:space:]]*[:=][[:space:]]*["'\''][^"'\'' ]{6,}'
  '[A-Za-z0-9._%+-]+@gmail\.com'    # personal email addresses
  '/Users/[A-Za-z0-9._-]+/'         # hard-coded home paths (use $HOME or ~)
  '"autoMode"'                      # Claude auto-mode block names private projects
)
if [ -r "$DOTFILES_PRIVATE/secret-patterns.txt" ]; then
  while IFS= read -r line; do
    [ -n "$line" ] && [ "${line#\#}" = "$line" ] && patterns+=("$line")
  done < "$DOTFILES_PRIVATE/secret-patterns.txt"
fi

files=()
while IFS= read -r -d '' f; do files+=("$f"); done < <(git ls-files -z --cached --others --exclude-standard)

hits=0
for p in "${patterns[@]}"; do
  # skip this script itself, which contains the patterns
  out=$(grep -HnIE -e "$p" -- "${files[@]}" 2>/dev/null | grep -v '^scripts/check-secrets.sh:' || true)
  if [ -n "$out" ]; then
    echo "!! pattern: $p"
    # show where, but mask the matched text
    printf '%s\n' "$out" | cut -d: -f1,2 | sed 's/^/   /'
    hits=1
  fi
done

if [ "$hits" -eq 0 ]; then
  echo "clean: no secrets or personal data found in ${#files[@]} files"
fi
exit "$hits"
