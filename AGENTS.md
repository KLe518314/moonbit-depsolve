# Project Agents.md Guide

This is a [MoonBit](https://docs.moonbitlang.com) project (module
`suncoke/depsolve`).

## Layout

- `semver/` — vendored copy of our own `suncoke/semver` 0.1.0 library
  (SemVer 2.0.0 parsing, precedence, node-semver ranges), extended only
  where the resolver needs it. Its own blackbox/whitebox tests live there.
- Root package (`suncoke/depsolve`) — the resolver: range algebra
  (`range_ops.mbt`), the registry model (`registry.mbt`), graph resolution
  (`resolve.mbt`) and conflict reporting (`conflict.mbt`).
- `cmd/main` — the CLI demo (`moon run cmd/main`).

## Conventions

- MoonBit code is organized in block style, each block separated by `///|`.
- Keep deprecated blocks in `deprecated.mbt` per directory.
- `moon fmt` formats code; `moon info` regenerates the `.mbti` interface
  files. In the last step run `moon info && moon fmt` and check the `.mbti`
  diffs to confirm the public API changed as intended.
- Run `moon test` to check tests pass. Prefer `assert_eq` / `assert_true`
  for stable results; use `moon coverage analyze` to find untested code.
