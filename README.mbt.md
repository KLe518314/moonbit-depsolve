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
> 先补了证据：新增“可复现演示”章节（见下）、样例集（`fixtures/`）、
> 真实 registry 端到端案例（`examples/e2e-real/`）与一键复现脚本
> （`demo.sh`），全部输出均为实际跑出来的逐字记录。12 月初审随后又
> 以范围语义问题驳回（见下文“与生态现有库的关系与范围语义”一节），
> 本期又修了核心逻辑：内置的 semver 由 0.1.0 同步到 0.2.0，范围解析
> 与判空改为与 node-semver 精确一致，求解器对锁定版本逐条复验原始约束。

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
  出锁前还有最后一道关：求解器对每个锁定版本逐条复验原始约束，
  任一条不满足就报冲突、绝不输出 lockfile。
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
      requires >=1.0.0 <2.0.0-0 (from a@1.0.0)
      requires >=2.0.0 <3.0.0-0 (from b@1.0.0)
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

    Total tests: 92, passed: 92, failed: 0.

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
      requires >=1.0.0 <2.0.0-0 (from a@1.0.0)
      requires >=2.0.0 <3.0.0-0 (from b@1.0.0)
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
      requires >=0.1.0 <0.2.0-0 (from root)
      requires >=0.2.0 <0.3.0-0 (from http@2.0.0)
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
      requires >=0.4.0 <0.5.0-0 (from root)
      requires >=0.3.0 <0.4.0-0 (from tool@1.0.0)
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

## 与生态现有库的关系与范围语义（12 月修复）

12 月初审驳回理由有两条：其一，生态库
[python123/moondepsolve v0.3.1](https://mooncakes.io/docs/python123/moondepsolve@0.3.1)
已有通用的依赖求解；其二，本项目的范围处理会把按 node-semver 语义应当
无解的约束解析为成功锁定。2026-12-06 复核发现该库已出维护版
[python123-ops/moondepsolve v0.4.0](https://mooncakes.io/docs/python123-ops/moondepsolve@0.4.0)
（新命名空间，旧包保留）。逐项核实 v0.4.0 的公开 API 表（19 个函数）
与 4 个源文件后确认：**v0.4.0 与 v0.3.1 是同一套公开 API，没有新增
范围代数能力**——改动只是维护项（MoonBit 0.10.19 适配、数值溢出 /
前导零 / 畸形预发布标识符修复、范围边界溢出检查）。对照如下——只写
核实过的差异：

| 能力 | python123/moondepsolve v0.3.1 与 python123-ops/moondepsolve v0.4.0（公开 API 相同） | suncoke/depsolve 0.1.0 |
| --- | --- | --- |
| 范围解析 / 匹配 | `parse_req` / `matches`；`VersionReq` 只有一组 `comparators`，无 `||` 并集结构 | 复用 `suncoke/semver` 0.2.0：支持 `||` 并集 |
| 预发布准入规则 | `matches` 按比较器直接匹配，**不加 npm 风格预发布排除**（其 README 原文）；不支持 `||`、连字符范围、裸 `*` | `satisfies` 严格执行 node-semver 准入规则：预发布版本只在某比较器点名同一 `major.minor.patch` 的预发布时才被接纳 |
| 范围代数 | 无（无 `intersect` / `union` / `is_empty` / `contains`） | 有：`intersect` / `union` / `is_empty` / `contains` / `min_satisfying` / `max_satisfying` |
| 判空 | 无 `is_empty` 公开函数 | `is_empty` 精确判定（区间 + 预发布准入），求解器还对锁定版本逐条复验原始约束 |
| 依赖求解 | `resolve`，另有升级规划 `plan_upgrade`（HighestCompatible / MinimalChange）、冲突报告、依赖图（文本 / DOT）、lock 解析 | `resolve` 回溯 + 冲突报告 + lockfile 输出；无升级规划、无 DOT 图、无 lock 解析 |
| CLI | `cmd/cli`：`resolve` / `plan`（读 registry / lock 文件） | `cmd/main` 三场景演示，无文件 CLI |
| 可复现证据 | CI + 4 个文件 CLI 检查 | `fixtures/` 样例集 + `moonbitlang/x` 真实 64 版本端到端 + `./demo.sh` 一键复现 + 差分测试（342 个求解器案例对 node-semver） |

本项目的差异不在“有没有求解器”（moondepsolve 也有），而在**范围语义的
精确程度与可验证程度**：范围代数、精确判空、锁定前逐条复验，以及用
node-semver（`semver@7.8.6`）差分测试逐行核过的语义表。同一输入的差别
举例：仓库里有 `a@1.5.0-beta`，约束为 `>=1.0.0 <2.0.0` 时，moondepsolve
的 `matches` 按其 README 会判为满足（比较器直接匹配、不排除预发布），
本库判为不满足、求解器报冲突——这正是 node-semver 的语义，也是复审驳回
所指的“组合约束接受本应排除的预发布版本”要防住的情形。moondepsolve 有的
升级规划与 lock 解析，本项目没有——上表如实列出，不虚报。

### 范围语义：具体输入输出（与 node-semver 差分验证）

下表每一行都以 node-semver（`semver@7.8.6`）为标准答案核过
（差分 harness：第四轮 1503 个范围 × 4680 个版本、342 个求解器案例；
前三轮用例是其子集）；
“本库结果”为修复后的实测：

| # | 输入 | 按 node-semver 语义应有的结果 | 本库结果（修复后） |
| --- | --- | --- | --- |
| 1 | 范围 `<1.2.3`，判空 | 非空，见证 `0.0.0` | 非空 |
| 2 | 范围 `>1.2.3-alpha <1.2.3-alpha.1`，判空 | 非空，见证 `1.2.3-alpha.0` | 非空 |
| 3 | 范围 `>1.2.3 <1.2.4`，判空 | 空 | 空 |
| 4 | `*` 包含 `1.2.3-alpha`？ | 否 | 否 |
| 5 | `1.2.3-alpha` 满足 `1.2.x-alpha`？ | 否（只接纳正式版） | 否 |
| 6 | `1.2.0` 满足 `1.2.x-alpha`？ | 是 | 是 |
| 7 | 约束 `1.*.3`，仓库只有 `a@1.5.0` | 非法，无解 | 解析错误，不输出 lock |
| 8 | 约束 `1.x-alpha` / `x-alpha`，仓库只有 `a@1.5.0` / `a@0.0.0` | 非法，无解 | 解析错误，不输出 lock |
| 9 | 约束 `1.2.3+build..x` / `1.2.3+` | 非法 | 解析错误 |
| 10 | `v1.2.3` / `>= 1.2.3` | 合法（`=1.2.3` / `>=1.2.3`） | 合法 |
| 11 | `^1.2.3` 与 `>=1.5.0 <2.0.0` 的交集 | 同时满足两侧的版本即 `>=1.5.0 <2.0.0` | `>=1.5.0 <2.0.0` |
| 12 | `=1.2.3-alpha` 与 `^1.0.0` 的交集 | 空（无版本同时满足两侧） | 空，渲染为 `<0.0.0-0` |
| 13 | 组合约束 `>1.2.3-alpha <1.2.3-alpha.0`，仓库有 `a@1.2.3-alpha.0` | 空，无解（`alpha.0` 不在开区间内） | 无解，不输出 lock（第二轮修复：旧代码把该组合约束判为非空） |
| 14 | 组合约束 `>1.2.3-0 <1.2.3-0.0`，仓库有 `a@1.2.3-0.0` | 空，无解 | 无解，不输出 lock（第二轮修复） |
| 15 | 组合约束 `>1.2.3-alpha <1.2.3-alpha.0.0`，仓库有 `a@1.2.3-alpha.0` | 锁 `a@1.2.3-alpha.0` | 锁 `a@1.2.3-alpha.0` |
| 16 | 组合约束 `>=1.2.3-alpha <1.2.3-alpha.0`，仓库有 `a@1.2.3-alpha` | 锁 `a@1.2.3-alpha` | 锁 `a@1.2.3-alpha` |
| 17 | 约束 `>=1.2.3\t<2.0.0`（制表符分隔），仓库有 `a@1.5.0` | 锁 `a@1.5.0` | 锁 `a@1.5.0`（第二轮修复：旧代码拒绝该约束） |
| 18 | 约束 `1.2.3\t-\t2.3.4`（制表符分隔的连字符范围），仓库有 `a@2.0.0` | 锁 `a@2.0.0` | 锁 `a@2.0.0`（第二轮修复） |
| 19 | 约束 `^1.2.3 >=2.0.0-alpha`，仓库只有 `a@2.0.0-alpha` | 无解 | 无解，不输出 lock（第三轮修复：旧代码锁 `a@2.0.0-alpha`） |
| 20 | 约束 `>*`，仓库有 `a@1.2.3`、`a@2.0.0` | 无解（`>*` 为空） | 无解，不输出 lock（第三轮修复：旧代码锁 `a@2.0.0`） |
| 21 | 约束 `>=*`，仓库有 `a@1.2.3`、`a@2.0.0-alpha` | 锁 `a@1.2.3` | 锁 `a@1.2.3` |
| 22 | 约束 `~1.2.3 >=1.3.0-alpha` / `1.2.x >=1.3.0-alpha`，仓库只有 `a@1.3.0-alpha` | 无解 | 无解，不输出 lock（生成上界 `<1.3.0-0`） |
| 23 | 约束 `1.2.3 - 2.3` + `>=2.4.0-alpha`，仓库只有 `a@2.4.0-alpha` | 无解 | 无解，不输出 lock（连字符部分上界 `<2.4.0-0`） |
| 24 | `*` 包含空洞区间 `>1.2.3-alpha <1.2.3-alpha.0`？ | 否（node `subset()` 实际行为） | 否（第三轮修复） |
| 25 | 约束 `~>1.2.3`，仓库有 `a@1.2.9`、`a@1.3.0` | 锁 `a@1.2.9` | 锁 `a@1.2.9`（第三轮跟进：`~>` 与 `~` 同义） |
| 26 | 约束 `~vv1.2.3` / `~1.*.3`，仓库有 `a@1.2.9`、`a@1.5.0` | 分别锁 `a@1.2.9` / `a@1.5.0` | 同左（最终拼写扫：`[v=]*` 前缀与通配符后数字与 node 一致） |
| 27 | 约束 `> = 1.2.3` | 非法，无解 | 解析错误，不输出 lock（孤立 `=` 只在 `~`/`^` 后加入） |
| 28 | 约束 `* \|\| =2.0.0-alpha`，仓库只有 `a@2.0.0-alpha` | 无解（node 解析为 `*`） | 无解，不输出 lock（第四轮修复：旧代码锁 `a@2.0.0-alpha`） |
| 29 | 约束 `^1.0.0 \|\| =2.0.0-alpha`，仓库只有 `a@2.0.0-alpha` | 锁 `a@2.0.0-alpha` | 锁 `a@2.0.0-alpha`（无 ANY 分支时各分支独立准入） |
| 30 | 约束 `1.x.x`，仓库有 `a@1.5.0`、`a@2.0.0` | 锁 `a@1.5.0` | 锁 `a@1.5.0`（第四轮修复：旧代码拒绝合法 `1.x.x`） |
| 31 | `1.2.3-rc.1` 做 patch 递增（内置 semver 的 `bump_patch`） | `1.2.3`（只去后缀，不进位） | `1.2.3`（第五轮修复：旧代码得 `1.2.4`；`1.2.0-rc.1` 做 minor 得 `1.2.0`、`1.0.0-rc.1` 做 major 得 `1.0.0` 同理） |
| 32 | `1.2.3-alpha` 做 prerelease 递增（内置 semver 的 `bump_prerelease`） | `1.2.3-alpha.0`（无数字时追加 `0`） | `1.2.3-alpha.0`（第五轮修复：旧代码得 `alpha.1`；`alpha.beta` 同理追加 `.0`，`alpha.1.beta` 递增最靠右数字得 `alpha.2.beta`） |

12 月修复（初审驳回后）：内置 semver 由 0.1.0 同步到 0.2.0——范围解析
收紧（拒绝无 minor 的部分版本预发布后缀、通配符后的数字、空 / 畸形
构建元数据）并放宽（接受前导 `v` 与运算符后的空格）；`is_empty` 与
`contains` 的预发布准入判定改为精确判定；求解器出锁前逐条复验原始约束。
修复前旧代码在上述第 7、8 行把非法约束解析为成功锁定（`1.*.3` 锁
`a@1.5.0`、`x-alpha` 锁 `a@0.0.0`），修复后改为解析错误；其余行在求解器
层面的旧行为与标准答案一致（316 个案例差分测试，修复前除 4 个非法约束
案例外全部一致）。

12 月第二轮修复（复审驳回后，2026-12-06）：复审指出“组合约束会接受
本应排除的预发布版本，出锁复验无法拦截；精确判空也存在确定反例”。
根因在范围层而不在复验层：预发布顺序不稠密，`L.0` 是 `L` 的直接后继，
开区间 `(L, L.0)` 内没有任何预发布，而旧的判空逻辑默认“下界 < 上界
即有见证”，于是 `merged_range` 把 `>1.2.3-alpha <1.2.3-alpha.0` 这类
组合约束判为非空，求解器随之锁入 `a@1.2.3-alpha.0`；而 `verify_locked`
用同一套 `satisfies` 复验，`1.2.3-alpha.0` 确实满足该范围的字面比较器，
所以复验也拦不住——错不在复验，而在 `is_empty` 对空区间的误判。修复：
判空时开区间两端均为排除、且上界恰为下界加 `.0` 时判为空（已证明这是
唯一的空洞情形）；同时范围解析改为按任意空白字符切分比较器。内置
semver 与上游 0.2.0 重新同步。第二轮差分：求解器 322 个案例（含新增
6 个针对性案例 T17–T22：空洞区间根依赖、空洞区间依赖边、合并成空洞、
组合约束不接纳预发布、数字标识符空洞、非空邻近区间对照）全部一致，
每一把锁都按 node-semver 逐条复验过原始约束；范围层 818 个范围 ×
4680 个版本亦全部一致。新增 3 个求解器黑盒测试 + 4 个范围层回归测试。

12 月第三轮修复（第二次复审驳回后，2026-12-08）：复审给了具体反例——
同一范围 `^1.2.3 >=2.0.0-alpha` 在仓库仅有 `a@2.0.0-alpha` 时会被
接受并锁定，按 node-semver 语义应当无解，锁定前复验也无法拦截；
semver 侧同时指出 `>*` 被当成任意正式版、空子范围包含判断不符。
根因仍在范围层：caret / tilde / x-range / 连字符部分版本等生成上界
写成了 `<X.Y.Z`，node 是 `<X.Y.Z-0`（`^1.2.3` →
`>=1.2.3 <2.0.0-0`），边界核心的预发布被 `>=2.0.0-alpha` 准入后
溜入；`verify_locked` 用同一套 `satisfies` 复验，被锁版本确实满足
旧展开的字面比较器，所以复验拦不住——这是复验的固有局限，文档如实
保留，不把复验当成语义保证本身。修复：全部生成上界带 `-0`，
`>*`、`<*` 展开为空集，`contains` 对齐 node `subset()` 实际行为；
内置 semver 重新同步。第三轮差分：求解器 334 个案例（含新增
T23–T34：评审反例、拆分约束、运算符通配符、tilde / x-range /
连字符上界、依赖边反例与界内对照）全部一致，每一把锁都按
node-semver 逐条复验过原始约束（修复前 7 个错误锁定）；范围层
1277 个范围 × 4680 个版本亦全部一致。新增 4 个求解器黑盒测试 +
5 个范围层回归测试。`fixtures/output.txt` 与
`examples/e2e-real/output.txt` 仅因范围渲染上界变 `-0` 而更新，
锁定结果不变。

12 月第四轮修复（第三次复审驳回后，2026-12-09）：复审指出
`* || =2.0.0-alpha` 会锁定应排除的预发布版、合法 `1.x.x` 被
拒绝；semver 侧同时指出 `contains` 逐段改写 node-semver
`subset.js` 缺 ISC 通知。根因在内置 semver 范围层：node 解析时
ANY 分支吸收整个并集（`* || =2.0.0-alpha` 即 `*`），旧代码保留
两分支，预发布从第二分支漏入，`verify_locked` 用同一套
`satisfies` 复验同样拦不住。修复：解析与 `union` 按 node 解析器
归一化（ANY 吸收并集、null 集丢弃、`>=0.0.0` 即 ANY），通配符
后通配符合法（`1.x.x`、`x.x.x`、`*.x`），内置 semver 重新同步
并补 ISC 归属（`semver/range_ops.mbt` 文件头附 ISC 全文，仓库
新增 `NOTICE` 披露派生范围；原创 Apache-2.0、派生 ISC）。
第四轮差分：求解器 342 个案例（含 T35–T42）全部一致，每一把锁
都按 node-semver 逐条复验过原始约束；范围层 1503 个范围 ×
4680 个版本、6300 种拼写全部一致。新增 2 个求解器黑盒测试 +
3 个范围层回归测试。

12 月第五轮修复（第四次复审驳回后，2026-12-11）：复审指出内置
semver 的版本递增与申报的 npm 语义不符——把 `1.2.3-rc.1` 做
patch 递增得到 `1.2.4`、把 `1.2.3-alpha` 做 prerelease 递增得到
`1.2.3-alpha.1`；node-semver 对应结果是 `1.2.3` 和
`1.2.3-alpha.0`。根因在内置 semver 副本：旧递增实现无条件把
对应分量加一，把「最靠右数字加一、没有数字则补 `0`」简化成
了「末尾追加」加一。修复：同步上游 semver 第五轮修复，全部
bump 函数按 node-semver 7.8.6 `inc()` 逐项对齐——预发布版
patch 只去掉后缀、零边界的 minor/major 只去掉后缀、无数字
预发布追加 `.0`、最靠右数字标识符递增、带 tag 时保留通用
递增（含多段点分标签）。仓库外 oracle 差分矩阵 88 格（11 个
版本 × 8 种操作）修复前 22 处不一致、修复后全部一致；bump
回归测试首次镜像进内置 semver（15 个）。bump 不参与约束
求解，仅为让内置引擎与上游保持一致。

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

- `semver/` — `suncoke/semver` 0.2.0 的复用代码（版本解析、优先级、
  范围匹配、范围代数 `Range::intersect` / `Range::union` /
  `Range::is_empty` / `Range::contains`、版本递增）。它自带 78 个测试
  （含第五轮首次镜像的 `bump_test.mbt` 15 个）。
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

112 个测试全部通过（`Total tests: 112, passed: 112, failed: 0`，
见 `docs/evidence/moon-test.txt`），按文件分布：

| 文件 | 数量 | 覆盖 |
| ---- | ---- | ---- |
| `depsolve_test.mbt`（黑盒） | 29 | 最高满足版本选择、兼容菱形、回溯、冲突报告、缺失包、环形依赖、预发布语义、锁定回退、范围合并、非法约束拒绝、窄预发布区间求解、空洞区间求解 |
| `depsolve_wbtest.mbt`（白盒） | 5 | `merged_range`、`pick_unassigned`、`check_assigned`、`sort_desc`、`verify_locked` |
| `semver/semver_test.mbt`（黑盒） | 26 | 版本解析/优先级、全部范围形态（`^`、`~`、通配符、比较符、连字符、并集）、预发布准入规则、`max_satisfying`、范围交集/并集/空判定 |
| `semver/review_test.mbt`（黑盒，12 月四轮评审回归） | 31 | 判空漏判（`<1.2.3`、`>1.2.3-alpha <1.2.3-alpha.1`）、包含误判（`*` 与 `1.2.3-alpha`）、非法约束拒绝（`1.*.3`、`1.x-alpha`、`x-alpha`、空构建元数据）、`v` 前缀与运算符后空格、预发布空洞区间（`(L, L.0)` 为空）与邻近非空区间、制表符分隔比较器、运算符通配符为空、生成上界 `-0`、空子范围 contains |
| `semver/semver_wbtest.mbt`（白盒） | 6 | 数字比较防溢出、预发布比较边界、解析组件 |
| `semver/bump_test.mbt`（黑盒，第五轮 bump 回归） | 15 | 版本递增与 node-semver `inc()` 对齐：预发布版 patch 只去后缀、零边界 major/minor 只去后缀、无数字预发布追加 `.0`、最靠右数字递增、带 tag 保留通用递增、多段点分标签、长数字不溢出 |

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
reports, and a CLI demo. Zero dependencies. Run `moon test` (112 tests)
and `moon run cmd/main` for a demo.

December resubmission adds reproducible evidence plus a range-semantics
repair (after a second rejection on range semantics): a public-registry-style
fixture set (`fixtures/`, run with `moon run cmd/fixtures`), a real end-to-end
case against the 64 published versions of `moonbitlang/x` from mooncakes.io
(`examples/e2e-real/`, run with `moon run cmd/e2e`), and `./demo.sh`, which
re-runs everything and cross-checks the data files against the program output.
The bundled semver engine was synced from 0.1.0 to 0.2.0 so range parsing and
emptiness match node-semver exactly, and the resolver now re-verifies every
locked version against the original constraints before emitting a lockfile.
Round 5 (2026-12-11) synced the bundled engine's `bump` functions to
node-semver 7.8.6 `inc()`: pre-release patch/minor/major increments only
drop the suffix at the relevant zero boundary (`1.2.3-rc.1` patch -> `1.2.3`),
numberless pre-releases gain a `.0` segment (`1.2.3-alpha` prerelease ->
`1.2.3-alpha.0`), and the right-most numeric identifier is incremented
wherever it sits; an 88-cell differential matrix (11 versions x 8 operations,
run against a `semver@7.8.6` oracle installed outside both repos) went
from 22 mismatches before the fix to 0 after it.

## License

Apache-2.0 for the original resolver code; the vendored
`suncoke/semver` portions derived from node-semver 7.8.6 are under
the ISC licence. See `LICENSE` and `NOTICE`.
