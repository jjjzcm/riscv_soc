module tb_decoder_alu;
    timeunit 1ns;
    timeprecision 1ps;

    // 期望控制位顺序为 {use_imm, alu_sub, reg_we}。
    localparam logic [2:0] ADD = 3'b001, SUB = 3'b011, ADDI = 3'b101, UNSUPPORTED = 3'b000;
    logic clk;
    logic rst_n = 0;
    logic instr_valid = 0;
    logic [31:0] instr = 0;
    logic [4:0] rs1, rs2, rd;
    logic [31:0] imm, rs1_data, rs2_data, b, result;
    logic use_imm, alu_sub, reg_we, we;
    logic [31:0] expected [0:31];

    tb_base #(.TEST_NAME("CPU-003")) base (.clk_o(clk));
    decoder u_decoder (
        .instr_i(instr), .rs1_addr_o(rs1), .rs2_addr_o(rs2), .rd_addr_o(rd),
        .imm_o(imm), .use_imm_o(use_imm), .alu_sub_o(alu_sub), .reg_we_o(reg_we)
    );
    assign b = use_imm ? imm : rs2_data;
    alu u_alu (.a_i(rs1_data), .b_i(b), .alu_sub_i(alu_sub), .result_o(result));
    assign we = rst_n && instr_valid && reg_we && (rd != 0);
    regfile u_regfile (
        .clk_i(clk), .rst_ni(rst_n), .rs1_addr_i(rs1), .rs2_addr_i(rs2),
        .rs1_data_o(rs1_data), .rs2_data_o(rs2_data),
        .we_i(we), .rd_addr_i(rd), .rd_data_i(result)
    );

    // 沿后用 16 条无效的 ADD 探针遍历两两相邻的寄存器，不占用写回周期。
    task automatic check_registers(input logic [31:0] code);
        instr_valid = 0;
        for (int i = 0; i < 32; i += 2) begin
            instr = {7'd0, i[4:0] + 5'd1, i[4:0], 3'd0, 5'd0, 7'b0110011};
            #1ps;
            if (rs1 !== i[4:0] || rs2 !== i[4:0] + 5'd1 ||
                rs1_data !== expected[i] || rs2_data !== expected[i+1])
                base.fail($sformatf("instr=%h readback x%0d/x%0d expected=%h/%h actual=x%0d/x%0d %h/%h",
                                    code, i, i+1, expected[i], expected[i+1], rs1, rs2, rs1_data, rs2_data));
        end
    endtask

    task automatic step(input logic [31:0] code, input logic [2:0] ctrl,
                        input logic [4:0] src1, src2, dest,
                        input logic [31:0] immediate, answer,
                        input logic valid = 1, input logic reset_n = 1);
        logic exp_we;
        logic [31:0] exp_b;
        @(negedge clk);
        rst_n = reset_n;
        instr_valid = valid;
        instr = code;
        #1ps;
        exp_we = reset_n && valid && ctrl[0] && (dest != 0);
        exp_b = ctrl[2] ? immediate : expected[src2];
        if ({rs1, rs2, rd, imm, use_imm, alu_sub, reg_we, we} !==
            {src1, src2, dest, immediate, ctrl, exp_we})
            base.fail($sformatf("instr=%h rs1/rs2/rd imm ctrl we expected=%0d/%0d/%0d %h %b %b actual=%0d/%0d/%0d %h %b %b",
                                code, src1, src2, dest, immediate, ctrl, exp_we,
                                rs1, rs2, rd, imm, {use_imm, alu_sub, reg_we}, we));
        if ({rs1_data, b, result} !== {expected[src1], exp_b, answer})
            base.fail($sformatf("instr=%h A/B/result expected=%h/%h/%h actual=%h/%h/%h",
                                code, expected[src1], exp_b, answer, rs1_data, b, result));

        base.wait_cycles(1);
        if (!reset_n) begin
            foreach (expected[i]) expected[i] = 0;
        end else if (exp_we) begin
            expected[dest] = answer;
        end
        #1ps;
        check_registers(code);
    endtask

    initial begin
        base.wait_cycles(1);
        foreach (expected[i]) expected[i] = 0;

        // 机器码、控制、rs1、rs2、rd、立即数、运算结果均由用例给定。
        step(32'h00a0_0093, ADDI, 0, 0, 1, 10, 10);
        step(32'h0030_0113, ADDI, 0, 0, 2,  3,  3);
        step(32'h0020_81b3, ADD,  1, 2, 3,  0, 13);
        step(32'h4020_8233, SUB,  1, 2, 4,  0,  7);
        step(32'h0010_0013, ADDI, 0, 0, 0,  1,  1);
        $display("PASS: five consecutive instructions, x0..x4 = 0,10,3,13,7");

        step(32'h8000_0293, ADDI, 0, 0, 5, -2048, -2048);
        step(32'hfff0_0313, ADDI, 0, 0, 6, -1, -1);
        step(32'h0000_8393, ADDI, 1, 0, 7, 0, 10);
        step(32'h7ff0_0413, ADDI, 0, 0, 8, 2047, 2047);
        step(32'h0014_0413, ADDI, 8, 0, 8, 1, 2048);
        step(32'h4000_8193, ADDI, 1, 0, 3, 1024, 1034);
        $display("PASS: signed immediates, rd=rs1 and ADDI with bit 30 set");

        step(32'h0010_0f93, ADDI, 0,  0, 31, 1, 1);
        step(32'h01f3_04b3, ADD,  6, 31,  9, 0, 0);
        step(32'h41f0_0533, SUB,  0, 31, 10, 0, 32'hffff_ffff);
        step(32'h4011_05b3, SUB,  2,  1, 11, 0, -7);
        // 从 -2048 连续翻倍 20 次得到 0x80000000，全程通过正常写口构造边界值。
        for (int n = 1; n <= 20; n++)
            step(32'h0052_82b3, ADD, 5, 5, 5, 0, 32'hffff_f800 << n);
        step(32'h41f2_8633, SUB, 5, 31, 12, 0, 32'h7fff_ffff);
        step(32'h01f6_06b3, ADD, 12, 31, 13, 0, 32'h8000_0000);
        $display("PASS: 32-bit wraparound, sign boundary and reversed subtraction");

        step(32'h0220_81b3, UNSUPPORTED, 0, 0, 0, 0, 0); // MUL
        step(32'h0011_8193, ADDI, 3, 0, 3, 1, 1035);
        step(32'h0020_c1b3, UNSUPPORTED, 0, 0, 0, 0, 0); // XOR
        step(32'h0011_8193, ADDI, 3, 0, 3, 1, 1036);
        step(32'h0010_e193, UNSUPPORTED, 0, 0, 0, 0, 0); // ORI
        step(32'h0011_8193, ADDI, 3, 0, 3, 1, 1037);
        step(32'h0000_0000, UNSUPPORTED, 0, 0, 0, 0, 0);
        step(32'h0011_8193, ADDI, 3, 0, 3, 1, 1038);
        $display("PASS: unsupported instructions zero all outputs, preserve state and allow recovery");

        step(32'h0630_0193, ADDI, 0, 0, 3, 99, 99, 0);
        step(32'h0000_0013, ADDI, 0, 0, 0,  0,  0);
        step(32'h0630_0193, ADDI, 0, 0, 3, 99, 99, 1, 0);
        step(32'h0630_0193, ADDI, 0, 0, 3, 99, 99);
        $display("PASS: write request gated by instr_valid, x0 and reset, write resumes after reset");
        base.pass();
    end
endmodule
