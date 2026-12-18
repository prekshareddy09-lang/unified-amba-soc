
`timescale 1ns/1ps

module axi4_read_backpressure_tb;

    logic ACLK = 0;
    logic ARESETn = 0;
    always #5 ACLK = ~ACLK;

    logic start, write;
    logic [31:0] addr;
    logic [127:0] wburst_data;
    logic [15:0] wburst_strb;
    logic [1:0] burst_len;

    logic rready_enable_driver;

    wire [127:0] rburst_data;
    wire done, error;

    wire [31:0] AWADDR, WDATA, ARADDR, RDATA;
    wire [7:0] AWLEN, ARLEN;
    wire [2:0] AWSIZE, ARSIZE;
    wire [1:0] AWBURST, BRESP, ARBURST, RRESP;
    wire AWVALID, AWREADY, WLAST, WVALID, WREADY;
    wire BVALID, BREADY, ARVALID, ARREADY, RLAST, RVALID, RREADY;
    wire [3:0] WSTRB;

    integer timeout_count;
    integer stall_cycles = 0;
    integer passed = 0;

    axi4_master master (
        .ACLK(ACLK), .ARESETn(ARESETn),
        .start(start), .write(write), .addr(addr),
        .wburst_data(wburst_data), .wburst_strb(wburst_strb),
        .burst_len(burst_len),
        .rburst_data(rburst_data), .done(done), .error(error),

        .AWADDR(AWADDR), .AWLEN(AWLEN), .AWSIZE(AWSIZE),
        .AWBURST(AWBURST), .AWVALID(AWVALID), .AWREADY(AWREADY),

        .WDATA(WDATA), .WSTRB(WSTRB), .WLAST(WLAST),
        .WVALID(WVALID), .WREADY(WREADY),

        .BRESP(BRESP), .BVALID(BVALID), .BREADY(BREADY),

        .ARADDR(ARADDR), .ARLEN(ARLEN), .ARSIZE(ARSIZE),
        .ARBURST(ARBURST), .ARVALID(ARVALID), .ARREADY(ARREADY),

        .RDATA(RDATA), .RRESP(RRESP), .RLAST(RLAST),
        .RVALID(RVALID), .RREADY(RREADY),

        .rready_enable(rready_enable_driver)
    );

    axi4_slave slave (
        .ACLK(ACLK), .ARESETn(ARESETn),

        .AWADDR(AWADDR), .AWLEN(AWLEN), .AWSIZE(AWSIZE),
        .AWBURST(AWBURST), .AWVALID(AWVALID), .AWREADY(AWREADY),

        .WDATA(WDATA), .WSTRB(WSTRB), .WLAST(WLAST),
        .WVALID(WVALID), .WREADY(WREADY),
        .wready_enable(1'b1),

        .BRESP(BRESP), .BVALID(BVALID), .BREADY(BREADY),

        .ARADDR(ARADDR), .ARLEN(ARLEN), .ARSIZE(ARSIZE),
        .ARBURST(ARBURST), .ARVALID(ARVALID), .ARREADY(ARREADY),

        .RDATA(RDATA), .RRESP(RRESP), .RLAST(RLAST),
        .RVALID(RVALID), .RREADY(RREADY)
    );

    task automatic wait_for_done;
        begin
            timeout_count = 0;
            while (done !== 1'b1 && timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("sim/waves/axi4_read_backpressure_wave.vcd");
        $dumpvars(0, axi4_read_backpressure_tb);

        start = 0;
        write = 1;
        addr = 0;
        wburst_data = 0;
        wburst_strb = 16'hFFFF;
        burst_len = 2'd3;
        rready_enable_driver = 1'b1;

        repeat (4) @(negedge ACLK);
        ARESETn = 1;
        repeat (2) @(negedge ACLK);

        $display("");
        $display("========================================");
        $display("    AXI4 READ BACKPRESSURE VERIFICATION");
        $display("========================================");

        // First write four known words into slave memory.
        $display("");
        $display("STEP 1: Initialize memory with four words");

        addr = 32'h00000040;
        wburst_data = 128'h44444444_33333333_22222222_11111111;
        wburst_strb = 16'hFFFF;
        burst_len = 2'd3;
        write = 1;

        @(negedge ACLK);
        start = 1;
        @(negedge ACLK);
        start = 0;

        wait_for_done();

        if (timeout_count >= 100 || error !== 1'b0) begin
            $display("FAIL: Memory initialization write failed.");
            $finish;
        end

        $display("Memory initialization: PASS");

        // Start a four-beat read with RREADY disabled.
        $display("");
        $display("STEP 2: Start read with RREADY LOW");

        @(negedge ACLK);
        addr = 32'h00000040;
        burst_len = 2'd3;
        write = 0;
        rready_enable_driver = 0;
        start = 1;

        @(negedge ACLK);
        start = 0;

        // Wait for first read data beat.
        timeout_count = 0;
        while (RVALID !== 1'b1 && timeout_count < 50) begin
            @(negedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (timeout_count >= 50) begin
            $display("FAIL: Read data did not become valid.");
            $finish;
        end

        // Check that the first beat is held stable for three cycles.
        $display("");
        $display("STEP 3: Verify read-channel backpressure");

        repeat (3) begin
            @(posedge ACLK);
            #1;

            if (RVALID !== 1'b1 ||
                RREADY !== 1'b0 ||
                RDATA !== 32'h11111111 ||
                RRESP !== 2'b00 ||
                RLAST !== 1'b0) begin

                $display("FAIL: Read backpressure stability check");
                $display("RVALID=%b RREADY=%b RDATA=%h RRESP=%b RLAST=%b",
                         RVALID, RREADY, RDATA, RRESP, RLAST);
                $finish;
            end

            stall_cycles = stall_cycles + 1;

            $display("STALL %0d: RVALID=%b RREADY=%b RDATA=%h RLAST=%b",
                     stall_cycles, RVALID, RREADY, RDATA, RLAST);
        end

        // Release read backpressure.
        @(negedge ACLK);
        rready_enable_driver = 1'b1;

        $display("");
        $display("Backpressure released. RREADY is HIGH.");

        // Wait for all four beats to complete.
        wait_for_done();

        if (timeout_count >= 100) begin
            $display("FAIL: Read transaction timeout.");
            $finish;
        end

        if (error !== 1'b0) begin
            $display("FAIL: Read response error.");
            $finish;
        end

        if (rburst_data !==
            128'h44444444_33333333_22222222_11111111) begin
            $display("FAIL: Read data mismatch.");
            $display("EXPECTED: 44444444_33333333_22222222_11111111");
            $display("ACTUAL:   %032h", rburst_data);
            $finish;
        end

        if (stall_cycles == 3) begin
            passed = 1;
            $display("");
            $display("TEST: PASS");
            $display("RVALID remained HIGH during backpressure.");
            $display("RREADY remained LOW for three cycles.");
            $display("RDATA remained stable at 11111111.");
            $display("Four-beat read completed after release.");
            $display("All four read data words matched.");
        end

        $display("");
        $display("========================================");
        $display("READ BACKPRESSURE TESTS PASSED: %0d / 1", passed);
        $display("========================================");

        #20;
        $finish;
    end

endmodule

