
`timescale 1ns/1ps

module unified_amba_peripheral_subsystem_tb;

    logic ACLK = 0;
    logic ARESETn = 0;

    always #5 ACLK = ~ACLK;

    // AXI4 signals
    logic [31:0] AXI_AWADDR = 0;
    logic [7:0] AXI_AWLEN = 0;
    logic [2:0] AXI_AWSIZE = 2;
    logic [1:0] AXI_AWBURST = 1;
    logic AXI_AWVALID = 0;
    logic AXI_AWREADY;

    logic [31:0] AXI_WDATA = 0;
    logic [3:0] AXI_WSTRB = 4'hF;
    logic AXI_WLAST = 1;
    logic AXI_WVALID = 0;
    logic AXI_WREADY;

    logic [1:0] AXI_BRESP;
    logic AXI_BVALID;
    logic AXI_BREADY = 0;

    logic [31:0] AXI_ARADDR = 0;
    logic [7:0] AXI_ARLEN = 0;
    logic [2:0] AXI_ARSIZE = 2;
    logic [1:0] AXI_ARBURST = 1;
    logic AXI_ARVALID = 0;
    logic AXI_ARREADY;

    logic [31:0] AXI_RDATA;
    logic [1:0] AXI_RRESP;
    logic AXI_RLAST;
    logic AXI_RVALID;
    logic AXI_RREADY = 0;

    // AHB-Lite signals
    logic [31:0] AHB_HADDR = 0;
    logic [1:0] AHB_HTRANS = 0;
    logic AHB_HWRITE = 0;
    logic [2:0] AHB_HSIZE = 2;
    logic [2:0] AHB_HBURST = 0;
    logic AHB_HSEL = 0;
    logic AHB_HREADY = 1;
    logic [31:0] AHB_HWDATA = 0;

    logic [31:0] AHB_HRDATA;
    logic AHB_HREADYOUT;
    logic AHB_HRESP;

    integer errors = 0;
    integer timeout_count;

    unified_amba_peripheral_subsystem dut (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .AXI_AWADDR(AXI_AWADDR),
        .AXI_AWLEN(AXI_AWLEN),
        .AXI_AWSIZE(AXI_AWSIZE),
        .AXI_AWBURST(AXI_AWBURST),
        .AXI_AWVALID(AXI_AWVALID),
        .AXI_AWREADY(AXI_AWREADY),

        .AXI_WDATA(AXI_WDATA),
        .AXI_WSTRB(AXI_WSTRB),
        .AXI_WLAST(AXI_WLAST),
        .AXI_WVALID(AXI_WVALID),
        .AXI_WREADY(AXI_WREADY),

        .AXI_BRESP(AXI_BRESP),
        .AXI_BVALID(AXI_BVALID),
        .AXI_BREADY(AXI_BREADY),

        .AXI_ARADDR(AXI_ARADDR),
        .AXI_ARLEN(AXI_ARLEN),
        .AXI_ARSIZE(AXI_ARSIZE),
        .AXI_ARBURST(AXI_ARBURST),
        .AXI_ARVALID(AXI_ARVALID),
        .AXI_ARREADY(AXI_ARREADY),

        .AXI_RDATA(AXI_RDATA),
        .AXI_RRESP(AXI_RRESP),
        .AXI_RLAST(AXI_RLAST),
        .AXI_RVALID(AXI_RVALID),
        .AXI_RREADY(AXI_RREADY),

        .AHB_HADDR(AHB_HADDR),
        .AHB_HTRANS(AHB_HTRANS),
        .AHB_HWRITE(AHB_HWRITE),
        .AHB_HSIZE(AHB_HSIZE),
        .AHB_HBURST(AHB_HBURST),
        .AHB_HSEL(AHB_HSEL),
        .AHB_HREADY(AHB_HREADY),
        .AHB_HWDATA(AHB_HWDATA),

        .AHB_HRDATA(AHB_HRDATA),
        .AHB_HREADYOUT(AHB_HREADYOUT),
        .AHB_HRESP(AHB_HRESP)
    );

    // ==========================================
    // AXI WRITE TASK
    // ==========================================

    task automatic axi_write(
        input logic [31:0] address,
        input logic [31:0] data
    );
    begin
        @(negedge ACLK);
        AXI_AWADDR = address;
        AXI_AWLEN = 0;
        AXI_AWSIZE = 2;
        AXI_AWBURST = 1;
        AXI_AWVALID = 1;

        timeout_count = 0;
        while (!AXI_AWREADY && timeout_count < 30) begin
            @(negedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (!AXI_AWREADY) begin
            $display("ERROR: AXI AW timeout");
            errors = errors + 1;
        end
        else begin
            @(posedge ACLK);
        end

        @(negedge ACLK);
        AXI_AWVALID = 0;
        AXI_WDATA = data;
        AXI_WSTRB = 4'hF;
        AXI_WLAST = 1;
        AXI_WVALID = 1;

        timeout_count = 0;
        while (!AXI_WREADY && timeout_count < 30) begin
            @(negedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (!AXI_WREADY) begin
            $display("ERROR: AXI W timeout");
            errors = errors + 1;
        end
        else begin
            @(posedge ACLK);
        end

        @(negedge ACLK);
        AXI_WVALID = 0;
        AXI_BREADY = 1;

        timeout_count = 0;
        while (!AXI_BVALID && timeout_count < 50) begin
            @(negedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (!AXI_BVALID) begin
            $display("ERROR: AXI B response timeout");
            errors = errors + 1;
        end
        else if (AXI_BRESP != 2'b00) begin
            $display("ERROR: AXI write response = %b", AXI_BRESP);
            errors = errors + 1;
        end
        else begin
            $display("AXI WRITE RESPONSE: PASS");
            @(posedge ACLK);
        end

        @(negedge ACLK);
        AXI_BREADY = 0;
    end
    endtask

    // ==========================================
    // AXI READ TASK
    // ==========================================

    task automatic axi_read(
        input logic [31:0] address,
        output logic [31:0] data
    );
    begin
        @(negedge ACLK);
        AXI_ARADDR = address;
        AXI_ARLEN = 0;
        AXI_ARSIZE = 2;
        AXI_ARBURST = 1;
        AXI_ARVALID = 1;

        timeout_count = 0;
        while (!AXI_ARREADY && timeout_count < 30) begin
            @(negedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (!AXI_ARREADY) begin
            $display("ERROR: AXI AR timeout");
            errors = errors + 1;
            data = 0;
        end
        else begin
            @(posedge ACLK);
            @(negedge ACLK);
            AXI_ARVALID = 0;
            AXI_RREADY = 1;

            timeout_count = 0;
            while (!AXI_RVALID && timeout_count < 50) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (!AXI_RVALID) begin
                $display("ERROR: AXI R response timeout");
                errors = errors + 1;
                data = 0;
            end
            else begin
                data = AXI_RDATA;

                if (AXI_RRESP != 2'b00 || !AXI_RLAST) begin
                    $display("ERROR: AXI read response invalid");
                    errors = errors + 1;
                end

                @(posedge ACLK);
            end
        end

        @(negedge ACLK);
        AXI_RREADY = 0;
    end
    endtask

    // ==========================================
    // AHB WRITE TASK
    // ==========================================

    task automatic ahb_write(
        input logic [31:0] address,
        input logic [31:0] data
    );
    begin
        @(negedge ACLK);
        AHB_HADDR = address;
        AHB_HTRANS = 2'b10;
        AHB_HWRITE = 1;
        AHB_HSIZE = 2;
        AHB_HBURST = 0;
        AHB_HSEL = 1;

        @(posedge ACLK);

        @(negedge ACLK);
        AHB_HSEL = 0;
        AHB_HTRANS = 0;
        AHB_HWDATA = data;

        timeout_count = 0;
        while (!AHB_HREADYOUT && timeout_count < 60) begin
            @(negedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (!AHB_HREADYOUT) begin
            $display("ERROR: AHB write timeout");
            errors = errors + 1;
        end
        else if (AHB_HRESP) begin
            $display("ERROR: AHB write response error");
            errors = errors + 1;
        end
        else begin
            $display("AHB WRITE RESPONSE: PASS");
        end

        @(negedge ACLK);
        AHB_HWDATA = 0;
    end
    endtask

    // ==========================================
    // AHB READ TASK
    // ==========================================

    task automatic ahb_read(
        input logic [31:0] address,
        output logic [31:0] data
    );
    begin
        @(negedge ACLK);
        AHB_HADDR = address;
        AHB_HTRANS = 2'b10;
        AHB_HWRITE = 0;
        AHB_HSIZE = 2;
        AHB_HBURST = 0;
        AHB_HSEL = 1;

        @(posedge ACLK);

        @(negedge ACLK);
        AHB_HSEL = 0;
        AHB_HTRANS = 0;

        timeout_count = 0;
        while (!AHB_HREADYOUT && timeout_count < 60) begin
            @(negedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (!AHB_HREADYOUT) begin
            $display("ERROR: AHB read timeout");
            errors = errors + 1;
            data = 0;
        end
        else begin
            data = AHB_HRDATA;

            if (AHB_HRESP) begin
                $display("ERROR: AHB read response error");
                errors = errors + 1;
            end
        end
    end
    endtask

    // ==========================================
    // MAIN TEST SEQUENCE
    // ==========================================

    logic [31:0] read_value;

    initial begin

        $display("");
        $display("========================================");
        $display("UNIFIED AMBA PERIPHERAL SUBSYSTEM TEST");
        $display("========================================");

        repeat (5) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1;

        // --------------------------------------
        // TEST 1: AXI WRITE
        // --------------------------------------

        $display("");
        $display("TEST 1: AXI4 TO APB4 WRITE");

        axi_write(32'h00000000, 32'hA5A55A5A);

        // --------------------------------------
        // TEST 2: AXI READ
        // --------------------------------------

        $display("TEST 2: AXI4 TO APB4 READ");

        axi_read(32'h00000000, read_value);

        if (read_value == 32'hA5A55A5A) begin
            $display("TEST 2: PASS - DATA = %h", read_value);
        end
        else begin
            $display("TEST 2: FAIL - DATA = %h", read_value);
            errors = errors + 1;
        end

        // --------------------------------------
        // TEST 3: AHB WRITE
        // --------------------------------------

        $display("");
        $display("TEST 3: AHB-LITE TO APB4 WRITE");

        ahb_write(32'h00000004, 32'h1234ABCD);

        // --------------------------------------
        // TEST 4: AHB READ
        // --------------------------------------

        $display("TEST 4: AHB-LITE TO APB4 READ");

        ahb_read(32'h00000004, read_value);

        if (read_value == 32'h1234ABCD) begin
            $display("TEST 4: PASS - DATA = %h", read_value);
        end
        else begin
            $display("TEST 4: FAIL - DATA = %h", read_value);
            errors = errors + 1;
        end

        // --------------------------------------
        // FINAL RESULT
        // --------------------------------------

        $display("");
        $display("========================================");

        if (errors == 0) begin
            $display("PERIPHERAL SUBSYSTEM TEST: PASS");
            $display("AXI4-TO-APB4: PASS");
            $display("AHB-LITE-TO-APB4: PASS");
        end
        else begin
            $display("PERIPHERAL SUBSYSTEM TEST: FAIL");
            $display("TOTAL ERRORS: %0d", errors);
        end

        $display("========================================");

        #20;
        $finish;
    end

endmodule

