#!/usr/bin/env bash
# Fails if a YAML file that should hold secrets is not SOPS-encrypted.
# A file "should hold secrets" when it declares `kind: Secret` or its name contains "secret" or its name ends in *.sops.yaml.
# Encrypted files carry a top-level `sops:` metadata key.
set -euo pipefail

status=0
for file in "$@"; do
  [[ -f "$file" ]] || continue
  # Ignor sops config file
  [[ "$(basename "$file")" == ".sops.yaml" ]] && continue

  if grep -qE '^kind:[[:space:]]*Secret[[:space:]]*$' "$file" || [[ "$(basename "$file")" == *secret* ]] || [[ "$(basename "$file")" =~ \.sops\.ya?ml$ ]]; then
    if ! grep -q '^sops:' "$file"; then
      echo "Not SOPS-encrypted: $file (run: sops --encrypt --in-place $file)" >&2
      status=1
    fi
  fi
done

exit "$status"
