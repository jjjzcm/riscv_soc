module tb_regfile;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk;
    logic rst_n = 0;
    logic we = 0;
    logic [4:0] rs1_addr, rs2_addr, rd_addr;
    logic [31:0] rs1_data, rs2_data, rd_data;
    logic [31:0] expected [0:31];

    tb_base #(.TEST_NAME("CPU-002")) base (.clk_o(clk));
    regfile dut (
        .clk_i(clk), .rst_ni(rst_n),
        .rs1_addr_i(rs1_addr), .rs2_addr_i(rs2_addr),
        .rs1_data_o(rs1_data), .rs2_data_o(rs2_data),
        .we_i(we), .rd_addr_i(rd_addr), .rd_data_i(rd_data)
    );

    task automatic check_reads(input string phase);
        if (rs1_data !== expected[rs1_addr] || rs2_data !== expected[rs2_addr])
            base.fail($sformatf("%s t=%0t rs1=x%0d actual=%h expected=%h rs2=x%0d actual=%h expected=%h",
                                phase, $time, rs1_addr, rs1_data, expected[rs1_addr],
                                rs2_addr, rs2_data, expected[rs2_addr]));
    endtask

    // 1024 次组合读共用 1.024 ns，全部在一个 5 ns 半周期内完成。
    task automatic check_all_pairs;
        for (int i = 0; i < 32; i++) begin
            for (int j = 0; j < 32; j++) begin
                rs1_addr = i[4:0];
                rs2_addr = j[4:0];
                #1ps;
                check_reads("address sweep");
            end
        end
    endtask

    task automatic write_cycle(input logic [4:0] addr, input logic [31:0] data,
                               input logic enable = 1'b1);
        @(negedge clk);
        rst_n = 1;
        we = enable;
        rd_addr = addr;
        rd_data = data;
        rs1_addr = addr;
        rs2_addr = addr;
        base.wait_cycles(1);
        check_reads("before write");
        if (enable && addr != 0) expected[addr] = data;
        #1ps;
        check_reads("after write");
    endtask

    initial begin
        // 首次同步复位前只检查 x0。
        rs1_addr = 0;
        rs2_addr = 0;
        expected[0] = 0;
        base.wait_cycles(1);
        check_reads("before first reset");
        foreach (expected[i]) expected[i] = 0;
        #1ps;
        check_all_pairs();

        for (int i = 1; i < 32; i++) write_cycle(i[4:0], 32'ha5a5_0000 + i);
        check_all_pairs();
        $display("PASS: x1-x31 distinct values, 1024 simultaneous read address pairs");

        write_cycle(0, 32'hffff_ffff);
        check_all_pairs();
        write_cycle(17, 32'hdead_beef, 0);
        check_all_pairs();
        $display("PASS: writes to x0 and disabled writes preserve all registers");

        write_cycle(3, 7);
        write_cycle(3, 13);
        write_cycle(3, 32'hffff_ffff);
        write_cycle(3, 32'h8000_0000);
        check_all_pairs();
        $display("PASS: both ports see old then new data on consecutive writes to x3");

        @(negedge clk);
        rst_n = 0;
        we = 1;
        rd_addr = 31;
        rd_data = 32'h1234_5678;
        check_all_pairs();
        base.wait_cycles(1);
        check_reads("before reset update");
        foreach (expected[i]) expected[i] = 0;
        #1ps;
        check_reads("after reset update");
        check_all_pairs();
        write_cycle(31, 32'h1234_5678, 0);
        check_all_pairs();
        $display("PASS: synchronous reset preserves old data until the edge and overrides write");
        base.pass();
    end
endmodule
