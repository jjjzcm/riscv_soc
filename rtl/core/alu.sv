module alu (
    input  logic [31:0] a_i,
    input  logic [31:0] b_i,
    input  logic        alu_sub_i,
    output logic [31:0] result_o
);
    assign result_o = alu_sub_i ? (a_i - b_i) : (a_i + b_i);
endmodule
