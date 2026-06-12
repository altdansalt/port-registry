#!/usr/bin/env bash
# Fake scoring judge: writes a minimal valid score.json to $PORTREG_OUT_PATH.
set -euo pipefail
cat > /dev/null  # consume the prompt on stdin

cat > "${PORTREG_OUT_PATH}" <<EOF
{
  "build_coverage": {"numerator": 1, "denominator": 1, "notes": "fake"},
  "test_coverage": {"numerator": 1, "denominator": 1, "notes": "fake"},
  "parity": true,
  "summary": "fake score for loop testing"
}
EOF
echo "fake score done"
