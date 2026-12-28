# CPU-002 两读一写整数寄存器堆

创建时间　2026-12-28 23:33（Asia/Shanghai，UTC+08:00）

## 任务元数据

- 状态　`TODO`
- 目标版本　`v0.1.0`
- 优先级　`P0`
- 负责人　RTL 编写对话
- 依赖　[CPU-001](CPU-001_pc_itcm.md) 和 [DV-001](DV-001_tb_base.md) 集成到 `dev`
- 关联任务　CPU-003、CPU-004
- 建议分支　`feat/user205/regfile`
- 功能分支　待 Git 对话登记

## 目标与范围

交付 `regfile`、复用 `tb_base` 的自检平台和回归入口。只验证寄存器读写，不接入 Decoder、ALU、整核或前递单元。

## 架构接口与时序

以[寄存器堆规格](../doc/specification/20261228_regfile.md)为准。两个独立组合读口、一个上升沿写口，低有效同步复位优先，x0 恒零。同址读写在更新前读旧值，更新后读新值。

## 受影响的文件

计划新增 `rtl/core/regfile.sv`、`verification/tb/tb_regfile.sv` 和 `verification/regression/run_cpu_002.sh`。本任务单、看板及规格同步记录变化。

## 开发步骤

- [ ] DV-001 集成后由架构管理更新为 `READY`。Git 对话创建并登记分支后转为 `BRANCH`，授权 RTL 对话核对分支并转为 `DOING`。
- [ ] 先写独立自检 TB，用参考数组跟踪期望值。下降沿驱动写输入，上升沿更新前和 `#1ps` 后分别检查，避免采样竞争。
- [ ] 实现寄存器堆并运行下列回归。记录命令、工具版本、基线、退出码、日志和遗留问题，完成后交 `REVIEW`。

## 验收标准

- [ ] 复位时并发写入无效。写入非零数据后再次复位，沿前保持、沿后全部清零。两口读 x0 恒零，写 x0 不影响其他寄存器。
- [ ] 给 x1 至 x31 写入互不相同的值，遍历两口全部 32 × 32 个地址组合。覆盖同址、异址、无时钟沿换址以及 `we_i=0` 时保持。
- [ ] 覆盖同址读写旧值和新值、连续覆盖写、`0xFFFFFFFF` 和 `0x80000000`。失败报告地址、实际值和期望值，超时不得误报成功。
- [ ] Verilator `-Wall` lint、模块自检、DV-001 和 CPU-001 回归均通过。模块成功仅打印一次 `PASS CPU-002`，工具缺失报告 `BLOCKED`。核对规格与实现一致。

## 验证记录

以下为计划命令。CPU-002 尚未实现，本单未执行验证。

```bash
bash verification/regression/run_cpu_002.sh
bash verification/regression/run_dv_001.sh
bash verification/regression/run_cpu_001.sh
```

- 通过、失败、阻塞和未执行项　待填写
- 被测提交、工作区改动、工具版本、退出码及日志　待填写

## 架构审查

- 结论、时间及遗留问题　待填写

## Git 记录

- 分支、提交、推送和变更记录　待填写
