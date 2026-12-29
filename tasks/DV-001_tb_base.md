# DV-001 公共 Base TB 与 PC/ITCM 回归迁移

创建时间　2026-12-28 21:44（Asia/Shanghai，UTC+08:00）

## 任务元数据

- 状态　`DONE`
- 使用说明　[公共 Base TB](../doc/interface/20261228_tb_base.md)
- 目标版本　`v0.1.0`
- 优先级　`P0`
- 负责人　RTL 编写对话
- 依赖　[CPU-001](CPU-001_pc_itcm.md) 集成到 `dev`
- 关联任务　CPU-002 寄存器堆测试计划复用公共模块
- 建议分支　`feat/user205/tb-base`
- 功能分支　`feat/user205/tb-base`

## 目标

实现可直接例化的 SystemVerilog 模块 `tb_base`，让新模块测试复用时钟、周期等待、超时和结束报告。用现有 PC/ITCM 测试和一个独立小测试验证复用效果。

## 范围

### 包含

- [x] 提取公共逻辑，迁移 `tb_pc_itcm`，保留原回归命令和五组检查。
- [x] 新增一个不依赖 CPU RTL 的小测试，验证周期配置、等待和超时失败路径。

### 不包含

- 不改动生产 RTL、指令镜像或 CPU-001 的设计约定。本次不实现 CPU-002，也不引入 UVM。
- DUT 例化、复位驱动、程序装载、地址注入、`check_read` 和 `check_fetch` 留在 `tb_pc_itcm`。公共模块不得引用具体 DUT 的层次路径。

## 架构接口

| 接口 | 类型或位宽 | 约定 |
| --- | --- | --- |
| `CLK_PERIOD` | `time` 参数 | 默认 `10ns`，由各测试顶层配置 |
| `TIMEOUT` | `time` 参数 | 默认 `20us`，从仿真开始计时 |
| `TEST_NAME` | `string` 参数 | 用于最终报告，取指测试传入 `CPU-001` |
| `clk_o` | 1 位输出 | 初始为 0，每半周期翻转一次，连接被测模块时钟 |
| `wait_cycles(n)` | `task`，`n` 为无符号整数 | 等待接下来 `n` 个上升沿，`n=0` 立即返回 |
| `pass()` / `fail(reason)` | `task`，失败原因用字符串 | 输出任务名并结束仿真，失败时返回非零退出码 |

## 功能和时序约定

- 使用 `1ns/1ps` 时间单位和精度。`wait_cycles` 不附加采样延迟。需要观察寄存器更新后的值时，由调用方在上升沿后等待 `1ps`。
- 取指测试保留低有效同步复位，由测试顶层单独驱动。保留上升沿更新前和更新后的两次检查，防止漏检一拍偏移。
- 超时监视独立于时钟。只有顶层完成全部检查后才调用 `pass()`。超时或检查失败必须报告原因，保留具体地址、期望值、实际值等诊断信息，禁止打印最终通过标志。
- 如提供波形开关，默认关闭，生成物写入 `build/`。

## 受影响的文件

- 新增 `verification/tb/tb_base.sv`、`verification/tb/tb_base_smoke.sv` 和 `verification/regression/run_dv_001.sh`。
- 修改 `verification/tb/tb_pc_itcm.sv` 和 `verification/regression/run_cpu_001.sh`，将公共模块加入 lint 和仿真文件列表。

## 开发步骤

- [x] 2026-12-28 21:58（上海时间）确认 CPU-001 已 `DONE`，`dev` 的 `c0a319d` 包含实现提交 `79cebb3`，DV-001 转为 `READY`。
- [x] 2026-12-28 23:04（上海时间）从最新 `origin/dev` 创建功能分支，在本单和[看板](TASK_BOARD.md)登记实际分支名并改为 `BRANCH`。
- [x] 分支登记后，授权 RTL 编写对话核对当前分支并将两处状态改为 `DOING`。
- [x] 先运行 CPU-001 并保存迁移前日志，再编写独立小测试和公共模块。
- [x] 迁移 PC/ITCM 测试，删除重复的时钟和超时进程，运行两组回归并对照迁移前结果。
- [x] 记录命令、版本、退出码、日志和未执行项，完成后将本单和看板改为 `REVIEW`。

## 验收标准

### 公共模块

- [x] 独立测试无需编译 CPU RTL。配置 `8ns` 周期，检查首个上升沿在 `4ns`，从仿真起点调用 `wait_cycles(3)` 在 `20ns` 返回，`wait_cycles(0)` 不推进时间。
- [x] 单独运行短超时反例，故意不调用 `pass()`。脚本仅在仿真非零退出、含对应超时原因且无最终通过标志时判反例通过。编译失败或工具缺失不能算反例通过。

### CPU-001 回归

- [x] 3 字 ITCM 的组合读、非对齐、越界及恢复检查全部保留。
- [x] 复位保持期间 PC 为 0。释放后前三个上升沿更新前依次为 `0/4/8`，更新后依次为 `4/8/12`，取指数据与地址对应。
- [x] 顺序检查全部 1024 个字至 `0xFFC`，`0x1000` 和 `0x1004` 返回无效 NOP。
- [x] 非零 PC 下拉低复位，PC 在下一个上升沿归零。
- [x] 注入 PC `0x2` 后，PC 与 ITCM 均报无效，返回 NOP，释放注入后可复位恢复。
- [x] 原入口保留 Verilator `-Wall` lint、`20us` 超时和 `build/CPU-001/regression.log`。五组检查全部通过后打印一次 `PASS CPU-001` 并返回 0。环境阻塞仍返回 2。

## 验证记录

### 计划命令

```bash
bash verification/regression/run_cpu_001.sh
bash verification/regression/run_dv_001.sh
```

第二条命令应分别执行正常用例和预期超时反例。迁移前后均运行第一条命令，分开保存日志。

### 结果与证据

2026-12-28 23:17（上海时间）完成 RTL 编写对话自测，等待架构管理审查。基线为 `feat/user205/tb-base` 的 `c0a319da21968beaa55d19a656cbb7d491323c69` 加下列工作区改动。使用 Verilator `5.049 devel rev vUNKNOWN-built20260611-e2e1bfe` 和 G++ `13.3.1`，用例均为确定性向量。

- 新增 [tb_base.sv](../verification/tb/tb_base.sv)，提供默认 10 ns 时钟、独立 20 µs 超时、无附加采样延迟的 `wait_cycles` 和统一的 `pass`、`fail`。
- 新增 [tb_base_smoke.sv](../verification/tb/tb_base_smoke.sv) 和 [run_dv_001.sh](../verification/regression/run_dv_001.sh)。仅编译公共模块和独立测试顶层，正常与超时用例分别启动同一个仿真程序。
- 迁移 [tb_pc_itcm.sv](../verification/tb/tb_pc_itcm.sv)，保留 DUT、复位、镜像、地址注入、上升沿更新前后的采样检查和错误上下文。[run_cpu_001.sh](../verification/regression/run_cpu_001.sh) 的 lint 与仿真共用更新后的文件列表。
- 更新本任务单和[任务看板](TASK_BOARD.md)。通过 `sha256sum -c build/DV-001/unchanged.sha256` 核对生产 RTL、原始指令镜像和接手时的 CPU-001 任务单均未改动。

#### 实际执行与日志

从仓库根目录执行。基线日志在修改测试平台前保存，当前版本可复跑迁移后命令。日志保存在本地 `build/` 下。

```bash
mkdir -p build/DV-001
# 迁移前
bash verification/regression/run_cpu_001.sh > build/DV-001/cpu-before.log 2>&1
# 迁移后
bash -n verification/regression/run_dv_001.sh
bash -n verification/regression/run_cpu_001.sh
bash verification/regression/run_dv_001.sh
bash verification/regression/run_cpu_001.sh > build/DV-001/cpu-after.log 2>&1
diff -u <(grep '^PASS' build/DV-001/cpu-before.log) <(grep '^PASS' build/DV-001/cpu-after.log)
```

| 验证项 | 退出码 | 结果及证据 |
| --- | --- | --- |
| CPU-001 迁移前、迁移后及通过行对比 | 0、0、0 | 两次 `-Wall` lint 和五组检查均通过，逐行一致，最终 `PASS CPU-001` 各一次。原入口保留 `build/CPU-001/regression.log`。 |
| 两个脚本的 Bash 语法检查、DV-001 回归 | 0、0、0 | 公共模块和独立顶层 `-Wall` lint、编译均通过。总日志 `build/DV-001/regression.log`。 |
| `build/DV-001/obj/Vtb_base_smoke` | 0 | 初始低电平，首个上升沿 4 ns、下降沿 8 ns。等待 0 拍不推进时间，等待 3 拍在 20 ns 返回。`build/DV-001/smoke.log` 中 `PASS DV-001` 一次。 |
| `build/DV-001/obj/Vtb_base_smoke +expect_timeout` | 1（预期） | 故意不调用 `pass()`，在 25 ns 触发 `FAIL DV-001: timeout after 25 ns`。`build/DV-001/timeout.log` 无最终通过标志。独立 30 ns 保护检查未触发。 |

CPU-001 保留 3 字 ITCM 组合读、非对齐和越界恢复，复位保持与释放后前三个上升沿更新前 `0/4/8`、更新后 `4/8/12`，连续 1024 字与 `0x1000`、`0x1004` 越界，非零 PC 同步复位，以及 `0x2` 注入和恢复。更新后采样的 `1ps` 延迟仍由调用方添加。

#### 反例、阻塞与遗留项

- 先编写独立测试，在公共模块缺失时 lint 如预期返回 1，见 `build/DV-001/red.log`。编译和工具检查均在超时反例执行前完成，编译失败不会被计作超时通过。
- 在 `build/DV-001/check/` 的隔离脚本副本中用 `CXX=/missing/dv001-g++` 运行两个入口，均返回 2 并报告 `BLOCKED`，见 `build/DV-001/blocked-cpu.log` 和 `blocked-dv.log`。
- 在同一隔离目录的测试镜像副本中将首字改成 `00500092`，运行已编译的 `Vtb_pc_itcm`，返回 1。`build/DV-001/mismatch.log` 包含地址 `0`、实际值 `00500092` 和预期值 `00500093`，无最终通过标志。
- 无非预期失败、实际环境阻塞或遗留问题。任务范围内全部回归已执行。未运行 CPU-002、整核仿真、综合或波形导出。

## 架构审查

- 2026-12-28 23:32（上海时间）架构审查通过，转 `COMMIT`。未发现阻塞项。未改动生产 RTL 和原指令镜像。
- 在 `build/DV-001/review-gHziHo/` 隔离复测。`before/` 从 `c0a319d` 导出，`after/` 使用本次工作区文件，校验清单为 `inputs.sha256`。两个脚本的 Bash 语法检查通过，工具版本与自测一致。
- 独立运行上述回归入口，迁移前后 `cpu.log` 的通过行完全一致，lint 和原五组功能检查均通过。`after/dv.log` 中正常测试通过，超时子进程按预期在 25 ns 返回 1，两个回归入口均返回 0。未运行整核或综合。

## Git 记录

- 分支　`feat/user205/tb-base`（基于 `origin/dev` 的 `c0a319d`）
- 实现提交　`7ca856f536901ed2dac34298799b8bbe7c0b07a9`。使用说明与验收记录见 `78161bd`。
- 集成复测　从暂存区导出独立副本，8 个输入文件与架构审查清单的 SHA-256 一致。两个脚本的语法、lint 和回归均通过，25 ns 超时反例按预期返回 1。CPU-001 通过行与迁移前一致，见 `build/DV-001/git-check-XTqBI3/dv.log` 和 `cpu.log`。
- 集成　2026-12-29 00:00（上海时间）确认本地 `dev` 已从 `c0a319d` 快进至包含[变更记录](../CHANGE_LOG.md)的 `6eceec7`，任务转为 `DONE`。
- 推送　2026-12-29 00:17（上海时间）已将 `origin/dev` 从 `c0a319d` 快进至 `430777a`，共 7 个提交。重新获取远端后确认本地与远端 `dev` 一致。
