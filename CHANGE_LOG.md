# RISC-V CPU 变更记录

## 未发布

### 2026-12-29 · DV-001 公共测试平台与取指回归迁移

- [DV-001](tasks/DV-001_tb_base.md) 实现提交 `7ca856f` 在 `feat/user205/tb-base` 上新增[公共 Base TB](doc/interface/20261228_tb_base.md)，统一时钟、周期等待、超时和结束报告。CPU-001 沿用原回归入口和五组检查。生产 RTL 与指令镜像保持不变。
- 在暂存区导出的独立副本中复测，8 个输入文件与架构审查清单的 SHA-256 一致。使用 Verilator 5.049 devel 和 G++ 13.3.1，两个脚本的 `bash -n` 检查及 `-Wall` lint 均通过。用例为确定性向量。
- `bash verification/regression/run_dv_001.sh` 返回 0。正常用例通过，超时反例在 25 ns 按预期返回 1，未打印通过标志。`bash verification/regression/run_cpu_001.sh` 返回 0，通过行与迁移前完全一致。日志见 `build/DV-001/git-check-XTqBI3/` 下的 `dv.log` 和 `cpu.log`。
- 无非预期失败或环境阻塞。同步补充[取指设计说明](doc/architecture/20261228_pc_itcm.md)、[寄存器堆规格](doc/specification/20261228_regfile.md)、[CPU-002 任务单](tasks/CPU-002_regfile.md)和[任务模板](tasks/TASK_TEMPLATE.md)的文档要求。CPU-002 尚未实现，本次未运行寄存器堆、整核测试或综合。

### 2026-12-28 · CPU-001 顺序取指

- [CPU-001](tasks/CPU-001_pc_itcm.md) 的实现提交 `79cebb3` 已从 `feat/user205/pc-itcm` 快进集成到本地 `dev`，架构审查通过（D2 / V2）。
- 新增低有效同步复位、每拍加 4 的 32 位 PC 和默认 4 KiB 的组合读 ITCM。未对齐或越界取指返回 NOP，有效位为 0。新增自检平台、指令向量和回归脚本。
- 在独立副本中核对 5 个文件的 SHA-256，执行 `bash -n verification/regression/run_cpu_001.sh` 和 `bash verification/regression/run_cpu_001.sh`。Verilator 5.049 devel、G++ 13.3.1 下 lint 和 5 组仿真通过，覆盖复位、连续 1024 字、容量边界和非对齐取指。无失败或环境阻塞。
- 未运行整核验证或综合。CPU-004 联调时需统一 PC 和 ITCM 的 `ITCM_WORDS` 参数，并核对复位释放首拍的采样时机。

### 2026-12-28 · 任务管理框架

- 在 [协作指南](AGENTS.md) 中明确架构、RTL、Git 三个对话的职责和交接顺序。
- 建立 [任务看板](tasks/TASK_BOARD.md) 和 [任务模板](tasks/TASK_TEMPLATE.md)，列出 v0.1.0 的四项任务。首张 [CPU-001 取指任务单](tasks/CPU-001_pc_itcm.md) 处于 `READY`，等待 Git 对话创建功能分支。
- 文档检查通过。核对了相对链接、Markdown 代码块、看板与任务单的状态及版本、暂存文件清单和 `git diff --cached --check`。仅涉及文档，未运行 RTL 仿真。
