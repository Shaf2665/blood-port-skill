# Rust features with no direct Blood equivalent

Checked against Blood 0.0.26. Blood's own list of missing features is in `blood guide traps`
under "Not here yet"; re-read it after each Blood release, because items move off it.

For each gap: what to write instead, and whether behavior changes. Rows marked **(ex)** have a
passing example in [`../examples/`](../examples/).

## Lifetimes

Blood has no lifetime syntax. The checker tracks where each view comes from.

- `fn f<'a>(a: &'a str, b: &'a str) -> &'a str` -> `fn f(a: str, b: str) -> view str from { a, b }`.
  **(ex ownership)**
- `struct Parser<'a> { input: &'a str }` -> a `view str` field, and a constructor whose return
  type says `from { input }`. **(ex gaps)**
- A view cannot outlive the value it borrows from. If the Rust code relies on `'static` data
  living forever, store an owned `str` instead (`.clone()` or `.to_owned()`).

## `dyn Trait`, trait objects, `Box<dyn Fn>`

`dyn` parses but fails `unsupported_type`. Pick one:

1. **Closed set of types -> `enum`.** One variant per implementor and a `match` in the trait impl.
   This is the default choice. **(ex traits)**
2. **Open set, chosen at the edges -> `service` + `layer`.** Declare `service Storage { fn get(k: str) -> str; }`,
   write one `layer` per backend, and `provide` the one you want in `main` or a test. Good for
   plugin-style or test-double code.
3. **Static dispatch -> generics.** `fn f<T: Trait>(x: T)` when callers know the type.

`Box<dyn Fn(u64) -> bool>` stored in a struct:

- A function with no captures can be stored as `fn(u64) -> bool`. **(ex gaps)**
- Capturing closures are second-class: pass them straight into calls, never store them.
  Move the captured data into the struct and store a plain `fn` that takes it as a parameter.

## Associated types and generic trait methods

- `trait Iterator { type Item; }` -> a trait type parameter: `std.Iter<T>`. **(ex collections)**
- A trait method with its own type parameters (`fn map<U>(&self, ..)`) is not supported.
  Move the method to a generic free function or put the type parameter on the trait.
- Trait objects with generic methods have no port; redesign with an enum.

## Shared mutable ownership: `Rc`, `RefCell`, `Cell`, `Weak`

No hidden reference counting and no interior mutability in user code.

- **Graphs, trees with parent links, doubly linked lists -> an arena.** Store nodes in a
  `Vec`, refer to them by `u64` index. **(ex gaps)** This is also faster than the `Rc` version.
- **Shared read-only data -> pass a borrow.** Most `Rc<T>` in single-threaded Rust only exists
  to satisfy the borrow checker; a plain read parameter usually works in Blood.
- **Shared across threads -> `std.sync.Shared<T>`** (linear atomic RC), with
  `Shared.new_mutex` for mutation. It must be released explicitly.
- `Weak<T>` -> an index into the arena.

## Operator overloading

Only `==`/`!=` (via `Eq`) and `<`/`<=`/`>`/`>=` (via `Ord`) dispatch to user code. `impl Add`,
`Mul`, `Index`, `Neg` and the rest have no equivalent: write named methods (`a.add(b)`,
`m.at(i, j)`). Call sites change; update them all.

## Integer behavior

- No `usize`/`isize`: use `u64`/`i64`. Port `as usize` indexing math to `u64` and `.to_u64()`.
- No `as`: use `.to_u64()`, `.to_i32()` and so on. Integer narrowing wraps (keeps the low bits),
  like Rust `as`. Clamp first if that is not what the code meant. **(ex numbers)**
- `+ - *` trap on overflow in **every** build, including `blood build` (optimized). Rust release
  builds wrap silently. Hash functions, checksums and RNGs that rely on wrapping must switch to
  `wrapping_add`/`wrapping_mul`, or mark the function `@overflow(wrap)`. **(ex numbers)**
- No `u128`/`i128` built in: use the `uint` package.

## Macros

- `println!`, `format!`, `vec!`, `assert_eq!`, `matches!`, `write!` -> see [mapping.md](mapping.md).
- `#[derive(..)]` for serde, clap and similar -> `@derive(std.Json)`, `@derive(cli.Command)`.
- `macro_rules!` and proc macros -> plain functions, a `const` table, or an existing `@derive`.
  Blood has compile-time code generation through derivers, but writing your own is compiler-level
  work; do not reach for it while porting.
- `include_str!` -> read the file through `std.sys.Fs` at runtime, or paste a `const`.
- `cfg!(target_os = ..)` / `#[cfg(..)]` -> `std.os.target() is .Linux` (folded at compile time).

## `unsafe`, raw pointers, FFI

- No `unsafe` blocks for ordinary code. Remove `unsafe` used for speed; Blood's checker removes
  many bounds checks itself (`requires` contracts help it).
- C libraries -> `extern service` and `@derive(abi.C)`. Read `blood guide ffi` before porting.
- `transmute`, pointer arithmetic, `MaybeUninit`: redesign with `std.bytes.Bytes`, `bind.Pack` or
  `std.mem` helpers.

## `async` / `.await`

There is no `async` keyword. Concurrency is structured and lives in the `std.tasks.Tasks` service:

- `async fn f()` -> `fn f() needs { std.tasks.Tasks }` (plus the I/O services it uses).
- `.await` on a single future -> just call the function.
- `tokio::spawn` -> `fork { .. }` inside a `scope { .. }`; the scope waits for every task.
- `join!` -> `all { a(), b() }`; `select!` -> `race { a, b }`; `timeout` -> `with_timeout(d) { .. }`.
- Fire-and-forget background tasks that outlive their caller have no port: give them an owning
  scope (usually in `main`). **(ex concurrency)**
- Pick the runtime with `provide { std.tasks.PoolTasks } { .. }` in `main`. Tests can use
  `std.tasks.Tasks.Deterministic` for repeatable timing.

## Panics and `Drop`

- `panic!` and `unwrap()` on bad input become declared failures (`fail E { .. }`). Keep traps
  (`assert`, `requires`) for real bugs. A trap is not catchable, like a Rust abort.
- `catch_unwind` has no equivalent.
- `impl Drop` for resources -> a `linear struct` that must be consumed by a `close(move x)`
  function, called with `defer` at the call site. Forgetting it is a compile error
  (`linear_not_consumed`), which is stricter than Rust.
- `defer` does not run on traps.

## Labeled loops

`break 'outer` and `continue 'outer` have no equivalent. Move the inner loop into a helper
function and `return`, or use a flag.

## Pattern features

No range patterns (`1..=5 =>`) and no slice patterns (`[first, .., last]`). Use guards
(`n if n >= 1 && n <= 5 =>`) and index checks. `is` does not take tuples; `match` does.

## Platform

Linux x86-64 and arm64 and macOS on Apple Silicon are supported. Windows is experimental.
`std` APIs that are Unix-specific in Rust (`std::os::unix`) map to `std.sys.Unix` and `std.os`.
