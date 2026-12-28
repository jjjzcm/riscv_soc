module pc #(
    parameter int unsigned ITCM_WORDS = 1024
) (
    input  logic        clk_i,
    input  logic        rst_ni,
    output logic [31:0] pc_o,
    output logic [31:0] instr_addr_o,
    input  logic [31:0] instr_rdata_i,
    output logic        instr_valid_o
);
    logic [31:0] pc_q;

    always_ff @(posedge clk_i) begin
        if (!rst_ni)
            pc_q <= 32'h0000_0000;
        else
            pc_q <= pc_q + 32'd4;
    end

    // 顺序取指仅由地址决定有效性，返回的指令不会改变 PC。
    assign pc_o          = pc_q;
    assign instr_addr_o  = pc_o;
    assign instr_valid_o = (pc_o[1:0] == 2'b00) && ((pc_o >> 2) < ITCM_WORDS);
    wire unused_instr_rdata = &{1'b0, instr_rdata_i};
endmodule
