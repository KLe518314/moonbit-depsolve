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
