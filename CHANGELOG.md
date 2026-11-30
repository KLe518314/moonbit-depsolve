# Changelog

All notable changes to `suncoke/depsolve` are documented here. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## 0.1.0 — 2026-11-30

Initial release, built for the 2026 MoonBit Hackathon (December round,
new-project track).

### Added

- Vendored `suncoke/semver` 0.1.0: strict SemVer 2.0.0 parsing, full
  item-11 precedence, node-semver ranges and `max_satisfying`.
- Range algebra on `Range`: `intersect` (preserving the node-semver
  pre-release admission rule exactly: a pre-release tuple is admissible
  in the intersection only when named on both sides), `union`, and
  `is_empty` via exact bound analysis.
- Registry model (`Registry`, `VersionInfo`, `Dependency`) with
  construction helpers and precedence-descending candidate ordering.
- Backtracking dependency-graph resolver: tries candidates
  highest-first, handles cycles and deep backtracking, returns the
  maximal consistent lockfile or a conflict naming the package, the
  conflicting constraints and their sources.
- Human-readable conflict reports (`conflict_text`) and lockfile
  rendering (`lockfile_text`).
- CLI demo (`moon run cmd/main`) with three scenarios: clean resolve,
  compatible diamond, and a conflict report.
- 47 tests covering range algebra, emptiness, resolution success /
  backtrack / conflict / cycle / pre-release cases, and registry
  operations.
