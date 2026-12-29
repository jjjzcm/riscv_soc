# CPU-004 单周期 CPU 顶层集成和短程序验收

创建时间　2026-12-29 17:24（Asia/Shanghai，UTC+08:00）

## 任务元数据

- 状态　`DONE`
- 目标版本　`v0.1.0`
- 优先级　`P0`
- 负责人　RTL 编写对话
- 依赖　[CPU-001](CPU-001_pc_itcm.md)、[DV-001](DV-001_tb_base.md)、[CPU-002](CPU-002_regfile.md)、[CPU-003](CPU-003_decoder_alu.md) 已集成到 `dev`
- 工程文档　[顶层接口、接线和逐拍验收表](../doc/architecture/20261229_cpu_top.md)
- 建议分支　`feat/user205/cpu-top`
- 功能分支　`feat/user205/cpu-top`

## 目标与范围

交付 `cpu_top`，将 PC、ITCM、Decoder、RegFile、ALU、第二操作数选择和写回条件接入正式顶层。TB 预装指令后，由 CPU 自主顺序取指并写回。沿用已有模块接口与四个回归入口。流水线、跳转、访存、异常、硬件装载接口和版本发布均在本任务范围外。

## 架构接口与时序

按[顶层规格](../doc/architecture/20261229_cpu_top.md)实现。沿前捕获 PC、指令和写回信号，上升沿后等待 `1ps` 检查新 PC 和寄存器。主测试通过真实 ITCM 取指，保留 `tb_base` 的独立超时保护。期望值来自规格和独立参考状态，不能从被测输出反推。

## 受影响的文件

- 新增[单周期顶层](../rtl/core/cpu_top.sv)、[整核测试平台](../verification/tb/tb_cpu_top.sv)和[回归脚本](../verification/regression/run_cpu_004.sh)。
- 新增[整核测试程序](../software/CPU-004_smoke.hex)，每行一个 32 位指令字。边界程序在 TB 中装载。保留 CPU-001 的独立镜像。
- 更新本单、[任务看板](TASK_BOARD.md)和顶层文档中的实现与复现信息。

## 开发步骤

- [x] 2026-12-29 17:24（上海时间）核对 `dev` 和远端 `dev` 均为 `8995abd`，包含 CPU-003 实现 `917dfac`，任务转为 `READY`。
- [x] 2026-12-29 17:55（上海时间）从最新 `origin/dev` 的 `8995abd` 创建功能分支，在本单和[看板](TASK_BOARD.md)登记分支名并转为 `BRANCH`。
- [x] 2026-12-29 17:56（上海时间）核对当前分支与任务单一致，转为 `DOING`。
- [x] 先编写镜像和自检，再接入各模块。完成后执行下列回归。
- [x] 2026-12-29 18:00（上海时间）完成五项回归与反例检查，核对文档，任务单和看板转为 `REVIEW`，交架构管理对话审查。

## 验收标准

- [x] 默认容量下执行五条连续指令，逐拍核对规格表，首拍不丢失、不重复。第 5 拍写 x0 被禁止，累计恰好四次写回，x0 至 x4 为 `0,10,3,13,7`。检查下一地址为有效 NOP。
- [x] 复位期间禁止写回。执行中拉低复位，验证沿前保持、沿后 PC 与寄存器清零，释放后从第一条重新执行。
- [x] 通过 ITCM 执行 `addi x5,x0,-1`、`addi x6,x5,1`、不支持的 `0x022082B3`（目标 x5）和 `addi x7,x5,2`。检查 x5 保持全 1、x6 确实写入零、x7 为 1，不支持编码无写入。
- [x] 5 字容量检查末字及连续越界、两路有效位一致、无意外写入。另按规格验证越界时即使返回可写非零目标的指令也不会写回。
- [x] `-Wall` lint 及五个脚本通过。成功仅打印一次 `PASS CPU-004`。失败报告周期、PC、机器码、期望值和实际值。超时或镜像错误不得误报通过，缺失工具报告 `BLOCKED`。

## 验证记录

2026-12-29 17:58（上海时间）在 `feat/user205/cpu-top` 上复测。被测版本为 `8995abdf6fa5aca5415bac40c909abc51db676bd` 加本单所列工作区改动。原五个 RTL 模块、公共 Base TB、历史回归与取指镜像均未修改。

使用 Verilator 5.049 devel（`e2e1bfe`）、G++ 13.3.1、GNU Make 4.2.1。确定性向量，无随机种子。五个入口的 `bash -n` 和 `--timing --timescale 1ns/1ps -Wall` lint 均通过。

```bash
bash verification/regression/run_cpu_004.sh
bash verification/regression/run_cpu_003.sh
bash verification/regression/run_cpu_002.sh
bash verification/regression/run_dv_001.sh
bash verification/regression/run_cpu_001.sh
```

| 任务 | 退出码 | 实测结果 | 日志 |
| --- | --- | --- | --- |
| CPU-004 | 0 | 五组整核检查通过，225 ns 结束，`PASS CPU-004` 仅一次 | `build/CPU-004/regression.log`、`build/CPU-004/simulation.log` |
| CPU-003 | 0 | 译码、运算和寄存器写回五组检查通过 | `build/CPU-003/regression.log` |
| CPU-002 | 0 | 寄存器堆四组检查通过，覆盖 1024 种双读地址组合 | `build/CPU-002/regression.log` |
| DV-001 | 0 | 正常用例通过，25 ns 超时子进程按预期返回 1，无成功标志 | `build/DV-001/regression.log`、`build/DV-001/timeout.log` |
| CPU-001 | 0 | 取指五组检查通过，含连续 1024 字、复位、非对齐和越界 | `build/CPU-001/regression.log` |

2026-12-29 18:45（上海时间）将 `cpu_top.sv` 的例化参数和端口改为每行一项。去除空白后源码一致，复跑 `bash verification/regression/run_cpu_004.sh` 返回 0，lint 和五组检查通过，逐拍日志与调整前一致。

### 整核逐拍结果

- 两个实例分别使用默认 1024 字和 5 字 ITCM。上升沿更新前对照独立向量检查 PC、机器码、PC 与 ITCM 的有效位、顶层有效位、写回总线和寄存器堆实际写使能。沿后等待 `1ps`，核对新 PC 和 x1 至 x31 的参考状态。
- 首五拍 PC 为 `0x00、0x04、0x08、0x0C、0x10`，依次写 x1=10、x2=3、x3=13、x4=7，第五拍禁写。共四次写回，真实读口读 x0 为 0，x5 至 x31 均为 0。
- `0x14` 和 `0x18` 在默认实例为有效 NOP，小容量实例的三个有效位均为 0。后者在 `0x1C` 注入 `0x06300193`，译码请求写 x3=99，实际写使能为 0，x3 保持 13。释放后 `0x20` 恢复越界 NOP。
- PC 为 `0x08` 时拉低复位，沿前 PC、x1 和 x2 保持，ADD 写回被屏蔽。沿后 PC 和普通寄存器清零，释放后首拍重新写入 x1=10。
- 第二段程序先将 x6 设为 55，再执行规格中的四条指令。x5 得到 `0xFFFFFFFF`，x6 回绕写入 0，`0x022082B3` 未改写 x5，随后 x7 得到 1。

### 反例与遗留项

以下反例均未打印最终成功标志。镜像、超时和门控改动仅在 `build/` 下的独立副本进行。

- 将镜像第 3 条由 ADD 改为 SUB，在第 3 拍 `PC=0x08` 报告期望 `0x002081B3` 和 13，实际 `0x402081B3` 和 7。错误、截断及缺失镜像均返回 1。见 `build/CPU-004/image-P9lZRz/corrupt.log`、`build/CPU-004/image-P9lZRz/truncated.log`、`build/CPU-004/image-P9lZRz/absent.log`。
- 从写使能表达式去掉 `instr_valid_o` 后，第 8 拍越界 ADDI 触发写保护检查，期望 `we=0`，实际 `we=1`，返回 1。见 `build/CPU-004/gate-xKc0V8/gate.log`。
- 将 `tb_base.TIMEOUT` 缩短至 25 ns，超时返回 1。见 `build/CPU-004/timeout-Qpvc0n/timeout.log`。
- `CXX=missing-cpu004-cxx bash verification/regression/run_cpu_004.sh` 报告 `BLOCKED CPU-004`，返回 2。见 `build/CPU-004/blocked.log`。

本单无非预期失败、环境阻塞、未执行项或已知遗留问题。当前程序由 TB 在复位期间预装，硬件装载、流水线、跳转、访存、异常、综合与版本发布均在本单范围外。

## 架构审查

2026-12-29 19:17（上海时间）架构审查通过。`feat/user205/cpu-top` 的 `8995abdf6fa5aca5415bac40c909abc51db676bd` 加本单工作区改动满足 `v0.1.0` 单周期三指令功能目标。CPU-004 转为 `COMMIT`，交 Git 对话。集成到 `dev` 后再核对最终提交和版本验收记录。

- 独立复测使用上列工具版本和五条回归命令。在 `build/CPU-004/review-uriSrD/` 用独立副本重新构建，19 个输入文件的 SHA-256 与工作区一致。五个脚本的语法检查、lint 和回归均通过。DV-001 的 25 ns 超时反例按预期失败。
- 整核首五拍恰好四次写回，x0 至 x4 为 `0,10,3,13,7`。同步复位、负立即数、回绕、不支持编码和越界写保护通过。将第三条 ADD 改成 SUB、截断镜像、指定缺失编译器分别返回 1、1、2，均无最终通过标志。
- 附加检查仅保留在上述本地目录。`sweep.py` 用种子 `0xC004` 生成 1024 条指令和参考状态，含 ADDI 337 条、ADD 263 条、SUB 246 条及不支持的 MUL 和 XOR 共 178 条。`review_core.sv` 逐拍核对取指、写回和沿后 x1 至 x31，818 次写回与末尾两拍越界均符合预期。见 `sweep.log`。本次覆盖仿真预装 ITCM，未验证硬件装载或上板运行。
- **P2，非阻塞**　[整核 TB 的状态检查](../verification/tb/tb_cpu_top.sv#L84)将沿后 PC 和沿前指令一起传给 `check_state`。在隔离副本中将第三拍 x3 期望值改为 14，仿真正确失败，但 `diagnostic.log` 将地址 `0x08` 的 ADD 报为 `PC=0x0C instr=002081b3`。建议分别传入执行 PC 和预期下一 PC，寄存器失配时打印前者，PC 更新检查使用后者。此项只影响故障定位。

## Git 记录

- 分支　`feat/user205/cpu-top`（基于 `origin/dev` 的 `8995abd`）
- 实现提交　`8dc2dbb7521472e751ecc06b7af66cd71ce69716`，包含单周期顶层、五字程序、整核自检平台和回归入口。
- 集成复测　暂存区独立副本的 19 个输入文件与架构审查清单的 SHA-256 一致。五个脚本的语法检查、lint 和回归均通过，整核逐拍记录与审查结果一致。详见 `build/CPU-004/git-check-Q4EX2b/`，错误镜像、截断镜像和缺失编译器反例日志位于 `negative/`。
- 集成与推送　2026-12-29 19:21（上海时间）本地 `dev` 和 `origin/dev` 均已从 `8995abd` 快进至包含[验收与变更记录](../CHANGE_LOG.md)的 `4765337`，重新获取并核对了远端提交号。
