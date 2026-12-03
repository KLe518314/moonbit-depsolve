# suncoke/depsolve

MoonBit 依赖解析器：基于严格的 SemVer 2.0.0 版本语义，为 MoonBit 包生态
提供包管理器核心的依赖求解能力——版本范围交集/并集、从版本列表中选出
最高满足版本、依赖图解析（含冲突检测与可读的冲突报告），以及一个可运行
的 CLI 演示。零依赖，仅使用 MoonBit 核心库。

> 本项目为 **2026 MoonBit 国产基础软件生态开源大赛 · 12 月黑客松**
> （新项目方向）参赛作品，目标是季度优秀项目一等奖（¥12,000）。
> 11 月的参赛作品 `suncoke/semver`（语义化版本库）是本项目的基础：
> 解析器直接复用它的版本解析、优先级比较与范围匹配逻辑。
>
> 11 月初审未通过，理由是缺少可复现的运行证据。12 月重新申报时
> 本期只补证据、不改核心逻辑：新增“可复现演示”章节（见下）、
> 样例集（`fixtures/`）、真实 registry 端到端案例
> （`examples/e2e-real/`）与一键复现脚本（`demo.sh`），
> 全部输出均为实际跑出来的逐字记录。

## 它解决什么问题

MoonBit 的包管理（mooncakes）需要回答一个经典问题：给定一组包及其版本
约束（`^1.2.0`、`>=2.0.0 <3.0.0`、`1.2.3 - 2.3.4`……），能否为每个包
选出一个版本，使得所有约束同时满足？如果不能，到底是哪几条约束打架了？

本库提供：

- **范围代数**：`Range::intersect`（交集）与 `Range::union`（并集），
  交集保留 node-semver 预发布准入规则的精确语义——一个预发布版本
  只有在交集两侧都点名了它的 `major.minor.patch` 时才会被接纳；
  `Range::is_empty` 用精确的界分析判断一个范围是否不可满足。
- **最高满足版本**：`max_satisfying` 从候选版本中选出满足范围的最高版本。
- **依赖图解析**：回溯搜索，按 SemVer 优先级从高到低尝试候选版本，
  找到一组全局一致的版本锁定（lockfile）。处理环形依赖、深度回溯，
  找到的第一个解就是最大化解（每个包都取到约束允许的最高版本）。
- **冲突检测与报告**：无解时指出是哪个包、哪几条约束冲突、分别由
  哪个包的哪个版本引入，而不是只报一句“无解”。
- **CLI 演示**：`moon run cmd/main` 跑三个场景——干净解析、菱形依赖、
  冲突报告。

## 快速上手

使用示例（库）：

    import {
      "suncoke/depsolve" @depsolve,
    }

    let reg = @depsolve.registry_new()
    // ...用 registry_add 填入已发布版本...
    match @depsolve.resolve(reg, [must_dep("lib", "^1.0.0")]) {
      Solved(locked) => println(@depsolve.lockfile_text(locked))
      Conflict(c) => println(@depsolve.conflict_text(c))
    }

运行本仓库自带的演示：

    moon run cmd/main

## 演示输出

    suncoke/depsolve 0.1.0 — MoonBit dependency resolver

    == 1. clean resolve ==
    resolved:
    lib@1.2.0
    util@2.3.5

    == 2. diamond, compatible ==
    resolved:
    a@1.0.0
    b@1.0.0
    c@1.5.0

    == 3. diamond, conflict ==
    cannot resolve c:
      requires >=1.0.0 <2.0.0 (from a@1.0.0)
      requires >=2.0.0 <3.0.0 (from b@1.0.0)
      no published version satisfies all of the above

## 可复现演示（12 月新增）

11 月初审的驳回理由是“无法验证：未找到本地提交交互、后端完整导入
入口未选定原始仓库版本依赖解析的可信记录、测试覆盖及自测不足以推断”。
本节补的就是这份证据：以下每一条命令都可以从干净检出直接跑，
输出均为 2026-12-03 实际跑出来的逐字记录（不是手写的），
复现脚本 `./demo.sh` 会重新跑出同一份输出并交叉校验数据文件。

从干净检出开始：

    git clone https://github.com/KLe518314/moonbit-depsolve.git
    cd moonbit-depsolve
    ./demo.sh

工具链（`moon --version`，2026-12-03）：

    moon 0.1.20261117 (eb64713 2026-11-17) ~/.moon/bin/moon
    moonc v0.10.21+06da1ed44 (2026-11-16) ~/.moon/bin/moonc
    moonrun 0.1.20261117 (eb64713 2026-11-17) ~/.moon/bin/moonrun

### 测试：`moon test`

    Total tests: 53, passed: 53, failed: 0.

完整输出见 `docs/evidence/moon-test.txt`。覆盖见下文“测试”一节。

### CLI 演示：`moon run cmd/main`

完整输出见 `docs/evidence/cli-demo.txt`：

    suncoke/depsolve 0.1.0 — MoonBit dependency resolver

    == 1. clean resolve ==
    resolved:
    lib@1.2.0
    util@2.3.5

    == 2. diamond, compatible ==
    resolved:
    a@1.0.0
    b@1.0.0
    c@1.5.0

    == 3. diamond, conflict ==
    cannot resolve c:
      requires >=1.0.0 <2.0.0 (from a@1.0.0)
      requires >=2.0.0 <3.0.0 (from b@1.0.0)
      no published version satisfies all of the above

### 样例集：`moon run cmd/fixtures`

样例数据在 `fixtures/registry.json`（4 个包、15 个版本：多版本、
预发布版本、依赖冲突案例各一），程序在 `cmd/fixtures/main.mbt`
中 1:1 镜像这份数据，`scripts/check_fixtures.py` 会把 JSON 与程序
打印的 registry dump 逐项比对，比对失败即报错。
完整输出见 `fixtures/output.txt`：

    == F1. http ^1.0.0 ==
    resolved:
    http@1.1.0
    tls@1.1.0

    == F2. json ^1.0.0 ==
    resolved:
    json@1.1.0

    == F3. json =1.1.0-beta.2 ==
    resolved:
    json@1.1.0-beta.2

    == F4. http ^2.0.0 + log ^0.1.0 (conflict) ==
    cannot resolve log:
      requires >=0.1.0 <0.2.0 (from root)
      requires >=0.2.0 <0.3.0 (from http@2.0.0)
      no published version satisfies all of the above

解读：F1 选了 `http@1.1.0` 而不是 `1.2.0-beta.1`——预发布版本不被
`^1.0.0` 接纳；F2 正式版 `1.1.0` 优先于同版预发布 `1.1.0-beta.2`；
F3 精确钉住预发布版时能锁定它；F4 冲突报告同时给出两条约束与来源
（root 与 `http@2.0.0`）及备选情况（无满足版本）。

### 真实端到端案例：`moon run cmd/e2e`

用真实公开 MoonBit 包 `moonbitlang/x` 在 mooncakes.io 上的已发布
版本列表做完整依赖解析。版本列表取自 registry API
（`GET https://mooncakes.io/api/v0/manifest/moonbitlang/x`，
2026-12-03 拉取，原始响应存为
`examples/e2e-real/moonbitlang-x-manifest.json`）：64 个已发布版本，
0.1.0 至 0.5.10，0 个 yanked，最新 0.5.10。
`scripts/check_e2e.py` 会把程序打印的版本列表与该原始响应逐项比对。
完整输出见 `examples/e2e-real/output.txt`：

    == E1. moonbitlang/x ^0.4.0 ==
    resolved:
    moonbitlang/x@0.4.50

    == E2. moonbitlang/x ^0.5.0 ==
    resolved:
    moonbitlang/x@0.5.10

    == E3. moonbitlang/x ^0.4.0 + suncoke/semver ^0.1.0 ==
    moonbitlang/x@0.4.50
    suncoke/semver@0.1.0

    == E4. tool =1.0.0 + moonbitlang/x ^0.4.0 (conflict) ==
    cannot resolve moonbitlang/x:
      requires >=0.4.0 <0.5.0 (from root)
      requires >=0.3.0 <0.4.0 (from tool@1.0.0)
      no published version satisfies all of the above

    == E5. tool ^1.0.0 + moonbitlang/x ^0.4.0 ==
    resolved:
    tool@1.1.0
    moonbitlang/x@0.4.50

E3 的 lockfile 已单独存为 `examples/e2e-real/lockfile.txt`：

    moonbitlang/x@0.4.50
    suncoke/semver@0.1.0

说明：`tool` 包及其依赖边是演示自定的（不是 `moonbitlang/x` 的真实
依赖边），本案例验证的是“对一份真实的 64 版本公开列表做解析能选出
最高满足版本、并在约束打架时报出带来源的冲突”，不是对 x 的真实
依赖图的复现。

## API

| 函数 | 说明 |
| ---- | ---- |
| `resolve(Registry, Array[Dependency]) -> ResolveResult` | 解析根需求，返回锁定结果或冲突 |
| `lockfile_text(Array[Locked]) -> String` | 把锁定结果渲染为 `name@version` 行 |
| `conflict_text(Conflict) -> String` | 把冲突渲染为可读报告 |
| `registry_new() -> Registry` | 新建空注册表 |
| `registry_add(Registry, String, Array[VersionInfo]) -> Registry` | 登记一个包的已发布版本 |
| `registry_versions(Registry, String) -> Array[VersionInfo]` | 查一个包的已发布版本 |
| `parse_dependency(String, String) -> Result[Dependency, String]` | 从范围字符串构造依赖边 |
| `version_info(String, Array[Dependency]) -> Result[VersionInfo, String]` | 从版本字符串构造已发布版本 |
| `sort_desc(Array[VersionInfo]) -> Array[VersionInfo]` | 按 SemVer 优先级降序排列 |
| `Range::intersect(Range) -> Range` | 范围交集（保留预发布准入语义） |
| `Range::union(Range) -> Range` | 范围并集 |
| `Range::is_empty() -> Bool` | 范围是否不可满足 |
| `max_satisfying(Array[Version], Range) -> Version?` | 满足范围的最高版本 |

## 结构

- `semver/` — `suncoke/semver` 0.1.0 的复用代码（版本解析、优先级、
  范围匹配），并为解析器扩展了范围代数（`Range::intersect` /
  `Range::union` / `Range::is_empty`）。它自带 29 个测试。
- `registry.mbt` — 注册表模型（关联表）与构造助手。
- `resolve.mbt` — 回溯解析器、锁定结果与冲突报告。
- `cmd/main` — CLI 演示（三个场景）。
- `cmd/fixtures` — 样例集运行器（`moon run cmd/fixtures`），
  镜像 `fixtures/registry.json` 的数据并打印解析结果。
- `cmd/e2e` — 真实端到端案例（`moon run cmd/e2e`），对
  `moonbitlang/x` 的真实已发布版本列表做解析。
- `fixtures/` — 公开 registry 风格的样例数据（`registry.json`）
  与实际运行输出（`output.txt`）。
- `examples/e2e-real/` — 真实案例：mooncakes.io 原始响应
  （`moonbitlang-x-manifest.json`）、实际运行输出（`output.txt`）
  与 lockfile（`lockfile.txt`）。
- `scripts/` — 交叉校验脚本（`check_fixtures.py`、
  `check_e2e.py`），核对数据文件与程序输出是否一致。
- `docs/evidence/` — `moon test` 与 CLI 演示的逐字输出存档。
- `demo.sh` — 一键复现：重跑全部测试与演示并做交叉校验。

## 测试

    moon test

53 个测试全部通过（`Total tests: 53, passed: 53, failed: 0`，
见 `docs/evidence/moon-test.txt`），按文件分布：

| 文件 | 数量 | 覆盖 |
| ---- | ---- | ---- |
| `depsolve_test.mbt`（黑盒） | 18 | 最高满足版本选择、兼容菱形、回溯、冲突报告、缺失包、环形依赖、预发布语义、锁定回退、范围合并 |
| `depsolve_wbtest.mbt`（白盒） | 4 | `merged_range`、`pick_unassigned`、`check_assigned`、`sort_desc` |
| `semver/semver_test.mbt`（黑盒） | 25 | 版本解析/优先级、全部范围形态（`^`、`~`、通配符、比较符、连字符、并集）、预发布准入规则、`max_satisfying`、范围交集/并集/空判定 |
| `semver/semver_wbtest.mbt`（白盒） | 6 | 数字比较防溢出、预发布比较边界、解析组件 |

按评审关心的场景分组：

- **回溯**：最高版本走入死胡同时回退、两层深度回溯、锁定后回退、
  全部分支失败时报告第一个死胡同。
- **环**：环形依赖（a ↔ b）可解且不死循环。
- **锁定回退**：已锁定的包被新约束推翻时回退重选；
  白盒 `check_assigned` 覆盖锁定版本落在合并范围之外的情况。
- **冲突报告**：直接冲突、菱形冲突、缺失包均报告包名、每条约束
  及其来源（root 或 `包@版本`）、可用版本情况。
- **预发布语义**：正式版优先于预发布、精确钉住预发布版可锁定、
  node-semver 预发布准入规则、交集保留预发布准入语义、
  钉住预发布与正式版范围求交为空。

测试之外，`fixtures/`（F1–F4）与 `examples/e2e-real/`（E1–E5）
提供端到端的可运行证据：`./demo.sh` 一次跑完测试、演示、样例、
真实案例与两项交叉校验。

## English summary

`suncoke/depsolve` is a dependency resolver for MoonBit, built on strict
Semantic Versioning 2.0.0: range intersection/union with exact node-semver
pre-release admission semantics, highest-satisfying version selection,
backtracking dependency-graph resolution with human-readable conflict
reports, and a CLI demo. Zero dependencies. Run `moon test` (53 tests)
and `moon run cmd/main` for a demo.

December resubmission adds reproducible evidence only (no core-logic
change): a public-registry-style fixture set (`fixtures/`, run with
`moon run cmd/fixtures`), a real end-to-end case against the 64 published
versions of `moonbitlang/x` from mooncakes.io (`examples/e2e-real/`,
run with `moon run cmd/e2e`), and `./demo.sh`, which re-runs everything
and cross-checks the data files against the program output.

## License

Apache-2.0
