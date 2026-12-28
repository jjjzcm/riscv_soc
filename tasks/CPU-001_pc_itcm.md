# CPU-001 PC、ITCM 取指和复位规则

创建时间　2026-12-28（Asia/Shanghai，UTC+08:00）

## 任务元数据

- 状态　`DONE`
- 功能分支　`feat/user205/pc-itcm`
- 目标版本　`v0.1.0`
- 优先级　`P0`
- 负责人　RTL 编写对话
- 依赖　无
- 关联任务　CPU-004

## 目标

建立 RV32 CPU 的最小取指路径。复位后 PC 从约定地址开始，ITCM 根据 PC 提供 32 位指令，顺序执行时 PC 每次增加 4。该任务只交付 PC 和 ITCM 的可验证接口，不实现 Decoder、RegFile、ALU、分支、跳转或流水线。

## 架构决定

### PC

- PC 宽度为 32 bit。
- 复位地址为 `32'h0000_0000`。
- 复位采用 `rst_ni` 低有效同步复位。复位有效的时钟沿将 PC 置为复位地址。
- 复位释放后，每个允许取指的时钟沿执行 `PC_next = PC + 32'd4`。
- 初版不支持分支、跳转、异常、暂停和冲刷，因此没有重定向输入。后续加入流水线控制前，接口不应提前伪造这些行为。
- PC 必须保持 4 字节对齐。检测到非对齐地址时不得静默访问另一个指令字，应产生可观察的错误或在测试中明确禁止该输入。

### ITCM

- 指令宽度为 32 bit，按字节地址寻址。
- ITCM 基地址为 `32'h0000_0000`。
- 初版容量参数化，默认使用 4 KiB，也就是 1024 个 32 位字。
- 初版采用组合读接口，`instr_addr` 变化后在同一仿真时间步内产生 `instr_rdata`。后续切换到同步 SRAM 或真实宏时，必须单独修改取指时序和验证条件。
- 地址偏移为 `pc - ITCM_BASE_ADDR`，字索引为 `offset[11:2]`。只接受对齐地址。
- 地址落在 ITCM 范围内时，输出对应指令并置 `instr_valid=1`。
- 地址越界或非对齐时，输出 `32'h0000_0013` 作为无副作用的 NOP，并置 `instr_valid=0`。后续加入异常系统时再把该错误升级为取指异常。
- ITCM 初始内容由 Testbench 或仿真初始化文件提供。本任务不规定 ASIC 上电后 SRAM 的初始值。

## 建议接口

可以合并成一个取指模块，也可以拆成 `pc` 和 `itcm` 两个模块。RTL 对话需要保持以下逻辑契约，模块名可以在任务单范围内确定。

```text
PC / fetch 接口
    clk_i         input   1 bit
    rst_ni        input   1 bit，低有效同步复位
    pc_o          output 32 bit，当前取指 PC
    instr_addr_o  output 32 bit，送往 ITCM 的地址
    instr_rdata_i input  32 bit，ITCM 返回的指令
    instr_valid_o output 1 bit，当前指令地址是否有效

ITCM 接口
    addr_i        input  32 bit
    rdata_o       output 32 bit
    valid_o       output 1 bit
```

如果实现中 `instr_addr_o` 直接等于 `pc_o`，应在测试中检查这一关系。`instr_rdata_i` 是取指模块的输入，不能被 PC 模块自行改写。若采用组合 ITCM，Testbench 应在时钟沿前给出地址并检查返回指令与 PC 的对应关系。

## 时序示例

假设 ITCM 中存有：

```text
Memory[0x0000_0000] = 0x0050_0093    # addi x1, x0, 5
Memory[0x0000_0004] = 0x0030_8113    # addi x2, x1, 3
Memory[0x0000_0008] = 0x0000_0013    # nop
```

复位释放后的最小期望行为：

| 时刻 | PC | ITCM 地址 | 指令有效 | 指令 |
| --- | ---: | ---: | ---: | ---: |
| 复位有效沿后 | `0x0000_0000` | `0x0000_0000` | 1 | `0x0050_0093` |
| 下一有效沿后 | `0x0000_0004` | `0x0000_0004` | 1 | `0x0030_8113` |
| 再下一有效沿后 | `0x0000_0008` | `0x0000_0008` | 1 | `0x0000_0013` |

本任务只验证 PC 和指令地址的关系，不要求这三条指令真正执行。

## 范围

### 包含

- [x] PC 复位寄存器和 `PC + 4` 顺序更新
- [x] 4 字节对齐检查
- [x] ITCM 地址范围判断和字索引转换
- [x] ITCM 组合读返回
- [x] 越界或非对齐地址的 `instr_valid=0` 行为
- [x] PC/ITCM 模块测试平台

### 不包含

- Decoder、立即数生成、RegFile、ALU 和写回
- 分支、跳转、异常和中断
- 流水线寄存器、暂停、冲刷和前递
- 同步 SRAM 宏、总线接口、Cache、ECC 和存储器初始化软件

## 受影响的文件

建议文件，RTL 对话可以在不改变接口契约的前提下调整模块名：

- `rtl/core/pc.sv` 或等价 PC 模块
- `rtl/memory/itcm.sv` 或等价 ITCM 模块
- `verification/tb/tb_pc_itcm.sv`
- `verification/testcase/CPU-001_pc_itcm.*`
- `verification/regression/` 下的回归入口或清单

不要修改 `AGENTS.md`、任务看板或其他任务单中的架构契约。发现契约问题时把问题写入本任务的“阻塞和开放问题”，交回架构管理对话。

## 开发步骤

- [x] 先写能检查复位 PC、`PC+4`、对齐、有效位和指令对应关系的测试
- [x] 实现 PC 和 ITCM RTL
- [x] 测试复位保持、复位释放、连续取指、最后一个有效字、越界地址和非对齐地址
- [x] 运行模块仿真和已有回归
- [x] 把实际命令、工具版本、被测提交和结果写回本任务
- [x] 将状态从 `DOING` 改为 `REVIEW`

## 验收标准

- [x] 复位有效的时钟沿后 `pc_o == 32'h0000_0000`
- [x] 复位释放后前三个上升沿采到的当前指令 PC 依次为 `0x0`、`0x4`、`0x8`，各沿寄存器更新后依次为 `0x4`、`0x8`、`0xC`
- [x] `instr_addr_o == pc_o`
- [x] 对齐且在范围内的地址返回预加载指令，`instr_valid_o == 1`
- [x] `0x0000_1000` 越过默认 4 KiB ITCM 边界，返回 NOP，`instr_valid_o == 0`
- [x] `0x0000_0002` 作为非对齐地址不返回有效指令，`instr_valid_o == 0`
- [x] 复位期间 PC 不被 ITCM 数据改变
- [x] 测试输出能区分通过、失败和环境阻塞
- [x] 本任务未引入 Decoder、RegFile、ALU 或流水线逻辑

## 验证记录

2026-12-28 11:17（Asia/Shanghai，UTC+08:00），RTL 编写对话完成自测，交架构管理审查。

### 实际修改

- [pc.sv](../rtl/core/pc.sv) 实现 32 位低有效同步复位、顺序加 4、地址输出和取指有效判断。`instr_rdata_i` 仅作为返回数据输入，不参与 PC 更新。
- [itcm.sv](../rtl/memory/itcm.sv) 实现按字节寻址的组合读。先检查地址对齐及完整字地址范围，再选择数组元素。非法地址返回 NOP 且有效位为 0。
- [tb_pc_itcm.sv](../verification/tb/tb_pc_itcm.sv) 与 [CPU-001_pc_itcm.hex](../verification/testcase/CPU-001_pc_itcm.hex) 提供指令预装、逐字自检、异常地址注入、复位恢复和 20 µs 超时检查。
- [run_cpu_001.sh](../verification/regression/run_cpu_001.sh) 运行静态检查和仿真，输出 `PASS`、`FAIL` 或 `BLOCKED`。本任务单及[看板](TASK_BOARD.md)同步更新 CPU-001 状态。

### 命令

在仓库根目录执行。脚本生成的日志和编译产物位于 `build/CPU-001/`。

```bash
bash -n verification/regression/run_cpu_001.sh
bash verification/regression/run_cpu_001.sh
```

### 结果

- 通过　Verilator `--lint-only --timing --timescale 1ns/1ps -Wall` 和 `--binary` 仿真返回 0，日志末尾有 `PASS CPU-001`。本次回归共 1 个测试平台，5 组功能检查全部通过。
  1. 3 字容量的独立 ITCM 在首个时钟沿前连续换址，覆盖合法 NOP、首个越界字、低位偏移 1/2/3、高地址及恢复，换址后等待 1 ps 采样。
  2. 复位保持两拍且修改首字内容，PC 仍为 0。释放后的前三个上升沿在寄存器更新前采到 `0/4/8`，首三条指令与时序示例一致。
  3. 默认容量连续核对全部 1024 字的 PC、地址、指令和两路有效位。`0xFFC` 有效，`0x1000` 和 `0x1004` 无效且返回 NOP，PC 继续加 4。
  4. PC 为 `0x1004` 时在下降沿拉低复位，确认下个上升沿之前保持、上升沿之后归零。
  5. 测试平台临时强制 `pc_o=0x2`，检查 `instr_addr_o=0x2`、两侧有效位为 0、数据为 NOP。释放强制后复位恢复。
- 失败　最终无失败。先写测试时因 DUT 尚不存在而按预期报错。开发中修正了测试时钟初始化及强制输出造成的多驱动告警，未关闭告警。
- 环境阻塞　已解除。系统 GCC 8.5 缺少 C++20 协程支持，脚本在本机选用 GCC Toolset 13，并在构建目录内提供 `libatomic` 链接。
- 未执行　任务开始时无其他回归入口。整核指令执行属于 CPU-004，同步存储宏及综合不在本任务范围。

### 证据

- 被测基线　`e4a393f82b170ae8a723191a3beef97619951af8` 加上述未提交工作区文件，分支 `feat/user205/pc-itcm`。
- 工具版本　Verilator `5.049 devel`（`vUNKNOWN-built20260611-e2e1bfe`），G++ `13.3.1`。测试为确定性向量，无随机种子。
- 本地日志　`build/CPU-001/regression.log`，输入校验清单 `build/CPU-001/inputs.sha256`。两者均为忽略的本地证据。未生成波形，可用上述脚本复现。

## 阻塞和开放问题

当前无阻塞。请架构管理在 CPU-004 集成时核对以下两点。

- 沿前与沿后采样区分。按时序示例，复位有效沿后 PC 为 0。复位释放后前三个上升沿更新前为 `0/4/8`，更新后为 `4/8/12`。取指端在第一个释放沿即可采到地址 0 的指令，无额外保持周期。
- 建议接口中 PC 没有 ITCM 有效位输入。本次按地址独立产生 `instr_valid_o` 与 `valid_o`，联调时需给两个模块传入相同的正整数 `ITCM_WORDS`，默认均为 1024。测试验证了两路一致，未增加端口。

- 4 KiB 只是 v0.1.0 的默认教学容量，后续由 SoC 地址地图冻结最终 ITCM 容量。
- 组合读用于首版可验证基线。改用同步 SRAM 时，需要重新定义 PC 与指令有效的对应周期，并创建新的任务或变更评审。
- 当前不提供 PC 暂停输入。流水线引入 stall 后，应在新任务中规定 PC、ITCM 请求和 `instr_valid` 的保持关系。

## 架构审查

- 审查结论　通过，进入 `COMMIT`。本次顺序取指范围达到 D2 / V2，无需退回 RTL。
- 审查时间　2026-12-28 21:50（Asia/Shanghai，UTC+08:00）
- 独立复测　核对 `e4a393f` 工作区上述 5 个输入文件的 SHA-256，在 `build/CPU-001/review-Eadosb/` 隔离副本中重新构建。`bash -n verification/regression/run_cpu_001.sh` 通过。使用上列工具版本执行 `bash verification/regression/run_cpu_001.sh`，`-Wall` lint 和 5 组仿真全部通过，退出码 0，见 `review.log`。
- 反例　仅在隔离副本中将首字改为 `00500092`，仿真在地址 0 报出期望值 `00500093`，退出码 1，见 `negative.log`。指定不存在的 `CXX` 时脚本报告 `BLOCKED`，退出码 2，见 `blocked.log`。两项均符合预期。
- CPU-004 集成约定　复位释放后的首个上升沿采样地址 0 的指令，无额外保持周期。PC 与 ITCM 从顶层共用同一正整数 `ITCM_WORDS`，联调时检查两路有效位一致。本次未执行整核验证或综合。

## Git 记录

- 分支　`feat/user205/pc-itcm`（基于 `origin/dev` 的 `e4a393f`）
- 实现提交　`79cebb3ea7d78decce79f0bde19e919851b94690`，已快进集成到本地 `dev`。
- 推送　2026-12-28 21:57（上海时间），已将 `79cebb3` 和 `c0a319d` 快进推送至 `origin/dev`，重新获取远端后核对分支指向 `c0a319d`。
- 变更记录　[CHANGE_LOG.md](../CHANGE_LOG.md)，2026-12-28 21:55（上海时间）。
- 集成复测　从暂存区导出独立副本，5 个文件与审查清单的 SHA-256 一致。脚本语法、Verilator lint 和 5 组仿真均通过，见 `build/CPU-001/git-check-flWfCT/check.log`。
