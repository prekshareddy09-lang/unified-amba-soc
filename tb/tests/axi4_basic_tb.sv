
`timescale 1ns/1ps

module axi4_basic_tb;

    logic ACLK = 0;
    logic ARESETn;
    always #5 ACLK = ~ACLK;

    logic start, write;
    logic [31:0] addr;
    logic [127:0] wburst_data;
    logic [15:0] wburst_strb;
    logic [1:0] burst_len;

    wire [127:0] rburst_data;
    wire done, error;

    wire [31:0] AWADDR, WDATA, ARADDR, RDATA;
    wire [7:0] AWLEN, ARLEN;
    wire [2:0] AWSIZE, ARSIZE;
    wire [1:0] AWBURST, BRESP, ARBURST, RRESP;
    wire AWVALID, AWREADY, WLAST, WVALID, WREADY;
    wire BVALID, BREADY, ARVALID, ARREADY, RLAST, RVALID, RREADY;
    wire [3:0] WSTRB;

    integer passed = 0;
    integer timeout_count;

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

        .rready_enable(1'b1)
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

    task automatic axi_write(
        input [31:0] test_addr,
        input [1:0] test_len,
        input [127:0] test_data,
        input [15:0] test_strb
    );
        begin
            @(negedge ACLK);
            addr = test_addr;
            burst_len = test_len;
            wburst_data = test_data;
            wburst_strb = test_strb;
            write = 1'b1;
            start = 1'b1;

            @(negedge ACLK);
            start = 1'b0;

            timeout_count = 0;
            while (done !== 1'b1 && timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $display("WRITE TIMEOUT at %h", test_addr);
        end
    endtask

    task automatic axi_read(
        input [31:0] test_addr,
        input [1:0] test_len
    );
        begin
            @(negedge ACLK);
            addr = test_addr;
            burst_len = test_len;
            write = 1'b0;
            start = 1'b1;

            @(negedge ACLK);
            start = 1'b0;

            timeout_count = 0;
            while (done !== 1'b1 && timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $display("READ TIMEOUT at %h", test_addr);
        end
    endtask

    initial begin
        $dumpfile("sim/waves/axi4_wave.vcd");
        $dumpvars(0, axi4_basic_tb);

        start = 0;
        write = 0;
        addr = 0;
        wburst_data = 0;
        wburst_strb = 16'hFFFF;
        burst_len = 0;
        ARESETn = 0;

        repeat (4) @(negedge ACLK);
        ARESETn = 1;
        repeat (2) @(negedge ACLK);

        $display("");
        $display("======================================");
        $display("       AXI4 MASTER-SLAVE TEST");
        $display("======================================");

        // TEST 1: Single-beat write and read
        axi_write(32'h00000000, 2'd0,
                  128'h00000000_00000000_00000000_12345678,
                  16'hFFFF);
        axi_read(32'h00000000, 2'd0);

        if (rburst_data[31:0] === 32'h12345678 && error === 0) begin
            $display("TEST 1: PASS");
            passed = passed + 1;
        end else
            $display("TEST 1: FAIL");

        // TEST 2: Four-beat INCR burst
        axi_write(32'h00000010, 2'd3,
                  128'h44444444_33333333_22222222_11111111,
                  16'hFFFF);
        axi_read(32'h00000010, 2'd3);

        if (rburst_data ===
            128'h44444444_33333333_22222222_11111111 &&
            error === 0) begin
            $display("TEST 2: PASS");
            passed = passed + 1;
        end else
            $display("TEST 2: FAIL");

        // TEST 3: Partial byte write
        axi_write(32'h00000020, 2'd0,
                  128'h00000000_00000000_00000000_AABBCCDD,
                  16'hFFFF);
        axi_write(32'h00000020, 2'd0,
                  128'h00000000_00000000_00000000_11223344,
                  16'h0005);
        axi_read(32'h00000020, 2'd0);

        if (rburst_data[31:0] === 32'hAA22CC44 && error === 0) begin
            $display("TEST 3: PASS - PARTIAL BYTE WRITE");
            passed = passed + 1;
        end else begin
            $display("TEST 3: FAIL");
            $display("EXPECTED = AA22CC44");
            $display("ACTUAL   = %h", rburst_data[31:0]);
        end

        // TEST 4: Invalid address
        axi_write(32'h00000100, 2'd0,
                  128'h00000000_00000000_00000000_DEADBEEF,
                  16'hFFFF);

        if (error === 1'b1) begin
            $display("TEST 4: PASS - SLVERR DETECTED");
            passed = passed + 1;
        end else
            $display("TEST 4: FAIL - ERROR NOT DETECTED");

        $display("");
        $display("======================================");
        $display("AXI4 TESTS PASSED: %0d / 4", passed);

        if (passed == 4)
            $display("AXI4 OVERALL RESULT: PASS");
        else
            $display("AXI4 OVERALL RESULT: FAIL");

        $display("======================================");

        #20;
        $finish;
    end

endmodule

