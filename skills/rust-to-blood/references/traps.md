# Porting traps

Errors that Rust habits cause, with the fix. Every message below was produced by Blood 0.0.26
while writing this skill's examples, unless marked "Blood docs".

## Syntax

| You wrote (Rust habit) | Blood says | Fix |
|---|---|---|
| `let mut x = 0` | `Code.OldSyntax` (Blood docs) | `let x: u64 = 0` |
| `Some(x)` / `None` as a value | `unbound_name` (Blood docs) | `.Some(x)` / `.None` |
| `foo::bar()` | `syntax_error: a path uses dots: 'foo.bar'` | `foo.bar()` |
| `/* block comment */` | `syntax_error` (Blood docs) | `//` lines |
| `fn f() needs { S } -> T` | parse error (Blood docs) | return type first: `fn f() -> T needs { S }` |
| `for n in Countdown { left: 3 } { .. }` | `syntax_error: here '{' starts the body, so a struct or variant value needs parentheses` | `for n in (Countdown { left: 3 }) { .. }` (same in `if`, `while`, `match`) |
| `xs.iter().any(\|x\| ..)` inside an `if` header | `syntax_error` (Blood docs) | parenthesize: `if (xs.any { x => .. }) { .. }` |
| `for n in [5, 1, 4] { .. }` | `untyped_literal: the integer literal has no type from its slot` | type the first element: `[5u64, 1, 4]`, or bind the list with a type |
| `let pair = (3, "c")` | `type_mismatch: found '?0'; this expression's type is still open` | annotate: `let pair: (u64, str) = (3, "c")` |
| `x as u64` | no `as` (Blood docs) | `x.to_u64()` |
| `#[derive(Clone)]` -> `@derive(Clone)` | `derive_attr` (Blood docs) | drop it; `.clone()` is built in |
| `a + b` on strings | no `+` on `str` (Blood docs) | `"$a$b"` or `s.push(b)` |
| `"$user.name"` | prints `user` then `.name` (Blood docs) | `"${user.name}"` |
| `$5.00` in a string | a `$` before a letter interpolates | write `$$` for a literal dollar |

## Closures

| You wrote | Blood says | Fix |
|---|---|---|
| `o.map { x => x * 10 }` on an `Option` | `convention_mismatch: closure parameter 1 expects 'move', but is 'view'` | `o.map { move x => x * 10 }` (the closure takes ownership) |
| a struct field holding a capturing closure | `second_class_closure` (Blood docs) | store a plain `fn(T) -> R` without captures, or redesign |
| `\|a, b\| b.cmp(a)` | legacy pipes still parse | prefer `{ a, b => b.cmp(a) }` |

## Errors and `catch`

| You wrote | Blood says | Fix |
|---|---|---|
| `let ok = f() catch { E { .. } => true, _ => false }` where `f` returns a struct | `type_mismatch: expected 'Config', found 'bool'` | every arm must have the success type; use `try { let _ = f()?; false } catch { .. => true }` |
| `catch { _ => 0 }` | `lint[silent_catch]` warning | name the expected error and end with `_ => ?` to re-raise the rest |
| a `fails { E }` row the body never raises | `lint[unused_fails]` | drop `E` from the row |
| `fail MyError.BadInput` when only one type fits | works, but `fail .BadInput` is shorter (Blood docs) | |
| `?` on a `Result` inside a fn with a different `E` | refused (Blood docs) | convert with `catch`, or return `T fails { E }` instead of `Result` |
| an uncaught failure in `main` | prints only `blood failure:` (Blood docs) | end `main` in `try { .. } catch { e => .. }` and print `"$e"` |

## Ownership

| You wrote | Blood says | Fix |
|---|---|---|
| passing `&mut v` as `f(v)` | refused (Blood docs) | `f(mut v)` at the call site; dot calls add it for you |
| returning a borrowed param as an owner | `moved_read_param` (Blood docs) | take it by `move`, return `.clone()`, or return `view T from { p }` |
| `let r = rows[i]` then writing `rows[i].n` | `live_view` (Blood docs) | write `rows[i].n = ..` directly, or end the view first |
| `move v[i]` | refused (Blood docs) | `std.Vec.take(mut v, i)` or `std.Vec.replace(mut v, i, move x)` |
| mutating `xs` inside `for x in mut xs` | `aliased_loop_source` (Blood docs) | collect changes, apply after the loop |
| `..old` in a struct update, then using `old` | `use_after_move` (Blood docs) | `..old.clone()` |

## Behavior that silently differs

These compile and run, but do not match Rust:

- **Overflow traps** in every build mode (`integer_overflow`). Rust release builds wrap.
  Use `wrapping_*`, `checked_*` or `@overflow(wrap)` where wrapping was intended.
- **`to_u8()` and friends wrap** like Rust `as`. Clamp first when you want saturation.
- **`Map` iteration order** is insertion order until a `remove`, not random like `HashMap`, and
  never key order: port `BTreeMap`/`BTreeSet` to `std.BTreeMap`/`std.BTreeSet`, not to `Map` or `std.OrderedMap`.
  Tests that sorted output to cope with random order still pass; tests that relied on a
  specific `HashMap` order were already flaky in Rust.
- **`Vec.pop()` fails `NotFound`** on an empty `Vec` instead of returning `None`. Use `try_pop()`
  for the Rust behavior.
- **`str.find` fails `NotFound`** instead of returning `None`.
- **`std.os.args()[0]`** is the first real argument, not the program name.
- **`blood test` caches verdicts**: unchanged tests are skipped. Set `BLOOD_NO_VERDICT_CACHE=1`
  for a full rerun.
