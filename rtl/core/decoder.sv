module decoder (
    input  logic [31:0] instr_i,
    output logic [4:0]  rs1_addr_o,
    output logic [4:0]  rs2_addr_o,
    output logic [4:0]  rd_addr_o,
    output logic [31:0] imm_o,
    output logic        use_imm_o,
    output logic        alu_sub_o,
    output logic        reg_we_o
);
    logic [6:0] opcode, funct7;
    logic [2:0] funct3;
    logic is_add, is_sub, is_addi;

    assign opcode = instr_i[6:0];
    assign funct3 = instr_i[14:12];
    assign funct7 = instr_i[31:25];

    assign is_add  = (opcode == 7'b0110011) && (funct3 == 3'b000) && (funct7 == 7'b0000000);
    assign is_sub  = (opcode == 7'b0110011) && (funct3 == 3'b000) && (funct7 == 7'b0100000);
    // ADDI 的高 12 位全部属于立即数，包括第 30 位。
    assign is_addi = (opcode == 7'b0010011) && (funct3 == 3'b000);

    assign use_imm_o = is_addi;
    assign alu_sub_o = is_sub;
    assign reg_we_o  = is_add || is_sub || is_addi;

    assign rs1_addr_o = reg_we_o ? instr_i[19:15] : 5'd0;
    assign rs2_addr_o = (is_add || is_sub) ? instr_i[24:20] : 5'd0;
    assign rd_addr_o  = reg_we_o ? instr_i[11:7] : 5'd0;
    assign imm_o      = is_addi ? {{20{instr_i[31]}}, instr_i[31:20]} : 32'd0;
endmodule
