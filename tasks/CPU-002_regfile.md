# CPU-002 两读一写整数寄存器堆

创建时间　2026-12-28 23:33（Asia/Shanghai，UTC+08:00）

## 任务元数据

- 状态　`DONE`
- 目标版本　`v0.1.0`
- 优先级　`P0`
- 负责人　RTL 编写对话
- 依赖　[CPU-001](CPU-001_pc_itcm.md) 和 [DV-001](DV-001_tb_base.md) 集成到 `dev`
- 关联任务　CPU-003、CPU-004
- 建议分支　`feat/user205/regfile`
- 功能分支　`feat/user205/regfile`

## 目标与范围

交付 `regfile`、复用 `tb_base` 的自检平台和回归入口。只验证寄存器读写，不接入 Decoder、ALU、整核或前递单元。

## 架构接口与时序

以[寄存器堆规格](../doc/specification/20261228_regfile.md)为准。两个独立组合读口、一个上升沿写口，低有效同步复位优先，x0 恒零。同址读写在更新前读旧值，更新后读新值。

## 受影响的文件

新增 [RegFile RTL](../rtl/core/regfile.sv)、[自检平台](../verification/tb/tb_regfile.sv) 和[回归脚本](../verification/regression/run_cpu_002.sh)。更新本任务单、[看板](TASK_BOARD.md)及[规格](../doc/specification/20261228_regfile.md)中的实现入口。公共 `tb_base` 和取指模块保持不变。

## 开发步骤

- [x] 2026-12-29 00:11（上海时间）确认本地 `dev` 的 `430777a` 已包含 CPU-001 和 DV-001，CPU-002 转为 `READY`。
- [x] 2026-12-29 00:18（上海时间）确认 `dev` 与 `origin/dev` 同步后创建功能分支，在本单和[看板](TASK_BOARD.md)登记分支名并转为 `BRANCH`。
- [x] 2026-12-29 00:20（上海时间）核对功能分支及公共测试平台，确认可复用 `tb_base`，任务单和看板转为 `DOING`。
- [x] 先写独立自检 TB，用参考数组跟踪期望值。下降沿驱动写输入，上升沿更新前和 `#1ps` 后分别检查，避免采样竞争。
- [x] 2026-12-29 00:24（上海时间）完成寄存器堆实现、规格核对和回归，任务转为 `REVIEW`，交架构管理对话审查。

## 验收标准

- [x] 复位时并发写入无效。写入非零数据后再次复位，沿前保持、沿后全部清零。两口读 x0 恒零，写 x0 不影响其他寄存器。
- [x] 给 x1 至 x31 写入互不相同的值，遍历两口全部 32 × 32 个地址组合。覆盖同址、异址、无时钟沿换址以及 `we_i=0` 时保持。
- [x] 覆盖同址读写旧值和新值、连续覆盖写、`0xFFFFFFFF` 和 `0x80000000`。失败报告地址、实际值和期望值，超时不得误报成功。
- [x] Verilator `-Wall` lint、模块自检、DV-001 和 CPU-001 回归均通过。模块成功仅打印一次 `PASS CPU-002`，工具缺失报告 `BLOCKED`。核对规格与实现一致。

## 验证记录

2026-12-29 00:23（上海时间）在 `feat/user205/regfile` 上复测。基线为 `430777ae4584b936c3360ab67a076a90e6be9c71` 加本单所列工作区改动。使用 Verilator 5.049 devel（`e2e1bfe`）、G++ 13.3.1 和 GNU Make 4.2.1。三个脚本的 `bash -n` 与 `--timing --timescale 1ns/1ps -Wall` lint 均通过。用例为确定性向量，无随机种子。

```bash
bash verification/regression/run_cpu_002.sh
bash verification/regression/run_dv_001.sh
bash verification/regression/run_cpu_001.sh
```

| 回归 | 退出码 | 结果 | 日志 |
| --- | --- | --- | --- |
| CPU-002 | 0 | 四组检查通过，`PASS CPU-002` 恰好一次 | `build/CPU-002/regression.log`、`build/CPU-002/simulation.log` |
| DV-001 | 0 | 时钟和等待自检通过。25 ns 超时子进程按预期返回 1，无成功标志 | `build/DV-001/regression.log`、`build/DV-001/timeout.log` |
| CPU-001 | 0 | 原有五组取指检查通过，覆盖 1024 字、复位、非对齐和越界 | `build/CPU-001/regression.log` |

模块自检使用独立参考数组。x1 至 x31 分别写入 `0xA5A50000 + 编号`，每轮用 1.024 ns 遍历 1024 种双读地址组合。写 x0 和禁止写 x17 后均核对全部寄存器。x3 连续写入 `7 → 13 → 0xFFFFFFFF → 0x80000000`，两口在上升沿更新前读旧值，延迟 `1ps` 后读新值。再次复位同时请求向 x31 写 `0x12345678`，沿前保留全部旧值，沿后全零，释放复位后仍为零。

额外反例的日志均位于 `build/CPU-002/`，下列退出码符合预期，均未打印最终通过标志。

- 在独立副本给 rs1 加入同址写旁路，15 ns 时 x1 提前读到 `0xA5A50001`，期望 `0x00000000`，返回 1。见 `bypass-OZ2G5Z/bypass.log`。
- 在独立副本将 `tb_base.TIMEOUT` 缩短至 25 ns，超时返回 1。见 `timeout-0CYEtW/timeout.log`。
- `CXX=missing-cpu002-cxx bash verification/regression/run_cpu_002.sh` 报告 `BLOCKED CPU-002`，返回 2。见 `blocked.log`。

无非预期失败、环境阻塞或已知遗留问题。任务范围内无未执行项。整核联调、前递与综合未运行，均在本单范围外。

## 架构审查

- 2026-12-29 09:49（上海时间）架构审查通过，进入 `COMMIT`。本次寄存器堆模块达到 D2 / V2，未发现阻塞项。
- 已核对 RTL、独立参考数组、回归脚本和规格。两路组合读、x0 恒零和写保护、禁止写入时保持、同步复位优先均符合约定。两口同读 x3 时，上升沿先采到原值，寄存器更新后再采到写入值，无组合旁路。
- 以 `430777a` 加本次工作区实现为基线，在 `build/CPU-002/review-FoV905/` 的独立副本重新构建。使用 Verilator 5.049 devel 和 G++ 13.3.1，三个入口的 `bash -n`、`-Wall` lint 和上列回归均通过，脚本退出码均为 0。工作区与副本的 11 个输入文件均通过 `inputs.sha256` 校验。
- `cpu_002.log` 四组检查通过，含 1024 种双读地址组合，最终成功标志仅一次。`dv_001.log` 的 25 ns 超时反例按预期返回 1。`cpu_001.log` 五组取指回归通过。另用 `CXX=/missing/review-g++` 在隔离副本运行 CPU-002 入口，按预期报告 `BLOCKED` 并退出 2，见 `no-compiler.log`。
- 本次未做整核写回联调、流水线前递或综合。CPU-004 联调时检查指令有效位和译码写请求对 `we_i` 的控制，避免无效指令写入。

## Git 记录

- 分支　`feat/user205/regfile`（基于 `origin/dev` 的 `430777a`）
- 实现提交　`d437c341e0fd25de77b5600baf809570c2f318a0`，包含寄存器堆、独立自检平台和回归脚本。
- 集成复测　从暂存区导出的 11 个输入文件与架构审查清单的 SHA-256 一致。三组脚本语法、lint 和回归均通过，所有通过行与架构复测结果一致。日志见 `build/CPU-002/git-check-M9fytt/` 下的 `cpu_002.log`、`dv_001.log` 和 `cpu_001.log`。
- 集成　2026-12-29 10:07（上海时间）确认本地 `dev` 已从 `430777a` 快进至包含[变更记录](../CHANGE_LOG.md)的 `88806dd`，任务转为 `DONE`。
- 推送　2026-12-29 10:24（上海时间）已将 `origin/dev` 从 `430777a` 快进至 `966ce9a`，共 4 个提交。重新获取并核对远端分支，确认与本地 `dev` 一致。
