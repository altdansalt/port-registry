# port-registry

A Bazel-registry-shaped benchmark for **porting agents**: LLM agents that add
a Bazel build and test suite alongside a project's existing build system.
Every attempt is recorded as an immutable **run**, so agent/model/prompt
changes can be compared over time.

```
modules/<name>/<version>/runs/<run_id>/
```

## Layout

The registry follows [Bazel Central Registry](https://github.com/bazelbuild/bazel-central-registry)
file formats wherever they fit (`bazel_registry.json`, `metadata.json`,
`source.json`, `presubmit.yml`), but runs are **data, not consumable module
versions** — nothing here is meant to be a `bazel_dep`.

```
modules/redis/
  metadata.json              BCR-style module metadata
  expectations/v1/           judge-written expectations (versioned, run-independent)
    expectations.json        the contract handed to porting agents + scoring denominators
    judge.json               provenance: harness, model, port-registry SHA
    prompt.md, trace.jsonl.gz
  validation/v1/             validation steps + scoring queries (versioned, run-independent)
  8.8.0/
    source.json              upstream archive: url, SRI integrity, strip_prefix
    runs/<run_id>/
      run.json               provenance + outcome summary
      module/                the output, in registry-entry form:
        MODULE.bazel           agent's module file
        source.json            upstream + overlay map + patches
        overlay/               files the agent ADDED (BUILD files etc.)
        patches/port.patch     diffs to files the agent MODIFIED
        presubmit.yml          the standard validation matrix
      trace.jsonl.gz         full agent trace (claude stream-json)
      results/
        validation.json      per-step status + mechanical counts
        logs/                bazel output per step
        score.json           judge score, score-trace.jsonl.gz
```

## The loop

```sh
tools/portreg add-module redis 8.8.0 --url https://github.com/redis/redis/archive/refs/tags/8.8.0.tar.gz
tools/portreg judge redis 8.8.0                  # sonnet writes expectations/vN
tools/portreg run   redis 8.8.0                  # haiku ports, then validate + score
tools/portreg list
```

1. **judge** — extracts the upstream archive, runs a judge agent
   (default `claude-sonnet-4-6`) that inventories the existing build/test
   systems and writes `expectations.json`
   (schema: `tools/schemas/expectations.schema.json`). The inventory fixes
   the scoring denominators.
2. **port** — extracts a fresh tree, makes a baseline git commit, and runs the
   porting agent (default `claude-haiku-4-5-20251001`) with the expectations
   inlined. The agent must commit as it goes and leave the tree clean; the
   loop stashes anything dirty (recorded as `stash_created`, excluded from
   the output). Added files become `module/overlay/`, modified files become
   `module/patches/port.patch`.
3. **validate** — re-materializes the tree **from the recorded artifact**
   (upstream archive + patches + overlay), proving the run is self-contained,
   then runs the module's validation steps (`modules/<name>/validation/vN/`):
   - `bazel build //:existing_full_build` — full existing build inside Bazel action(s)
   - `bazel test //:existing_tests` — full existing test suite inside Bazel
   - `bazel test //:build_parity` — primary outputs byte-for-byte: existing vs Bazel-native build
   - `bazel test //:bazel_tests` — the natively-ported test suite
   Failures are signal, not errors — `build_parity` is expected to fail until
   ports get good at determinism.
4. **score** — a scoring judge inspects the validated tree, the validation
   results, and mechanical counts (bazel query, test summaries), and scores
   build coverage and test coverage against the expectations denominators,
   flagging cheats (self-comparing parity tests, always-pass test targets).

Agents run headless through the exe.dev LLM gateway
(`ANTHROPIC_BASE_URL=http://169.254.169.254/gateway/llm/anthropic`,
`ANTHROPIC_API_KEY=implicit`).

## Testing the loop without an LLM

Every agent step takes `--agent-cmd`, and `tools/test/` has fake agents that
exercise all the machinery (commits, overlay/patch extraction, stash, all
four validation targets) in under a minute:

```sh
tools/portreg judge redis 8.8.0 --agent-cmd 'bash tools/test/fake-judge.sh'
tools/portreg run   redis 8.8.0 --agent-cmd 'bash tools/test/fake-porter.sh' \
                                --no-score
tools/portreg score redis 8.8.0 <run_id> --agent-cmd 'bash tools/test/fake-score.sh'
```

## Provenance

Every run records: harness name+version (`claude --version`), model,
`port_registry_commit` (+dirty flag) of this repo at run time, the
expectations and validation refs used, the agent's commits, exit status, and
full traces. Expectations and validation configs are versioned per module
*outside* runs so they can evolve without rewriting history.
