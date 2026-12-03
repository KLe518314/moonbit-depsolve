# 样例集（12 月新增）

公开 registry 风格的样例数据：4 个包、15 个版本，覆盖多版本、
预发布版本、依赖冲突三种案例。

- `registry.json` — 样例数据（数据源头）。包名是演示用的虚构名，
  数据结构仿 mooncakes.io manifest 的形状（包 + 版本列表 + 依赖边）。
- `output.txt` — `moon run cmd/fixtures` 的实际运行输出（逐字记录，
  由 `demo.sh` 重跑生成）。
- `../cmd/fixtures/main.mbt` — 样例运行器，在 MoonBit 源码里 1:1
  镜像 `registry.json` 的数据。
- `../scripts/check_fixtures.py` — 交叉校验：解析 JSON 与输出里的
  registry dump，逐项比对；不一致即报错退出。

场景（见 `registry.json` 的 `scenarios` 与 `output.txt`）：

| 场景 | 输入 | 结果 |
| ---- | ---- | ---- |
| F1 | `http ^1.0.0` | `http@1.1.0` + `tls@1.1.0`（`1.2.0-beta.1` 不被 `^1.0.0` 接纳） |
| F2 | `json ^1.0.0` | `json@1.1.0`（正式版优先于 `1.1.0-beta.2`） |
| F3 | `json =1.1.0-beta.2` | `json@1.1.0-beta.2`（精确钉住预发布版） |
| F4 | `http ^2.0.0` + `log ^0.1.0` | 冲突：`log` 的两条约束（root 与 `http@2.0.0`）无交集 |

复现：

    moon run cmd/fixtures
    python3 scripts/check_fixtures.py
    # 或一键：./demo.sh
