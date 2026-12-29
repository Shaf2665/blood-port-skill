---
name: rust-to-blood
description: Port Rust code (a function, a file, a module or a whole crate) to the Blood programming language. Use when asked to translate, convert, rewrite or port `.rs` files, Cargo crates or Rust snippets into `.blood` code, to finish or fix translator output, or when a Blood port fails to check and the cause is a Rust habit (lifetimes, `Result`, `impl` blocks, `dyn`, iterator chains, `usize`, `String`, `as` casts, macros).
---

# Rust to Blood

Blood is pre-alpha and changes between releases. Everything in this skill was checked against
**Blood 0.0.26**. Run `blood --version` first. If it is newer, trust the compiler and
`blood guide <topic>` over this file, and run `blood guide upgrading`.

This skill covers the translation. For general Blood work (packages, the CLI, `std` signatures)
use Blood's own skill at `skills/blood/SKILL.md` in the Blood repository, or `blood guide`.

## Workflow

1. **Assess.** Read the crate: `Cargo.toml` deps, `mod` tree, public API, tests. List what has no
   direct Blood equivalent (see [gaps.md](references/gaps.md)): `dyn Trait`, associated types,
   generic trait methods, macros, `unsafe`, `async`, `Rc<RefCell<T>>`, operator overloading,
   lazy iterator adapters stored in structs. Decide the replacement for each before writing code.
2. **Find Blood packages for crate deps.** `blood pkg search <kw>` (offline) and
   `blood map --sig 'std.*<kw>*'`. Common ones: `serde_json` -> `std.json` + `@derive(std.Json)`,
   `clap` -> `@derive(cli.Command)`, `regex` -> `regex`, `reqwest`/`axum` -> `http`,
   `rusqlite` -> `sql` + `sql.sqlite`, `rayon` -> `std.tasks.par_map`. Never hand-roll what exists.
3. **Set up.** `blood new <name> --lib` (or without `--lib` for a binary). One Rust module becomes
   one `.blood` file with `namespace crate_name.module`. There are no `use` statements: write full
   paths (`std.text.join`), except `@prelude` names (`Vec`, `Option`, `Result`, `Map`, `Set`, `Box`,
   `Eq`, `Ord`, `Hash`, `Ordering`, `NotFound`).
4. **Port bottom-up**, leaf modules first, in this order per module:
   types (structs, enums, error enums) -> free functions -> `impl` methods -> traits and impls ->
   tests. Port each Rust `#[test]` into a `test "..." { assert .. }` block in the same file as you
   go; they are your oracle.
5. **Translate with the tables** in [mapping.md](references/mapping.md). The rewrites below cause
   most failed checks.
6. **Verify after every file:** `blood test` (fast, incremental). When the module is done:
   `blood check` and `blood lint`. Fix lint warnings too; `silent_catch` and `unused_fails` usually
   point at a porting mistake.
7. **Cleaning up generated code** from a Rust-to-Blood translator works the same way: treat its
   output as a draft, fix each `TODO` with [gaps.md](references/gaps.md), and use
   [traps.md](references/traps.md) to decode its check failures.
8. **Report gaps honestly.** Anything ported with different behavior (overflow traps, `HashMap`
   order, panics that became failures) goes in a short list for the user.

## The rewrites that matter most

| Rust | Blood |
|---|---|
| `use foo::bar;` then `bar()` | no imports: `foo.bar()` (dots, never `::`) |
| `impl Account { fn deposit(&mut self, n: u64) }` | `pub fn Account.deposit(mut a: Account, n: u64)` |
| `&self` / `&mut self` / `self` | plain param / `mut a: T` / `move a: T` |
| `f(&x)`, `f(&mut x)`, `f(x)` (move) | `f(x)`, `f(mut x)`, `f(move x)` (dot calls add `mut` for you) |
| `let mut x = 0;` | `let x: u64 = 0` (`let` is already mutable; `let mut` is refused) |
| `fn f() -> Result<T, E>` | `fn f() -> T fails { E }`; `Err(e)` -> `fail e`; `Ok(v)` -> `v` |
| `Box<dyn Error>`, `From` impls for `?` | list every error type: `fails { IoError, Malformed }` |
| `.map_err(\|_\| E::Bad)?` | `f() catch { _ => fail .Bad }` or name the source error |
| `.unwrap_or(d)` on `Result`/`Option` | `f() ?? d` |
| `Some(x)`, `None`, `Ok(x)`, `Err(e)` | `.Some(x)`, `.None`, `.Ok(x)`, `.Err(e)` (leading dot) |
| `if let Some(v) = o` | `if o is .Some(v)` |
| `let Some(v) = o else { return };` | `let .Some(v) = o else { return }` |
| `usize`, `isize` | `u64`, `i64` (no `usize`) |
| `x as u64` | `x.to_u64()` (no `as`; narrowing wraps silently) |
| `String`, `&str`, `&'a str` | `str`; return `view str from { a, b }` for a borrowed result |
| `format!("{x} {}", y.z)` | `"$x ${y.z}"` (no `+` on `str`; use `s.push(t)`) |
| `\|x\| x + 1` | `{ x => x + 1 }`; trailing: `xs.map { x => x * 2 }` |
| `iter().map().filter().collect()` | `[f(x) for x in xs if cond]`, `.map`, `.filter`, `.fold`, `for` |
| `impl Display for T` | `impl std.Show for T { fn show(x: Self, mut s: str) { .. } }` |
| `#[derive(Debug, Clone, PartialEq, Hash, Default)]` | `@derive(Show, Eq, Hash, Default)`; never derive `Clone` (built in) |
| `#[derive(Copy)]` | `@derive(Copy)` |
| `Vec<Box<dyn Trait>>` | an `enum` with one variant per implementor (no `dyn` yet) |
| `fn longest<'a>(a: &'a str, ..) -> &'a str` | `fn longest(a: str, b: str) -> view str from { a, b }` |
| `std::fs`, `std::env`, `println!` | `needs { std.sys.Fs }`, `needs { std.sys.Env }`, `std.sys.Stdio.write_out(..)?` |
| `#[test] fn t() { assert_eq!(a, b) }` | `test "t" { assert a == b }` |
| `panic!`, `unwrap()` on bad input | `fail SomeError { .. }`; reserve traps for bugs |

Most rows are exercised in [`examples/`](examples/), a Blood package whose 35 tests pass on 0.0.26.

## Signatures

Return type first, then `needs`, then `fails`:

```blood
pub fn load(path: str) -> Config needs { std.sys.Fs } fails { std.sys.IoError, std.Malformed } {
    let text = std.sys.Fs.read_text(path)?
    ..
}
```

`needs { .. }` lists the outside services the body uses (files, clock, env, stdout, tasks).
That is how Blood replaces Rust's direct `std::fs` calls, and it is why tests need no temp
directories: `provide { std.sys.MemFs } { .. }` swaps in an in-memory file system. See
[`examples/io.blood`](examples/io.blood).

## Where to look

| Need | Read |
|---|---|
| Full Rust -> Blood tables (types, ownership, errors, traits, collections, strings, std, concurrency, testing) | [references/mapping.md](references/mapping.md) |
| Rust features with no Blood equivalent, and what to write instead | [references/gaps.md](references/gaps.md) |
| Errors you will hit while porting, with the fix | [references/traps.md](references/traps.md) |
| A whole crate ported item by item | [`examples/rust/loglens.rs`](examples/rust/loglens.rs) -> [`examples/loglens.blood`](examples/loglens.blood) |
| One topic at a time | `examples/{structs,enums,errors,traits,collections,strings,numbers,ownership,gaps,io,concurrency}.blood` |
| Exact `std` signatures | `blood guide std`, `blood map --sig 'std.text.*'`, `blood show --docs SYM` |

## Done means

- `blood check`, `blood test` and `blood lint` pass with zero findings.
- Every Rust test has a Blood test that asserts the same behavior.
- The user has a list of behavior differences and of any Rust feature you replaced with a
  different design.
