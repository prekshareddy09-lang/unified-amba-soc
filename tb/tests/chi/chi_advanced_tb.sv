
`timescale 1ns/1ps

module chi_advanced_tb;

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

            #1;
            if (!req_ready)
                $fatal(1, "Request ID %0d not ready", id);

            @(posedge ACLK);
            #1;
            if (!req_accept)
                $fatal(1, "Request ID %0d not accepted", id);

            @(negedge ACLK);
            req_valid = 0;
        end
    endtask

    task automatic send_response(
        input logic [3:0] id,
        input logic [31:0] data
    );
        begin
            @(negedge ACLK);
            rsp_valid = 1;
            rsp_txn_id = id;
            rsp_rdata = data;
            rsp_error = 0;

            #1;
            if (!rsp_ready)
                $fatal(1, "Response ID %0d not ready", id);

            @(posedge ACLK);
            #1;
            if (!completion_valid)
                $fatal(1, "Response ID %0d did not complete", id);

            if (completion_txn_id != id)
                $fatal(1, "Wrong completion ID: expected %0d got %0d",
                       id, completion_txn_id);

            if (completion_rdata != data)
                $fatal(1, "Wrong response data for ID %0d", id);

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

        $display("========================================");
        $display("CHI ADVANCED TRANSACTION VERIFICATION");
        $display("========================================");

        repeat (3) @(negedge ACLK);
        ARESETn = 1;

        // TEST 1: Fill all four transaction slots
        $display("TEST 1: TRANSACTION QUEUE CAPACITY");

        send_request(4'h1, 0, 32'h1000, 0);
        send_request(4'h2, 0, 32'h2000, 0);
        send_request(4'h3, 0, 32'h3000, 0);
        send_request(4'h4, 0, 32'h4000, 0);

        if (outstanding_count != 4)
            $fatal(1, "TEST 1 FAILED: expected 4 outstanding");

        #1;
        if (req_ready)
            $fatal(1, "TEST 1 FAILED: full queue still ready");

        $display("TEST 1: PASS - FOUR TRANSACTIONS ACCEPTED");
        tests_passed = tests_passed + 1;

        // TEST 2: Out-of-order completion and slot reuse
        $display("TEST 2: OUT-OF-ORDER COMPLETION");

        send_response(4'h2, 32'h22222222);

        if (outstanding_count != 3)
            $fatal(1, "TEST 2 FAILED: response did not free slot");

        send_request(4'h5, 0, 32'h5000, 0);

        if (outstanding_count != 4)
            $fatal(1, "TEST 2 FAILED: freed slot was not reused");

        send_response(4'h5, 32'h55555555);
        send_response(4'h4, 32'h44444444);
        send_response(4'h1, 32'h11111111);
        send_response(4'h3, 32'h33333333);

        if (outstanding_count != 0)
            $fatal(1, "TEST 2 FAILED: transactions remain outstanding");

        $display("TEST 2: PASS - OUT-OF-ORDER RESPONSES MATCHED");
        tests_passed = tests_passed + 1;

        // TEST 3: Simultaneous request and response
        $display("TEST 3: SIMULTANEOUS REQUEST AND RESPONSE");

        send_request(4'h6, 0, 32'h6000, 0);

        @(negedge ACLK);
        req_valid = 1;
        req_txn_id = 4'h7;
        req_write = 1;
        req_addr = 32'h7000;
        req_wdata = 32'h77777777;

        rsp_valid = 1;
        rsp_txn_id = 4'h6;
        rsp_rdata = 32'h66666666;
        rsp_error = 0;

        #1;
        if (!req_ready || !rsp_ready)
            $fatal(1, "TEST 3 FAILED: handshakes not ready");

        @(posedge ACLK);
        #1;

        if (!req_accept || !completion_valid)
            $fatal(1, "TEST 3 FAILED: both handshakes not accepted");

        if (completion_txn_id != 4'h6)
            $fatal(1, "TEST 3 FAILED: wrong response ID");

        if (outstanding_count != 1)
            $fatal(1, "TEST 3 FAILED: outstanding count incorrect");

        @(negedge ACLK);
        req_valid = 0;
        rsp_valid = 0;

        send_response(4'h7, 32'h0);

        if (outstanding_count != 0)
            $fatal(1, "TEST 3 FAILED: final transaction not cleared");

        $display("TEST 3: PASS - BOTH HANDSHAKES ACCEPTED");
        tests_passed = tests_passed + 1;

        // TEST 4: Unmatched response rejection
        $display("TEST 4: UNMATCHED RESPONSE");

        @(negedge ACLK);
        rsp_valid = 1;
        rsp_txn_id = 4'hA;
        rsp_rdata = 32'hAAAAAAAA;
        rsp_error = 0;

        #1;
        if (rsp_ready)
            $fatal(1, "TEST 4 FAILED: unmatched response ready");

        @(posedge ACLK);
        #1;

        if (completion_valid)
            $fatal(1, "TEST 4 FAILED: unmatched response completed");

        if (!protocol_error)
            $fatal(1, "TEST 4 FAILED: protocol error not raised");

        @(negedge ACLK);
        rsp_valid = 0;

        if (outstanding_count != 0)
            $fatal(1, "TEST 4 FAILED: outstanding count changed");

        $display("TEST 4: PASS - UNMATCHED RESPONSE REJECTED");
        tests_passed = tests_passed + 1;

        // TEST 5: Reuse a transaction ID after completion
        $display("TEST 5: TRANSACTION ID REUSE");

        send_request(4'h6, 0, 32'h6000, 0);
        send_response(4'h6, 32'hABCDEF01);

        if (outstanding_count != 0)
            $fatal(1, "TEST 5 FAILED: first transaction not cleared");

        send_request(4'h6, 1, 32'h6004, 32'h12345678);
        send_response(4'h6, 0);

        if (outstanding_count != 0)
            $fatal(1, "TEST 5 FAILED: reused ID not cleared");

        $display("TEST 5: PASS - TRANSACTION ID REUSED");
        tests_passed = tests_passed + 1;

        $display("----------------------------------------");
        $display("CHI ADVANCED TESTS PASSED: %0d / 5",
                 tests_passed);
        $display("CHI ADVANCED VERIFICATION: PASS");
        $display("----------------------------------------");

        $finish;
    end

    initial begin
        #20000;
        $fatal(1, "TIMEOUT: CHI advanced test did not finish");
    end

endmodule

