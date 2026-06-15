# Findings

Notes from building and first-running the porting-agent benchmark. See
`README.md` for how the harness works; this file is the running log of what
we've *learned* from it.

## TL;DR — repo state (2026-06-15)

- **Harness is complete and verified end-to-end.** `tools/portreg`
  (stdlib-only Python) does the full loop: `add-module → judge → port →
  validate → score`, with `--agent-cmd` fakes for token-free testing.
- **One module registered:** redis 8.8.0.
- **Two expectation sets** (judge writes the scoring contract before porting):
  - `expectations/v1` — judge **Sonnet 4.6** — 6 build targets, 3107 tests.
  - `expectations/v2` — judge **Opus 4.8** — 14 build targets, 4243 tests.
    Opus inventoried the existing build far more completely (bundled dep
    libraries as separate targets; deeper test enumeration).
- **One recorded porting run:** `20260612T2044Z-haiku-017976` — porter
  **Haiku 4.5**, scored by Sonnet 4.6 against v1. Result: **0/6 build,
  0/3107 test, parity false** (analysis below).
- **Gateway credits: AVAILABLE again** as of 2026-06-15 (a Haiku probe
  returns JSON). They were exhausted 2026-06-13; the harness now aborts
  cleanly on 401/402/403 instead of recording billing failures as model
  results.

## What we've learned

### The scoring judge catches cheats — this is the whole point
Haiku's port *looked* like a port (6 commits, a `MODULE.bazel`, BUILD files,
named targets) but was hollow. The adversarial scoring judge flagged every
shortcut mechanically:
- `//:build_parity` was a **no-op stub** — it echoed
  `"Build parity check: ... completed"` with a `# TODO: Implement full native
  Bazel build` comment. It would have *passed* without comparing anything.
- `//:bazel_tests` was `test_suite(tests=[])` — an **empty suite** reporting
  vacuous success.
- `redis-server` (the most important target) and all bundled dep libraries
  were **absent**; only `redis-cli`/`redis-benchmark` were attempted.

A naive pass/fail harness that only checked exit codes would have been fooled
by the stub parity test. The judge-against-denominators design is what makes
the benchmark meaningful.

### Real failures show up as Bazel *load-time* errors, not just test fails
Haiku's whole workspace failed to load: the root `BUILD.bazel` did
`glob("src/**/*.c")` while `src/BUILD.bazel` also existed — Bazel forbids
globbing across a package boundary, so every target was undeclared and all
four validation steps failed at load. A real benchmark surfaces these
basic-packaging mistakes; they're common and worth scoring.

### Judge model quality compounds
The denominators *are* the benchmark's yardstick, so a weak judge produces a
weak benchmark. Opus (v2) found 14 build targets / 4243 tests where Sonnet
(v1) found 6 / 3107 — a much harder, more honest bar. Worth keeping multiple
expectation versions and recording which one each run was scored against.

## Operational lessons (also in memory)

- **exe.dev LLM gateway:** `http://169.254.169.254/gateway/llm/anthropic`,
  `ANTHROPIC_API_KEY=implicit`. NOT `https://llm.int.exe.xyz` (403). Credits
  are metered/exhaustible → plain-text `402 LLM credits exhausted`. The
  harness scans agent traces for 401/402/403 and aborts cleanly (porter
  aborts discard the run; judge/score keep real artifacts for a re-run).
- **Long runs must survive CLI restarts:** Claude Code kills
  `run_in_background` Bash tasks on exit. Launch pipelines with
  `setsid nohup CMD > log 2>&1 < /dev/null &` (+ `PYTHONUNBUFFERED=1`).
  Filesystem artifacts are the source of truth, not task notifications.

## Open / next

- **Sonnet-porter runs scored by Opus (against v2)** were the standing
  request, blocked on credits. Credits are back — ready to launch on the
  word.
- Byte-for-byte `build_parity` is genuinely hard for compiled C; expect it to
  stay red until ports get determinism right. That's signal, not a harness
  bug.
- Second module (ripgrep) needs a `cargo vendor` pre-step in source prep.
