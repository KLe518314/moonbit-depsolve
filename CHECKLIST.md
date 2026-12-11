# 修复查验清单 — 2026-12-05（12 月初审驳回后）

按 `pre_submit_double_check` 技能：第一遍逐条对规则，第二遍核提交物本身。
查验人：修复执行子代理；飞书报名表不在此列（改表须 kle 本人登飞书）。

## 第一遍：逐条对规则

- [x] **实质新增工作 / 重复不计入**（大赛规则：“已有项目必须包含本期完成的实质新增工作”，“验收只计算本期新增的实质工作”）：本次修复是 2026-12-05 本期内新做的工作——内置 semver 由 0.1.0 同步到 0.2.0（新增 `range_ops.mbt`、`bump.mbt` 等）、求解器新增出锁前逐条复验（`verify_locked`）、3 个新测试（2 黑盒 + 1 白盒）、moondepsolve 对照表与 12 行输入输出语义表、可复现证据重跑。不是 12 月证据工作的重复。
- [x] **范围语义与 node-semver 精确一致**：差分 harness（node-semver `semver@7.8.6` 为标准答案）修复后全部一致——范围电池 111 个范围 × 960 个版本（内置 semver）、求解器 316 个案例（90 SAT / 222 UNSAT / 4 解析错误），`ALL MATCH`。
- [x] **不造假数据**：所有数字均出自工具输出——`moon test` 71/71、`./demo.sh` 全绿、moondepsolve 对照出自 mooncakes.io 页面（2026-12-05 23:01 UTC 抓取，公开 API 表 19 个函数、4 个源文件）。
- [x] **无占位符**：文档中无 TODO / 待填项；SUBMISSION.md 的“最新 commit”一行按仓库惯例在修复提交之后另起一笔文档提交补 hash（见“待办”）。
- [x] **不碰飞书报名表**：未动；改表重交由主聊与 kle 处理。
- [x] **不碰无关文件**：只改本仓库文件；`cmd/difftest/`、`cmd/resdiff/` 等 harness 目录已删。
- [x] **不花钱**：本次修复无任何支出。

## 第二遍：核提交物本身

- [x] `moon test`：71/71 通过（53 原有 + 18 新增：vendored `v` 测试 1 + 回归 14 + 求解器黑盒 2 + 白盒 `verify_locked` 1）。
- [x] `moon check --deny-warn`：干净，无警告。
- [x] `moon fmt` 已跑；`moon info` 的 `.mbti` 变化符合预期（内置 semver 新增公开 API：`min_satisfying`、`contains`、bump 系列、`compare_to`、`eq`、`from_parts` 等）。
- [x] `./demo.sh` 全绿：`moon test`、`cmd/main`、`cmd/fixtures`、`cmd/e2e` 与两项交叉校验均通过；`fixtures/output.txt` 与 `examples/e2e-real/output.txt` 与修复前逐字节一致（只有 `docs/evidence/moon-test.txt` 变了一行：53 → 71）。
- [x] README（`README.mbt.md`，`README.md` 为其符号链接）与申报书数字一致：71 测试；“只补证据、不改核心逻辑”的过期表述已修正；内置 semver 版本号改为 0.2.0、测试数改为 46；“`is_empty` 用精确界分析”与代码一致。
- [x] 对照表与 12 行输入输出语义表已写入 README 与申报书；表中“它没有”的每一项都经 mooncakes 页面核实，“它有、我没有”的项（升级规划、lock 解析、文件 CLI）如实列出。
- [x] CHANGELOG 的 Unreleased 一节已修正（“只补证据”改为“先补证据，后修范围语义”）并新增修复条目；SUBMISSION.md 测试数与定位表述已同步。
- [x] 差分 harness 修复前基线已留档（求解器 `/tmp/resdiff-out-prefix.txt`，4 个 `PARSED-BUG`；修复后 `/tmp/resdiff-out-fixed.txt`，`ALL MATCH`）。

## 待办（不属于本次修复）

- 修复提交 push 后，另起一笔文档提交，把 SUBMISSION.md“最新 commit”一行补为本次修复提交的 hash（仓库此前也是这么做的）。
- 飞书报名表重交：由主聊与 kle 处理。

---

# 修复查验清单 — 2026-12-06（12 月复审驳回后，第二轮）

按 `pre_submit_double_check` 技能：第一遍逐条对规则，第二遍核提交物本身。
查验人：修复执行子代理；飞书报名表不在此列（改表须 kle 本人登飞书）。

## 第一遍：逐条对规则

- [x] **实质新增工作 / 重复不计入**（大赛规则）:本次修复是 2026-12-06 本期内新做的工作——范围层 `is_empty` 补上预发布顺序的唯一空洞（`is_immediate_successor`，新算法）、范围解析改为任意空白字符切分、内置 semver 与上游 0.2.0 重新同步、3 个求解器黑盒测试 + 4 个范围层回归测试、moondepsolve v0.4.0 复核、6 行新语义表、求解器差分 T17–T22 与第二轮范围差分 harness（818 个范围 × 4680 个版本）。
- [x] **范围语义与 node-semver 精确一致**：求解器差分 322 个案例（65 SAT / 257 UNSAT）`ALL MATCH`，每一把锁都按 node-semver 逐条复验过原始约束；范围层第二轮差分 818 个范围 × 4680 个版本、325 组交集、26 组包含、46 个非法范围 `ALL MATCH`；第一轮 harness（111 × 960，求解器 316）重跑亦 `ALL MATCH`。复审指出的“出锁复验无法拦截”已查清根因在范围层而非复验层（`verify_locked` 用同一套 `satisfies` 复验，被锁版本确实满足字面比较器，错在 `is_empty` 对空区间的误判），修复说明已写入 README 与申报书，不甩锅、不虚报。
- [x] **生态库现状已复核**：moondepsolve v0.4.0（新命名空间 `python123-ops/moondepsolve`，mooncakes.io 与 GitHub README 均已读，公开 API 层，未运行其代码）与 v0.3.1 是同一套 19 个公开函数、4 个源文件，无范围代数、无 `||`、无 `format_req`；改动只是维护项。对照表如实写明双方各有什么（含本项目没有的升级规划 / lock 解析），并写明 moondepsolve 的 `matches` 按其 README 不加 npm 风格预发布排除这一语义边界。
- [x] **不造假数据**：所有数字均出自工具输出——`moon test` 78/78、求解器差分 322 案例、moondepsolve v0.4.0 对照出自 mooncakes.io 页面（2026-12-06 14:13 UTC 抓取，公开 API 表 19 个函数、4 个源文件）与 GitHub README。
- [x] **无占位符**：文档中无 TODO / 待填项；SUBMISSION.md 的“最新 commit”一行按仓库惯例在修复提交之后另起一笔文档提交补 hash（见“待办”）。
- [x] **不碰飞书报名表**：未动；改表重交由主聊与 kle 处理。
- [x] **不碰无关文件**：只改本仓库文件；`cmd/difftest/`、`cmd/difftest2/`、`cmd/resdiff/` 等 harness 目录已删；`cmd/difftest2` 的生成器在 `~/workspace/hackathons/diff-harness/` 留档，不进仓库。
- [x] **不花钱**：本次修复无任何支出。

## 第二遍：核提交物本身

- [x] `moon test`：78/78 通过（71 原有 + 7 新增：求解器黑盒 3 + 范围层 `review2-` 4）。
- [x] `moon check --deny-warn`：干净，无警告（harness 目录已删后再跑）。
- [x] `moon fmt` 已跑；`moon info` 已跑，`.mbti` 无变化（新辅助函数均为 private，无公开 API 变化）。
- [x] `./demo.sh` 全绿：`moon test`、`cmd/main`、`cmd/fixtures`、`cmd/e2e` 与两项交叉校验均通过；`fixtures/output.txt` 与 `examples/e2e-real/output.txt` 与修复前逐字节一致（只有 `docs/evidence/moon-test.txt` 变了一行：71 → 78）。
- [x] README（`README.mbt.md`，`README.md` 为其符号链接）与申报书数字一致：78 测试、322 求解器案例；内置 semver 测试数改为 50（46 + 4 个 `review2-` 回归测试）。
- [x] 对照表与 18 行输入输出语义表已写入 README 与申报书；表中“它没有”的每一项都经 mooncakes 页面与 GitHub README 核实，“它有、我没有”的项（升级规划、lock 解析、文件 CLI）如实列出。
- [x] CHANGELOG 新增 2026-12-06 第二轮修复条目；SUBMISSION.md 测试数与修复说明已同步，截止口径仍为“以官方通知为准（群里没公布，无硬截止）”。
- [x] 差分 harness 输出已留档（求解器 `/tmp/resdiff-out-r2.txt`，`ALL MATCH`；范围层 `/tmp/diff2-out.txt`，`ALL MATCH`）。

## 待办（不属于本次修复）

- 修复提交 push 后，另起一笔文档提交，把 SUBMISSION.md“最新 commit”一行补为本次修复提交的 hash（仓库此前也是这么做的）。
- 飞书报名表重交：由主聊与 kle 处理。

---

# 修复查验清单 — 2026-12-08（12 月第二次复审驳回后，第三轮）

按 `pre_submit_double_check` 技能：第一遍逐条对规则，第二遍核提交物本身。
查验人：修复执行子代理；飞书报名表不在此列（改表由主聊处理）。

## 第一遍：逐条对规则

- [x] **实质新增工作 / 重复不计入**（大赛规则）：本次修复是 2026-12-08 本期内新做的工作——生成上界全部改 `<X.Y.Z-0`、`>*` / `<*` 空集展开、`contains` 按 node `subset()` 重写、内置 semver 重新同步、4 个求解器黑盒测试 + 5 个范围层回归测试、6 行新语义表、求解器差分 T23–T34 与第三轮范围差分 harness（1234 个范围 × 4680 个版本）。
- [x] **范围语义与 node-semver 精确一致**：求解器差分 334 个案例（67 SAT / 263 UNSAT / 4 解析错误）`ALL MATCH`，每一把锁都按 node-semver 逐条复验过原始约束，修复前基线 7 个错误锁定（含评审反例 `^1.2.3 >=2.0.0-alpha` 锁 `a@2.0.0-alpha`、`>*` 锁 `a@2.0.0`）；范围层第三轮差分 1234 个范围 × 4680 个版本、380 组交集、52 组包含、106 个非法范围 `ALL MATCH`。复审指出的“锁定前复验无法拦截”已查清根因在范围展开而非复验层（`verify_locked` 用同一套 `satisfies` 复验，被锁版本满足旧展开的字面比较器），局限说明已写入 README 与申报书，不甩锅、不虚报。
- [x] **不造假数据**：所有数字均出自工具输出——`moon test` 87/87、求解器差分 334 案例、`./demo.sh` 全绿。
- [x] **无占位符**：文档中无 TODO / 待填项；SUBMISSION.md“最新 commit”一行按仓库惯例在修复提交之后另起一笔文档提交补 hash。
- [x] **不碰飞书报名表**：未动；改表重交由主聊处理。
- [x] **不碰无关文件**：只改本仓库文件；`cmd/resdiff/`、`cmd/difftest3/` 等 harness 目录已删；生成器在 `~/workspace/hackathons/diff-harness/` 留档，不进仓库。
- [x] **不花钱**：本次修复无任何支出。

## 第二遍：核提交物本身

- [x] `moon test`：87/87 通过（78 原有 + 9 新增：求解器黑盒 4 + 范围层 `review3-` 5）。
- [x] `moon check --deny-warn`：干净，无警告（harness 目录已删后再跑）。
- [x] `moon fmt` 已跑；`moon info` 已跑，`.mbti` 无变化（新辅助函数均为 private，无公开 API 变化）。
- [x] `./demo.sh` 全绿：`moon test`、`cmd/main`、`cmd/fixtures`、`cmd/e2e` 与两项交叉校验均通过；`fixtures/output.txt` 与 `examples/e2e-real/output.txt` 仅因范围渲染上界变 `-0` 更新（锁定结果不变，lockfile 逐字节不变），`docs/evidence/moon-test.txt` 变一行（78 → 87）；`scripts/check_fixtures.py` 的 caret 规范化期望同步改 `-0`。
- [x] README 与申报书数字一致：87 测试、334 求解器案例、24 提交；内置 semver 测试数改为 55（50 + 5 个 `review3-` 回归测试）；语义表扩到 24 行；演示输出上界已改 `-0`。
- [x] CHANGELOG 新增 2026-12-08 第三轮修复条目；SUBMISSION.md 测试数与修复说明已同步，截止口径仍为“以官方通知为准（群里没公布，无硬截止）”。
- [x] 差分 harness 输出已留档（求解器 `/tmp/resdiff-compare.txt`，`ALL MATCH`，修复前 7 个错误锁定；范围层 `/tmp/diff3-compare.txt`，`ALL MATCH`）。

## 待办（不属于本次修复）

- 修复提交 push 后，另起一笔文档提交，把 SUBMISSION.md“最新 commit”一行补为本次修复提交的 hash。
- 飞书报名表重交：由主聊处理。

# 跟进查验 — 2026-12-08（第三轮重交前自查：`~>` 解析对齐）

- [x] **已知洞已补**：内置 semver 同步 `~>` tilde 拼写对齐（node 运算符
  `~>?`，`~>1.2.3` 展开 `>=1.2.3 <1.3.0-0`）；相邻拼写扫过与 node 一致。
- [x] **差分复跑**：范围层 1277 个范围 × 4680 个版本全部一致；求解器
  334 案例 `ALL MATCH`；harness 目录已删，不入仓。
- [x] `moon test` 89/89（87 + 2 个范围层回归测试；内置 semver 57 个）；
  `moon check --deny-warn` 干净；`./demo.sh` 全绿。
- [x] README / 申报书 / SUBMISSION 数字一致：89 测试、26 提交，语义表
  扩到 25 行，最新修复提交 `85aa692`。
- [x] 未碰飞书报名表。

# 最终拼写扫查验 — 2026-12-08（重交前）

- [x] **内置 semver 同步最终拼写扫对齐**：5040 种组合生成的比较器
  拼写与 node-semver 7.8.6 全部一致（`[v=]*` 前缀、`~1.*.3`
  通配符后数字、`> = 1.2.3` 类孤立 `=`）；harness 生成目录已删，
  不入仓。
- [x] **差分复跑**：范围层 1277 个范围 × 4680 个版本 `ALL MATCH`；
  求解器 334 案例 `ALL MATCH`。
- [x] `moon test` 92/92（89 + 3 个范围层回归测试）；
  `moon check --deny-warn` 干净；`./demo.sh` 全绿。
- [x] README / 申报书 / SUBMISSION 数字一致：92 测试、28 提交，
  语义表扩到 27 行，最新修复提交 `14b4b6a`。
- [x] 未碰飞书报名表。

# 第四轮修复查验 — 2026-12-09（第三次复审驳回后）

- [x] **评审反例复现并修复**：`* || =2.0.0-alpha` 旧锁
  `a@2.0.0-alpha`、node 无解（ANY 吸收并集）；`1.x.x` 旧解析
  报错、node 合法。现解析/`union` 按 node 归一化，通配符后
  通配符合法，内置 semver 重新同步。
- [x] **ISC 归属补齐**：`semver/range_ops.mbt` 文件头 ISC 全文 +
  仓库 `NOTICE` 披露派生范围；README/申报书许可证节更正；
  `moon.mod` 为 `Apache-2.0 AND ISC`。
- [x] **差分复跑**：求解器 342 案例（73 SAT / 265 UNSAT /
  4 解析错误）`ALL MATCH`，每一把锁按 node 逐条复验；范围层
  1503 个范围 × 4680 个版本、6300 种拼写 `ALL MATCH`；
  harness 生成目录已删，不入仓。
- [x] `moon test` 97/97（92 + 2 求解器 + 3 范围层）；
  `moon check --deny-warn` 干净；`./demo.sh` 全绿。
- [x] README / 申报书 / SUBMISSION 数字一致：97 测试、30 提交，
  语义表扩到 30 行。
- [x] 未碰飞书报名表。

# 第五轮同步查验 — 2026-12-11（第四次复审驳回后，semver 侧 bump 修复）

- [x] **评审反例**：内置 semver 的 `bump_patch("1.2.3-rc.1")`
  旧得 `1.2.4`、node 得 `1.2.3`；`bump_prerelease("1.2.3-alpha")`
  旧得 `1.2.3-alpha.1`、node 得 `1.2.3-alpha.0`。已同步上游
  第五轮修复，全部 bump 按 node-semver 7.8.6 `inc()` 对齐。
- [x] **差分矩阵**：仓库外 /tmp/semver-oracle（semver@7.8.6）
  11 版本 × 8 操作 = 88 格，修复前 22 不一致、修复后 0；
  探针（多段标签、纯数字串等）另行核过。oracle 不入仓。
- [x] **同步**：`semver/bump.mbt` 与上游逐字一致；`bump_test.mbt`
  首次镜像（15 测试，含 2 个 `round5-`）。未改求解器代码。
- [x] `moon test` 112/112（97 + 15 镜像的 bump 测试）；
  `./demo.sh` 本轮未重跑——bump 不参与求解、行为变化不改
  演示输出，如实记录。
- [x] README / 申报书 / SUBMISSION 数字一致：112 测试、31 提交
  （HEAD 含第五轮同步提交 `ecd9cbb`，文档提交在后，推送后
  totals 提交由协调方更正），语义表扩到 32 行（31–32 为 bump
  两行，沿用语义表「修复后实测」口径）。
- [x] 未碰飞书报名表。
