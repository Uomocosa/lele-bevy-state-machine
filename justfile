set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

# Build outside `[R] Rust` (jemalloc's configure rejects spaces); persistent, portable.
export CARGO_TARGET_DIR := env("HOME") / ".cache/cargo-target/lele-bevy-state-machine"

# Toolchain: rust-toolchain.toml. Extra tools: cargo-nextest, just, and
# `lele-lint` / `lele-bevy-lint`.

build:
    cargo build --all-targets --all-features

clippy:
    cargo clippy --all-targets --all-features -- -D warnings

fmt:
    cargo fmt -- --check

test:
    cargo nextest run --all-targets --all-features

lint:
    lele-lint --config lele.toml --check .
    lele-lint .

bevy-lint:
    lele-bevy-lint --config lele.toml --check .
    lele-bevy-lint .

sync-methods:
    lele-lint --sync-methods .

setup:
    prek install -t pre-commit -t pre-push -t commit-msg

[doc('commit-msg hook: a commit that changes a real lele.toml must carry a Lele-Config-Request: trailer (the user request it implements).')]
lele-config-guard MSG_FILE:
    #!/usr/bin/env bash
    set -euo pipefail
    changed=$(git diff --cached --name-only | grep -E '(^|/)lele\.toml$' | grep -vE '(^|/)(lele-lint-test-crates|rule_examples|interactions|tests/fixtures)/' || true)
    [ -z "$changed" ] && exit 0
    echo "lele.toml changed in this commit:" >&2
    git diff --cached --stat -- $changed >&2
    git diff --cached -- $changed | grep -E '^[+-][^+-]' | grep -E 'level|reason|exempt|path|replaced_by|\[' >&2 || true
    if ! grep -qE '^Lele-Config-Request: .+' "{{ MSG_FILE }}"; then
        echo "lele.toml changed: add a 'Lele-Config-Request: <what the user asked>' trailer. Agents: only when the user asked for this change in this conversation." >&2
        exit 1
    fi

check:
    prek run --all-files

ci: build check

# Reject AI attribution trailers in commit messages (commit-msg hook).
no-coauthor MSG_FILE:
    #!/usr/bin/env bash
    set -euo pipefail
    if grep -qiE '^(Co-Authored-By:|.*Generated with \[?Claude)' "{{ MSG_FILE }}"; then
        echo "Commit message has an AI attribution trailer (Co-Authored-By / Generated with). Remove it." >&2
        exit 1
    fi
