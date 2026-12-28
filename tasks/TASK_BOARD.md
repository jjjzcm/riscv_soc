# RISC-V CPU 任务看板

更新时间　2026-12-28 21:55（Asia/Shanghai，UTC+08:00）

任务状态按 `TODO → READY → BRANCH → DOING → REVIEW → COMMIT → DONE` 推进。遇到阻塞使用 `BLOCKED`，在任务单中记录原因和解除条件。

## 当前任务

| 编号 | 任务 | 状态 | 目标版本 | 优先级 | 负责人 | 功能分支 | 任务单 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CPU-001 | PC 与 ITCM 取指和复位规则 | DONE | v0.1.0 | P0 | RTL 编写对话 | `feat/user205/pc-itcm` | [CPU-001_pc_itcm.md](CPU-001_pc_itcm.md) |

## 后续任务

| 编号 | 任务 | 状态 | 目标版本 | 优先级 | 依赖 |
| --- | --- | --- | --- | --- | --- |
| CPU-002 | 两读一写寄存器堆 | TODO | v0.1.0 | P0 | CPU-001 |
| CPU-003 | Decoder 与 ALU 支持 ADD、SUB、ADDI | TODO | v0.1.0 | P0 | CPU-002 |
| CPU-004 | CPU 顶层集成和短程序验收 | TODO | v0.1.0 | P0 | CPU-001、CPU-002、CPU-003 |

## 交接规则

1. 架构管理对话创建任务单并把状态改为 `READY`。
2. Git 对话从最新 `dev` 创建功能分支，在任务单和看板写明分支名，将状态改为 `BRANCH`。
3. RTL 编写对话核对当前分支，开始实现时改为 `DOING`，完成后把验证证据写回任务单并改为 `REVIEW`。
4. 架构管理对话对照验收条件审查，合格后把状态改为 `COMMIT`，不合格则退回 `DOING` 或 `BLOCKED`。
5. Git 对话按授权提交和推送 `COMMIT` 任务，记录分支、提交号及推送结果，按要求集成后改为 `DONE`。
6. 下一项任务只有在依赖任务达到 `DONE`，或者架构管理明确记录例外时，才改为 `READY`。

## 与其他对话的交接用语

交给 Git 对话创建分支：

> 请读取 `AGENTS.md`、`doc/20261228_project_management.md`、`tasks/TASK_BOARD.md` 和当前任务单。当前任务状态为 `READY`。请先从最新 `dev` 创建功能分支，分支名使用 `feat/user205/pc-itcm`，把分支名写回任务单和看板，并将任务状态改为 `BRANCH`。现在不要修改 RTL，不要提交，不要 push，除非我明确授权。

交给 RTL 编写对话：

> 请读取 `AGENTS.md`、`doc/20261228_project_management.md`、`tasks/TASK_BOARD.md` 和 `tasks/CPU-001_pc_itcm.md`。Git 对话已经创建好任务分支。请在当前功能分支上只实现 CPU-001 范围，完成后把验证结果写回任务单并将状态改为 `REVIEW`。不要切换分支，不要提交 Git。

交给架构管理对话：

> 请读取 `AGENTS.md`、`tasks/TASK_BOARD.md` 和当前任务单，审查 RTL 对话写入的实现与验证证据，按验收条件决定任务保留 `REVIEW`、退回 `DOING`，或改为 `COMMIT`。

交给 Git 提交对话：

> 请读取 `AGENTS.md`、项目管理手册、`tasks/TASK_BOARD.md` 和当前任务单。只处理状态为 `COMMIT` 的任务，检查差异和验证证据，按项目 Git 规范提交。不要修改 RTL 功能。

## 任务框架 Git 记录

2026-12-28，任务框架提交 `c113479` 从 `feat/user205/task-framework` 推送至 `origin/dev`，远端提交号已核对。该记录仅覆盖协作规则、看板、模板、任务规格及[变更记录](../CHANGE_LOG.md)。CPU-001 的实现与验收单独记录在任务单中。
