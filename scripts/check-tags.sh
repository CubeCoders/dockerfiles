#!/usr/bin/env bash
# Fails unless the manifest publishes exactly the 26 AMP2 tag names.
set -euo pipefail

MANIFEST="${1:-images.json}"
EXPECTED=$(LC_ALL=C sort <<'EOF'
debian
latest
debian-12
ubuntu
ubuntu-24.04
java-lts
java
java-25
python-3
python3
python-3.11
python-3.12
python-3.13
python-3.14
python-3.15
mono-latest
mono
wine-common
wine-stable
wine
wine-10-stable
wine-devel
wine-staging
wine-11-stable
postgresql
redis
EOF
)
ACTUAL=$(jq -r '.images[] | .tag, (.aliases // [])[]' "$MANIFEST" | LC_ALL=C sort) || { echo "check-tags: cannot read $MANIFEST" >&2; exit 1; }

DIFF=$({
  comm -23 <(echo "$EXPECTED") <(echo "$ACTUAL") | sed 's/^/missing: /'
  comm -13 <(echo "$EXPECTED") <(echo "$ACTUAL") | sed 's/^/extra: /'
})

if [[ -n "$DIFF" ]]; then
  echo "$DIFF"
  exit 1
fi
