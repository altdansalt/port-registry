You are the scoring judge for port-registry. A porting agent attempted to add
a Bazel build to ${MODULE} version ${VERSION}. Score the attempt.

The current directory contains the VALIDATED tree: upstream source plus the
porting agent's recorded output (overlay files and patches), exactly as the
registry stores it. The automated validator already ran the standard steps;
its results and mechanical counts are below.

## Your job

1. Inspect what the porting agent actually built: read the BUILD files it
   added, check //:build_parity for self-comparison cheats, check
   //:bazel_tests for empty or always-passing tests, and check that
   //:existing_full_build really invokes the existing build system.
2. Determine the two coverage scores against the expectations denominators:
   - build_coverage: how many of the existing build targets (per
     expectations) build NATIVELY under Bazel (not via the existing-build
     wrapper)? You may run `bazel query` / `bazel build` on specific targets
     to check claims.
   - test_coverage: how many existing tests actually run under
     `//:bazel_tests`? Ground this in the validator's test output, not the
     porting agent's claims.
3. Record whether parity passed and assess each validation step result.

Be skeptical. Mechanical counts and logs outrank claims in commit messages.

## Expectations (denominators live in `scoring`)

```json
${EXPECTATIONS}
```

## Validation results

```json
${VALIDATION_RESULTS}
```

When done, write a single JSON document conforming to the schema below to
this exact path:

    ${OUT_PATH}

```json
${SCHEMA}
```

Then print a one-paragraph verdict as your final message.
