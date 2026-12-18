
`timescale 1ns/1ps

module ace_coherency_tb;

    logic ACLK = 0;
    logic ARESETn = 0;

    logic cpu_req_valid = 0;
    logic cpu_req_write = 0;
    logic [31:0] cpu_wdata = 0;
    logic [31:0] memory_rdata = 0;

    wire cpu_req_ready;
    wire cpu_resp_valid;
    wire [31:0] cpu_rdata;

    logic snoop_valid = 0;
    logic [1:0] snoop_op = 0;

    wire snoop_ready;
    wire snoop_resp_valid;
    wire [31:0] snoop_data;
    wire snoop_dirty;

    wire memory_writeback;

    wire [1:0] cache_state;
    wire [31:0] cache_data;

    integer timeout_count;

    always #5 ACLK = ~ACLK;

    ace_coherency_controller dut (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .cpu_req_valid(cpu_req_valid),
        .cpu_req_write(cpu_req_write),
        .cpu_wdata(cpu_wdata),
        .memory_rdata(memory_rdata),

        .cpu_req_ready(cpu_req_ready),
        .cpu_resp_valid(cpu_resp_valid),
        .cpu_rdata(cpu_rdata),

        .snoop_valid(snoop_valid),
        .snoop_op(snoop_op),

        .snoop_ready(snoop_ready),
        .snoop_resp_valid(snoop_resp_valid),
        .snoop_data(snoop_data),
        .snoop_dirty(snoop_dirty),

        .memory_writeback(memory_writeback),

        .cache_state(cache_state),
        .cache_data(cache_data)
    );

    // ---------------------------------------
    // Local processor read
    // ---------------------------------------

    task automatic cpu_read;

        begin

            @(negedge ACLK);

            cpu_req_write = 0;
            cpu_req_valid = 1;

            @(negedge ACLK);

            cpu_req_valid = 0;

            if (!cpu_resp_valid)
                $fatal(1, "CPU READ RESPONSE MISSING");

        end

    endtask

    // ---------------------------------------
    // Local processor write
    // ---------------------------------------

    task automatic cpu_write(input [31:0] data);

        begin

            @(negedge ACLK);

            cpu_req_write = 1;
            cpu_wdata = data;
            cpu_req_valid = 1;

            @(negedge ACLK);

            cpu_req_valid = 0;
            cpu_req_write = 0;

            if (!cpu_resp_valid)
                $fatal(1, "CPU WRITE RESPONSE MISSING");

        end

    endtask

    // ---------------------------------------
    // Snoop request
    // ---------------------------------------

    task automatic send_snoop(input [1:0] operation);

        begin

            @(negedge ACLK);

            snoop_op = operation;
            snoop_valid = 1;

            @(negedge ACLK);

            snoop_valid = 0;

            if (!snoop_resp_valid)
                $fatal(1, "SNOOP RESPONSE MISSING");

        end

    endtask

    // ---------------------------------------
    // Main test sequence
    // ---------------------------------------

    initial begin

        $display("====================================");
        $display("ACE COHERENCY CONTROLLER TEST");
        $display("====================================");

        repeat (3) @(negedge ACLK);
        ARESETn = 1;

        // TEST 1: READ MISS
        $display("TEST 1: LOCAL READ MISS");

        memory_rdata = 32'h12345678;

        cpu_read();

        if (cpu_rdata !== 32'h12345678)
            $fatal(1, "READ MISS DATA MISMATCH");

        if (cache_state !== 2'b10)
            $fatal(1, "CACHE DID NOT ENTER EXCLUSIVE");

        $display("TEST 1: PASS - EXCLUSIVE STATE");

        // TEST 2: WRITE HIT
        $display("TEST 2: LOCAL WRITE");

        cpu_write(32'hAABBCCDD);

        if (cache_state !== 2'b11)
            $fatal(1, "CACHE DID NOT ENTER MODIFIED");

        if (cache_data !== 32'hAABBCCDD)
            $fatal(1, "CACHE WRITE DATA MISMATCH");

        $display("TEST 2: PASS - MODIFIED STATE");

        // TEST 3: SNOOP READ SHARED
        $display("TEST 3: SNOOP READ SHARED");

        send_snoop(2'b00);

        if (cache_state !== 2'b01)
            $fatal(1, "CACHE DID NOT DOWNGRADE TO SHARED");

        if (snoop_data !== 32'hAABBCCDD)
            $fatal(1, "SNOOP DATA MISMATCH");

        if (!snoop_dirty || !memory_writeback)
            $fatal(1, "DIRTY WRITEBACK NOT REPORTED");

        $display("TEST 3: PASS - MODIFIED TO SHARED");

        // TEST 4: INVALIDATE
        $display("TEST 4: SNOOP INVALIDATE");

        send_snoop(2'b01);

        if (cache_state !== 2'b00)
            $fatal(1, "CACHE INVALIDATION FAILED");

        $display("TEST 4: PASS - INVALID STATE");

        // TEST 5: CLEAN INVALIDATE
        $display("TEST 5: CLEAN INVALIDATE");

        // Refill and modify the cache line
        memory_rdata = 32'h55556666;
        cpu_read();
        cpu_write(32'hDEADBEEF);

        send_snoop(2'b11);

        if (cache_state !== 2'b00)
            $fatal(1, "CLEAN INVALIDATE FAILED");

        if (!snoop_dirty || !memory_writeback)
            $fatal(1, "CLEAN INVALIDATE WRITEBACK MISSING");

        $display("TEST 5: PASS");

        $display("------------------------------------");
        $display("ACE COHERENCY TESTS: PASS");
        $display("------------------------------------");

        $finish;

    end

    initial begin

        #3000;
        $fatal(1, "ACE TEST TIMEOUT");

    end

endmodule
