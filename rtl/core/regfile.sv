module regfile (
    input  logic        clk_i,
    input  logic        rst_ni,
    input  logic [4:0]  rs1_addr_i,
    input  logic [4:0]  rs2_addr_i,
    output logic [31:0] rs1_data_o,
    output logic [31:0] rs2_data_o,
    input  logic        we_i,
    input  logic [4:0]  rd_addr_i,
    input  logic [31:0] rd_data_i
);
    // x0 直接读零，只有 x1 至 x31 需要存储。
    logic [31:0] regs [1:31];

    always_ff @(posedge clk_i) begin
        if (!rst_ni) begin
            for (int i = 1; i <= 31; i++) regs[i] <= 32'd0;
        end else if (we_i && rd_addr_i != 5'd0) begin
            regs[rd_addr_i] <= rd_data_i;
        end
    end

    assign rs1_data_o = (rs1_addr_i == 5'd0) ? 32'd0 : regs[rs1_addr_i];
    assign rs2_data_o = (rs2_addr_i == 5'd0) ? 32'd0 : regs[rs2_addr_i];
endmodule
