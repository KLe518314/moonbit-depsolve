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
  交集保留 node-semver 预发布准入规则的精确语义；`Range::is_empty`
  判断一个范围是否不可满足。
- **最高满足版本**：`max_satisfying` 从候选版本中选出满足范围的最高版本。
- **依赖图解析**：回溯搜索，按 SemVer 优先级从高到低尝试候选版本，
  找到一组全局一致的版本锁定（lockfile）。
- **冲突检测与报告**：无解时指出是哪几条约束冲突、分别由哪个包的哪个
  版本引入，而不是只报一句“无解”。
- **CLI 演示**：`moon run cmd/main` 跑三个场景——干净解析、菱形依赖、
  冲突报告。

## 快速上手

使用示例（库）：

    import {
      "suncoke/depsolve" @depsolve,
    }

运行本仓库自带的演示：

    moon run cmd/main

## 测试

    moon test

覆盖：范围交集/并集的代数性质与预发布边界、空范围判定、解析器在成功/
回溯/冲突场景下的行为、冲突报告内容，以及 `semver/` 子包自带的全部测试。

## English summary

`suncoke/depsolve` is a dependency resolver for MoonBit, built on strict
Semantic Versioning 2.0.0: range intersection/union with exact node-semver
pre-release admission semantics, highest-satisfying version selection,
backtracking dependency-graph resolution with human-readable conflict
reports, and a CLI demo. Zero dependencies. Run `moon test` and
`moon run cmd/main` for a demo.

## License

Apache-2.0
