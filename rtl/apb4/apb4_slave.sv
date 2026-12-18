
`timescale 1ns/1ps

module apb4_slave (
    input  logic        PCLK,
    input  logic        PRESETn,

    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,

    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic [3:0]  PSTRB,

    output logic [31:0] PRDATA,
    output logic        PREADY,
    output logic        PSLVERR
);

    // Four 32-bit registers
    logic [31:0] registers [0:3];

    // Wait-state counter
    logic [1:0] wait_count;

    integer i;

    // Address validation:
    // Valid addresses: 0x00, 0x04, 0x08, 0x0C
    logic address_valid;

    always @(*) begin
        address_valid = 1'b0;

        if ((PADDR[31:4] == 28'b0) &&
            (PADDR[1:0] == 2'b00))
            address_valid = 1'b1;
    end

    // ------------------------------------------------
    // WAIT-STATE GENERATION
    // Two wait cycles for each APB access
    // ------------------------------------------------

    always_ff @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin
            wait_count <= 0;
        end

        else if (PSEL && PENABLE) begin

            if (wait_count < 2)
                wait_count <= wait_count + 1'b1;

        end

        else begin
            wait_count <= 0;
        end

    end

    // ------------------------------------------------
    // PREADY AND PSLVERR
    // ------------------------------------------------

    always @(*) begin

        PREADY  = 1'b1;
        PSLVERR = 1'b0;

        if (PSEL && PENABLE) begin

            PREADY = (wait_count >= 2);

            if (wait_count >= 2 && !address_valid)
                PSLVERR = 1'b1;

        end

    end

    // ------------------------------------------------
    // REGISTER WRITE LOGIC
    // ------------------------------------------------

    always_ff @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin

            for (i = 0; i < 4; i = i + 1)
                registers[i] <= 32'b0;

        end

        else if (PSEL && PENABLE &&
                 PREADY && address_valid && PWRITE) begin

            for (i = 0; i < 4; i = i + 1) begin

                if (PSTRB[i]) begin

                    registers[PADDR[3:2]][8*i +: 8]
                        <= PWDATA[8*i +: 8];

                end

            end

        end

    end

    // ------------------------------------------------
    // REGISTER READ LOGIC
    // ------------------------------------------------

    always @(*) begin

        PRDATA = 32'b0;

        if (PSEL && PENABLE &&
            !PWRITE && address_valid) begin

            PRDATA = registers[PADDR[3:2]];

        end

    end

endmodule

