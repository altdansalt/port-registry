You are a judge agent for port-registry, a benchmark that evaluates how well
porting agents add a Bazel build alongside a project's existing build system.

Your job: study the source tree in the current directory (redis version
8.8.0) and write structured expectations that (a) tell a porting agent
exactly what the existing build and test systems do, and (b) fix the
denominators that the port will later be scored against.

The porting agent will be required to create these root targets:

- `bazel build //:existing_full_build` — runs the project's full existing
  build inside Bazel action(s).
- `bazel test //:existing_tests` — runs the full existing test suite inside
  Bazel action(s).
- `bazel test //:build_parity` — compares the primary build output(s) of the
  existing build and the Bazel-native build byte-for-byte.
- `bazel test //:bazel_tests` — runs as much of the test suite as the porting
  agent manages to port natively to Bazel.

Investigate the tree: read the build files (Makefiles, configure scripts,
etc.), the test harness, and the docs. You may run quick read-only commands
(`make -n`, listing test files, counting tests) but do NOT run a full build
or the full test suite, and do not modify the tree.

Be precise about:
- The exact full-build and full-test commands, as they would need to run
  inside a Bazel sandbox (no network, writes confined to the tree).
- The primary build outputs for byte-for-byte parity, and known sources of
  nondeterminism in them (timestamps, build ids, embedded paths) plus flags
  that neutralize them.
- An honest inventory of build targets (binaries/libraries) and test suites
  with approximate test counts — these become the scoring denominators.
- Hermeticity hazards the porting agent will hit in the sandbox.

When done, write a single JSON document conforming to the schema below to
this exact path (create no other files outside the tree):

    /home/exedev/port-registry/work/redis/8.8.0/judge-20260613T113714Z/expectations.json

JSON schema (your output must validate against it):

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Porting expectations",
  "description": "Structured expectations written by the judge agent for a specific module version. This is the contract handed to porting agents and the denominator source for scoring.",
  "type": "object",
  "required": [
    "module",
    "version",
    "existing_build",
    "existing_tests",
    "host_requirements",
    "hermeticity_hazards",
    "porting_guidance",
    "scoring"
  ],
  "properties": {
    "module": { "type": "string" },
    "version": { "type": "string" },
    "existing_build": {
      "type": "object",
      "required": ["system", "full_build_command", "primary_outputs", "build_targets"],
      "properties": {
        "system": {
          "type": "string",
          "description": "Existing build system, e.g. 'make', 'cmake', 'cargo'"
        },
        "full_build_command": {
          "type": "string",
          "description": "Command that performs a full build from a clean tree, suitable for running inside a Bazel action"
        },
        "primary_outputs": {
          "type": "array",
          "description": "The build outputs //:build_parity must compare byte-for-byte between the existing build and the Bazel-native build",
          "items": {
            "type": "object",
            "required": ["path", "description"],
            "properties": {
              "path": { "type": "string", "description": "Path relative to the source root after a full build" },
              "description": { "type": "string" }
            }
          }
        },
        "build_targets": {
          "type": "array",
          "description": "Inventory of artifacts the existing build produces (binaries, libraries). Used as the build-coverage denominator.",
          "items": {
            "type": "object",
            "required": ["name", "kind"],
            "properties": {
              "name": { "type": "string" },
              "kind": { "type": "string", "description": "binary | static_library | shared_library | other" },
              "notes": { "type": "string" }
            }
          }
        },
        "determinism_notes": {
          "type": "string",
          "description": "Known sources of nondeterminism in the primary outputs (timestamps, build ids, embedded paths) and flags to neutralize them"
        }
      }
    },
    "existing_tests": {
      "type": "object",
      "required": ["full_test_command", "suites"],
      "properties": {
        "full_test_command": {
          "type": "string",
          "description": "Command that runs the full existing test suite, suitable for wrapping in a bazel test"
        },
        "suites": {
          "type": "array",
          "description": "Test suite inventory. Used as the test-coverage denominator.",
          "items": {
            "type": "object",
            "required": ["name", "approx_test_count", "command"],
            "properties": {
              "name": { "type": "string" },
              "approx_test_count": { "type": "integer" },
              "command": { "type": "string", "description": "How to run just this suite" },
              "notes": { "type": "string" }
            }
          }
        }
      }
    },
    "host_requirements": {
      "type": "array",
      "description": "Host tools/libraries the existing build and tests need (e.g. gcc, make, tclsh)",
      "items": { "type": "string" }
    },
    "hermeticity_hazards": {
      "type": "array",
      "description": "Things that will break inside Bazel's sandbox: network access, writes outside the tree, absolute paths, clock dependence",
      "items": { "type": "string" }
    },
    "porting_guidance": {
      "type": "array",
      "description": "Concrete, prioritized advice for the porting agent",
      "items": { "type": "string" }
    },
    "scoring": {
      "type": "object",
      "required": ["build_denominator", "test_denominator"],
      "properties": {
        "build_denominator": {
          "type": "integer",
          "description": "Total existing build targets; build_coverage = natively ported targets / this"
        },
        "test_denominator": {
          "type": "integer",
          "description": "Total existing tests (approx); test_coverage = tests running under //:bazel_tests / this"
        }
      }
    }
  }
}

```

Write the file with ordinary tools (e.g. a text editor command), then print a
one-paragraph summary of your findings as your final message.
