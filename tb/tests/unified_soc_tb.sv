
`timescale 1ns/1ps

module unified_soc_tb;

    logic ACLK = 0;
    logic ARESETn = 0;

    always #5 ACLK = ~ACLK;

    // AXI4
    logic axi_start, axi_write, axi_rready_enable;
    logic [31:0] axi_addr;
    logic [127:0] axi_wburst_data;
    logic [15:0] axi_wburst_strb;
    logic [1:0] axi_burst_len;
    logic [127:0] axi_rburst_data;
    logic axi_done, axi_error;

    // AHB-Lite
    logic ahb_start, ahb_write;
    logic [31:0] ahb_addr, ahb_wdata;
    logic [2:0] ahb_size;
    logic [31:0] ahb_rdata;
    logic ahb_done, ahb_error;

    // ACE
    logic ace_cpu_req_valid, ace_cpu_req_write;
    logic [31:0] ace_cpu_wdata, ace_memory_rdata;
    logic ace_snoop_valid;
    logic [1:0] ace_snoop_op;
    logic ace_cpu_req_ready, ace_cpu_resp_valid;
    logic [31:0] ace_cpu_rdata;
    logic ace_snoop_ready, ace_snoop_resp_valid;
    logic [31:0] ace_snoop_data;
    logic ace_snoop_dirty, ace_memory_writeback;
    logic [1:0] ace_cache_state;
    logic [31:0] ace_cache_data;

    // CHI
    logic chi_req_valid;
    logic [3:0] chi_req_txn_id;
    logic chi_req_write;
    logic [31:0] chi_req_addr, chi_req_wdata;
    logic chi_req_ready, chi_req_accept;
    logic chi_rsp_valid;
    logic [3:0] chi_rsp_txn_id;
    logic [31:0] chi_rsp_rdata;
    logic chi_rsp_error, chi_rsp_ready;
    logic chi_completion_valid;
    logic [3:0] chi_completion_txn_id;
    logic chi_completion_write;
    logic [31:0] chi_completion_rdata;
    logic chi_completion_error;
    logic [2:0] chi_outstanding_count;
    logic chi_protocol_error;

    integer timeout_count;

    unified_amba_soc_top dut (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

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

        .ahb_start(ahb_start),
        .ahb_write(ahb_write),
        .ahb_addr(ahb_addr),
        .ahb_wdata(ahb_wdata),
        .ahb_size(ahb_size),
        .ahb_rdata(ahb_rdata),
        .ahb_done(ahb_done),
        .ahb_error(ahb_error),

        .ace_cpu_req_valid(ace_cpu_req_valid),
        .ace_cpu_req_write(ace_cpu_req_write),
        .ace_cpu_wdata(ace_cpu_wdata),
        .ace_memory_rdata(ace_memory_rdata),
        .ace_snoop_valid(ace_snoop_valid),
        .ace_snoop_op(ace_snoop_op),
        .ace_cpu_req_ready(ace_cpu_req_ready),
        .ace_cpu_resp_valid(ace_cpu_resp_valid),
        .ace_cpu_rdata(ace_cpu_rdata),
        .ace_snoop_ready(ace_snoop_ready),
        .ace_snoop_resp_valid(ace_snoop_resp_valid),
        .ace_snoop_data(ace_snoop_data),
        .ace_snoop_dirty(ace_snoop_dirty),
        .ace_memory_writeback(ace_memory_writeback),
        .ace_cache_state(ace_cache_state),
        .ace_cache_data(ace_cache_data),

        .chi_req_valid(chi_req_valid),
        .chi_req_txn_id(chi_req_txn_id),
        .chi_req_write(chi_req_write),
        .chi_req_addr(chi_req_addr),
        .chi_req_wdata(chi_req_wdata),
        .chi_req_ready(chi_req_ready),
        .chi_req_accept(chi_req_accept),

        .chi_rsp_valid(chi_rsp_valid),
        .chi_rsp_txn_id(chi_rsp_txn_id),
        .chi_rsp_rdata(chi_rsp_rdata),
        .chi_rsp_error(chi_rsp_error),
        .chi_rsp_ready(chi_rsp_ready),

        .chi_completion_valid(chi_completion_valid),
        .chi_completion_txn_id(chi_completion_txn_id),
        .chi_completion_write(chi_completion_write),
        .chi_completion_rdata(chi_completion_rdata),
        .chi_completion_error(chi_completion_error),
        .chi_outstanding_count(chi_outstanding_count),
        .chi_protocol_error(chi_protocol_error)
    );

    initial begin
        // Initialize all inputs
        axi_start = 0;
        axi_write = 0;
        axi_addr = 0;
        axi_wburst_data = 0;
        axi_wburst_strb = 16'hFFFF;
        axi_burst_len = 0;
        axi_rready_enable = 1;

        ahb_start = 0;
        ahb_write = 0;
        ahb_addr = 0;
        ahb_wdata = 0;
        ahb_size = 3'd2;

        ace_cpu_req_valid = 0;
        ace_cpu_req_write = 0;
        ace_cpu_wdata = 0;
        ace_memory_rdata = 32'hA5A55A5A;
        ace_snoop_valid = 0;
        ace_snoop_op = 0;

        chi_req_valid = 0;
        chi_req_txn_id = 0;
        chi_req_write = 0;
        chi_req_addr = 0;
        chi_req_wdata = 0;
        chi_rsp_valid = 0;
        chi_rsp_txn_id = 0;
        chi_rsp_rdata = 0;
        chi_rsp_error = 0;

        $display("");
        $display("========================================");
        $display("UNIFIED AMBA SOC INTEGRATION TEST");
        $display("========================================");

        // Reset
        repeat (5) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1;
        repeat (2) @(posedge ACLK);

        // -----------------------------------------
        // TEST 1: AXI4 WRITE
        // -----------------------------------------
        $display("");
        $display("TEST 1: AXI4 WRITE");

        @(negedge ACLK);
        axi_addr = 32'h00000020;
        axi_write = 1;
        axi_wburst_data = 128'h00000000_00000000_00000000_DEADBEEF;
        axi_wburst_strb = 16'h000F;
        axi_burst_len = 0;
        axi_start = 1;

        @(negedge ACLK);
        axi_start = 0;

        timeout_count = 0;
        while (axi_done !== 1'b1 && timeout_count < 100) begin
            @(posedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (axi_done && !axi_error)
            $display("TEST 1: PASS - AXI4 WRITE");
        else begin
            $display("TEST 1: FAIL - AXI4 WRITE");
            $fatal(1);
        end

        // -----------------------------------------
        // TEST 2: AXI4 READ
        // -----------------------------------------
        $display("TEST 2: AXI4 READ");

        @(negedge ACLK);
        axi_write = 0;
        axi_start = 1;

        @(negedge ACLK);
        axi_start = 0;

        timeout_count = 0;
        while (axi_done !== 1'b1 && timeout_count < 100) begin
            @(posedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (axi_done && !axi_error &&
            axi_rburst_data[31:0] == 32'hDEADBEEF)
            $display("TEST 2: PASS - AXI4 READ DATA = %h",
                     axi_rburst_data[31:0]);
        else begin
            $display("TEST 2: FAIL - AXI4 READ DATA = %h",
                     axi_rburst_data[31:0]);
            $fatal(1);
        end

        // -----------------------------------------
        // TEST 3: AHB-LITE WRITE
        // -----------------------------------------
        $display("");
        $display("TEST 3: AHB-LITE WRITE");

        @(negedge ACLK);
        ahb_addr = 32'h00000010;
        ahb_wdata = 32'h1234ABCD;
        ahb_write = 1;
        ahb_size = 3'd2;
        ahb_start = 1;

        @(negedge ACLK);
        ahb_start = 0;

        timeout_count = 0;
        while (ahb_done !== 1'b1 && timeout_count < 100) begin
            @(posedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (ahb_done && !ahb_error)
            $display("TEST 3: PASS - AHB-LITE WRITE");
        else begin
            $display("TEST 3: FAIL - AHB-LITE WRITE");
            $fatal(1);
        end

        // -----------------------------------------
        // TEST 4: AHB-LITE READ
        // -----------------------------------------
        $display("TEST 4: AHB-LITE READ");

        @(negedge ACLK);
        ahb_write = 0;
        ahb_start = 1;

        @(negedge ACLK);
        ahb_start = 0;

        timeout_count = 0;
        while (ahb_done !== 1'b1 && timeout_count < 100) begin
            @(posedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (ahb_done && !ahb_error &&
            ahb_rdata == 32'h1234ABCD)
            $display("TEST 4: PASS - AHB-LITE READ DATA = %h", ahb_rdata);
        else begin
            $display("TEST 4: FAIL - AHB-LITE READ DATA = %h", ahb_rdata);
            $fatal(1);
        end

        // -----------------------------------------
        // TEST 5: ACE LOCAL READ
        // -----------------------------------------
        $display("");
        $display("TEST 5: ACE LOCAL READ");

        @(negedge ACLK);
        ace_cpu_req_valid = 1;
        ace_cpu_req_write = 0;

        @(negedge ACLK);
        ace_cpu_req_valid = 0;

        timeout_count = 0;
        while (ace_cpu_resp_valid !== 1'b1 && timeout_count < 20) begin
            @(posedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (ace_cpu_resp_valid &&
            ace_cpu_rdata == 32'hA5A55A5A)
            $display("TEST 5: PASS - ACE READ DATA = %h", ace_cpu_rdata);
        else begin
            $display("TEST 5: FAIL - ACE READ DATA = %h", ace_cpu_rdata);
            $fatal(1);
        end

        // -----------------------------------------
        // TEST 6: ACE SNOOP
        // -----------------------------------------
        $display("TEST 6: ACE SNOOP");

        @(negedge ACLK);
        ace_snoop_valid = 1;
        ace_snoop_op = 2'b00;

        @(negedge ACLK);
        ace_snoop_valid = 0;

        timeout_count = 0;
        while (ace_snoop_resp_valid !== 1'b1 && timeout_count < 20) begin
            @(posedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (ace_snoop_resp_valid)
            $display("TEST 6: PASS - ACE SNOOP RESPONSE");
        else begin
            $display("TEST 6: FAIL - ACE SNOOP RESPONSE TIMEOUT");
            $fatal(1);
        end

        // -----------------------------------------
        // TEST 7: CHI REQUEST AND RESPONSE
        // -----------------------------------------
        $display("");
        $display("TEST 7: CHI REQUEST");

        @(negedge ACLK);
        chi_req_valid = 1;
        chi_req_txn_id = 4'h3;
        chi_req_write = 0;
        chi_req_addr = 32'h00000100;
        chi_req_wdata = 32'h0;

        @(negedge ACLK);
        chi_req_valid = 0;

        timeout_count = 0;
        while (chi_req_accept !== 1'b1 && timeout_count < 20) begin
            @(posedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (chi_req_accept)
            $display("TEST 7: PASS - CHI REQUEST ACCEPTED");
        else begin
            $display("TEST 7: FAIL - CHI REQUEST NOT ACCEPTED");
            $fatal(1);
        end

        
        // -----------------------------------------
        // TEST 8: CHI RESPONSE
        // -----------------------------------------
        $display("TEST 8: CHI RESPONSE");

        // Set the matching transaction ID BEFORE
        // waiting for rsp_ready.
        chi_rsp_txn_id = 4'h3;
        chi_rsp_rdata = 32'hCAFEBABE;
        chi_rsp_error = 0;
        chi_rsp_valid = 0;

        timeout_count = 0;
        while (chi_rsp_ready !== 1'b1 &&
               timeout_count < 20) begin
            @(posedge ACLK);
            timeout_count = timeout_count + 1;
        end

        if (chi_rsp_ready !== 1'b1) begin
            $display("TEST 8: FAIL - CHI RESPONSE NOT READY");
            $display("Outstanding transactions = %0d",
                     chi_outstanding_count);
            $display("Protocol error = %b", chi_protocol_error);
            $fatal(1);
        end

        // Send the response
        @(negedge ACLK);
        chi_rsp_valid = 1;

        // Controller accepts response on this clock edge
        @(posedge ACLK);
        #1;

        chi_rsp_valid = 0;

        if (chi_completion_valid &&
            chi_completion_txn_id == 4'h3 &&
            chi_completion_rdata == 32'hCAFEBABE &&
            !chi_completion_error &&
            !chi_protocol_error) begin

            $display("TEST 8: PASS - CHI COMPLETION DATA = %h",
                     chi_completion_rdata);
        end
        else begin
            $display("TEST 8: FAIL - CHI COMPLETION");
            $display("Completion valid = %b", chi_completion_valid);
            $display("Transaction ID = %h", chi_completion_txn_id);
            $display("Completion data = %h", chi_completion_rdata);
            $display("Protocol error = %b", chi_protocol_error);
            $fatal(1);
        end

        // -----------------------------------------
        // FINAL RESULT
        // -----------------------------------------
        $display("");
        $display("========================================");
        $display("UNIFIED SOC INTEGRATION TEST: PASS");
        $display("AXI4: PASS");
        $display("AHB-LITE: PASS");
        $display("ACE: PASS");
        $display("CHI: PASS");
        $display("========================================");

        $finish;
    end

    initial begin
        #10000;
        $display("GLOBAL TESTBENCH TIMEOUT");
        $fatal(1);
    end

endmodule

