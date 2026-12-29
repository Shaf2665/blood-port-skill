#!/bin/sh
# Installs the rust-to-blood skill for your coding agents.
#
#   ./install.sh                      user-wide, for every supported agent
#   ./install.sh --agent claude,codex user-wide, for some agents
#   ./install.sh --project DIR        into one project (skill folders + rule files)
#   ./install.sh --project DIR --agents-md   also add a short block to DIR/AGENTS.md
#
# Agents and where the skill goes (user-wide | project):
#   claude    Claude Code                      ~/.claude/skills   | .claude/skills
#   codex     Codex CLI and IDE extension      ~/.agents/skills   | .agents/skills
#   cursor    Cursor (also reads .agents)      ~/.agents/skills   | .agents/skills + .cursor/rules/*.mdc
#   copilot   GitHub Copilot (CLI, cloud, VS Code) ~/.copilot/skills | .github/skills + .github/instructions
#   opencode  OpenCode, Gemini CLI and other .agents/skills readers  ~/.agents/skills | .agents/skills
#
# Options: --force overwrites an existing copy; --link symlinks instead of copying (user-wide only);
# --dry-run prints what would happen.
set -eu

repo_url="https://github.com/Shaf2665/blood-port-skill"
name="rust-to-blood"
agents="claude,codex,cursor,copilot,opencode"
project=""
force=0
link=0
dry=0
agents_md=0

usage() { sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [ $# -gt 0 ]; do
    case "$1" in
        --agent|--agents) [ $# -ge 2 ] || usage 1; agents="$2"; shift 2 ;;
        --project) [ $# -ge 2 ] || usage 1; project="$2"; shift 2 ;;
        --force) force=1; shift ;;
        --link) link=1; shift ;;
        --dry-run) dry=1; shift ;;
        --agents-md) agents_md=1; shift ;;
        -h|--help) usage 0 ;;
        *) echo "unknown option: $1" >&2; usage 1 ;;
    esac
done

# Find the skill next to this script, or fetch a fresh copy (for `curl ... | sh`).
here=$(cd "$(dirname "$0")" 2>/dev/null && pwd || echo "")
if [ -n "$here" ] && [ -f "$here/skills/$name/SKILL.md" ]; then
    src_root="$here"
else
    command -v git >/dev/null || { echo "git is needed to download the skill" >&2; exit 1; }
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    git clone --quiet --depth 1 "$repo_url" "$tmp/repo"
    src_root="$tmp/repo"
    [ "$link" -eq 0 ] || { echo "--link needs a local clone; copying instead" >&2; link=0; }
fi
src="$src_root/skills/$name"

run() { if [ "$dry" -eq 1 ]; then echo "would run: $*"; else "$@"; fi; }

place_skill() {  # $1 = skills directory
    dest="$1/$name"
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        if [ "$force" -eq 0 ]; then echo "skip   $dest (exists; --force to replace)"; return; fi
        run rm -rf "$dest"
    fi
    run mkdir -p "$1"
    if [ "$link" -eq 1 ] && [ -z "$project" ]; then run ln -s "$src" "$dest"; else run cp -R "$src" "$dest"; fi
    echo "skill  $dest"
}

place_file() {  # $1 = source file, $2 = destination file
    if [ -e "$2" ] && [ "$force" -eq 0 ]; then echo "skip   $2 (exists; --force to replace)"; return; fi
    run mkdir -p "$(dirname "$2")"
    run cp "$1" "$2"
    echo "rule   $2"
}

want() { case ",$agents," in *",$1,"*) return 0 ;; *) return 1 ;; esac; }
done_agents=""
once() { case " $done_agents " in *" $1 "*) return 1 ;; *) done_agents="$done_agents $1"; return 0 ;; esac; }

if [ -z "$project" ]; then
    base="${HOME:?HOME is not set}"
    want claude && once claude && place_skill "$base/.claude/skills"
    if want codex || want cursor || want opencode; then once agents && place_skill "$base/.agents/skills"; fi
    want copilot && once copilot && place_skill "$base/.copilot/skills"
else
    [ -d "$project" ] || { echo "no such project folder: $project" >&2; exit 1; }
    base=$(cd "$project" && pwd)
    want claude && once claude && place_skill "$base/.claude/skills"
    if want codex || want cursor || want opencode; then once agents && place_skill "$base/.agents/skills"; fi
    want cursor && place_file "$src_root/adapters/cursor/$name.mdc" "$base/.cursor/rules/$name.mdc"
    if want copilot; then
        place_skill "$base/.github/skills"
        place_file "$src_root/adapters/copilot/$name.instructions.md" "$base/.github/instructions/$name.instructions.md"
    fi
    if [ "$agents_md" -eq 1 ]; then
        if [ -f "$base/AGENTS.md" ] && grep -q "Porting Rust to Blood" "$base/AGENTS.md"; then
            echo "skip   $base/AGENTS.md (block already there)"
        elif [ "$dry" -eq 1 ]; then
            echo "would append the rust-to-blood block to $base/AGENTS.md"
        else
            { [ -f "$base/AGENTS.md" ] && printf '\n'; cat "$src_root/adapters/AGENTS.md"; } >> "$base/AGENTS.md"
            echo "block  $base/AGENTS.md"
        fi
    fi
fi

echo "Done. Start a new agent session, then ask it to port a Rust file to Blood."
command -v blood >/dev/null || echo "Note: the Blood toolchain isn't on PATH yet: https://github.com/anomalyco/blood#get-started"
