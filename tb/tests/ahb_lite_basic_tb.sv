
`timescale 1ns/1ps

module ahb_lite_basic_tb;

    logic HCLK, HRESETn;
    logic start, write;
    logic [31:0] addr, wdata;
    logic [2:0] size;

    logic [31:0] rdata;
    logic done, error;

    logic [31:0] HADDR;
    logic [1:0] HTRANS;
    logic HWRITE;
    logic [2:0] HSIZE, HBURST;
    logic [3:0] HPROT;
    logic [31:0] HWDATA, HRDATA;
    logic HREADY, HRESP;

    integer wait_cycles;
    integer test_count;
    integer pass_count;

    // Clock generation
    initial HCLK = 0;
    always #5 HCLK = ~HCLK;

    // Master
    ahb_lite_master master (
        .HCLK(HCLK),
        .HRESETn(HRESETn),
        .start(start),
        .write(write),
        .addr(addr),
        .wdata(wdata),
        .size(size),
        .rdata(rdata),
        .done(done),
        .error(error),
        .HADDR(HADDR),
        .HTRANS(HTRANS),
        .HWRITE(HWRITE),
        .HSIZE(HSIZE),
        .HBURST(HBURST),
        .HPROT(HPROT),
        .HWDATA(HWDATA),
        .HRDATA(HRDATA),
        .HREADY(HREADY),
        .HRESP(HRESP)
    );

    // Slave
    ahb_lite_slave slave (
        .HCLK(HCLK),
        .HRESETn(HRESETn),
        .HADDR(HADDR),
        .HTRANS(HTRANS),
        .HWRITE(HWRITE),
        .HSIZE(HSIZE),
        .HWDATA(HWDATA),
        .HRDATA(HRDATA),
        .HREADY(HREADY),
        .HRESP(HRESP)
    );

    // Count wait cycles
    always @(posedge HCLK) begin
        if (HRESETn && !HREADY)
            wait_cycles = wait_cycles + 1;
    end

    // Transaction task
    task automatic ahb_transfer(
        input logic        transfer_write,
        input logic [31:0] transfer_addr,
        input logic [31:0] transfer_data,
        input logic [2:0]  transfer_size
    );
    begin
        @(negedge HCLK);
        write = transfer_write;
        addr  = transfer_addr;
        wdata = transfer_data;
        size  = transfer_size;
        start = 1'b1;

        @(negedge HCLK);
        start = 1'b0;

        while (done !== 1'b1)
            @(negedge HCLK);

        #1;
        $display(
            "WRITE=%0b ADDR=%h WDATA=%h RDATA=%h ERROR=%0b",
            transfer_write,
            transfer_addr,
            transfer_data,
            rdata,
            error
        );
    end
    endtask

    initial begin
        $dumpfile("sim/waves/ahb_lite_wave.vcd");
        $dumpvars(0, ahb_lite_basic_tb);

        HRESETn = 0;
        start = 0;
        write = 0;
        addr = 0;
        wdata = 0;
        size = 3'b010;

        wait_cycles = 0;
        test_count = 0;
        pass_count = 0;

        repeat (3) @(negedge HCLK);
        HRESETn = 1;

        // TEST 1: Full word write and read
        $display("\nTEST 1: FULL WORD WRITE/READ");
        test_count = test_count + 1;

        ahb_transfer(1, 32'h00000000, 32'h12345678, 3'b010);
        ahb_transfer(0, 32'h00000000, 32'h00000000, 3'b010);

        if (rdata == 32'h12345678 && error == 0) begin
            $display("TEST 1: PASS");
            pass_count = pass_count + 1;
        end else begin
            $display("TEST 1: FAIL");
        end

        // TEST 2: Byte write and read
        $display("\nTEST 2: BYTE WRITE/READ");
        test_count = test_count + 1;

        ahb_transfer(1, 32'h00000004, 32'h000000AA, 3'b000);
        ahb_transfer(0, 32'h00000004, 32'h00000000, 3'b010);

        if (rdata == 32'h000000AA && error == 0) begin
            $display("TEST 2: PASS");
            pass_count = pass_count + 1;
        end else begin
            $display("TEST 2: FAIL");
        end

        // TEST 3: Halfword write and read
        $display("\nTEST 3: HALFWORD WRITE/READ");
        test_count = test_count + 1;

        ahb_transfer(1, 32'h00000008, 32'h0000BEEF, 3'b001);
        ahb_transfer(0, 32'h00000008, 32'h00000000, 3'b010);

        if (rdata == 32'h0000BEEF && error == 0) begin
            $display("TEST 3: PASS");
            pass_count = pass_count + 1;
        end else begin
            $display("TEST 3: FAIL");
        end

        // TEST 4: Invalid address
        $display("\nTEST 4: INVALID ADDRESS");
        test_count = test_count + 1;

        ahb_transfer(0, 32'h00000040, 32'h00000000, 3'b010);

        if (error == 1) begin
            $display("TEST 4: PASS - ERROR DETECTED");
            pass_count = pass_count + 1;
        end else begin
            $display("TEST 4: FAIL");
        end

        // Final report
        $display("\n================================");
        $display("AHB-LITE TEST SUMMARY");
        $display("================================");
        $display("TESTS PASSED: %0d / %0d",
                 pass_count, test_count);
        $display("TOTAL WAIT CYCLES: %0d", wait_cycles);

        if (pass_count == test_count)
            $display("AHB-LITE OVERALL RESULT: PASS");
        else
            $display("AHB-LITE OVERALL RESULT: FAIL");

        $display("================================\n");

        #20;
        $finish;
    end

    // Simulation timeout
    initial begin
        #10000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule

