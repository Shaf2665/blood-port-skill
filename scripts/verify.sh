#!/bin/sh
# Checks every example in the skill against the installed Blood compiler.
# Usage: scripts/verify.sh   (from the repository root)
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
examples="$root/skills/rust-to-blood/examples"

command -v blood >/dev/null || { echo "blood not found on PATH: https://github.com/anomalyco/blood#get-started" >&2; exit 1; }
echo "== $(blood --version)"

cd "$examples"
# The examples pin the toolchain they were written for; set BLOOD_TOOLCHAIN=local to try yours.
echo "== blood check";  blood check
echo "== blood lint";   blood lint
echo "== blood test";   BLOOD_NO_VERDICT_CACHE=1 blood test

if command -v rustc >/dev/null; then
    echo "== rustc --test examples/rust/loglens.rs"
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    rustc --edition 2021 --test rust/loglens.rs -o "$tmp/loglens" >/dev/null
    "$tmp/loglens" -q
else
    echo "== rustc not found; skipped the Rust original"
fi
echo "== install.sh into a temporary home and project"
inst=$(mktemp -d)
HOME="$inst/home" sh "$root/install.sh" >/dev/null
mkdir -p "$inst/proj"
HOME="$inst/home" sh "$root/install.sh" --project "$inst/proj" --agents-md >/dev/null
for f in home/.claude/skills home/.agents/skills home/.copilot/skills proj/.claude/skills proj/.agents/skills proj/.github/skills; do
    [ -f "$inst/$f/rust-to-blood/SKILL.md" ] || { echo "install.sh missed $f" >&2; exit 1; }
done
[ -f "$inst/proj/.cursor/rules/rust-to-blood.mdc" ] && [ -f "$inst/proj/.github/instructions/rust-to-blood.instructions.md" ] && grep -q "Porting Rust to Blood" "$inst/proj/AGENTS.md"
rm -rf "$inst"
echo "== all checks pass"
