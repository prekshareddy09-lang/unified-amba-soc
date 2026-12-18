
`timescale 1ns/1ps

module apb4_basic_tb;

    logic PCLK = 0;
    logic PRESETn = 0;

    logic start = 0;
    logic write = 0;
    logic [31:0] addr = 0;
    logic [31:0] wdata = 0;
    logic [3:0] strb = 0;

    logic [31:0] rdata;
    logic done, error;

    logic PSEL, PENABLE, PWRITE;
    logic [31:0] PADDR, PWDATA;
    logic [3:0] PSTRB;

    logic [31:0] PRDATA;
    logic PREADY, PSLVERR;

    integer errors = 0;
    integer wait_cycles = 0;

    apb4_master master (
        .PCLK(PCLK), .PRESETn(PRESETn),
        .start(start), .write(write),
        .addr(addr), .wdata(wdata), .strb(strb),
        .rdata(rdata), .done(done), .error(error),
        .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PSTRB(PSTRB),
        .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR)
    );

    apb4_slave slave (
        .PCLK(PCLK), .PRESETn(PRESETn),
        .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PSTRB(PSTRB),
        .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR)
    );

    always #5 PCLK = ~PCLK;

    always @(negedge PCLK)
        if (PRESETn && PSEL && PENABLE && !PREADY)
            wait_cycles = wait_cycles + 1;

    // Transaction task
    task automatic transact(
        input logic wr,
        input logic [31:0] address,
        input logic [31:0] data,
        input logic [3:0] byte_enable
    );
        integer count;
        begin
            // Drive request away from the active clock edge
            @(negedge PCLK);
            write = wr;
            addr = address;
            wdata = data;
            strb = byte_enable;
            start = 1;

            // Master captures request at next rising edge
            @(negedge PCLK);
            start = 0;

            count = 0;
            while (done !== 1'b1 && count < 20) begin
                @(posedge PCLK);
                #1;
                count = count + 1;
            end

            if (done !== 1'b1) begin
                $display("FAIL: Transaction timeout at %h", address);
                errors = errors + 1;
            end
            else begin
                if (wr)
                    $display("WRITE ADDR=%h DATA=%h ERROR=%b",
                             address, data, error);
                else
                    $display("READ  ADDR=%h DATA=%h ERROR=%b",
                             address, rdata, error);
            end

            @(negedge PCLK);
        end
    endtask

    initial begin
    
        $dumpfile("sim/waves/apb4_wave.vcd");
        $dumpvars(0, apb4_basic_tb);

        $display("====================================");
        $display("       APB4 FUNCTIONAL TEST");
        $display("====================================");

        repeat (3) @(negedge PCLK);
        PRESETn = 1;

        $display("\nTEST 1: FULL WORD WRITE/READ");
        transact(1, 32'h00, 32'h12345678, 4'b1111);
        transact(0, 32'h00, 0, 4'b1111);

        if (rdata === 32'h12345678 && !error)
            $display("TEST 1: PASS");
        else begin
            $display("TEST 1: FAIL");
            errors = errors + 1;
        end

        $display("\nTEST 2: BYTE STROBE WRITE");
        transact(1, 32'h00, 32'hAABBCCDD, 4'b0101);
        transact(0, 32'h00, 0, 4'b1111);

        if (rdata === 32'h12BB56DD && !error)
            $display("TEST 2: PASS");
        else begin
            $display("TEST 2: FAIL");
            errors = errors + 1;
        end

        $display("\nTEST 3: SECOND REGISTER");
        transact(1, 32'h04, 32'hCAFEBABE, 4'b1111);
        transact(0, 32'h04, 0, 4'b1111);

        if (rdata === 32'hCAFEBABE && !error)
            $display("TEST 3: PASS");
        else begin
            $display("TEST 3: FAIL");
            errors = errors + 1;
        end

        $display("\nTEST 4: INVALID ADDRESS");
        transact(0, 32'h10, 0, 4'b1111);

        if (error)
            $display("TEST 4: PASS - ERROR DETECTED");
        else begin
            $display("TEST 4: FAIL");
            errors = errors + 1;
        end

        $display("\nTOTAL WAIT CYCLES: %0d", wait_cycles);

        if (errors == 0)
            $display("\nAPB4 OVERALL RESULT: PASS");
        else
            $display("\nAPB4 OVERALL RESULT: FAIL (%0d errors)", errors);

        $display("====================================");
        $finish;
    end

    initial begin
        #10000;
        $display("GLOBAL TIMEOUT");
        $finish;
    end

endmodule

