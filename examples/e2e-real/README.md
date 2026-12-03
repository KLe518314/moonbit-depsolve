# 真实端到端案例（12 月新增）

用真实公开 MoonBit 包 `moonbitlang/x` 在 mooncakes.io 上的已发布
版本列表，做一次完整依赖解析。

- `moonbitlang-x-manifest.json` — 原始响应（数据源头）：
  `GET https://mooncakes.io/api/v0/manifest/moonbitlang/x`，
  2026-12-03 拉取。64 个已发布版本（0.1.0 至 0.5.10），0 个 yanked，
  最新 0.5.10（`created_at` 2026-12-03T08:38:34Z）。
- `output.txt` — `moon run cmd/e2e` 的实际运行输出（逐字记录，
  由 `demo.sh` 重跑生成）。
- `lockfile.txt` — 场景 E3 的 lockfile（由 `demo.sh` 从输出中截取，
  非手写）。
- `../cmd/e2e/main.mbt` — 端到端运行器，`moonbitlang/x` 的 64 个
  版本逐字取自上述原始响应；另含本仓库自带的 `suncoke/semver`
  0.1.0（其唯一版本）与演示包 `tool`。
- `../scripts/check_e2e.py` — 交叉校验：解析原始响应与输出里的
  registry dump，逐项比对 64 个版本；不一致即报错退出。

场景（见 `output.txt`）：

| 场景 | 输入 | 结果 |
| ---- | ---- | ---- |
| E1 | `moonbitlang/x ^0.4.0` | `moonbitlang/x@0.4.50`（64 个真实版本中最高的 0.4.x） |
| E2 | `moonbitlang/x ^0.5.0` | `moonbitlang/x@0.5.10`（真实最新版） |
| E3 | `moonbitlang/x ^0.4.0` + `suncoke/semver ^0.1.0` | lockfile：`moonbitlang/x@0.4.50` + `suncoke/semver@0.1.0` |
| E4 | `tool =1.0.0` + `moonbitlang/x ^0.4.0` | 冲突：`tool@1.0.0` 要求 `^0.3.0`，root 要求 `^0.4.0` |
| E5 | `tool ^1.0.0` + `moonbitlang/x ^0.4.0` | `tool@1.1.0` + `moonbitlang/x@0.4.50` |

诚实说明：`tool` 包及其依赖边是演示自定的，不是 `moonbitlang/x`
的真实依赖边。本案例验证的是“对一份真实的 64 版本公开列表做解析
能选出最高满足版本、并在约束打架时报出带来源的冲突”，不是对 x 的
真实依赖图的复现。

复现：

    moon run cmd/e2e
    python3 scripts/check_e2e.py
    # 或一键：./demo.sh
