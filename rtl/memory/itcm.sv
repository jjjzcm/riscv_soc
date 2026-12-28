module itcm #(
    parameter int unsigned ITCM_WORDS = 1024
) (
    input  logic [31:0] addr_i,
    output logic [31:0] rdata_o,
    output logic        valid_o
);
    localparam int unsigned INDEX_WIDTH = (ITCM_WORDS > 1) ? $clog2(ITCM_WORDS) : 1;
    localparam logic [31:0] NOP = 32'h0000_0013;

    // 仿真时由 Testbench 预装指令。基地址为 0，先检查完整地址再取字索引。
    logic [31:0] mem [0:ITCM_WORDS-1];
    assign valid_o = (addr_i[1:0] == 2'b00) && ((addr_i >> 2) < ITCM_WORDS);
    assign rdata_o = valid_o ? mem[addr_i[INDEX_WIDTH+1:2]] : NOP;
endmodule
