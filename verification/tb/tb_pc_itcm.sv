module tb_pc_itcm;
    timeunit 1ns;
    timeprecision 1ps;

    localparam logic [31:0] NOP = 32'h0000_0013;
    logic clk;
    logic rst_n = 0;
    logic [31:0] pc_value, instr_addr, instr_data;
    logic pc_valid, mem_valid;
    logic [31:0] probe_addr, probe_data;
    logic probe_valid;

    tb_base #(.TEST_NAME("CPU-001")) base (.clk_o(clk));

    pc u_pc (
        .clk_i(clk), .rst_ni(rst_n), .pc_o(pc_value), .instr_addr_o(instr_addr),
        .instr_rdata_i(instr_data), .instr_valid_o(pc_valid)
    );
    itcm u_itcm (.addr_i(instr_addr), .rdata_o(instr_data), .valid_o(mem_valid));

    // A separate non-power-of-two memory accepts arbitrary byte addresses.
    itcm #(.ITCM_WORDS(3)) u_probe (
        .addr_i(probe_addr), .rdata_o(probe_data), .valid_o(probe_valid)
    );

    task automatic check_fetch(input logic [31:0] expected_pc, expected_data,
                               input logic expected_valid);
        if (pc_value !== expected_pc || instr_addr !== expected_pc ||
            pc_value[1:0] !== 2'b00 || pc_valid !== expected_valid ||
            mem_valid !== expected_valid || instr_data !== expected_data)
            base.fail($sformatf("fetch t=%0t pc=%h addr=%h valid=%b/%b data=%h expected=%h/%b/%h",
                                $time, pc_value, instr_addr, pc_valid, mem_valid, instr_data,
                                expected_pc, expected_valid, expected_data));
    endtask

    task automatic check_read(input logic [31:0] addr, expected_data,
                              input logic expected_valid);
        probe_addr = addr;
        #1ps; // Settle combinational logic without a clock edge.
        if (probe_valid !== expected_valid || probe_data !== expected_data)
            base.fail($sformatf("addr=%h valid=%b data=%h expected=%b/%h",
                                addr, probe_valid, probe_data, expected_valid, expected_data));
    endtask

    initial begin
        $readmemh("verification/testcase/CPU-001_pc_itcm.hex", u_itcm.mem, 0, 2);
        $readmemh("verification/testcase/CPU-001_pc_itcm.hex", u_probe.mem, 0, 2);
        for (int i = 3; i < 1024; i++) u_itcm.mem[i] = 32'ha500_0000 + i;

        check_read(0, 32'h0050_0093, 1);
        check_read(4, 32'h0030_8113, 1);
        check_read(8, NOP, 1);
        check_read(12, NOP, 0);
        check_read(1, NOP, 0);
        check_read(2, NOP, 0);
        check_read(3, NOP, 0);
        check_read(32'hffff_fffc, NOP, 0);
        check_read(0, 32'h0050_0093, 1);
        $display("PASS: combinational ITCM, misalignment, range and recovery (3 words)");

        base.wait_cycles(1); #1ps;
        check_fetch(0, 32'h0050_0093, 1);
        @(negedge clk);
        u_itcm.mem[0] = 32'hffff_ffff;
        base.wait_cycles(1); #1ps;
        check_fetch(0, 32'hffff_ffff, 1);
        @(negedge clk);
        u_itcm.mem[0] = 32'h0050_0093;
        rst_n = 1;
        #1ps;
        check_fetch(0, 32'h0050_0093, 1);
        // Sample just before the PC update (active region) and after the NBA.
        base.wait_cycles(1);
        check_fetch(0, 32'h0050_0093, 1);
        #1ps;
        check_fetch(4, 32'h0030_8113, 1);
        base.wait_cycles(1);
        check_fetch(4, 32'h0030_8113, 1);
        #1ps;
        check_fetch(8, NOP, 1);
        $display("PASS: reset hold and first fetches at 0, 4, 8");

        for (int i = 3; i < 1024; i++) begin
            base.wait_cycles(1);
            if (i == 3) check_fetch(8, NOP, 1);
            #1ps;
            check_fetch(4*i, 32'ha500_0000 + i, 1);
        end
        base.wait_cycles(1); #1ps;
        check_fetch(32'h1000, NOP, 0);
        base.wait_cycles(1); #1ps;
        check_fetch(32'h1004, NOP, 0);
        $display("PASS: 1024 sequential words through 0xffc, invalid 0x1000 and 0x1004");

        @(negedge clk);
        rst_n = 0;
        #1ps;
        check_fetch(32'h1004, NOP, 0);
        base.wait_cycles(1); #1ps;
        check_fetch(0, 32'h0050_0093, 1);
        $display("PASS: synchronous reset from nonzero PC");

        // Only the testbench can inject an unaligned PC into the sequential path.
        force u_pc.pc_o = 32'h0000_0002;
        #1ps;
        if (instr_addr !== 32'h2 || pc_valid !== 0 || mem_valid !== 0 || instr_data !== NOP)
            base.fail($sformatf("misaligned fetch addr=%h valid=%b/%b data=%h expected=%h/0/0/%h",
                                instr_addr, pc_valid, mem_valid, instr_data, 32'h2, NOP));
        release u_pc.pc_o;
        base.wait_cycles(1); #1ps;
        check_fetch(0, 32'h0050_0093, 1);
        $display("PASS: injected PC 0x2 rejected by both modules, reset recovered");
        base.pass();
    end
endmodule
