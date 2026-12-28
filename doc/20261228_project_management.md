# RISC-V CPU 项目管理与 Git 工作手册

创建时间　2026-12-28 10:27:44（Asia/Shanghai，UTC+08:00）

修订时间　2026-12-28 10:36（Asia/Shanghai，UTC+08:00）

从一个可以验证的结果开始。第一个里程碑要让 CPU 取出指令、执行运算、写回寄存器，并由测试程序自动检查结果。后续每扩展一项功能，都保留能重新运行的测试。

## 1. 每次开发怎么做

1. 开一张任务单，写清要实现的行为、暂不做的内容和通过条件。
2. 从最新 `dev` 建个人分支。一个分支解决一个问题，个人开发时建议同时只做一张主任务。
3. 先写能暴露问题的测试，再改 RTL。记录测试指令、预期值和实际值。
4. 看差异，按文件暂存。每次提交只表达一个目的，关联任务编号。
5. 在最新 `dev` 上重放个人提交，重新跑受影响的测试和已有回归。把结果、限制和更新记录一起交给集成人员。
6. 功能进入 `dev` 后关闭任务。里程碑验收通过后，再从已验证的提交快进发布到 `main` 并打标签。

个人开发时，开发、集成和发布可以由同一人分步完成。先用现有代码平台的 Issues、看板和里程碑即可。需要自建时可选 [Forgejo Projects](https://forgejo.org/docs/latest/user/collaboration/project/)，需要单独排期时可选 [Vikunja](https://vikunja.io/)。同一任务只维护一份状态。

## 2. Git 规范与常用命令

### 2.1 提交信息

采用 [Conventional Commits 1.0.0](https://www.conventionalcommits.org/zh-hans/v1.0.0/)。标准允许省略范围。本项目约定写明模块，标题和正文用英文，标题用动词原形开头。模块名使用小写英文、数字和短横线。

```text
<type>(<module>): <English description>
```

| 类型 | 适用情况 | 提交标题示例 |
| --- | --- | --- |
| `feat` | 新增功能 | `feat(alu): support add and subtract` |
| `fix` | 修正错误 | `fix(regfile): ignore writes to x0` |
| `test` | 单独补充测试 | `test(lsu): cover back-to-back loads` |
| `refactor` | 保持行为的重构 | `refactor(decoder): extract immediate generation` |
| `docs` | 只改文档 | `docs(cpu): document the pipeline stages` |
| `chore` | 目录、工具或配置 | `chore(repo): scaffold the CPU project layout` |

正文可说明改动原因和验证方法。用 `Refs: CPU-015` 关联任务。若改动会让已有上层模块或软件无法继续工作，在页脚用 `BREAKING CHANGE:` 写明影响和迁移办法。

### 2.2 分支职责

以下是本项目的协作约定。分支名只使用小写英文、数字、短横线和斜杠。示例中的 `user205` 换成自己的账号。

| 分支 | 负责人 | 用途 |
| --- | --- | --- |
| `main` | 发布负责人 | 保存已验收版本 |
| `dev` | 集成人员 | 接收验证过的功能，跑整核回归 |
| `feat/user205/alu-add-sub` | 开发者 | 从最新 `dev` 开始的新任务 |
| `fix/user205/x0-write` | 开发者 | 从最新 `dev` 开始的缺陷修复 |
| `integrate/rv32i` | 集成人员 | 多个相关任务需要联合验证时临时使用 |

对个人分支使用 `rebase`，共享分支只接受快进更新。快进意味着新提交保留目标分支的全部既有历史。`main`、`dev` 禁止强推，避免生成合并提交。临时集成分支在确认成果已保留后清理。

### 2.3 第一次建立 dev

先检查仓库和远端。以下命令供手动操作，含 `push` 的命令会更新远端。各段分开执行，任何一步失败都先停止检查。

```bash
git status --short --branch
git fetch origin
git branch -avv
```

仅当本地和远端都没有 `dev` 时，由集成人员从远端稳定版本建立一次。切换前先检查 `git status`，若 Git 提示文件冲突就停下处理。

```bash
git switch --no-track -c dev origin/main
git push -u origin dev
```

如果已有 `origin/dev`，无需再次创建远端分支。必要时可用 `git switch --track origin/dev` 建立本地跟踪分支。

### 2.4 提交本次工程骨架

在 `origin/dev` 已存在的前提下，从仓库根目录执行。这里仅选择协作指南、手册和忽略规则。检查暂存列表，确认没有其他改动后再提交。

```bash
git switch --no-track -c feat/user205/project-layout origin/dev
git add -- AGENTS.md .gitignore doc/20261228_project_management.md
git diff --cached --stat
git diff --cached --check
git diff --cached
git commit -m "chore(repo): scaffold the CPU project layout"
```

### 2.5 日常开发示例

工程骨架进入 `dev` 后，每个新任务从更新后的 `origin/dev` 开始。以下用 ALU 举例，路径指将来实际编写的源码和测试。

```bash
git status --short --branch
git fetch origin
git switch --no-track -c feat/user205/alu-add-sub origin/dev
```

完成 RTL 和仿真后再执行以下命令。`git diff` 查看已跟踪文件的未暂存改动，新文件用 `git status` 和暂存后的差异检查。

```bash
git status --short
git diff
git add -- rtl/core/alu.v verification/tb/tb_alu.sv
git diff --cached --check
git diff --cached
git commit -m "feat(alu): support add and subtract" -m "Refs: CPU-003"
```

申请集成前，将本次变更和验证摘要写入根目录 `CHANGE_LOG.md`。首次集成时创建该文件。检查并提交记录，再同步最新基线。

```bash
git add -- CHANGE_LOG.md
git diff --cached --check
git diff --cached
git commit -m "docs(repo): record integration results"
git fetch origin
git rebase origin/dev
git log --oneline origin/dev..HEAD
git diff --stat origin/dev...HEAD
```

遇到冲突时用 `git status` 查看文件，解决后逐个 `git add`，然后 `git rebase --continue`。要取消本次变基可执行 `git rebase --abort`。只重放自己控制的分支。变基后重新验证最终代码，测试结果改变时同步修订记录。

### 2.6 集成和发布

先用 `git status` 确认工作区干净。开发者可用 `git push -u origin HEAD` 发布当前个人分支，申请对 `dev` 的快进集成。若个人分支已共享且变基后推送被拒绝，可将结果推到新的个人分支供复核。

单人维护且有集成权限时，可在验证过的任务分支上用下面的命令更新 `dev`。先核对当前分支、提交和测试报告，若 `origin/dev` 已前进，先重新变基并复测。受保护分支按平台的评审和快进规则操作。

```bash
git fetch origin
git status --short --branch
git log --oneline origin/dev..HEAD
git merge-base --is-ancestor origin/dev HEAD && git push origin HEAD:refs/heads/dev
```

发布前，先把版本验收报告和版本更新记录纳入 `dev` 的 `CHANGE_LOG.md`。确认最终提交已验收并记录其完整 SHA。下面仅演示发布 `v0.1.0`，先核对第一段的输出，再执行第二段。

```bash
git fetch origin --tags
git log -1 --format='%H %s' origin/dev
git log --oneline origin/main..origin/dev
```

```bash
release_sha=$(git rev-parse origin/dev)
git merge-base --is-ancestor origin/main "$release_sha" && git push origin "$release_sha:refs/heads/main"
```

只有 `main` 更新成功且核对远端提交与验收 SHA 一致后，才为该提交创建并推送带注释的标签。不要移动已发布的标签。

```bash
git fetch origin
git rev-parse origin/main
git tag -a v0.1.0 "$release_sha" -m "Release v0.1.0"
git push origin refs/tags/v0.1.0
```

共享历史中的错误通过修复分支补交改动，必要时用 `git revert <提交号>` 生成撤销提交并回归。参考 [Git rebase](https://git-scm.com/docs/git-rebase) 和 [Git push](https://git-scm.com/docs/git-push)。

## 3. 目录和文件放在哪里

```text
./
├── AGENTS.md                 新对话的协作指南与架构约定
├── README.md                 项目入口与快速上手
├── .gitignore                生成物排除规则
├── doc/
│   ├── 20261228_project_management.md
│   ├── architecture/         整核架构、流水线和数据通路图
│   ├── specification/        指令范围、模块规格和异常行为
│   ├── interface/            端口、握手时序和地址映射
│   └── roadmap/              版本计划、模块状态和验收摘要
├── rtl/
│   ├── core/                 PC、Decoder、RegFile、ALU、LSU、流水线
│   ├── memory/               ITCM、DTCM、Cache 和存储器封装
│   ├── bus/                  总线适配、互连、地址译码和仲裁
│   ├── peripheral/           UART、GPIO、SPI、DMA
│   └── soc/                  SoC 顶层和系统集成
├── verification/
│   ├── tb/                   测试平台与参考模型
│   ├── testcase/             测试场景与输入向量
│   ├── assertions/           时序和协议断言
│   └── regression/           回归清单和执行入口
├── software/
│   ├── asm/                  汇编测试程序
│   ├── c/                    C 程序和驱动
│   └── bootloader/           启动代码、链接脚本
├── fpga/                     板级封装、引脚约束与原型验证
├── asic/
│   ├── dc/                   综合脚本和约束
│   ├── fm/                   等价验证脚本
│   ├── innovus/              物理实现脚本
│   └── sta/                  静态时序分析脚本和场景配置
├── scripts/                  可复用的自动化工具
└── build/                    本地构建、波形、日志和生成报告
```

上图为规划结构。Git 不跟踪空目录，克隆后按需创建目录，加入正式文件后随文件一起纳入版本控制。`build/` 整体忽略。提交可复现结果所需的源文件、测试和脚本，不提交密钥、许可证、受限工艺库或大型生成物。后续建立统一构建入口时，在根目录增加 `Makefile` 并在 `README.md` 写入实测命令。

文档文件名使用 `YYYYMMDD_english_topic.md`，以创建日命名，主题用小写英文和下划线。更新同一文档时保留文件名，在文内标注修订时间。时间统一使用上海时间。

## 4. 里程碑和验收条件

以下是规划，版本号表示目标。创建手册时，仓库仅跟踪 `README.md`，尚无可核验的 RTL 和测试基线。每个版本建立一个 Milestone，记录计划功能、验收用例、未解决问题和对应提交。

| 目标版本 | 工作范围 | 最少应展示的结果 |
| --- | --- | --- |
| `v0.1.0` | PC、ITCM、Decoder、RegFile、ALU、写回 | 一段 ADDI、ADD、SUB 程序能自动检查最终寄存器值，写 x0 无效 |
| `v0.2.0` | 五级流水线、前递、暂停、冲刷 | 连续相关指令结果正确，暂停期间不重复写回，被冲刷指令无副作用 |
| `v0.3.0` | LSU、DTCM、地址译码、LW/SW | 写入指定地址后能读回，验证相邻地址、负偏移及 load-use 相关 |
| `v0.4.0` | 完善 RV32I 指令 | 按已声明的执行环境逐项核对指令清单和边界行为，报告覆盖缺口 |
| `v0.5.0` | 整数 M 扩展 | 验证乘积高低位、除零、溢出及多周期等待 |
| `v0.6.0` | CSR、中断和异常 | 检查异常原因、返回地址、现场恢复及返回程序 |
| `v0.7.0` | AXI、片上 SRAM、外设接口 | 受背压时请求无丢失和重复，错误响应可观察 |
| `v0.8.0` | ICache、DCache | 验证命中、缺失、替换、失效和选定的写策略 |
| `v0.9.0` | SoC、UART、GPIO、SPI、DMA | 启动程序可访问外设，DMA 搬运后逐字校验 |
| `v1.0.0` | ASIC 实现与版本交付 | 归档目标工艺和约束、功能回归、综合、等价、物理实现及签核证据，列出未闭合事项 |

版本按 `v主版本.次版本.修订号` 标记。开发期用 `v0.x.0` 标识里程碑，缺陷修复用 `v0.x.y`。首次稳定交付后，按 [SemVer](https://semver.org/lang/zh-CN/) 区分不兼容变更、兼容新增和兼容修复。判定兼容性时检查顶层端口、软件可见寄存器、指令行为及地址映射。

### 第一轮任务怎么排

| 编号 | 任务 | 通过条件 |
| --- | --- | --- |
| CPU-001 | 确定取指和复位规则 | 复位后从约定地址取到第一条指令，顺序地址每次加 4 |
| CPU-002 | 建立寄存器堆两读一写测试 | 双读端口独立，x0 始终为 0，普通寄存器可写回 |
| CPU-003 | 接通 Decoder 和 ALU | 用机器码测试 ADD、SUB、ADDI，覆盖负立即数和 32 位回绕 |
| CPU-004 | 整核运行短程序 | 以下程序结束时，测试平台自动检查 x0、x1、x2、x3、x4，超时判失败 |

```asm
addi x1, x0, 10
addi x2, x0, 3
add  x3, x1, x2
sub  x4, x1, x2
addi x0, x0, 1
```

预期 `x0=0`、`x1=10`、`x2=3`、`x3=13`、`x4=7`。先在顺序执行的基线上跑通，流水化后保留原程序作为数据相关回归。若首版流水线尚需软件插入空操作，单独记录限制并保留无空操作版本。

## 5. 看板与任务单

看板按 `待梳理 → 可开发 → 开发中 → 待验证 → 待集成 → 已完成` 推进。验证失败退回开发中，附最小复现步骤。阻塞时写明依赖的任务、缺失的环境和解除条件。P0 表示当前里程碑被阻塞，P1 为本版本应交付项，P2 为后续改进，P3 为探索项。

下面用整数乘法举例。整套 M 扩展分多张卡完成，这张仅处理 MUL。

```markdown
## CPU-015 实现 MUL 低 32 位乘积

- 目标版本  v0.5.0
- 优先级    P1
- 负责人    待分配
- 依赖      执行级、写回和流水线暂停机制已可验证
- 范围      MUL，暂不包含高位乘法和除法
- 影响      译码、执行、暂停、前递、写回、测试平台

### 开发步骤
- [ ] 确定延迟、启动与完成条件，定义暂停或冲刷时的行为
- [ ] 增加译码和运算单元，接通写回路径
- [ ] 增加指令级测试和流水线相关测试

### 验收
- [ ] 乘零、负数、溢出截断和随机输入与参考模型一致
- [ ] 紧随 MUL 的依赖指令读取正确结果，冲刷后无错误写回
- [ ] 原有回归通过，记录命令、提交号、结果及限制
```

缺陷单另附首次失败的提交、最小指令序列、预期值、实际值、失败周期和波形位置。修复后保留原失败用例，加入 `verification/regression/` 中的回归清单。

## 6. 设计与验证分别跟踪

参考 [OpenTitan 硬件开发阶段](https://opentitan.org/book/doc/project_governance/development_stages.html)，本项目用以下简化分级。每个等级都对应当前版本的明确范围。新增功能时保留旧版验收证据，重新评估受影响部分。

| 等级 | 设计 D | 验证 V |
| --- | --- | --- |
| 0 | 需求整理或设计中 | 尚无可重复验证的证据 |
| 1 | 基础功能已实现 | 基本用例通过 |
| 2 | 本版本规格已实现 | 计划内功能和边界测试通过 |
| 3 | 接口与设计检查完成，可冻结 | 回归、覆盖率和未覆盖项评审完成 |

在 `doc/roadmap/` 维护模块状态表。下表是初始模板，更新时把证据指向具体版本或报告。

| 模块 | 本轮范围 | 设计 | 验证 | 优先级 | 证据或下一步 |
| --- | --- | --- | --- | --- | --- |
| PC / ITCM | 顺序取指 | D0 | V0 | P0 | CPU-001 |
| RegFile | 两读一写 | D0 | V0 | P0 | CPU-002 |
| Decoder / ALU | ADD、ADDI、SUB | D0 | V0 | P0 | CPU-003 |
| CPU Top | 端到端写回 | D0 | V0 | P0 | CPU-004 |

## 7. 集成、回归与发布记录

每次申请集成时，在根目录 `CHANGE_LOG.md` 的未发布区记录变化，附测试报告。报告可以是简短文本，详细日志保存在可复现或受控的归档位置。正式发布时把版本验收结果和变化清单写入同一文件。

| 记录项 | 要写的内容 |
| --- | --- |
| 变更 | 日期、任务号、模块、功能变化、兼容性与迁移方法 |
| 环境 | 被测提交 SHA、工具版本、参数、测试入口和随机种子 |
| 验证 | 分开列出通过、失败、环境阻塞、未执行的项目和原因 |
| 证据 | 用例、复现命令、日志或报告位置、遗留问题及负责人 |
| 发布 | 目标标签、验收范围、结论、回退到的上一个稳定标签 |

每次新增功能先跑模块测试，再跑整核短程序和历史缺陷用例。统一入口建立后，让 CI 跑相同的命令。文档和目录调整只需检查路径、链接、格式和 Git 跟踪范围，并说明未涉及 RTL。

有综合基线后，按版本记录面积、功耗和时序。比较前固定顶层、工艺库、工具版本、时钟约束、分析场景和功耗活动输入。分别记录面积单位、功耗单位、setup/hold WNS、TNS 和报告路径。运行条件变化时另建基线，未运行的项目标为未知。
