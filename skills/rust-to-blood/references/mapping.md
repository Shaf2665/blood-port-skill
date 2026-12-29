# Rust to Blood mapping tables

Checked against Blood 0.0.26. Rows marked **(ex)** are exercised by a passing test in
[`../examples/`](../examples/); the file name follows. Other rows follow Blood's own docs
(`blood guide <topic>` and the official skill).

## Files, modules, visibility

| Rust | Blood | Notes |
|---|---|---|
| crate | package (`package.blood`) | `blood new name --lib` |
| `mod foo;` / `foo.rs` | a file with `namespace crate.foo` | namespace runs to the next `namespace` or end of file |
| `use a::b::c;` | nothing; write `a.b.c` | no imports; `@prelude` names (`Vec`, `Option`, `Result`, `Map`, `Set`, `Box`, `Eq`, `Ord`, `Hash`, `Ordering`, `NotFound`) are bare |
| `a::b::c()` | `a.b.c()` | dots only |
| `pub fn` / `pub struct` / `pub field` | `pub fn` / `pub struct` / `pub field` | |
| private (no `pub`) | `priv` | bare items still parse as public today; write `priv` on helpers |
| `pub(crate)` | `priv` (visible to the same namespace and package) | see `blood guide language` |
| `const N: u64 = 3;` | `const N: u64 = 3` **(ex numbers)** | |
| `static` | `const` | no mutable statics; use a service or pass state |
| `// comment`, `/// doc` | same | `/* */` is refused |
| `;` at line ends | omit | one statement per line |

## Types

| Rust | Blood | Notes |
|---|---|---|
| `u8..u64`, `i8..i64`, `f32`, `f64`, `bool` | same | |
| `usize` / `isize` | `u64` / `i64` **(ex loglens)** | no `usize`; lengths are `u64` |
| `u128` / `i128` | the `uint` package | not built in |
| `char` | `u32` scalar or `std.text.Char` | `'a'` takes the integer type of its slot |
| `String`, `&str`, `Box<str>` | `str` **(ex strings)** | 24-byte owned text, <= 23 bytes inline |
| `&'a str` returned from a fn | `view str from { a }` **(ex ownership)** | |
| `Vec<T>` | `Vec<T>` | `[]` builds an empty one with a known type |
| `&[T]`, `&mut [T]` | `[T]`, `mut [T]` | `Vec`, arrays and `str` auto-borrow |
| `[T; N]` | `[T; N]` **(ex numbers)** | |
| `(A, B)` | `(A, B)` **(ex numbers)** | annotate tuple literals: `let p: (u64, str) = (3, "c")` |
| `Option<T>` | `Option<T>` | `.Some(x)`, `.None` |
| `Result<T, E>` as a return type | `T fails { E }` **(ex errors)** | keep `Result<T, E>` only as a stored value: `try f()` |
| `Box<T>` | `Box<T>` **(ex ownership)** | `Box.new(x)`, `.view()`, `.into_inner()`, `.take()` |
| `HashMap<K, V>` | `Map<K, V>` **(ex collections)** | keeps insertion order until `.remove`; unseeded |
| `HashMap` with untrusted keys | `std.SecureMap<K, V>` | `Map` is not HashDoS-safe |
| `BTreeMap<K, V>` | `std.BTreeMap<K, V>` **(ex collections)** | sorted by key like Rust; `K: Ord`; `keys_cloned`, `for_each`, `range_cloned(std.Bound<K>.Included(a), ..)`, `first_key_value_cloned`, `pop_first` |
| `BTreeSet<T>` | `std.BTreeSet<T>` **(ex collections)** | sorted; `to_vec_cloned`, `first_cloned`, `last_cloned`, `range_cloned` |
| `IndexMap<K, V>` (insertion order) | `std.OrderedMap<K, V>` | keeps insertion order even after `.remove`; plain `Map` keeps it only until a `remove` |
| `HashSet<T>` | `Set<T>` **(ex collections)** | |
| `VecDeque<T>` | `std.VecDeque<T>` | |
| `Arc<T>` | `std.sync.Shared<T>` | linear: must be released (`Shared.release`) |
| `Arc<Mutex<T>>` | `Shared.new_mutex(v)` + `Shared.with_mutex(s) { mut v => .. }` | |
| `Mutex<T>` (not shared) | `std.sync.Mutex<T>` | `m.with { mut v => .. }` |
| `AtomicU64` | `std.sync.Atomic<u64>` **(ex concurrency)** | `fetch_add(v, .Relaxed)` |
| `Rc<T>`, `Rc<RefCell<T>>`, `Cell<T>` | no equivalent | see [gaps.md](gaps.md) |
| `struct Newtype(u64)` with validation | `type Percent = u64 where self <= 100` | refinement checked at construction |
| `PhantomData`, lifetimes | nothing | no lifetime syntax |

## Structs, enums, methods

| Rust | Blood |
|---|---|
| `struct P { x: i64 }` | `struct P { x: i64 }` (fields on their own lines, no commas needed) **(ex structs)** |
| field default via `Default` | `struct P { qty: u64 = 1 }` field defaults |
| `P { x: 1, ..old }` | `P { x: 1, ..old }` (moves non-`Copy` fields: `..old.clone()` to keep `old`) **(ex structs)** |
| `impl P { fn new(..) -> Self }` | `pub fn P.new(..) -> P` **(ex structs)** |
| `fn get(&self)` | `pub fn P.get(p: P)` |
| `fn set(&mut self, ..)` | `pub fn P.set(mut p: P, ..)` |
| `fn into_x(self)` | `pub fn P.into_x(move p: P)` **(ex structs)** |
| `impl<T> Stack<T> { fn push(&mut self, x: T) }` | `pub fn Stack.push<T>(mut s: Stack<T>, move x: T)` **(ex structs)** |
| `p.method()` | `p.method()` (works when the first param is the type) |
| `Type::assoc_fn()` | `Type.assoc_fn()` |
| `enum E { A, B(u64), C { x: u64 } }` | `enum E { A, B(u64), C { x: u64 } }` **(ex enums)** |
| `E::B(5)`, `E::A` | `E.B(5)` / `.B(5)`, `.A` |
| single-field variant `Paid { at: u64 }` | build and match it positionally: `.Paid(ts)` |
| `enum Tree { Node(Box<Tree>, Box<Tree>) }` | enums may recurse directly: `Add { l: Expr, r: Expr }` **(ex ownership)** |
| `#[derive(Debug)]` | `@derive(Show)` (prints `P { x: 1 }`) |
| `#[derive(Clone)]` | nothing: `.clone()` is built in; deriving `Clone` is refused |
| `#[derive(Copy, Clone)]` | `@derive(Copy)` |
| `#[derive(PartialEq, Eq)]` | `@derive(Eq)` |
| `#[derive(PartialOrd, Ord)]` | `@derive(Ord)` (enums compare by variant position) **(ex loglens)** |
| `#[derive(Hash)]` | `@derive(Hash)` (needed for `Map` keys, with `Eq`) **(ex loglens)** |
| `#[derive(Default)]` | `@derive(Default)`; `let d: T = std.Default.default()` **(ex structs)** |
| `#[derive(Serialize, Deserialize)]` | `@derive(std.Json)`; `std.json.encode(x)`, `std.json.decode<T>(s)?` **(ex collections)** |
| `#[derive(clap::Parser)]` | `@derive(cli.Command)` |

## Control flow and patterns

| Rust | Blood |
|---|---|
| `let mut x = 0;` | `let x: u64 = 0` |
| `let x = ..; let x = ..;` (shadowing) | same **(ex numbers)** |
| `if c { a } else { b }` | same (an expression) |
| `match x { A => .., B(v) => .., _ => .. }` | `match x { .A => .., .B(v) => .., _ => .. }` (newlines separate arms) **(ex enums)** |
| `match s.as_str() { "a" => .. }` | `match s { "a" => .. }` **(ex loglens)** |
| `x if cond =>` guard | same; guards must be pure |
| `1..=5 =>` range pattern | a guard: `n if n >= 1 && n <= 5 =>` (no range patterns) |
| `[a, b, rest @ ..]` slice pattern | index and length checks (no slice patterns) |
| `if let Some(v) = o` | `if o is .Some(v)` **(ex enums)** |
| `while let Some(v) = it.next()` | `while it.next() is .Some(v)` |
| `let Some(v) = o else { .. };` | `let .Some(v) = o else { .. }` **(ex enums)** |
| `matches!(x, A \| B)` | `x is .A \| .B` **(ex enums)** |
| `let (a, b) = pair;` | same **(ex numbers)** |
| `for i in 0..n` / `0..=n` | same |
| `for x in &v` / `&mut v` / `v` | `for x in v` / `for x in mut v` / `for x in move v` |
| `for (i, x) in v.iter().enumerate()` | `for i in 0..v.len() { let x = v[i] .. }` **(ex loglens)** |
| `loop { .. break val }` | `loop (state: T = init) { .. break val .. continue(next) }` **(ex numbers)** |
| `while c { }` | same **(ex numbers)** |
| labeled `break 'outer` | restructure: a helper fn with `return`, or a flag |
| `return` | same |

## Errors

| Rust | Blood |
|---|---|
| `fn f() -> Result<T, E>` | `fn f() -> T fails { E }` **(ex errors)** |
| `Ok(v)` (tail) | `v` |
| `return Err(E::Bad)` | `fail .Bad` / `fail E.Bad { .. }` **(ex errors)** |
| `f()?` | `f()?` |
| `Box<dyn Error>` / `anyhow::Result` | `fails { E1, E2, .. }` listing each type **(ex io)** |
| `impl From<io::Error> for MyError` | not needed: add `std.sys.IoError` to the `fails` row |
| `.map_err(\|_\| E::Bad(t))?` | `f() catch { SrcErr { .. } => fail .Bad(t) }` **(ex errors)** |
| `.unwrap_or(d)` / `.unwrap_or_default()` | `f() ?? d` **(ex errors)** |
| `.ok()` | `(try f()).ok()` |
| `match f() { Ok(v) => .., Err(E::A) => .., Err(e) => .. }` | `try { let v = f()?; .. } catch { E.A => .., e => .. }` **(ex errors)** |
| keep a `Result` in a variable | `let r: Result<T, E> = try f()` **(ex errors)** |
| `opt.ok_or(E::Missing)?` | `let .Some(v) = opt else { fail .Missing }` **(ex loglens)** |
| `impl Display for MyError` | `impl std.Show for MyError` and `"$e"` **(ex loglens)** |
| `e.to_string()` | `"$e"` |
| `panic!("bug")`, `unreachable!()` | a trap: `assert` in tests, or `requires`/`ensures` contracts |
| `unwrap()` / `expect()` | `?` with a declared failure, or `?? default`; there is no silent unwrap |
| `std::process::exit(1)` | `pub fn main() -> u8` returning the exit code |

`catch` must cover every failure the body can raise, or end with `_ => ?` (re-raise the rest).
All `catch` arms must produce the same type as the success path.

## Traits and generics

| Rust | Blood |
|---|---|
| `trait Area { fn area(&self) -> u64; }` | `pub trait Area { fn area(s: Self) -> u64; }` (note the `;`) **(ex traits)** |
| default method body | same **(ex traits)** |
| `impl Area for Square { .. }` | `impl Area for Square { fn area(s: Self) -> u64 { .. } }` **(ex traits)** |
| `fn total<T: Area>(xs: &[T])` | `fn total<T: Area>(xs: [T])` **(ex traits)** |
| `T: PartialOrd + Copy` | `T: Ord + Copy` **(ex traits)** |
| `where T: Clone` | `<T: Clone>` (`std.Clone` is structural; bound it in generic code) |
| `impl Trait` in argument position | a generic `<T: Trait>` |
| `impl Iterator for X` | `impl std.Iter<T> for X { fn next(mut s: Self) -> Option<T> }` **(ex collections)** |
| `impl Display for X` | `impl std.Show for X { fn show(x: Self, mut s: str) }` **(ex traits)** |
| `impl PartialEq for X` (hand-written) | `impl Eq for X { fn eq(a: Self, b: Self) -> bool }` |
| `impl Ord for X` | `impl Ord for X { fn cmp(..) -> Ordering; fn unordered(v: Self) -> bool }` |
| `dyn Trait`, `Box<dyn Trait>` | an `enum` of the implementors **(ex traits)**, or a `service` + one `layer` per case |
| associated types (`type Item`) | a trait type parameter: `std.Iter<T>` |
| generic trait methods | not supported; see [gaps.md](gaps.md) |
| operator overloading (`impl Add`) | a named method (`a.add(b)`); only `==` (`Eq`) and `<` etc. (`Ord`) dispatch |

## Ownership and borrowing

| Rust | Blood |
|---|---|
| `fn f(x: &T)` | `fn f(x: T)` (read borrow is the default) **(ex ownership)** |
| `fn f(x: &mut T)` | `fn f(mut x: T)`, called `f(mut x)` **(ex ownership)** |
| `fn f(x: T)` (takes ownership) | `fn f(move x: T)`, called `f(move x)` **(ex ownership)** |
| `v.push(x)` with `&mut self` | `v.push(x)` (the dot call supplies `mut`) |
| `x.clone()` | `x.clone()` |
| `s.to_owned()` from `&str` | `.to_owned()` on a `view`, `.to_vec()` on a slice, `.clone()` on an owner |
| `std::mem::take(&mut x)` | `std.mem.take(mut x)` **(ex ownership)** |
| `std::mem::replace(&mut x, v)` | `std.mem.replace(mut x, move v)` |
| `Option::take()` | `o.take()` |
| `Drop` for files/sockets | `linear` types (`std.os.Fd`) plus `defer close(move fd)` |
| custom `Drop` | a `linear struct` with a consuming `close` fn; call it with `defer` |
| returning a borrowed field | `-> view T` (the caller keeps the owner alive) |

## Strings and text

| Rust | Blood |
|---|---|
| `format!("{a} {}", b.c)` | `"$a ${b.c}"` **(ex strings)** |
| `format!("{:?}", x)` | `"$x"` with `@derive(Show)` |
| `"{}"` literal braces | plain text: `"{}"`; a literal dollar is `"$$"` |
| `s.push_str(t)`, `s += t`, `s.push(c)` | `s.push(t)` **(ex strings)** |
| `a + &b` | `"$a$b"` or `push` (no `+` on `str`) |
| `parts.join(",")` | `std.text.join(parts, ",")` **(ex strings)** |
| `s.split(',')` | `s.split(",")` (a `Vec<str>`) |
| `s.split_once('=')` | `std.text.split_once(s, "=")` fails `NotFound`; fields `.before`, `.after` **(ex loglens)** |
| `s.find("x")` returning Option | `s.find("x")` fails `NotFound` **(ex strings)** |
| `s.trim()`, `starts_with`, `ends_with`, `contains`, `replace`, `lines` | same names |
| `s.len()` | `s.len()` (bytes, like Rust) |
| `&s[a..b]` | `s[a..b]` (traps `utf8_boundary` mid-character, like Rust panics) **(ex strings)** |
| `s.chars()` | `s.chars()` |
| `s.bytes().nth(i)` | `s.byte(i)` **(ex strings)** |
| `s.parse::<u64>()` | `std.num.parse_u64(s)` fails `Malformed`, `Overflow` **(ex errors)** |
| `s.to_lowercase()` (ASCII) | `std.text.ascii_lower_str(s)` **(ex strings)** |
| `String::from_utf8(bytes)` | `std.text.from_utf8(bytes)` fails `Malformed` |
| `Vec<u8>` byte buffer | `std.bytes.Bytes` for hot loops |

## Collections and iterators

There is no `Vec.iter()` and no lazy adapter chain. Port each chain to the shortest of: a
comprehension, a `Vec` method, or a `for` loop.

| Rust | Blood |
|---|---|
| `v.iter().map(f).collect()` | `v.map { x => f(x) }` or `[f(x) for x in v]` **(ex collections)** |
| `v.iter().filter(p).cloned().collect()` | `v.filter { x => p(x) }` **(ex collections)** |
| `.filter(p).map(f).collect()` | `[f(x) for x in v if p(x)]` **(ex collections)** |
| `v.retain(p)` | `v.retain { x => p(x) }` **(ex collections)** |
| `.iter().sum()` / `.fold(init, f)` | `v.fold(0) { acc, x => acc + x }` **(ex collections)** |
| `.any(p)` / `.all(p)` | a `for` loop with early `return` **(ex collections)** |
| `.position(p)` | `v.find_index { x => p(x) }` (an `Option<u64>`) **(ex collections)** |
| `.find(p)` | `find_index` then `v[i]` |
| `.enumerate()` | index loop `for i in 0..v.len()` |
| `.rev()` | `v.reverse()` on a copy, or an index loop counting down |
| `.zip(other)` | an index loop |
| `v.sort()`, `sort_by(\|a, b\| ..)`, `sort_by_key` | same; closures `{ a, b => b.n.cmp(a.n) }` **(ex collections)** |
| `cmp().then(..)` | `cmp(..).then(..)` **(ex loglens)** |
| `v.dedup()`, `truncate`, `swap`, `reverse`, `contains`, `binary_search` | same names |
| `v.get(i)` returning `Option<&T>` | `v.get_view(i)`; `v.get_cloned(i)` for an owned copy |
| `v[i]` | `v[i]` (traps `bounds_check`) |
| `v.pop()` returning Option | `v.try_pop()` (`pop()` fails `NotFound`) **(ex structs)** |
| `vec![0; n]` | `Vec.filled(n, 0)` |
| `vec![a, b]` | `[a, b]` |
| `map.get(&k)` returning `Option<&V>` | `m.get_view(k)`; `m.lookup(k)` clones; `m.get(k)?` fails `NotFound` |
| `*map.entry(k).or_insert(0) += 1` | `let n = m.lookup(k) ?? 0` then `m.insert(k.clone(), n + 1)` **(ex collections)** |
| `map.contains_key(&k)` | `m.contains(k)` |
| `map.remove(&k)` | `m.remove(k)` (an `Option<V>`) |
| `for (k, v) in &map` | `m.for_each { k, v => .. }`, `m.keys_view()`, or `Map.into_entries(move m)` |
| `map.into_iter().collect::<Vec<_>>()` | `Map.into_entries(move m)` **(ex loglens)** |
| `.collect::<Result<Vec<_>, E>>()` | a `for` loop that pushes `f(x)?` **(ex errors)** |

## Outside world: files, env, stdout, time

| Rust | Blood |
|---|---|
| `std::fs::read_to_string(p)?` | `std.sys.Fs.read_text(p)?` with `needs { std.sys.Fs }` **(ex io)** |
| `std::fs::write(p, s)?` | `std.sys.write_text(p, s)?` **(ex io)** |
| `std::env::var("X")` | `std.sys.Env.var("X")` (an `Option<str>`) with `needs { std.sys.Env }` **(ex io)** |
| `std::env::args().nth(1)` | `std.os.args()[0]` (index 0 is the first real argument) |
| `println!("{x}")` | `std.sys.Stdio.write_out("$x\n")?` with `needs { std.sys.Stdio }` **(ex io)** |
| `eprintln!` | `std.sys.Stdio.eprintln(s)` |
| `dbg!(x)` | `dbg(x)` |
| `Instant::now()` | `std.sys.Clock.now()` (nanoseconds, for elapsed time) with `needs { std.sys.Clock }` |
| `SystemTime::now()` | `std.sys.Clock.wall()` (a `std.time.Timestamp`) |
| `std::process::Command` | `std.sys.Process.run(std.sys.command(..))` |
| `fn main()` | `pub fn main() needs { .. } fails { .. }` or `-> u8`; `main` wires `provide` |
| `tempfile` in tests | `provide { std.sys.MemFs } { .. }` **(ex io)** |
| env vars in tests | `provide { std.sys.Env.Test } { std.sys.Env.TestControl.set(k, v) }` **(ex io)** |
| silence stdout in tests | `provide { std.sys.Stdio.Null } { .. }` **(ex io)** |

## Concurrency

| Rust | Blood |
|---|---|
| `rayon`: `v.par_iter().map(f).collect()` | `std.tasks.par_map(v) { x => f(x) }` with `needs { std.tasks.Tasks }` **(ex concurrency)** |
| `par_iter().for_each(f)` | `std.tasks.par_for(v) { x => .. }` **(ex concurrency)** |
| `thread::scope(\|s\| s.spawn(..))` | `scope { let t = fork { .. }; Task.join_ok(move t) }` **(ex concurrency)** |
| `thread::spawn` + `join` | `fork` inside a `scope` (structured: the scope waits) |
| `mpsc::channel()` | `std.sync.Channel.new<T>(cap)`; `send`, `recv`, `close`, `release` **(ex concurrency)** |
| `tokio::select!` | `race { a, b }` |
| `tokio::join!` / `try_join!` | `all { a(), b() }` |
| `tokio::time::timeout` | `with_timeout(d) { .. }` |
| `async fn` / `.await` | ordinary functions with `needs { std.tasks.Tasks }`; see [gaps.md](gaps.md) |
| choosing the runtime | `provide { std.tasks.PoolTasks } { .. }` in `main` or a test **(ex concurrency)** |

## Testing

| Rust | Blood |
|---|---|
| `#[test] fn name() { .. }` | `test "name" { .. }` in the same file |
| `assert_eq!(a, b)` / `assert!(c)` | `assert a == b` / `assert c` (failures print both values) |
| `#[should_panic]` | test the failure value: `try f()` and compare to `.Err(..)` **(ex loglens)** |
| `proptest` / `quickcheck` | `test "x" (seed: u64, mut random: std.Tape) { .. }` |
| `cargo test` | `blood test` (incremental; skips tests whose results can't change) |
| `cargo check` / `cargo clippy` | `blood check` / `blood lint` |
| `cargo run` / `cargo build --release` | `blood run` / `blood build` (optimized by default) |
