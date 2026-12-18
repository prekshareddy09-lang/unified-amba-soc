
`timescale 1ns/1ps

module ahb_lite_to_apb4_tb;

    logic HCLK = 0;
    logic HRESETn = 0;

    logic [31:0] HADDR = 0;
    logic [1:0] HTRANS = 0;
    logic HWRITE = 0;
    logic [2:0] HSIZE = 3'b010;
    logic [2:0] HBURST = 3'b000;
    logic HSEL = 0;
    logic HREADY = 1;
    logic [31:0] HWDATA = 0;

    wire [31:0] HRDATA;
    wire HREADYOUT;
    wire HRESP;

    wire PSEL, PENABLE, PWRITE;
    wire [31:0] PADDR, PWDATA;
    wire [3:0] PSTRB;

    wire [31:0] PRDATA;
    wire PREADY, PSLVERR;

    integer timeout_count;
    integer wait_cycles;

    always #5 HCLK = ~HCLK;

    ahb_lite_to_apb4_bridge dut (
        .HCLK(HCLK),
        .HRESETn(HRESETn),

        .HADDR(HADDR),
        .HTRANS(HTRANS),
        .HWRITE(HWRITE),
        .HSIZE(HSIZE),
        .HBURST(HBURST),
        .HSEL(HSEL),
        .HREADY(HREADY),
        .HWDATA(HWDATA),

        .HRDATA(HRDATA),
        .HREADYOUT(HREADYOUT),
        .HRESP(HRESP),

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

    apb4_slave apb_slave (
        .PCLK(HCLK),
        .PRESETn(HRESETn),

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

    // --------------------------------------------
    // AHB WRITE TASK
    // --------------------------------------------

    task automatic ahb_write(
        input [31:0] address,
        input [31:0] data,
        input [2:0] size
    );

        begin

            @(negedge HCLK);

            HADDR = address;
            HWRITE = 1'b1;
            HSIZE = size;
            HBURST = 3'b000;
            HTRANS = 2'b10;
            HSEL = 1'b1;

            @(negedge HCLK);

            HSEL = 1'b0;
            HTRANS = 2'b00;

            // AHB write data phase
            HWDATA = data;

            timeout_count = 0;

            while (!HREADYOUT && timeout_count < 30) begin
                @(negedge HCLK);
                timeout_count = timeout_count + 1;
            end

            if (!HREADYOUT)
                $fatal(1, "AHB WRITE TIMEOUT");

            if (HRESP)
                $fatal(1, "AHB WRITE ERROR");

        end

    endtask

    // --------------------------------------------
    // AHB READ TASK
    // --------------------------------------------

    task automatic ahb_read(
        input [31:0] address,
        input [31:0] expected
    );

        begin

            @(negedge HCLK);

            HADDR = address;
            HWRITE = 1'b0;
            HSIZE = 3'b010;
            HBURST = 3'b000;
            HTRANS = 2'b10;
            HSEL = 1'b1;

            @(negedge HCLK);

            HSEL = 1'b0;
            HTRANS = 2'b00;

            timeout_count = 0;

            while (!HREADYOUT && timeout_count < 30) begin
                @(negedge HCLK);
                timeout_count = timeout_count + 1;
            end

            if (!HREADYOUT)
                $fatal(1, "AHB READ TIMEOUT");

            if (HRESP)
                $fatal(1, "AHB READ ERROR");

            if (HRDATA !== expected)
                $fatal(1, "READ MISMATCH expected=%h actual=%h",
                       expected, HRDATA);

            $display("READ DATA: %h", HRDATA);

        end

    endtask

    // --------------------------------------------
    // TEST INVALID ADDRESS
    // --------------------------------------------

    task automatic invalid_address_test;

        begin

            @(negedge HCLK);

            HADDR = 32'h00000010;
            HWRITE = 1'b0;
            HSIZE = 3'b010;
            HBURST = 3'b000;
            HTRANS = 2'b10;
            HSEL = 1'b1;

            @(negedge HCLK);

            HSEL = 1'b0;
            HTRANS = 2'b00;

            // Wait for the two-cycle AHB error response
            timeout_count = 0;

            while (!HRESP && timeout_count < 30) begin
                @(negedge HCLK);
                timeout_count = timeout_count + 1;
            end

            if (!HRESP)
                $fatal(1, "ERROR RESPONSE NOT ASSERTED");

            if (HREADYOUT !== 1'b0)
                $fatal(1, "ERROR FIRST CYCLE INVALID");

            @(negedge HCLK);

            if (HRESP !== 1'b1 || HREADYOUT !== 1'b1)
                $fatal(1, "ERROR SECOND CYCLE INVALID");

        end

    endtask

    // --------------------------------------------
    // MAIN TEST SEQUENCE
    // --------------------------------------------

    initial begin

        $display("====================================");
        $display("AHB-LITE TO APB4 ENHANCED TEST");
        $display("====================================");

        repeat (3) @(negedge HCLK);
        HRESETn = 1;

        // TEST 1: WORD WRITE
        $display("TEST 1: WORD WRITE");

        ahb_write(32'h00000000, 32'hAABBCCDD, 3'b010);

        $display("TEST 1: PASS");

        // TEST 2: WORD READ
        $display("TEST 2: WORD READ");

        ahb_read(32'h00000000, 32'hAABBCCDD);

        $display("TEST 2: PASS");

        // TEST 3: BYTE WRITE AT BYTE LANE 1
        $display("TEST 3: BYTE WRITE");

        ahb_write(32'h00000001, 32'h0000AA00, 3'b000);

        if (apb_slave.registers[0] !== 32'hAABBAADD)
            $fatal(1, "BYTE WRITE FAILED: %h",
                   apb_slave.registers[0]);

        $display("TEST 3: PASS - BYTE STROBE");

        // TEST 4: HALFWORD WRITE AT UPPER HALF
        $display("TEST 4: HALFWORD WRITE");

        ahb_write(32'h00000002, 32'h12340000, 3'b001);

        if (apb_slave.registers[0] !== 32'h1234AADD)
            $fatal(1, "HALFWORD WRITE FAILED: %h",
                   apb_slave.registers[0]);

        $display("TEST 4: PASS - HALFWORD STROBE");

        // TEST 5: APB INVALID ADDRESS
        $display("TEST 5: INVALID ADDRESS ERROR");

        invalid_address_test();

        $display("TEST 5: PASS - TWO-CYCLE ERROR RESPONSE");

        // TEST 6: UNSUPPORTED BURST
        $display("TEST 6: UNSUPPORTED BURST ERROR");

        @(negedge HCLK);

        HADDR = 32'h00000000;
        HWRITE = 0;
        HSIZE = 3'b010;
        HBURST = 3'b001;
        HTRANS = 2'b10;
        HSEL = 1;

        @(negedge HCLK);

        HSEL = 0;
        HTRANS = 0;
        HBURST = 0;

        timeout_count = 0;

        while (!HRESP && timeout_count < 10) begin
            @(negedge HCLK);
            timeout_count = timeout_count + 1;
        end

        if (!HRESP || HREADYOUT)
            $fatal(1, "BURST ERROR FIRST PHASE FAILED");

        @(negedge HCLK);

        if (!HRESP || !HREADYOUT)
            $fatal(1, "BURST ERROR SECOND PHASE FAILED");

        $display("TEST 6: PASS");

        $display("------------------------------------");
        $display("AHB-LITE TO APB4 ENHANCED TEST: PASS");
        $display("------------------------------------");

        $finish;

    end

    // --------------------------------------------
    // GLOBAL TIMEOUT
    // --------------------------------------------

    initial begin
        #10000;
        $fatal(1, "TESTBENCH GLOBAL TIMEOUT");
    end

endmodule

