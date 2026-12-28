module tb_base_smoke;
    timeunit 1ns;
    timeprecision 1ps;

    logic clk;
    tb_base #(.TEST_NAME("DV-001"), .CLK_PERIOD(8ns), .TIMEOUT(25ns)) base (
        .clk_o(clk)
    );

    initial begin
        #1ps;
        if (clk !== 1'b0) base.fail("clock must start low");
        @(posedge clk);
        if ($realtime != 4ns) base.fail($sformatf("first rising edge at %0t, expected 4 ns", $realtime));
        @(negedge clk);
        if ($realtime != 8ns) base.fail($sformatf("first falling edge at %0t, expected 8 ns", $realtime));
    end

    initial begin
        base.wait_cycles(0);
        if ($realtime != 0) base.fail("wait_cycles(0) advanced time");
        base.wait_cycles(3);
        if ($realtime != 20ns) base.fail($sformatf("third rising edge at %0t, expected 20 ns", $realtime));
        $display("Checked 8 ns clock: first rise 4 ns, first fall 8 ns, wait_cycles(3) 20 ns");
        if (!$test$plusargs("expect_timeout")) base.pass();
    end

    // A broken watchdog must fail with a different reason, even if the clock stops.
    initial begin
        #30ns;
        $fatal(1, "FAIL DV-001 watchdog did not fire");
    end
endmodule
