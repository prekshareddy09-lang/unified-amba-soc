`timescale 1ns/1ps

module unified_amba_soc_full_top_tb;

    logic ACLK = 0;
    logic ARESETn = 0;

    always #5 ACLK = ~ACLK;

    // =========================================
    // MAIN SOC AXI4
    // =========================================
    logic axi_start = 0;
    logic axi_write = 0;
    logic [31:0] axi_addr = 0;
    logic [127:0] axi_wburst_data = 0;
    logic [15:0] axi_wburst_strb = 0;
    logic [1:0] axi_burst_len = 0;
    logic axi_rready_enable = 1;

    wire [127:0] axi_rburst_data;
    wire axi_done;
    wire axi_error;

    // =========================================
    // PERIPHERAL AXI4
    // =========================================
    logic [31:0] periph_axi_awaddr = 0;
    logic [7:0] periph_axi_awlen = 0;
    logic [2:0] periph_axi_awsize = 2;
    logic [1:0] periph_axi_awburst = 1;
    logic periph_axi_awvalid = 0;
    wire periph_axi_awready;

    logic [31:0] periph_axi_wdata = 0;
    logic [3:0] periph_axi_wstrb = 4'hF;
    logic periph_axi_wlast = 1;
    logic periph_axi_wvalid = 0;
    wire periph_axi_wready;

    wire [1:0] periph_axi_bresp;
    wire periph_axi_bvalid;
    logic periph_axi_bready = 0;

    logic [31:0] periph_axi_araddr = 0;
    logic [7:0] periph_axi_arlen = 0;
    logic [2:0] periph_axi_arsize = 2;
    logic [1:0] periph_axi_arburst = 1;
    logic periph_axi_arvalid = 0;
    wire periph_axi_arready;

    wire [31:0] periph_axi_rdata;
    wire [1:0] periph_axi_rresp;
    wire periph_axi_rlast;
    wire periph_axi_rvalid;
    logic periph_axi_rready = 0;

    integer timeout_count;

    // =========================================
    // FULL SOC DUT
    // =========================================
    unified_amba_soc_full_top dut (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        // Main AXI4
        .axi_start(axi_start),
        .axi_write(axi_write),
        .axi_addr(axi_addr),
        .axi_wburst_data(axi_wburst_data),
        .axi_wburst_strb(axi_wburst_strb),
        .axi_burst_len(axi_burst_len),
        .axi_rready_enable(axi_rready_enable),
        .axi_rburst_data(axi_rburst_data),
        .axi_done(axi_done),
        .axi_error(axi_error),

        // Main AHB-Lite unused inputs
        .ahb_start(1'b0),
        .ahb_write(1'b0),
        .ahb_addr(32'b0),
        .ahb_wdata(32'b0),
        .ahb_size(3'b010),

        // ACE unused inputs
        .ace_cpu_req_valid(1'b0),
        .ace_cpu_req_write(1'b0),
        .ace_cpu_wdata(32'b0),
        .ace_memory_rdata(32'b0),
        .ace_snoop_valid(1'b0),
        .ace_snoop_op(2'b00),

        // CHI unused inputs
        .chi_req_valid(1'b0),
        .chi_req_txn_id(4'b0),
        .chi_req_write(1'b0),
        .chi_req_addr(32'b0),
        .chi_req_wdata(32'b0),

        .chi_rsp_valid(1'b0),
        .chi_rsp_txn_id(4'b0),
        .chi_rsp_rdata(32'b0),
        .chi_rsp_error(1'b0),

        // Peripheral AXI4
        .periph_axi_awaddr(periph_axi_awaddr),
        .periph_axi_awlen(periph_axi_awlen),
        .periph_axi_awsize(periph_axi_awsize),
        .periph_axi_awburst(periph_axi_awburst),
        .periph_axi_awvalid(periph_axi_awvalid),
        .periph_axi_awready(periph_axi_awready),

        .periph_axi_wdata(periph_axi_wdata),
        .periph_axi_wstrb(periph_axi_wstrb),
        .periph_axi_wlast(periph_axi_wlast),
        .periph_axi_wvalid(periph_axi_wvalid),
        .periph_axi_wready(periph_axi_wready),

        .periph_axi_bresp(periph_axi_bresp),
        .periph_axi_bvalid(periph_axi_bvalid),
        .periph_axi_bready(periph_axi_bready),

        .periph_axi_araddr(periph_axi_araddr),
        .periph_axi_arlen(periph_axi_arlen),
        .periph_axi_arsize(periph_axi_arsize),
        .periph_axi_arburst(periph_axi_arburst),
        .periph_axi_arvalid(periph_axi_arvalid),
        .periph_axi_arready(periph_axi_arready),

        .periph_axi_rdata(periph_axi_rdata),
        .periph_axi_rresp(periph_axi_rresp),
        .periph_axi_rlast(periph_axi_rlast),
        .periph_axi_rvalid(periph_axi_rvalid),
        .periph_axi_rready(periph_axi_rready),

        // Peripheral AHB-Lite unused inputs
        .periph_ahb_haddr(32'b0),
        .periph_ahb_htrans(2'b00),
        .periph_ahb_hwrite(1'b0),
        .periph_ahb_hsize(3'b010),
        .periph_ahb_hburst(3'b000),
        .periph_ahb_hsel(1'b0),
        .periph_ahb_hready(1'b1),
        .periph_ahb_hwdata(32'b0)
    );

    // =========================================
    // TEST 1 AND 2: MAIN AXI4 MEMORY
    // =========================================
    task automatic main_axi_test;
        begin
            $display("");
            $display("TEST 1: MAIN SOC AXI4 WRITE");

            @(negedge ACLK);
            axi_addr = 32'h00000000;
            axi_write = 1'b1;
            axi_wburst_data = {
                32'b0, 32'b0, 32'b0, 32'hDEADBEEF
            };
            axi_wburst_strb = 16'h000F;
            axi_burst_len = 0;
            axi_start = 1'b1;

            @(negedge ACLK);
            axi_start = 1'b0;

            timeout_count = 0;

            while (axi_done !== 1'b1 &&
                   timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $fatal(1, "MAIN AXI WRITE TIMEOUT");

            if (axi_error !== 1'b0)
                $fatal(1, "MAIN AXI WRITE ERROR");

            $display("TEST 1: PASS - MAIN AXI WRITE");

            $display("TEST 2: MAIN SOC AXI4 READ");

            @(negedge ACLK);
            axi_write = 1'b0;
            axi_start = 1'b1;

            @(negedge ACLK);
            axi_start = 1'b0;

            timeout_count = 0;

            while (axi_done !== 1'b1 &&
                   timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $fatal(1, "MAIN AXI READ TIMEOUT");

            if (axi_error !== 1'b0)
                $fatal(1, "MAIN AXI READ ERROR");

            if (axi_rburst_data[31:0] !== 32'hDEADBEEF)
                $fatal(1, "MAIN AXI READ DATA MISMATCH: %h",
                       axi_rburst_data[31:0]);

            $display("TEST 2: PASS - READ DATA = %h",
                     axi_rburst_data[31:0]);
        end
    endtask

    // =========================================
    // TEST 3: PERIPHERAL AXI4 WRITE
    // =========================================
    task automatic peripheral_write_test;
        begin
            $display("");
            $display("TEST 3: PERIPHERAL AXI4 WRITE");

            // Address handshake
            @(negedge ACLK);
            periph_axi_awaddr = 32'h00000000;
            periph_axi_awlen = 0;
            periph_axi_awsize = 2;
            periph_axi_awburst = 1;
            periph_axi_awvalid = 1;

            timeout_count = 0;

            while (periph_axi_awready !== 1'b1 &&
                   timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $fatal(1, "PERIPHERAL AW TIMEOUT");

            @(negedge ACLK);
            periph_axi_awvalid = 0;

            // Write data handshake
            periph_axi_wdata = 32'hA5A55A5A;
            periph_axi_wstrb = 4'hF;
            periph_axi_wlast = 1;
            periph_axi_wvalid = 1;

            timeout_count = 0;

            while (periph_axi_wready !== 1'b1 &&
                   timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $fatal(1, "PERIPHERAL W TIMEOUT");

            @(negedge ACLK);
            periph_axi_wvalid = 0;
            periph_axi_bready = 1;

            // Response handshake
            timeout_count = 0;

            while (periph_axi_bvalid !== 1'b1 &&
                   timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $fatal(1, "PERIPHERAL B RESPONSE TIMEOUT");

            if (periph_axi_bresp !== 2'b00)
                $fatal(1, "PERIPHERAL WRITE RESPONSE ERROR");

            @(negedge ACLK);
            periph_axi_bready = 0;

            $display("TEST 3: PASS - PERIPHERAL WRITE");
        end
    endtask

    // =========================================
    // TEST 4: PERIPHERAL AXI4 READ
    // =========================================
    task automatic peripheral_read_test;
        begin
            $display("");
            $display("TEST 4: PERIPHERAL AXI4 READ");

            @(negedge ACLK);
            periph_axi_araddr = 32'h00000000;
            periph_axi_arlen = 0;
            periph_axi_arsize = 2;
            periph_axi_arburst = 1;
            periph_axi_arvalid = 1;

            timeout_count = 0;

            while (periph_axi_arready !== 1'b1 &&
                   timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $fatal(1, "PERIPHERAL AR TIMEOUT");

            @(negedge ACLK);
            periph_axi_arvalid = 0;
            periph_axi_rready = 1;

            timeout_count = 0;

            while (periph_axi_rvalid !== 1'b1 &&
                   timeout_count < 100) begin
                @(negedge ACLK);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 100)
                $fatal(1, "PERIPHERAL R RESPONSE TIMEOUT");

            if (periph_axi_rresp !== 2'b00)
                $fatal(1, "PERIPHERAL READ RESPONSE ERROR");

            if (periph_axi_rdata !== 32'hA5A55A5A)
                $fatal(1, "PERIPHERAL READ DATA MISMATCH: %h",
                       periph_axi_rdata);

            if (periph_axi_rlast !== 1'b1)
                $fatal(1, "PERIPHERAL RLAST ERROR");

            $display("TEST 4: PASS - READ DATA = %h",
                     periph_axi_rdata);

            @(negedge ACLK);
            periph_axi_rready = 0;
        end
    endtask

    // =========================================
    // MAIN TEST SEQUENCE
    // =========================================
    initial begin
        $dumpfile("sim/waves/unified_amba_soc_full_top.vcd");
        $dumpvars(0, unified_amba_soc_full_top_tb);

        $display("==========================================");
        $display("FULL UNIFIED AMBA SOC INTEGRATION TEST");
        $display("==========================================");

        repeat (5) @(negedge ACLK);
        ARESETn = 1'b1;

        repeat (3) @(negedge ACLK);

        main_axi_test();
        peripheral_write_test();
        peripheral_read_test();

        $display("");
        $display("==========================================");
        $display("FULL SOC HIERARCHICAL INTEGRATION: PASS");
        $display("MAIN AXI4 MEMORY PATH: PASS");
        $display("PERIPHERAL AXI4-APB4 PATH: PASS");
        $display("==========================================");

        $finish;
    end

    // Global timeout
    initial begin
        #10000;
        $fatal(1, "GLOBAL TEST TIMEOUT");
    end

endmodule
