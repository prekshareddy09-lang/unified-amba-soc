
`timescale 1ns/1ps

module axi4_to_apb4_tb;

    logic ACLK = 0;
    logic ARESETn = 0;

    logic [31:0] AWADDR = 0;
    logic [7:0] AWLEN = 0;
    logic [2:0] AWSIZE = 3'b010;
    logic [1:0] AWBURST = 2'b01;
    logic AWVALID = 0;
    wire AWREADY;

    logic [31:0] WDATA = 0;
    logic [3:0] WSTRB = 4'hF;
    logic WLAST = 1;
    logic WVALID = 0;
    wire WREADY;

    wire [1:0] BRESP;
    wire BVALID;
    logic BREADY = 0;

    logic [31:0] ARADDR = 0;
    logic [7:0] ARLEN = 0;
    logic [2:0] ARSIZE = 3'b010;
    logic [1:0] ARBURST = 2'b01;
    logic ARVALID = 0;
    wire ARREADY;

    wire [31:0] RDATA;
    wire [1:0] RRESP;
    wire RLAST;
    wire RVALID;
    logic RREADY = 0;

    wire PSEL, PENABLE, PWRITE;
    wire [31:0] PADDR, PWDATA;
    wire [3:0] PSTRB;

    wire [31:0] PRDATA;
    wire PREADY, PSLVERR;

    integer timeout_count;

    always #5 ACLK = ~ACLK;

    axi4_to_apb4_bridge dut (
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

        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PSTRB(PSTRB),

        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR)
    );

    // Existing APB4 slave
    apb4_slave apb_slave (
        .PCLK(ACLK),
        .PRESETn(ARESETn),

        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PSTRB(PSTRB),

        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR)
    );

    initial begin
        $display("====================================");
        $display("AXI4 TO APB4 BRIDGE TEST");
        $display("====================================");

        repeat (3) @(negedge ACLK);
        ARESETn = 1;

        // TEST 1: AXI WRITE -> APB WRITE
        $display("TEST 1: AXI WRITE TO APB");

        @(negedge ACLK);
        AWADDR = 32'h00000000;
        AWVALID = 1;

        @(negedge ACLK);
        AWVALID = 0;

        wait (WREADY);

        @(negedge ACLK);
        WDATA = 32'h12345678;
        WSTRB = 4'hF;
        WLAST = 1;
        WVALID = 1;

        @(negedge ACLK);
        WVALID = 0;

        wait (BVALID);

        if (BRESP != 2'b00)
            $fatal(1, "AXI write response error");

        BREADY = 1;

        repeat (3) begin
       @(posedge ACLK);
       #1;
       $display("WRITE RESPONSE DEBUG: state=%0d BVALID=%b BREADY=%b",
             dut.state, BVALID, BREADY);
       end

       @(negedge ACLK);
       BREADY = 0;

        $display("TEST 1: PASS");

        // TEST 2: AXI READ -> APB READ
        $display("TEST 2: AXI READ FROM APB");

        @(negedge ACLK);
        ARADDR = 32'h00000000;
        ARVALID = 1;

        @(negedge ACLK);
        ARVALID = 0;

        timeout_count = 0;

while (!RVALID && timeout_count < 20) begin
    @(negedge ACLK);
    timeout_count = timeout_count + 1;

    $display("READ DEBUG: state=%0d ARVALID=%b ARREADY=%b PSEL=%b PENABLE=%b PREADY=%b PRDATA=%h RVALID=%b",
        dut.state, ARVALID, ARREADY, PSEL, PENABLE,
        PREADY, PRDATA, RVALID);
end

if (!RVALID)
    $fatal(1, "READ RESPONSE NOT RECEIVED");

        if (RRESP != 2'b00)
            $fatal(1, "AXI read response error");

        if (RDATA !== 32'h12345678)
            $fatal(1, "Read data mismatch: %h", RDATA);

        if (RLAST !== 1'b1)
            $fatal(1, "RLAST was not asserted");

        $display("Read data: %h", RDATA);

        RREADY = 1;
        @(negedge ACLK);
        RREADY = 0;

        $display("TEST 2: PASS");

        $display("------------------------------------");
        $display("AXI4 TO APB4 BRIDGE: PASS");
        $display("------------------------------------");

        $finish;
    end

    initial begin
        #3000;
        $fatal(1, "BRIDGE TEST TIMEOUT");
    end

endmodule

