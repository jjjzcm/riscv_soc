module tb_cpu_top;
    timeunit 1ns;
    timeprecision 1ps;

    localparam logic [31:0] NOP = 32'h0000_0013;
    localparam logic [31:0] INJECT = 32'h0630_0193; // addi x3,x0,99
    typedef struct packed {
        logic [31:0] pc, instr;
        logic valid, we;
        logic [4:0] rd;
        logic [31:0] data;
    } trace_t;

    logic clk;
    logic rst_n = 0;
    trace_t main_bus, short_bus;
    logic [31:0] expected [1:31];
    int unsigned cycle = 0, writes = 0;

    tb_base #(.TEST_NAME("CPU-004")) base (.clk_o(clk));
    cpu_top dut (
        .clk_i(clk), .rst_ni(rst_n), .pc_o(main_bus.pc), .instr_o(main_bus.instr),
        .instr_valid_o(main_bus.valid), .wb_we_o(main_bus.we),
        .wb_rd_o(main_bus.rd), .wb_data_o(main_bus.data)
    );
    cpu_top #(.ITCM_WORDS(5)) limited (
        .clk_i(clk), .rst_ni(rst_n), .pc_o(short_bus.pc), .instr_o(short_bus.instr),
        .instr_valid_o(short_bus.valid), .wb_we_o(short_bus.we),
        .wb_rd_o(short_bus.rd), .wb_data_o(short_bus.data)
    );

    task automatic check_bus(input string name, input trace_t bus,
                             input logic pc_valid, mem_valid,
                             input logic [31:0] addr, code, input logic valid, we,
                             input logic [4:0] rd, input logic [31:0] data);
        if ({bus.pc, bus.instr, pc_valid, mem_valid, bus.valid, bus.we} !==
            {addr, code, valid, valid, valid, we} || (we && {bus.rd, bus.data} !== {rd, data}))
            base.fail($sformatf("cycle=%0d %s PC/instr valid(pc,mem,top) we rd data expected=%h/%h %b %b x%0d %h actual=%h/%h %b %b x%0d %h",
                                cycle, name, addr, code, {3{valid}}, we, rd, data,
                                bus.pc, bus.instr, {pc_valid, mem_valid, bus.valid}, bus.we, bus.rd, bus.data));
    endtask

    // 两个实例执行相同的写回序列，即使一个已越界，也应保持相同的寄存器状态。
    task automatic check_state(input logic [31:0] addr, code);
        if (main_bus.pc !== addr || short_bus.pc !== addr)
            base.fail($sformatf("cycle=%0d instr=%h PC expected=%h actual=%h/%h",
                                cycle, code, addr, main_bus.pc, short_bus.pc));
        for (int i = 1; i < 32; i++) begin
            if (dut.u_regfile.regs[i] !== expected[i] || limited.u_regfile.regs[i] !== expected[i])
                base.fail($sformatf("cycle=%0d PC=%h instr=%h x%0d expected=%h actual=%h/%h",
                                    cycle, addr, code, i, expected[i],
                                    dut.u_regfile.regs[i], limited.u_regfile.regs[i]));
        end
    endtask

    // 上升沿的活动区采样旧 PC 和本拍写回，等待非阻塞赋值完成后再检查状态。
    task automatic step(input logic [31:0] addr, code, input logic we,
                        input logic [4:0] rd, input logic [31:0] data,
                        input logic injected = 0);
        base.wait_cycles(1);
        if (rst_n) cycle++;
        else cycle = 0;
        check_bus("default", main_bus, dut.pc_valid, dut.itcm_valid, addr, code, 1, we, rd, data);
        check_bus("5 words", short_bus, limited.pc_valid, limited.itcm_valid,
                  addr, injected ? INJECT : code, addr < 20, we, rd, data);
        if ({dut.u_regfile.we_i, limited.u_regfile.we_i} !== {2{we}})
            base.fail($sformatf("cycle=%0d PC=%h instr=%h/%h regfile.we_i expected=%b actual=%b/%b",
                                cycle, addr, main_bus.instr, short_bus.instr, we,
                                dut.u_regfile.we_i, limited.u_regfile.we_i));
        if (injected && {limited.reg_we, short_bus.rd, short_bus.data} !== {1'b1, 5'd3, 32'd99})
            base.fail($sformatf("cycle=%0d PC=%h instr=%h request/rd/data expected=1/3/99 actual=%b/%0d/%0d",
                                cycle, addr, short_bus.instr, limited.reg_we, short_bus.rd, short_bus.data));
        $display("cycle=%0d rst_n=%b PC=%h instr=%h/%h valid=%b/%b we=%b/%b rd=x%0d data=%h",
                 cycle, rst_n, main_bus.pc, main_bus.instr, short_bus.instr,
                 main_bus.valid, short_bus.valid, main_bus.we, short_bus.we, main_bus.rd, main_bus.data);
        if (!rst_n) begin
            foreach (expected[i]) expected[i] = 0;
            writes = 0;
        end else begin
            if (dut.u_regfile.we_i) writes++;
            if (we) expected[rd] = data;
        end
        #1ps;
        check_state(rst_n ? addr + 4 : 0, code);
    endtask

    initial begin
        for (int i = 0; i < 1024; i++) dut.u_itcm.mem[i] = NOP;
        $readmemh("software/CPU-004_smoke.hex", dut.u_itcm.mem, 0, 4);
        $readmemh("software/CPU-004_smoke.hex", limited.u_itcm.mem, 0, 4);
        base.wait_cycles(1);
        #1ps;
        foreach (expected[i]) expected[i] = 0;
        check_state(0, 32'h00a0_0093);
        step(0, 32'h00a0_0093, 0, 0, 0); // 复位保持，有效指令不得写回。
        @(negedge clk);
        rst_n = 1;
        step( 0, 32'h00a0_0093, 1, 1, 10);
        step( 4, 32'h0030_0113, 1, 2,  3);
        step( 8, 32'h0020_81b3, 1, 3, 13);
        step(12, 32'h4020_8233, 1, 4,  7);
        step(16, 32'h0010_0013, 0, 0,  0);
        // 此时两实例均读 NOP 的 x0，使用真实读口检查，不访问 regs[0]。
        if (writes != 4 || {dut.rs1_addr, dut.rs1_data, limited.rs1_addr, limited.rs1_data} !== '0)
            base.fail($sformatf("cycle=%0d PC=%h instr=%h writes/rs1/data expected=4/x0/0 actual=%0d/x%0d/%h x%0d/%h",
                                cycle, main_bus.pc, main_bus.instr, writes,
                                dut.rs1_addr, dut.rs1_data, limited.rs1_addr, limited.rs1_data));
        $display("PASS: five consecutive instructions, four writes, x0..x4 = 0,10,3,13,7");
        step(20, NOP, 0, 0, 0);
        step(24, NOP, 0, 0, 0);
        $display("PASS: valid NOP vs. two out-of-range fetches at 0x14 and 0x18");

        @(negedge clk);
        force limited.instr_o = INJECT;
        step(28, NOP, 0, 0, 0, 1);
        release limited.instr_o;
        step(32, NOP, 0, 0, 0);
        $display("PASS: out-of-range ADDI requests x3=99, write blocked, NOP restored");

        @(negedge clk);
        rst_n = 0;
        step(36, NOP, 0, 0, 0);
        @(negedge clk);
        rst_n = 1;
        step(0, 32'h00a0_0093, 1, 1, 10);
        step(4, 32'h0030_0113, 1, 2,  3);
        @(negedge clk);
        rst_n = 0; // 在 ADD 即将写 x3 时拉低同步复位。
        #1ps;
        check_state(8, 32'h0020_81b3);
        step(8, 32'h0020_81b3, 0, 0, 0);
        @(negedge clk);
        rst_n = 1;
        step(0, 32'h00a0_0093, 1, 1, 10);
        $display("PASS: synchronous reset suppresses pending ADD, clears state and restarts at PC=0");

        @(negedge clk);
        rst_n = 0;
        step(4, 32'h0030_0113, 0, 0, 0);
        // 在复位期间装载第二段程序。先将 x6 写成非零值，使后续写零可观察。
        dut.u_itcm.mem[0] = 32'h0370_0313; // addi x6,x0,55
        dut.u_itcm.mem[1] = 32'hfff0_0293; // addi x5,x0,-1
        dut.u_itcm.mem[2] = 32'h0012_8313; // addi x6,x5,1
        dut.u_itcm.mem[3] = 32'h0220_82b3; // mul x5,x1,x2 (unsupported)
        dut.u_itcm.mem[4] = 32'h0022_8393; // addi x7,x5,2
        for (int i = 0; i < 5; i++) limited.u_itcm.mem[i] = dut.u_itcm.mem[i];
        step(0, 32'h0370_0313, 0, 0, 0);
        @(negedge clk);
        rst_n = 1;
        step( 0, 32'h0370_0313, 1, 6, 55);
        step( 4, 32'hfff0_0293, 1, 5, 32'hffff_ffff);
        step( 8, 32'h0012_8313, 1, 6, 0);
        step(12, 32'h0220_82b3, 0, 0, 0);
        step(16, 32'h0022_8393, 1, 7, 1);
        $display("PASS: x5=-1 preserved across MUL, x6 wraps to zero, x7=1");
        base.pass();
    end
endmodule
