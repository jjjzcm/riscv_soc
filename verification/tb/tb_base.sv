module tb_base #(
    parameter time CLK_PERIOD = 10ns,
    parameter time TIMEOUT = 20us,
    parameter string TEST_NAME = "test"
) (
    output logic clk_o
);
    timeunit 1ns;
    timeprecision 1ps;

    task automatic fail(input string reason);
        $fatal(1, "FAIL %s: %s", TEST_NAME, reason);
    endtask

    task automatic pass();
        $display("PASS %s", TEST_NAME);
        $finish;
    endtask

    // Return on the edge itself. Each caller chooses when to sample after NBA.
    task automatic wait_cycles(input int unsigned n);
        repeat (n) @(posedge clk_o);
    endtask

    initial begin
        clk_o = 1'b0;
        if (CLK_PERIOD == 0) fail("CLK_PERIOD must be positive");
        forever #(CLK_PERIOD / 2.0) clk_o = ~clk_o;
    end

    initial begin
        #TIMEOUT;
        fail($sformatf("timeout after %0d ns", TIMEOUT));
    end
endmodule
