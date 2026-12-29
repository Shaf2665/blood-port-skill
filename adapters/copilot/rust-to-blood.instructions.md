---
applyTo: "**/*.blood"
description: Porting Rust code to the Blood language
---

When this Blood code is a port of Rust code, follow the rust-to-blood skill in
`.github/skills/rust-to-blood/SKILL.md` (or `.agents/skills/rust-to-blood/SKILL.md`):
`references/mapping.md` has the Rust -> Blood tables, `references/gaps.md` the Rust features with
no Blood equivalent, and `references/traps.md` the compiler errors Rust habits cause.

Key rules: no `use` imports (full dotted paths); methods are `pub fn Type.name(mut t: Type, ..)`;
`Result<T, E>` returns become `T fails { E }`; `.Some(x)`/`.None` with a leading dot; no `usize`
(use `u64`) and no `as` (use `.to_u64()`); `let` is already mutable; pass `mut x` / `move x` at
call sites. Run `blood test` after each file, then `blood check` and `blood lint`.
