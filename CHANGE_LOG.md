# RISC-V CPU 变更记录

## 未发布

### 2026-12-28 · CPU-001 顺序取指

- [CPU-001](tasks/CPU-001_pc_itcm.md) 的实现提交 `79cebb3` 已从 `feat/user205/pc-itcm` 快进集成到本地 `dev`，架构审查通过（D2 / V2）。
- 新增低有效同步复位、每拍加 4 的 32 位 PC 和默认 4 KiB 的组合读 ITCM。未对齐或越界取指返回 NOP，有效位为 0。新增自检平台、指令向量和回归脚本。
- 在独立副本中核对 5 个文件的 SHA-256，执行 `bash -n verification/regression/run_cpu_001.sh` 和 `bash verification/regression/run_cpu_001.sh`。Verilator 5.049 devel、G++ 13.3.1 下 lint 和 5 组仿真通过，覆盖复位、连续 1024 字、容量边界和非对齐取指。无失败或环境阻塞。
- 未运行整核验证或综合。CPU-004 联调时需统一 PC 和 ITCM 的 `ITCM_WORDS` 参数，并核对复位释放首拍的采样时机。

### 2026-12-28 · 任务管理框架

- 在 [协作指南](AGENTS.md) 中明确架构、RTL、Git 三个对话的职责和交接顺序。
- 建立 [任务看板](tasks/TASK_BOARD.md) 和 [任务模板](tasks/TASK_TEMPLATE.md)，列出 v0.1.0 的四项任务。首张 [CPU-001 取指任务单](tasks/CPU-001_pc_itcm.md) 处于 `READY`，等待 Git 对话创建功能分支。
- 文档检查通过。核对了相对链接、Markdown 代码块、看板与任务单的状态及版本、暂存文件清单和 `git diff --cached --check`。仅涉及文档，未运行 RTL 仿真。
