# suncoke/depsolve

MoonBit 依赖解析器：基于严格的 SemVer 2.0.0 版本语义，为 MoonBit 包生态
提供包管理器核心的依赖求解能力——版本范围交集/并集、从版本列表中选出
最高满足版本、依赖图解析（含冲突检测与可读的冲突报告），以及一个可运行
的 CLI 演示。零依赖，仅使用 MoonBit 核心库。

> 本项目为 **2026 MoonBit 国产基础软件生态开源大赛 · 12 月黑客松**
> （新项目方向）参赛作品，目标是季度优秀项目一等奖（¥12,000）。
> 11 月的参赛作品 `suncoke/semver`（语义化版本库）是本项目的基础：
> 解析器直接复用它的版本解析、优先级比较与范围匹配逻辑。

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

## 测试

    moon test

53 个测试全部通过，覆盖：范围交集/并集的代数性质与预发布边界、空范围
判定、解析器在成功/回溯/冲突/环形依赖/预发布场景下的行为、冲突报告
内容、注册表操作，以及 `semver/` 子包自带的全部测试。

## English summary

`suncoke/depsolve` is a dependency resolver for MoonBit, built on strict
Semantic Versioning 2.0.0: range intersection/union with exact node-semver
pre-release admission semantics, highest-satisfying version selection,
backtracking dependency-graph resolution with human-readable conflict
reports, and a CLI demo. Zero dependencies. Run `moon test` (53 tests)
and `moon run cmd/main` for a demo.

## License

Apache-2.0
