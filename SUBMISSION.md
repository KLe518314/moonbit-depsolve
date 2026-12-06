# 申报备忘 — MoonBit 黑客松 12 月重新申报（kle 本人最后三步）

> **12 月重新申报：11 月初审未通过，驳回理由是缺少可复现的运行证据
> （未找到本地提交交互、后端完整导入入口未选定原始仓库版本依赖解析
> 的可信记录、测试覆盖及自测不足以推断）。本期先补证据、后修核心逻辑
> （12 月初审又以范围语义问题驳回，修复见 README 新增章节），
> 详见下文“本期新增”。问卷仍由 kle 本人填。**

赛事：2026 MoonBit 国产基础软件生态开源大赛 · 12 月黑客松
方向：**赛道一 · 新项目方向**（只有这个方向有月度基础激励，12 月为 ¥300 Token + ¥500 = ¥800）
项目：`depsolve —— MoonBit 依赖解析器`

## 本期新增（12 月，证据工作）

针对 11 月驳回理由补的全部内容，均已 push 到仓库：

- **可复现演示**（README“可复现演示”章节）：从干净检出开始的完整
  命令（`moon test`、CLI 三个场景、样例集、真实端到端案例）及
  2026-12-03 实际跑出来的逐字输出；一键复现脚本 `./demo.sh`。
- **样例集**（`fixtures/`）：公开 registry 风格数据（4 个包、15 个
  版本：多版本、预发布版本、依赖冲突案例），`moon run cmd/fixtures`
  跑 F1–F4，输出存 `fixtures/output.txt`，`check_fixtures.py` 交叉校验。
- **真实端到端案例**（`examples/e2e-real/`）：`moonbitlang/x` 在
  mooncakes.io 上的 64 个已发布版本（0.1.0–0.5.10，原始响应存档），
  `moon run cmd/e2e` 跑 E1–E5，场景 E3 的 lockfile 存为 `lockfile.txt`，
  `check_e2e.py` 交叉校验。
- **测试覆盖说明**（README“测试”一节）：78 个测试按文件与场景分组
  （回溯、环、锁定回退、冲突报告、预发布语义），`moon test` 全过。
- **12 月修复**（初审驳回后，README“与生态现有库的关系与范围语义”
  一节）：内置 semver 由 0.1.0 同步到 0.2.0，范围解析与判空改为与
  node-semver 精确一致，求解器出锁前逐条复验原始约束；moondepsolve
  对照表与 12 行输入输出语义表见 README / 申报书。
- **12 月第二轮修复**（复审驳回后，2026-12-06）：判空补上预发布顺序
  的唯一空洞——开区间 `(L, L.0)` 内无预发布，组合约束
  `>1.2.3-alpha <1.2.3-alpha.0` 不再误判为非空、求解器不再锁入本应
  排除的预发布版本；范围解析按任意空白字符切分比较器；moondepsolve
  v0.4.0 复核与 6 行新语义表见 README / 申报书；求解器差分 322 个
  案例全部一致。

本地验证（2026-12-03 实测，工具链 moon 0.1.20261117；修复后 2026-12-05
重跑，见 `docs/evidence/moon-test.txt`）：

    ./demo.sh            # 一键重跑全部证据并交叉校验
    moon test            # Total tests: 78, passed: 78, failed: 0.
    moon run cmd/main    # CLI 三个场景，输出见 docs/evidence/cli-demo.txt
    moon run cmd/fixtures  # 样例 F1–F4，输出见 fixtures/output.txt
    moon run cmd/e2e     # 真实案例 E1–E5，输出见 examples/e2e-real/output.txt

## 第 1 步：把仓库推上 GitHub

仓库 https://github.com/KLe518314/moonbit-depsolve（公开，`main` 分支），
12 月证据与修复工作已推（见 `git log`）。
最新 commit：`9d661f4`（第二轮修复提交；另有本次 SUBMISSION.md 更新一笔提交在后）。

## 第 2 步：填飞书报名问卷（kle 本人）

从大赛官网（moonbitlang 官方赛事页）进入 12 月黑客松报名问卷（沿用
原有报名表），逐项填：

- 参赛形式：个人
- 参赛方向：新生态项目建设（新项目方向）
- GitHub ID：`KLe518314`
- 项目名称：`depsolve —— MoonBit 依赖解析器`
- 项目仓库链接：https://github.com/KLe518314/moonbit-depsolve
- 项目简介（可直接粘贴）：

  > 基于严格 SemVer 2.0.0 的 MoonBit 依赖解析器：版本范围交集/并集
  > （保留 node-semver 预发布准入规则的精确语义）、最高满足版本选择、
  > 回溯式依赖图解析（含冲突检测与可读的冲突报告），以及 CLI 演示。
  > 零依赖，78 个测试全部通过。12 月重新申报新增可复现证据：公开
  > registry 风格样例集（fixtures/，F1–F4）、对 moonbitlang/x 真实
  > 64 个已发布版本的端到端解析（examples/e2e-real/，含 lockfile），
  > 一键复现脚本 ./demo.sh；另修范围语义：与 node-semver 精确一致，
  > 出锁前逐条复验原始约束。

- 推荐人 GitHub ID：无（留空）。
- 姓名/联系方式：姓名按实填；**邮箱填 QQ 邮箱 946437204@qq.com**（2026-12-03 kle 定：不用 163 邮箱，11 月的驳回通知发到 163 上差点漏看；QQ 邮箱 Muse 能自己读，通知不会漏）。

## 第 3 步：加赛事通知微信群

公告要求加入赛事通知微信群获取验收安排（问卷页/官网有群入口）。
11 月已加过群的，确认群昵称仍为 GitHub ID `KLe518314` 即可。

## 钱怎么回来

- 初审通过 → 次日发价值 ¥300 的 MoonBit365 Token；项目通过 12 月验收 → 完成支持 ¥500；
  合计 ¥800。Token 领取须用飞书报名时填的 GitHub 账号注册 MoonBit365。
- 季度优秀作品评选：本赛季为 2026 年 11 月 – 2027 年 1 月，验收通过的
  项目自动进入评选池；一等奖 ¥12,000（1–2 名）、二等 ¥6,000、三等
  ¥3,000，结果预计 2027 年 1–2 月公布。11 月的 semver 项目也在同一
  个评选池里，等于有两发子弹。
