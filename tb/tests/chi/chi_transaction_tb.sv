
`timescale 1ns/1ps

module chi_transaction_tb;

    logic ACLK = 0;
    logic ARESETn = 0;

    logic req_valid;
    logic req_ready;
    logic [3:0] req_txn_id;
    logic req_write;
    logic [31:0] req_addr;
    logic [31:0] req_wdata;
    logic req_accept;

    logic rsp_valid;
    logic rsp_ready;
    logic [3:0] rsp_txn_id;
    logic [31:0] rsp_rdata;
    logic rsp_error;

    logic completion_valid;
    logic [3:0] completion_txn_id;
    logic completion_write;
    logic [31:0] completion_rdata;
    logic completion_error;

    logic [2:0] outstanding_count;
    logic protocol_error;

    integer tests_passed = 0;

    always #5 ACLK = ~ACLK;

    chi_transaction_controller #(
        .ID_WIDTH(4),
        .DATA_WIDTH(32),
        .MAX_TXN(4)
    ) dut (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .req_valid(req_valid),
        .req_ready(req_ready),
        .req_txn_id(req_txn_id),
        .req_write(req_write),
        .req_addr(req_addr),
        .req_wdata(req_wdata),
        .req_accept(req_accept),

        .rsp_valid(rsp_valid),
        .rsp_ready(rsp_ready),
        .rsp_txn_id(rsp_txn_id),
        .rsp_rdata(rsp_rdata),
        .rsp_error(rsp_error),

        .completion_valid(completion_valid),
        .completion_txn_id(completion_txn_id),
        .completion_write(completion_write),
        .completion_rdata(completion_rdata),
        .completion_error(completion_error),

        .outstanding_count(outstanding_count),
        .protocol_error(protocol_error)
    );

    task automatic send_request(
        input logic [3:0] id,
        input logic wr,
        input logic [31:0] addr,
        input logic [31:0] data
    );
        begin
            @(negedge ACLK);
            req_valid = 1;
            req_txn_id = id;
            req_write = wr;
            req_addr = addr;
            req_wdata = data;

            @(posedge ACLK);
            #1;

            if (!req_accept) begin
                $display("ERROR: Request %0d was not accepted", id);
                $fatal(1);
            end

            @(negedge ACLK);
            req_valid = 0;
        end
    endtask

    task automatic send_response(
        input logic [3:0] id,
        input logic [31:0] data,
        input logic err
    );
        begin
            @(negedge ACLK);
            rsp_valid = 1;
            rsp_txn_id = id;
            rsp_rdata = data;
            rsp_error = err;

            @(posedge ACLK);
            #1;

            if (!completion_valid) begin
                $display("ERROR: Response %0d did not complete", id);
                $fatal(1);
            end

            if (completion_txn_id != id) begin
                $display("ERROR: Transaction ID mismatch");
                $fatal(1);
            end

            @(negedge ACLK);
            rsp_valid = 0;
        end
    endtask

    initial begin
        req_valid = 0;
        req_txn_id = 0;
        req_write = 0;
        req_addr = 0;
        req_wdata = 0;

        rsp_valid = 0;
        rsp_txn_id = 0;
        rsp_rdata = 0;
        rsp_error = 0;

        $display("====================================");
        $display("CHI TRANSACTION CONTROLLER TEST");
        $display("====================================");

        repeat (3) @(negedge ACLK);
        ARESETn = 1;

        // TEST 1: Read transaction
        $display("TEST 1: READ REQUEST");

        send_request(4'h1, 1'b0, 32'h1000, 32'h0);

        if (outstanding_count != 1)
            $fatal(1, "TEST 1 FAILED: outstanding count");

        send_response(4'h1, 32'h12345678, 1'b0);

        if (completion_write || completion_rdata != 32'h12345678)
            $fatal(1, "TEST 1 FAILED: read completion");

        if (outstanding_count != 0)
            $fatal(1, "TEST 1 FAILED: transaction not cleared");

        $display("TEST 1: PASS - READ COMPLETION");
        tests_passed = tests_passed + 1;

        // TEST 2: Write transaction
        $display("TEST 2: WRITE REQUEST");

        send_request(4'h2, 1'b1, 32'h2000, 32'hAABBCCDD);
        send_response(4'h2, 32'h0, 1'b0);

        if (!completion_write)
            $fatal(1, "TEST 2 FAILED: write completion");

        $display("TEST 2: PASS - WRITE COMPLETION");
        tests_passed = tests_passed + 1;

        // TEST 3: Multiple outstanding requests
        $display("TEST 3: MULTIPLE OUTSTANDING REQUESTS");

        send_request(4'h3, 1'b0, 32'h3000, 0);
        send_request(4'h4, 1'b0, 32'h4000, 0);

        if (outstanding_count != 2)
            $fatal(1, "TEST 3 FAILED: outstanding count");

        // Complete in reverse order
        send_response(4'h4, 32'h44444444, 0);
        send_response(4'h3, 32'h33333333, 0);

        if (outstanding_count != 0)
            $fatal(1, "TEST 3 FAILED: transactions not cleared");

        $display("TEST 3: PASS - MULTIPLE TRANSACTIONS");
        tests_passed = tests_passed + 1;

        // TEST 4: Response error
        $display("TEST 4: ERROR RESPONSE");

        send_request(4'h5, 1'b0, 32'h5000, 0);
        send_response(4'h5, 32'h0, 1'b1);

        if (!completion_error)
            $fatal(1, "TEST 4 FAILED: error not reported");

        $display("TEST 4: PASS - ERROR RESPONSE");
        tests_passed = tests_passed + 1;

        // TEST 5: Duplicate transaction ID
        $display("TEST 5: DUPLICATE TRANSACTION ID");

        send_request(4'h6, 1'b0, 32'h6000, 0);

        @(negedge ACLK);
        req_valid = 1;
        req_txn_id = 4'h6;
        req_write = 0;
        req_addr = 32'h7000;
        req_wdata = 0;

        #1;
        if (req_ready)
            $fatal(1, "TEST 5 FAILED: duplicate ID accepted");

        @(negedge ACLK);
        req_valid = 0;

        send_response(4'h6, 32'h66666666, 0);

        $display("TEST 5: PASS - DUPLICATE ID REJECTED");
        tests_passed = tests_passed + 1;

        if (protocol_error)
            $display("INFO: Protocol error flag detected as expected for duplicate request.");

        $display("------------------------------------");
        $display("CHI TESTS PASSED: %0d / 5", tests_passed);
        $display("CHI TRANSACTION CONTROLLER: PASS");
        $display("------------------------------------");

        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "TIMEOUT: CHI testbench did not finish");
    end

endmodule


