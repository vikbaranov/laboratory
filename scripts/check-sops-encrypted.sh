#!/usr/bin/env bash
# Fails if a file that should hold secrets is not SOPS-encrypted.
# YAML: a file "should hold secrets" when it declares `kind: Secret` or its name contains "secret" or its name ends in *.sops.yaml.
#       Encrypted YAML files carry a top-level `sops:` metadata key.
# dotenv: every *.sops.env file must be encrypted. Encrypted dotenv files carry a `sops_mac=` line.
set -euo pipefail

status=0
for file in "$@"; do
  [[ -f "$file" ]] || continue
  name="$(basename "$file")"
  # Ignore sops config file
  [[ "$name" == ".sops.yaml" ]] && continue

  if [[ "$name" == *.sops.env ]]; then
    if ! grep -q '^sops_mac=' "$file"; then
      echo "Not SOPS-encrypted: $file (run: sops encrypt --in-place $file)" >&2
      status=1
    fi
    continue
  fi

  if grep -qE '^kind:[[:space:]]*Secret[[:space:]]*$' "$file" || [[ "$name" == *secret* ]] || [[ "$name" =~ \.sops\.ya?ml$ ]]; then
    if ! grep -q '^sops:' "$file"; then
      echo "Not SOPS-encrypted: $file (run: sops --encrypt --in-place $file)" >&2
      status=1
    fi
  fi
done

exit "$status"
