# Changelog

All notable changes to `suncoke/depsolve` are documented here. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## Unreleased — 2026-12-03（12 月重新申报：只补证据，不改核心逻辑）

11 月初审驳回理由是缺少可复现的运行证据。本期新增全部是证据与
样例工作，解析器、范围代数、注册表模型均未改动。

### Added

- README 新增“可复现演示”章节：从干净检出开始的完整命令
  （`moon test`、CLI 三个场景、样例集、真实端到端案例）及
  2026-12-03 实际跑出来的逐字输出。
- 样例集 `fixtures/`：公开 registry 风格数据（`registry.json`，
  4 个包、15 个版本，含多版本、预发布版本、依赖冲突案例），
  运行器 `cmd/fixtures`（`moon run cmd/fixtures`）与实际输出
  （`fixtures/output.txt`），场景 F1–F4。
- 真实端到端案例 `examples/e2e-real/`：`moonbitlang/x` 在
  mooncakes.io 上的 64 个已发布版本（0.1.0–0.5.10，原始响应存档），
  运行器 `cmd/e2e`（`moon run cmd/e2e`）与实际输出、场景 E3 的
  lockfile（`lockfile.txt`），场景 E1–E5。
- 一键复现脚本 `demo.sh`：重跑全部测试与演示，保存逐字输出，
  并运行两项交叉校验。
- 交叉校验脚本 `scripts/check_fixtures.py`（JSON 样例数据与程序
  输出逐项比对）与 `scripts/check_e2e.py`（真实版本列表与程序
  输出逐项比对）。
- 测试覆盖说明写入 README（53 个测试按文件与场景分组：回溯、
  环、锁定回退、冲突报告、预发布语义）。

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
- 53 tests covering range algebra, emptiness, resolution success /
  backtrack / conflict / cycle / pre-release cases, and registry
  operations.
