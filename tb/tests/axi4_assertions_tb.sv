
`timescale 1ns/1ps

module axi4_assertions_tb;

    logic ACLK = 0;
    logic ARESETn = 0;

    // Master request
    logic start = 0;
    logic write = 0;
    logic [31:0] addr = 0;
    logic [127:0] wburst_data = 0;
    logic [15:0] wburst_strb = 16'hFFFF;
    logic [1:0] burst_len = 3;

    wire [127:0] rburst_data;
    wire done, error;

    // Write address channel
    wire [31:0] AWADDR;
    wire [7:0] AWLEN;
    wire [2:0] AWSIZE;
    wire [1:0] AWBURST;
    wire AWVALID, AWREADY;

    // Write data channel
    wire [31:0] WDATA;
    wire [3:0] WSTRB;
    wire WLAST, WVALID, WREADY;

    // Write response channel
    wire [1:0] BRESP;
    wire BVALID, BREADY;

    // Read address channel
    wire [31:0] ARADDR;
    wire [7:0] ARLEN;
    wire [2:0] ARSIZE;
    wire [1:0] ARBURST;
    wire ARVALID, ARREADY;

    // Read data channel
    wire [31:0] RDATA;
    wire [1:0] RRESP;
    wire RLAST, RVALID, RREADY;

    // Backpressure controls
    logic wready_enable = 1;
    logic rready_enable = 1;

    integer i;

    always #5 ACLK = ~ACLK;

    // Actual AXI4 master
    axi4_master master (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .start(start),
        .write(write),
        .addr(addr),
        .wburst_data(wburst_data),
        .wburst_strb(wburst_strb),
        .burst_len(burst_len),

        .rburst_data(rburst_data),
        .done(done),
        .error(error),

        .AWADDR(AWADDR),
        .AWLEN(AWLEN),
        .AWSIZE(AWSIZE),
        .AWBURST(AWBURST),
        .AWVALID(AWVALID),
        .AWREADY(AWREADY),

        .WDATA(WDATA),
        .WSTRB(WSTRB),
        .WLAST(WLAST),
        .WVALID(WVALID),
        .WREADY(WREADY),

        .BRESP(BRESP),
        .BVALID(BVALID),
        .BREADY(BREADY),

        .ARADDR(ARADDR),
        .ARLEN(ARLEN),
        .ARSIZE(ARSIZE),
        .ARBURST(ARBURST),
        .ARVALID(ARVALID),
        .ARREADY(ARREADY),

        .RDATA(RDATA),
        .RRESP(RRESP),
        .RLAST(RLAST),
        .RVALID(RVALID),
        .RREADY(RREADY),

        .rready_enable(rready_enable)
    );

    // Actual AXI4 slave
    axi4_slave slave (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .AWADDR(AWADDR),
        .AWLEN(AWLEN),
        .AWSIZE(AWSIZE),
        .AWBURST(AWBURST),
        .AWVALID(AWVALID),
        .AWREADY(AWREADY),

        .WDATA(WDATA),
        .WSTRB(WSTRB),
        .WLAST(WLAST),
        .WVALID(WVALID),
        .WREADY(WREADY),
        .wready_enable(wready_enable),

        .BRESP(BRESP),
        .BVALID(BVALID),
        .BREADY(BREADY),

        .ARADDR(ARADDR),
        .ARLEN(ARLEN),
        .ARSIZE(ARSIZE),
        .ARBURST(ARBURST),
        .ARVALID(ARVALID),
        .ARREADY(ARREADY),

        .RDATA(RDATA),
        .RRESP(RRESP),
        .RLAST(RLAST),
        .RVALID(RVALID),
        .RREADY(RREADY)
    );

    // Protocol monitor connected to actual DUT signals
    axi4_protocol_assertions monitor (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .AWVALID(AWVALID),
        .AWREADY(AWREADY),
        .AWLEN(AWLEN),

        .WVALID(WVALID),
        .WREADY(WREADY),
        .WDATA(WDATA),
        .WSTRB(WSTRB),
        .WLAST(WLAST),

        .BVALID(BVALID),
        .BREADY(BREADY),

        .ARVALID(ARVALID),
        .ARREADY(ARREADY),
        .ARLEN(ARLEN),

        .RVALID(RVALID),
        .RREADY(RREADY),
        .RDATA(RDATA),
        .RRESP(RRESP),
        .RLAST(RLAST)
    );

    initial begin
        $display("======================================");
        $display("AXI4 REAL DUT ASSERTION TEST");
        $display("======================================");

        // Reset
        repeat (3) @(negedge ACLK);
        ARESETn = 1;

        // ---------------------------------
        // TEST 1: WRITE BACKPRESSURE
        // ---------------------------------
        $display("");
        $display("TEST 1: WRITE BACKPRESSURE");

        wready_enable = 0;

        @(negedge ACLK);
        addr = 32'h00000040;
        write = 1;
        burst_len = 3;
        wburst_data = 128'h44444444_33333333_22222222_11111111;
        wburst_strb = 16'hFFFF;
        start = 1;

        @(negedge ACLK);
        start = 0;

        wait (WVALID === 1'b1);

        repeat (3) begin
            @(negedge ACLK);
            if (!WVALID || WREADY)
                $fatal(1, "Write backpressure setup failed");
        end

        $display("Write data stalled for 3 cycles.");

        wready_enable = 1;

        wait (done === 1'b1);
        #1;

        if (error)
            $fatal(1, "Write transaction returned an error");

        $display("WRITE TRANSACTION: PASS");

        // ---------------------------------
        // TEST 2: READ BACKPRESSURE
        // ---------------------------------
        $display("");
        $display("TEST 2: READ BACKPRESSURE");

        rready_enable = 0;

        @(negedge ACLK);
        write = 0;
        addr = 32'h00000040;
        start = 1;

        @(negedge ACLK);
        start = 0;

        wait (RVALID === 1'b1);

        repeat (3) begin
            @(negedge ACLK);
            if (!RVALID || RREADY)
                $fatal(1, "Read backpressure setup failed");
        end

        $display("Read data stalled for 3 cycles.");

        rready_enable = 1;

        wait (done === 1'b1);
        #1;

        if (error)
            $fatal(1, "Read transaction returned an error");

        if (rburst_data !==
            128'h44444444_33333333_22222222_11111111)
            $fatal(1, "Read data does not match written data");

        $display("READ TRANSACTION: PASS");
        $display("Read data matches written data.");

        // ---------------------------------
        // FINAL RESULT
        // ---------------------------------
        $display("");
        $display("======================================");
        $display("AXI4 REAL DUT ASSERTION TEST: PASS");
        $display("Write backpressure: PASS");
        $display("Read backpressure: PASS");
        $display("Burst length checks: PASS");
        $display("WLAST/RLAST checks: PASS");
        $display("Data stability checks: PASS");
        $display("======================================");

        $finish;
    end

    initial begin
        #5000;
        $fatal(1, "AXI4 ASSERTION TEST TIMEOUT");
    end

endmodule

