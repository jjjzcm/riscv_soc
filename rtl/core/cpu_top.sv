module cpu_top #(
    parameter int unsigned ITCM_WORDS = 1024
) (
    input  logic        clk_i,
    input  logic        rst_ni,
    output logic [31:0] pc_o,
    output logic [31:0] instr_o,
    output logic        instr_valid_o,
    output logic        wb_we_o,
    output logic [4:0]  wb_rd_o,
    output logic [31:0] wb_data_o
);
    logic [31:0] instr_addr;
    logic pc_valid, itcm_valid;
    logic [4:0] rs1_addr, rs2_addr;
    logic [31:0] rs1_data, rs2_data, imm, alu_b;
    logic use_imm, alu_sub, reg_we;

    pc #(
        .ITCM_WORDS(ITCM_WORDS)
    ) u_pc (
        .clk_i        (clk_i     ),
        .rst_ni       (rst_ni    ),
        .pc_o         (pc_o      ),
        .instr_addr_o (instr_addr),
        .instr_rdata_i(instr_o   ),
        .instr_valid_o(pc_valid  )
    );

    itcm #(
        .ITCM_WORDS(ITCM_WORDS)
    ) u_itcm (
        .addr_i (instr_addr),
        .rdata_o(instr_o   ),
        .valid_o(itcm_valid)
    );

    assign instr_valid_o = pc_valid && itcm_valid;

    decoder u_decoder (
        .instr_i   (instr_o ),
        .rs1_addr_o(rs1_addr),
        .rs2_addr_o(rs2_addr),
        .rd_addr_o (wb_rd_o ),
        .imm_o     (imm     ),
        .use_imm_o (use_imm ),
        .alu_sub_o (alu_sub ),
        .reg_we_o  (reg_we  )
    );

    // 当前指令在 PC 更新的同一上升沿写回。
    assign wb_we_o = rst_ni && instr_valid_o && reg_we && (wb_rd_o != 5'd0);

    regfile u_regfile (
        .clk_i     (clk_i    ),
        .rst_ni    (rst_ni   ),
        .rs1_addr_i(rs1_addr ),
        .rs2_addr_i(rs2_addr ),
        .rs1_data_o(rs1_data ),
        .rs2_data_o(rs2_data ),
        .we_i      (wb_we_o  ),
        .rd_addr_i (wb_rd_o  ),
        .rd_data_i (wb_data_o)
    );

    assign alu_b = use_imm ? imm : rs2_data;

    alu u_alu (
        .a_i      (rs1_data ),
        .b_i      (alu_b    ),
        .alu_sub_i(alu_sub  ),
        .result_o (wb_data_o)
    );
endmodule
