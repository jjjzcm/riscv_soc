# CPU-003 译码器与 ALU 支持 ADD、SUB、ADDI

创建时间　2026-12-29 10:26（Asia/Shanghai，UTC+08:00）

## 任务元数据

- 状态　`DONE`
- 目标版本　`v0.1.0`
- 优先级　`P0`
- 负责人　RTL 编写对话
- 依赖　[CPU-002](CPU-002_regfile.md) 已集成到 `dev`
- 关联任务　CPU-004 整核联调
- 工程文档　[译码器与 ALU 规格](../doc/specification/20261229_decoder_alu.md)
- 建议分支　`feat/user205/decoder-alu`
- 功能分支　`feat/user205/decoder-alu`

## 目标与范围

从 32 位机器码产生寄存器编号、立即数和控制信号，完成 32 位加减。在 TB 中连接现有寄存器堆验证三条指令的写回。保留 PC、ITCM、RegFile 和公共 Base TB 的原接口与行为。正式 CPU 顶层、取指集成、流水线、访存和异常处理留给后续任务。

## 架构接口与时序

`decoder` 和 `alu` 均为组合模块，端口与时序见[工程规格](../doc/specification/20261229_decoder_alu.md)。TB 驱动指令和有效位，连接第二操作数选择器和写回条件。下降沿换指令，在写入沿前核对组合输出，沿后核对寄存器。复用 `tb_base` 的时钟、超时及结果报告。

## 受影响的文件

- 新增 `rtl/core/decoder.sv`、`rtl/core/alu.sv`。
- 新增 `verification/tb/tb_decoder_alu.sv`、`verification/regression/run_cpu_003.sh`。
- 更新任务单、[看板](TASK_BOARD.md)与工程规格中的实际入口和验证记录。

## 开发步骤

- [x] 2026-12-29 10:26（上海时间）确认 `dev` 和远端 `dev` 均为 `966ce9a`，包含 CPU-002 实现 `d437c34`，任务转为 `READY`。
- [x] 2026-12-29 11:05（上海时间）从最新 `origin/dev` 的 `966ce9a` 创建功能分支，在本单和[看板](TASK_BOARD.md)登记分支名并转为 `BRANCH`。
- [x] 2026-12-29 15:53（上海时间）核对功能分支、RegFile 和 Base TB 接口后转为 `DOING`。
- [x] 先编写机器码自检用例，再实现和联调。用独立期望值核对结果，不能用 DUT 的控制输出推导参考答案。
- [x] 2026-12-29 15:57（上海时间）完成四项回归，核对规格并记录验证结果，转为 `REVIEW`，交架构管理对话审查。

## 验收标准

- [x] 逐条检查规格中的五条连续指令，验证两个读编号、写编号、立即数、三个控制位、ALU 结果及实际写使能。最终 `x0=0, x1=10, x2=3, x3=13, x4=7`。
- [x] ADDI 覆盖 `−2048、−1、0、2047` 和 `rd=rs1`。另测 `0x40008193`（`addi x3,x1,1024`），避免把立即数的第 10 位误判为减法控制。
- [x] 检查 `0xFFFFFFFF + 1 = 0`、`0 − 1 = 0xFFFFFFFF`、`0x7FFFFFFF + 1 = 0x80000000`，以及交换减法操作数后的结果。
- [x] 在合法指令之间插入 `0x022081B3`（MUL）、`0x0020C1B3`（XOR）、`0x0010E193`（ORI）及 `0x00000000`。逐项检查不支持编码的译码输出全零、原寄存器不变、后一条合法指令恢复正常。
- [x] `instr_valid=0` 时送入可改写非零寄存器的合法指令，检查写请求与实际写使能的区别。另测 `rd=0` 和复位期间禁写。
- [x] Verilator `-Wall` lint、自检和全部历史回归通过。成功只打印一次 `PASS CPU-003`。失败提供机器码、期望值、实际值并非零退出。超时不能误报通过，工具缺失报告 `BLOCKED`。核对文档与实现一致。

## 验证记录

2026-12-29 15:55（上海时间）在 `feat/user205/decoder-alu` 上复测。被测版本为 `966ce9a8262b551542bd7bb7652ca816f5e540f9` 加本单所列工作区改动。PC、ITCM、RegFile、Base TB 和历史测试均未修改。使用 Verilator 5.049 devel（`e2e1bfe`）、G++ 13.3.1、GNU Make 4.2.1，确定性用例，无随机种子。四个脚本的 `bash -n` 和 Verilator `--timing --timescale 1ns/1ps -Wall` lint 均通过。

```bash
bash verification/regression/run_cpu_003.sh
bash verification/regression/run_cpu_002.sh
bash verification/regression/run_dv_001.sh
bash verification/regression/run_cpu_001.sh
```

| 任务 | 退出码 | 结果 | 日志 |
| --- | --- | --- | --- |
| CPU-003 | 0 | 五组自检通过，495 ns 结束，`PASS CPU-003` 恰好一次 | `build/CPU-003/regression.log`、`build/CPU-003/simulation.log` |
| CPU-002 | 0 | 寄存器堆四组检查通过，含 1024 种双读地址组合 | `build/CPU-002/regression.log` |
| DV-001 | 0 | 正常用例通过，25 ns 超时反例按预期返回 1，无成功标志 | `build/DV-001/regression.log`、`build/DV-001/timeout.log` |
| CPU-001 | 0 | 取指五组检查通过，覆盖复位、连续取指、非对齐和越界 | `build/CPU-001/regression.log` |

### 写回联调

- 下降沿送指令，等待 `1ps` 后核对地址、立即数、控制位、实际写使能、操作数与结果。期望值来自测试向量和独立参考数组。上升沿后等待 `1ps`，用 `instr_valid=0` 的读探针核对全部 32 个寄存器。
- 连续五拍后 `x0=0, x1=10, x2=3, x3=13, x4=7`。ADDI 四个立即数边界及同址更新均通过，`0x40008193` 写回 `x3=1034`。
- `0xFFFFFFFF + 1` 回绕为 0，`0 − 1` 得到 `0xFFFFFFFF`，`3 − 10` 得到 `0xFFFFFFF9`。用 20 条连续 ADD 将 −2048 翻倍至 `0x80000000`，减 1 再加 1，分别得到 `0x7FFFFFFF` 和 `0x80000000`。
- MUL、XOR、ORI、全零编码的全部译码输出均为零，寄存器不变。每次紧随的合法 ADDI 都使 x3 增加 1。无效指令、目标为 x0 或复位期间送入支持的编码时，均观察到 `reg_we_o=1`、`we_i=0`。复位释放后重新写入 x3 成功。

### 反例与遗留问题

以下均为预期结果，均未打印 `PASS CPU-003`。前两项在 `build/` 的独立副本执行，未更改正式 RTL 或 TB。

- 将 SUB 改成 B 减 A，`0x40208233` 在 40 ns 报错，期望 `0x00000007`，实际 `0xFFFFFFF9`，返回 1。见 `build/CPU-003/mutant-2ZYuDL/mutant.log`。
- 将 Base TB 超时参数缩短至 25 ns，仿真超时返回 1。见 `build/CPU-003/timeout-o5ViST/timeout.log`。
- `CXX=missing-cpu003-cxx bash verification/regression/run_cpu_003.sh` 报告 `BLOCKED CPU-003`，返回 2。见 `build/CPU-003/blocked.log`。

无非预期失败、实际环境阻塞或已知遗留问题。任务范围内无未执行项。PC、ITCM 接入及整核短程序留给 CPU-004，本次未运行整核仿真或综合。

## 架构审查

- 2026-12-29 17:03（上海时间）架构审查通过，进入 `COMMIT`。CPU-003 范围达到 D2 / V2，未发现阻塞项。
- 核对 `decoder.sv`、`alu.sv` 和 TB 写回接线。ADDI 使用完整 12 位有符号立即数，ADD 和 SUB 匹配完整 funct7。复位、无效取指和目标 x0 均会禁止实际写入。不支持的编码清零译码输出。
- 在 `build/CPU-003/review-HE5faz/` 以 `966ce9a` 加本次工作区实现重新构建。15 个输入文件与 `inputs.sha256` 一致。使用上列工具版本，四个入口的 Bash 语法检查、Verilator `-Wall` lint 和回归均通过，脚本退出码均为 0。见 `cpu_003.log`、`cpu_002.log`、`dv_001.log` 和 `cpu_001.log`。连续五条指令后 x0 至 x4 分别为 0、10、3、13、7。DV-001 的 25 ns 超时反例按预期返回 1，另测 CPU-003 缺失编译器时报告 `BLOCKED` 并返回 2，见 `missing.log`。
- 另用隔离目录内的 `review_sweep.sv` 单测译码器。固定寄存器字段遍历 131072 种 opcode、funct3 和高 7 位组合，另测全部 4096 种 ADDI 立即数及 ADD 和 SUB 合计 65536 种寄存器编号组合，全部通过。该补充测试及 `sweep.log` 仅保存在本地构建目录。
- CPU-004 须在正式顶层接入 PC 和 ITCM，将 TB 中的 B 选择器和写回条件移入顶层，并用真实取指有效位验证越界时禁止写回。本次未运行整核仿真或综合。

## Git 记录

- 分支　`feat/user205/decoder-alu`（基于 `origin/dev` 的 `966ce9a`）
- 实现提交　`917dfac30b3ac384780c21a56ff980def48ea64f`，包含译码器、ALU、写回自检平台和回归脚本。
- 集成复测　从暂存区导出的 15 个输入文件与架构审查清单的 SHA-256 一致。四个入口的脚本语法、lint 和回归均通过，通过行与架构复测记录一致。日志见 `build/CPU-003/git-check-Mf8EOU/` 下的 `cpu_003.log`、`cpu_002.log`、`dv_001.log` 和 `cpu_001.log`。
- 集成　2026-12-29 17:20（上海时间）确认本地 `dev` 已从 `966ce9a` 快进至包含[变更记录](../CHANGE_LOG.md)的 `3dbafde`，任务转为 `DONE`。
- 推送　2026-12-29 17:22（上海时间）已将 `origin/dev` 从 `966ce9a` 快进至 `8995abd`，共 4 个提交。重新获取并核对远端分支，确认与本地 `dev` 一致。
