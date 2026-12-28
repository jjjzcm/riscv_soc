# RISC-V CPU 变更记录

## 未发布

### 2026-12-28 · 任务管理框架

- 在 [协作指南](AGENTS.md) 中明确架构、RTL、Git 三个对话的职责和交接顺序。
- 建立 [任务看板](tasks/TASK_BOARD.md) 和 [任务模板](tasks/TASK_TEMPLATE.md)，列出 v0.1.0 的四项任务。首张 [CPU-001 取指任务单](tasks/CPU-001_pc_itcm.md) 处于 `READY`，等待 Git 对话创建功能分支。
- 文档检查通过。核对了相对链接、Markdown 代码块、看板与任务单的状态及版本、暂存文件清单和 `git diff --cached --check`。仅涉及文档，未运行 RTL 仿真。
