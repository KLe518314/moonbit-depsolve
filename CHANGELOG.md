# Changelog

All notable changes to `suncoke/depsolve` are documented here. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## Unreleased — 2026-12-15（内置 semver 同步第七轮修复）

姊妹项目 semver 第六次复审被驳回：评审否定数字标识符按
IEEE-754 double 判等的口径，要求 SemVer 2.0.0 完整数值排序。
本次同步上游第七轮修复：内置 semver 数字预发布标识符比较改
精确大整数数值比较（`9007199254740992 < 9007199254740993`、
`99999999999999999999 < 100000000000000000000`）；bump 递增保留
node MAX_SAFE 语义。113 个测试全部通过，`./demo.sh` 全绿。

### Fixed

- 内置 semver 大数标识符比较按 SemVer 2.0.0 第 11.4.1 条精确
  数值排序，删除 double 判等；求解器的 satisfies/判空/选版走
  同一 compare 自动跟随。范围满足性在超大标识符上与 node 有意
  不同，是遵循 SemVer 标准的取舍。

## Unreleased — 2026-12-14（12 月第五次复审驳回后的第六轮修复）

本项目初审已通过（2026-12-14 18:08 通知）；姊妹项目 semver
因大数预发布标识符递增被驳回。本次同步上游 semver 第六轮
修复：内置 semver 只递增 numberify 范围内（小于
MAX_SAFE_INTEGER）的数字标识符。112 个测试全部通过，
`./demo.sh` 全绿。（同轮的 double 判等比较口径已被第七轮
取代，见上。）

### Fixed

- 内置 semver 大数标识符递增对齐 node-semver 7.8.6
  （`rc.99999999999999999999` 递增追加 `.0`）。

## Unreleased — 2026-12-11（12 月第四次复审驳回后的第五轮修复）

12 月第四次复审驳回理由：内置 semver 的版本递增与申报的 npm
语义不符——把 `1.2.3-rc.1` 做 patch 递增得到 `1.2.4`、把
`1.2.3-alpha` 做 prerelease 递增得到 `1.2.3-alpha.1`；
node-semver 对应结果是 `1.2.3` 和 `1.2.3-alpha.0`。本次同步
上游 semver 第五轮修复（`bump.mbt` 与仓库外 oracle 逐格核过：
11 个版本 × 8 种操作共 88 格矩阵，修复前 22 处不一致、修复后
全部一致），bump 回归测试首次镜像进内置 semver。112 个测试
全部通过（97 + 15 个镜像的 bump 测试）。`./demo.sh` 本轮未
重跑——bump 不参与求解且行为变化不改任何演示输出。

### Fixed

- 内置 semver 的 `bump_major` / `bump_minor` / `bump_patch` /
  `bump_prerelease` / `next_prerelease` 全部按 node-semver 7.8.6
  `inc()` 对齐：预发布版 patch 只去掉后缀（评审反例
  `1.2.3-rc.1` → `1.2.3`）；`x.y.0` 的 minor、`x.0.0` 的 major
  带预发布时只去掉后缀；无数字预发布追加 `.0`
  （`1.2.3-alpha` → `1.2.3-alpha.0`）；最靠右数字标识符递增
  （`1.2.3-alpha.1.beta` → `1.2.3-alpha.2.beta`）；带 tag 且现
  预发布含数字跟随时保留通用递增；多段点分标签合法（发布版
  `1.2.3` + `alpha.beta` → `1.2.4-alpha.beta.0`）。
- `bump_build` 保持原标注语义，文档标明非 node inc（与上游
  一致，本仓无相关承诺）。

### Added

- 内置 semver 镜像 `bump_test.mbt`（15 个测试，含 2 个 `round5-`
  回归测试），内置 semver 测试 63 → 78，全仓 97 → 112。
- README 与申报书新增 2 行第五轮语义表（第 31–32 行）。

## Unreleased — 2026-12-09（12 月第三次复审驳回后的第四轮修复）

12 月第三次复审驳回理由：范围 `* || =2.0.0-alpha` 会锁定应排除
的预发布版、合法 `1.x.x` 也被拒绝；semver 侧 `contains` 逐段
改写 node-semver `subset.js` 缺 ISC 通知。本次修复以
node-semver（`semver@7.8.6`）为标准答案，第四轮差分 harness
逐行核过（求解器 342 个案例、范围层 1503 个范围 × 4680 个
版本、6300 种拼写，全部一致）。97 个测试全部通过，
`./demo.sh` 全绿。

### Fixed

- 内置 semver 解析与 `union` 按 node 解析器归一化：ANY 分支
  吸收整个并集（`* || =2.0.0-alpha` 即 `*`，仓库只有
  `a@2.0.0-alpha` 时无解、不再误锁；`>=0.0.0` 即 ANY），
  null 集在并集中被丢弃。`verify_locked` 用同一套 `satisfies`
  复验的局限如实保留——错在范围层，已在范围层修。
- 通配符后通配符合法：`1.x.x`、`x.x.x`、`*.x` 现接受；
  `1.x.3`、`1.2.x.x` 仍拒绝。
- ISC 归属补齐：`semver/range_ops.mbt` 文件头附 ISC 全文，
  仓库新增 `NOTICE` 披露内置 semver 派生范围；原创
  Apache-2.0、派生 ISC，`moon.mod` 记为
  `Apache-2.0 AND ISC`。

### Added

- 2 个求解器黑盒测试（`round4-`）+ 3 个范围层回归测试。
- 求解器差分案例 T35–T42，总数 334 → 342，全部一致。
- README 与申报书新增 3 行第四轮语义表（第 28–30 行）。

## Unreleased — 2026-12-08（12 月第二次复审驳回后的第三轮范围语义修复）

### Fixed（第三轮跟进，重交前自查）

- 内置 semver 同步最终拼写扫对齐：5040 种比较器拼写与
  node-semver 7.8.6 全部一致（`[v=]*` 前缀、`~1.*.3`、孤立 `=`）。

- 内置 semver 同步 `~>` tilde 拼写对齐（node 运算符 `~>?`）；
  求解器差分 334 案例、范围层 1277 个范围 × 4680 个版本复跑
  全部一致。92 个测试全部通过，`./demo.sh` 全绿。

12 月第二次复审驳回理由：同一范围 `^1.2.3 >=2.0.0-alpha` 在仓库
仅有 `a@2.0.0-alpha` 时会被接受并锁定，按 node-semver 语义应当
无解，锁定前复验也无法拦截。本次修复以 node-semver
（`semver@7.8.6`）为标准答案，第三轮差分 harness 逐行核过
（求解器 334 个案例、范围层 1234 个范围 × 4680 个版本，全部一致；
修复前求解器 7 个错误锁定）。87 个测试全部通过。

### Fixed

- 生成上界全部改为 `<X.Y.Z-0`（caret / tilde / x-range / 部分
  版本 / 连字符部分上界）：`^1.2.3` 展开为 `>=1.2.3 <2.0.0-0`，
  `^1.2.3 >=2.0.0-alpha` 不再锁 `a@2.0.0-alpha`。根因说明：
  `verify_locked` 用同一套 `satisfies` 复验，被锁版本确实满足
  旧展开的字面比较器，所以复验拦不住——错在范围展开，不在复验，
  复验的这一局限如实保留。
- `>*` / `<*` 展开为空集 `<0.0.0-0`（旧代码把 `>*` 当任意
  正式版并会锁定最高正式版）；`>=*` 等仍为 `*`。
- `contains` 对齐 node `subset()` 实际行为，包括空子范围
  （`*` 不包含空洞区间与 `>*`）。
- 内置 semver 与上游重新同步；`scripts/check_fixtures.py` 的
  caret 规范化期望同步改 `-0` 上界。`fixtures/output.txt`、
  `examples/e2e-real/output.txt`、CLI 证据仅因渲染上界变 `-0`
  更新，锁定结果与 lockfile 不变。

### Added

- 4 个求解器黑盒测试（`depsolve_test.mbt`，以 `review3-` 开头）+
  5 个范围层回归测试（`semver/review_test.mbt`）。
- 求解器差分案例 T23–T34，求解器差分总数 322 → 334，全部一致，
  每一把锁都按 node-semver 逐条复验过原始约束。
- README 与申报书新增 6 行第三轮输入输出语义表（第 19–24 行）。

## Unreleased — 2026-12-06（12 月复审驳回后的第二轮范围语义修复）

12 月复审驳回理由：组合约束会接受本应排除的预发布版本，出锁复验
无法拦截；精确判空也存在确定反例。本次修复以 node-semver
（`semver@7.8.6`）为标准答案，用更广的差分 harness 逐行核过
（求解器 322 个案例、范围层 818 个范围 × 4680 个版本，全部一致；
第一轮 harness 亦仍全部一致）。78 个测试全部通过。

### Fixed

- 范围层 `is_empty` 补上预发布顺序的唯一空洞：`L.0` 是 `L` 的直接
  后继，开区间 `(L, L.0)` 内没有任何预发布——
  `>1.2.3-alpha <1.2.3-alpha.0`、`>1.2.3-0 <1.2.3-0.0` 等组合约束
  不再被 `merged_range` 判为非空，求解器不再锁入
  `a@1.2.3-alpha.0` 这类本应排除的预发布版本。根因说明：`verify_locked`
  之所以拦不住，是因为它用同一套 `satisfies` 复验，而被锁版本确实
  满足该范围的字面比较器——错在判空，不在复验。
- 范围解析改为按任意空白字符（空格 / 制表符 / 换行 / 回车）切分
  比较器：`>=1.2.3\t<2.0.0` 与 `1.2.3\t-\t2.3.4` 不再被拒绝。
- 内置 semver 与上游 `suncoke/semver` 0.2.0 重新同步。

### Added

- 3 个求解器黑盒测试（`depsolve_test.mbt`）：空洞区间根依赖锁不到
  任何版本、组合约束合并成空洞后仍无解、邻近非空区间仍能锁
  `alpha.0`；4 个范围层回归测试（`semver/review_test.mbt`，以
  `review2-` 开头）。
- 求解器差分案例 T17–T22（空洞区间根依赖、空洞区间依赖边、合并成
  空洞、组合约束不接纳预发布、数字标识符空洞、非空邻近区间对照），
  求解器差分总数 316 → 322，全部一致，每一把锁都按 node-semver
  逐条复验过原始约束。
- README 与申报书更新 moondepsolve 对照：2026-12-06 复核
  python123-ops/moondepsolve v0.4.0（与 v0.3.1 同一套 19 个公开
  函数，无新增范围代数能力），并新增 6 行第二轮输入输出语义表。

## Unreleased — 2026-12-03（12 月重新申报：先补证据，后修范围语义）

11 月初审驳回理由是缺少可复现的运行证据，本期先补了证据；12 月初审
随后又以范围语义问题驳回（约束 `1.*.3`、`1.x-alpha`、`x-alpha` 会被
解析为成功锁定），本期又修了核心逻辑。71 个测试全部通过。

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
- 测试覆盖说明写入 README（71 个测试按文件与场景分组：回溯、
  环、锁定回退、冲突报告、预发布语义、非法约束拒绝、窄预发布区间求解）。

### Fixed

- 内置 semver 由 0.1.0 同步到 0.2.0：范围解析收紧（拒绝无 minor 的
  部分版本预发布后缀、通配符后的数字、空 / 畸形构建元数据）并放宽
  （接受前导 `v` 与运算符后的空格）；`is_empty` 与 `contains` 的
  预发布准入判定改为精确判定；两个旧测试的交集渲染期望按 0.2.0 的
  规范化渲染更新。
- 求解器出锁前逐条复验原始约束（新增 `verify_locked`）：任一条不满足
  就报冲突、绝不输出 lockfile。修复前 `1.*.3` 会锁 `a@1.5.0`、
  `x-alpha` 会锁 `a@0.0.0`，修复后改为解析错误。
- README 与申报书新增 moondepsolve v0.3.1 对照表（2026-12-05 逐项
  核实其公开 API 表与 4 个源文件）与 12 行输入输出语义表。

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
