#!/usr/bin/env bash
# Fake porting agent: exercises every loop mechanism (commits, overlay
# extraction, stash, all four validation targets) without an LLM.
set -euo pipefail
cat > /dev/null  # consume the prompt on stdin

NAME="${PORTREG_MODULE:-fake}"
VERSION="${PORTREG_VERSION:-0.0.0}"

cat > MODULE.bazel <<EOF
module(name = "${NAME}", version = "${VERSION}")
bazel_dep(name = "rules_shell", version = "0.4.0")
EOF
echo "${USE_BAZEL_VERSION:-9.1.1}" > .bazelversion

cat > BUILD.bazel <<'EOF'
load("@rules_shell//shell:sh_test.bzl", "sh_test")

genrule(
    name = "existing_full_build",
    outs = ["existing_out.txt"],
    cmd = "echo deterministic-artifact > $@",
)

genrule(
    name = "bazel_native_build",
    outs = ["native_out.txt"],
    cmd = "echo deterministic-artifact > $@",
)

sh_test(
    name = "existing_tests",
    srcs = ["fake_existing_tests.sh"],
)

sh_test(
    name = "build_parity",
    srcs = ["fake_parity_test.sh"],
    data = [
        ":bazel_native_build",
        ":existing_full_build",
    ],
)

sh_test(
    name = "fake_unit_test",
    srcs = ["fake_unit_test.sh"],
)

test_suite(
    name = "bazel_tests",
    tests = [":fake_unit_test"],
)
EOF

cat > fake_existing_tests.sh <<'EOF'
#!/usr/bin/env bash
echo "Executed 1 out of 1 tests (fake existing suite)"
EOF

cat > fake_parity_test.sh <<'EOF'
#!/usr/bin/env bash
cmp existing_out.txt native_out.txt
EOF

cat > fake_unit_test.sh <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

chmod +x fake_existing_tests.sh fake_parity_test.sh fake_unit_test.sh

git add MODULE.bazel .bazelversion BUILD.bazel fake_existing_tests.sh fake_parity_test.sh fake_unit_test.sh
git -c user.name=fake-porter -c user.email=fake@portreg commit -q -m "Add Bazel build with fake validation targets"

echo "leftover scratch work" > scratch.txt  # deliberately dirty: tests the stash path
echo "fake porter done"
