<!-- rust-to-blood: paste this block into your project's AGENTS.md (or CLAUDE.md, GEMINI.md,
     .windsurfrules, CONVENTIONS.md) for agents that don't load SKILL.md skills by themselves. -->

## Porting Rust to Blood

When a task ports Rust code (`.rs` files, a Cargo crate or a snippet) to Blood (`.blood`), or a
Blood port fails to check because of a Rust habit, first read
`.agents/skills/rust-to-blood/SKILL.md` and follow its workflow. Its references hold the
Rust -> Blood tables (`references/mapping.md`), Rust features with no Blood equivalent
(`references/gaps.md`) and the compiler errors Rust habits cause (`references/traps.md`).
Tested examples are in `.agents/skills/rust-to-blood/examples/`.

Key rules: no `use` imports (full dotted paths); methods are `pub fn Type.name(mut t: Type, ..)`;
`Result<T, E>` returns become `T fails { E }`; `.Some(x)`/`.None` with a leading dot; no
`usize` (use `u64`) and no `as` (use `.to_u64()`); `let` is already mutable; pass `mut x` /
`move x` at call sites. After each file run `blood test`; finish with `blood check` and
`blood lint`.
