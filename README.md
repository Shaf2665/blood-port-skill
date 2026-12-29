<h1 align="center">
  <img src="assets/logo.png" alt="rust-to-blood" width="720">
</h1>

<p align="center">
  <a href="https://github.com/Shaf2665/blood-port-skill/actions/workflows/verify.yml"><img src="https://github.com/Shaf2665/blood-port-skill/actions/workflows/verify.yml/badge.svg" alt="verify"></a>
  <img src="https://img.shields.io/badge/Blood-0.0.26-b3122e" alt="tested on Blood 0.0.26">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license">
</p>

An agent skill that teaches coding agents (Claude Code, Codex, Cursor, GitHub Copilot, OpenCode,
Gemini CLI, Windsurf and anything else that reads files) to **port Rust code to [Blood](https://github.com/anomalyco/blood)**,
the new systems language from the OpenCode team.

Blood looks familiar to a Rust developer, but most Rust habits fail its checker: there are no
imports, no lifetimes, no `usize`, no `as`, no `dyn`, no inherent `impl` blocks and no `Result`
return types. Agents that know Rust well make the same mistakes over and over. This skill gives them the
mapping, the gaps and the traps, plus a test-backed workflow.

> [!WARNING]
> Blood is early **pre-alpha** and changes between releases with no backward compatibility.
> This skill was written and tested against **Blood 0.0.26**. If your `blood --version` is newer,
> run `scripts/verify.sh` with `BLOOD_TOOLCHAIN=local` and expect some rows to need updating.

## What's inside

```
assets/logo.svg, logo.png    the repo logo
install.sh                   installs the skill for every agent you use (user-wide or per project)
adapters/                    AGENTS.md block, Cursor rule and Copilot instructions file
scripts/verify.sh            checks, lints and tests every example
skills/rust-to-blood/
├── SKILL.md                 workflow + the rewrites that cause most failed checks
├── references/
│   ├── mapping.md           Rust -> Blood tables: types, methods, errors, traits, ownership,
│   │                        strings, collections, iterators, std, concurrency, testing
│   ├── gaps.md              Rust features with no Blood equivalent, and what to write instead
│   └── traps.md             compiler errors a Rust habit causes, with the fix
└── examples/                a Blood package; every example has passing tests on 0.0.26
    ├── structs.blood        impl blocks, &self / &mut self / self, generic structs
    ├── enums.blood          match, if let, let-else, matches!, Option combinators
    ├── errors.blood         Result -> fails rows, ?, map_err, unwrap_or, catch
    ├── traits.blood         traits, bounds, default methods, dyn -> enum, Display -> Show
    ├── collections.blood    Vec, HashMap, HashSet, iterator chains, impl Iterator, serde_json
    ├── strings.blood        format!, push_str, split, find, parse, slicing
    ├── numbers.blood        usize, as casts, overflow, tuples, consts, loops
    ├── ownership.blood      borrows, moves, lifetimes, Box, recursive enums, mem::take
    ├── gaps.blood           struct<'a>, Rc<RefCell> graph -> arena, Box<dyn Fn> -> fn pointer
    ├── io.blood             std::fs, env vars, println!, tests without temp files
    ├── concurrency.blood    rayon, thread::scope, atomics, channels
    ├── loglens.blood        a whole Rust file ported item by item
    └── rust/loglens.rs      the Rust original (with its own passing tests)
```

A taste of the mapping:

| Rust | Blood |
|---|---|
| `impl Account { fn deposit(&mut self, n: u64) }` | `pub fn Account.deposit(mut a: Account, n: u64)` |
| `fn parse(s: &str) -> Result<u16, ParseError>` | `fn parse(s: str) -> u16 fails { ParseError }` |
| `.map_err(\|_\| ParseError::Bad)?` | `catch { std.Malformed { .. } => fail .Bad }` |
| `fn longest<'a>(a: &'a str, b: &'a str) -> &'a str` | `fn longest(a: str, b: str) -> view str from { a, b }` |
| `Vec<Box<dyn Shape>>` | an `enum` with one variant per shape |
| `v.par_iter().map(f).collect()` | `std.tasks.par_map(v) { x => f(x) }` |
| `tempfile` in tests | `provide { std.sys.MemFs } { .. }` |

## Install

The skill is the `skills/rust-to-blood` folder in the open [Agent Skills](https://agentskills.io)
format (`SKILL.md` + references + examples). It is plain Markdown and Blood code, with no
runtime, no Python and no MCP server, so it works in any agent that can read files.

**One command, every agent you use:**

```sh
git clone https://github.com/Shaf2665/blood-port-skill && cd blood-port-skill
./install.sh                         # user-wide: Claude Code, Codex, Cursor, Copilot, OpenCode
./install.sh --project ~/code/myapp  # or into one project, with Cursor and Copilot rule files
```

`./install.sh --agent claude,cursor` limits it to some agents, `--agents-md` also adds a short
block to the project's `AGENTS.md`, and `--dry-run` shows what it would do.

**Or copy the folder yourself:**

| Agent | User-wide | One project | Also add (optional) |
|---|---|---|---|
| Claude Code | `~/.claude/skills/` | `.claude/skills/` | |
| OpenAI Codex (CLI, IDE) | `~/.agents/skills/` | `.agents/skills/` | |
| Cursor | `~/.agents/skills/` or `~/.cursor/skills/` | `.agents/skills/` or `.cursor/skills/` | [`adapters/cursor/rust-to-blood.mdc`](adapters/cursor/rust-to-blood.mdc) in `.cursor/rules/` |
| GitHub Copilot (CLI, cloud agent, VS Code) | `~/.copilot/skills/` | `.github/skills/` | [`adapters/copilot/rust-to-blood.instructions.md`](adapters/copilot/rust-to-blood.instructions.md) in `.github/instructions/` |
| OpenCode and other `.agents/skills` readers | `~/.agents/skills/` | `.agents/skills/` | |
| Windsurf, Gemini CLI, Aider, Zed, Cline and anything else | | copy the skill to `.agents/skills/` | paste [`adapters/AGENTS.md`](adapters/AGENTS.md) into `AGENTS.md`, `GEMINI.md`, `CONVENTIONS.md` or your rules file |

VS Code also reads `.claude/skills/` and `.agents/skills/`, so if you install in several places it
may list the skill more than once. That is harmless.

**With the `skills` CLI:** `npx skills add Shaf2665/blood-port-skill`

Then ask your agent something like *"Port src/parser.rs to Blood"*, or name the skill
(`/rust-to-blood` in Claude Code, `$rust-to-blood` in Codex).

You also need the Blood toolchain (Linux x86-64/arm64 or macOS on Apple Silicon):

```sh
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
```

This skill complements Blood's own general skill (`skills/blood/SKILL.md` in the Blood repo),
which covers packages, the CLI and the standard library. Install both for the best results.

## How it compares

Blood is only weeks old, and several porting projects already exist. Most are tools;
this is a skill your agent reads.

| | rust-to-blood (this) | Translators ([blood-anything](https://github.com/cmdr-chara/blood-anything), [paint2blood](https://github.com/haalp/paint2blood)) | Migration workflow ([rewrite-in-blood](https://github.com/ducks/rewrite-in-blood)) | Side-by-side guide ([FrancescoXX/rust-to-blood](https://github.com/FrancescoXX/rust-to-blood)) |
|---|---|---|---|---|
| What it is | Rust -> Blood knowledge your agent follows while writing idiomatic Blood | programs that generate Blood and compare it with the original | a CLI plus short process skills (plan, verify, report) | 12 examples for people to read |
| Setup | copy a folder | Python or Node, Rust (nightly for crates), their CLI | Rust build of their CLI | none |
| Works in | any agent that reads files | their CLI or MCP server | agents with skills, plus their CLI | not an agent skill |
| Rust -> Blood mapping tables | about 180 rows across 12 areas | built into the translator | none | one cheat sheet |
| Designs for Rust features Blood lacks (`dyn`, `Rc<RefCell>`, `struct<'a>`, `async`, macros, operator overloading) | yes, each with a tested example | left as TODOs or stubs | general advice | some |
| Compiler errors from Rust habits, with fixes | yes, real 0.0.26 messages | no | no | no |
| Tested Blood version | 0.0.26 (latest) | 0.0.23 / 0.0.25 | 0.0.23 | 0.0.25 |

They work well together: let a translator do the bulk, then have your agent use this skill to
finish the TODOs and make the result idiomatic.

## Verify

```sh
scripts/verify.sh
```

It runs `blood check`, `blood lint` and a fresh `blood test` over the examples, and compiles and
tests the Rust original with `rustc` when it's installed. On Blood 0.0.26: 33 Blood tests pass,
0 lint findings, and the 3 Rust tests pass. The examples pin `toolchain: "0.0.26"`; set
`BLOOD_TOOLCHAIN=local` to try your installed version.

## Keeping it current

Blood moves fast. After each Blood release, run `scripts/verify.sh` with the new compiler, fix
what breaks, and re-check the "Not here yet" list in `blood guide traps`. Rows marked **(ex)** in
`mapping.md` are backed by a test, so a broken row shows up as a failing test. Issues and pull
requests with new mappings or traps are welcome; include a Blood example with a test.

## License

MIT. See [LICENSE](LICENSE). Blood itself is MIT licensed by its authors; this project is not
affiliated with Anomaly or the Blood project.
