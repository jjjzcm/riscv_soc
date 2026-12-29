# RISC-V CPU 任务看板

更新时间　2026-12-29 19:30（Asia/Shanghai，UTC+08:00）

任务状态按 `TODO → READY → BRANCH → DOING → REVIEW → COMMIT → DONE` 推进。遇到阻塞使用 `BLOCKED`，在任务单中记录原因和解除条件。

## 当前任务

暂无进行中的任务。

## 后续任务

下一里程碑为 `v0.2.0` 五级流水线，保留无 NOP 的五字程序作为数据相关回归。

## 版本发布记录

2026-12-29 19:29（上海时间）已核对远端 `main` 和带注释的 `v0.1.0` 标签，两者均指向验收提交 `1e47e3e67d7a8a489ff772b8b200cd28c24a4050`。详见[验收报告](../doc/roadmap/20261229_v0_1_0_acceptance.md)和[发布任务单](REL-001_v0_1_0.md)。

## 分步文档

1. [CPU-001 顺序取指、地址边界与首拍时序](../doc/architecture/20261228_pc_itcm.md)
2. [DV-001 公共 Base TB 接入与回归](../doc/interface/20261228_tb_base.md)
3. [CPU-002 寄存器堆接口与读写时序规格](../doc/specification/20261228_regfile.md)
4. [CPU-003 译码器、ALU 与寄存器写回规格](../doc/specification/20261229_decoder_alu.md)
5. [CPU-004 单周期顶层接线与整核验收](../doc/architecture/20261229_cpu_top.md)

## 已完成任务

| 编号 | 任务 | 状态 | 目标版本 | 优先级 | 负责人 | 功能分支 | 任务单 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CPU-001 | PC 与 ITCM 取指和复位规则 | DONE | v0.1.0 | P0 | RTL 编写对话 | `feat/user205/pc-itcm` | [CPU-001_pc_itcm.md](CPU-001_pc_itcm.md) |
| DV-001 | 公共 Base TB 与 PC/ITCM 回归迁移 | DONE | v0.1.0 | P0 | RTL 编写对话 | `feat/user205/tb-base` | [DV-001_tb_base.md](DV-001_tb_base.md) |
| CPU-002 | 两读一写寄存器堆 | DONE | v0.1.0 | P0 | RTL 编写对话 | `feat/user205/regfile` | [CPU-002_regfile.md](CPU-002_regfile.md) |
| CPU-003 | Decoder 与 ALU 支持 ADD、SUB、ADDI | DONE | v0.1.0 | P0 | RTL 编写对话 | `feat/user205/decoder-alu` | [CPU-003_decoder_alu.md](CPU-003_decoder_alu.md) |
| CPU-004 | CPU 顶层集成和短程序验收 | DONE | v0.1.0 | P0 | RTL 编写对话 | `feat/user205/cpu-top` | [CPU-004_cpu_top.md](CPU-004_cpu_top.md) |
| REL-001 | 版本验收记录与正式发布 | DONE | v0.1.0 | P0 | Git 提交对话 | `feat/user205/release-v0-1-0` | [REL-001_v0_1_0.md](REL-001_v0_1_0.md) |

## 交接规则

1. 架构管理对话创建任务单并把状态改为 `READY`。
2. Git 对话从最新 `dev` 创建功能分支，在任务单和看板写明分支名，将状态改为 `BRANCH`。
3. RTL 编写对话核对当前分支，开始实现时改为 `DOING`，完成后把验证证据写回任务单并改为 `REVIEW`。
4. 架构管理对话对照验收条件审查，合格后把状态改为 `COMMIT`，不合格则退回 `DOING` 或 `BLOCKED`。
5. Git 对话按授权提交和推送 `COMMIT` 任务，记录分支、提交号及推送结果，按要求集成后改为 `DONE`。
6. 下一项任务只有在依赖任务达到 `DONE`，或者架构管理明确记录例外时，才改为 `READY`。

## 与其他对话的交接用语

交给 Git 对话创建分支：

> 请读取 `AGENTS.md`、`doc/20261228_project_management.md`、`tasks/TASK_BOARD.md` 和当前任务单。确认当前任务为 `READY` 后，按任务单建议从最新 `dev` 创建功能分支，把实际分支名写回任务单和看板，并将两处状态改为 `BRANCH`。不要修改 RTL、提交或推送。

交给 RTL 编写对话：

> 请读取 `AGENTS.md`、`doc/20261228_project_management.md`、`tasks/TASK_BOARD.md` 和当前任务单。确认任务为 `BRANCH` 且当前分支与记录一致后，将任务单和看板改为 `DOING`，只实现任务单范围。运行回归，写回验证证据，并将两处状态改为 `REVIEW`。不要切换分支、提交或推送。

交给架构管理对话：

> 请读取 `AGENTS.md`、`tasks/TASK_BOARD.md` 和当前任务单，审查 RTL 对话写入的实现与验证证据，按验收条件决定任务保留 `REVIEW`、退回 `DOING`，或改为 `COMMIT`。

交给 Git 提交对话：

> 请读取 `AGENTS.md`、项目管理手册、`tasks/TASK_BOARD.md` 和当前任务单。只处理状态为 `COMMIT` 的任务，检查差异和验证证据，按项目 Git 规范提交。不要修改 RTL 功能。

## 任务框架 Git 记录

2026-12-28，任务框架提交 `c113479` 从 `feat/user205/task-framework` 推送至 `origin/dev`，远端提交号已核对。该记录仅覆盖协作规则、看板、模板、任务规格及[变更记录](../CHANGE_LOG.md)。CPU-001 的实现与验收单独记录在任务单中。
