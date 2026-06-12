#!/usr/bin/env bash
# Fake judge agent: writes a minimal valid expectations.json to
# $PORTREG_OUT_PATH so the judge/score plumbing can be tested without an LLM.
set -euo pipefail
cat > /dev/null  # consume the prompt on stdin

cat > "${PORTREG_OUT_PATH}" <<EOF
{
  "module": "${PORTREG_MODULE}",
  "version": "${PORTREG_VERSION}",
  "existing_build": {
    "system": "make",
    "full_build_command": "make",
    "primary_outputs": [
      {"path": "src/out", "description": "fake primary output"}
    ],
    "build_targets": [
      {"name": "fake-binary", "kind": "binary"}
    ]
  },
  "existing_tests": {
    "full_test_command": "make test",
    "suites": [
      {"name": "fake-suite", "approx_test_count": 1, "command": "make test"}
    ]
  },
  "host_requirements": ["gcc", "make"],
  "hermeticity_hazards": ["none, this is fake"],
  "porting_guidance": ["this is a fake expectations file for loop testing"],
  "scoring": {"build_denominator": 1, "test_denominator": 1}
}
EOF
echo "fake judge done"
