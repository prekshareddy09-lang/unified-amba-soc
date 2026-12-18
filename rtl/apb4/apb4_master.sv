
`timescale 1ns/1ps

module apb4_master (
    input  logic        PCLK,
    input  logic        PRESETn,

    // Master request
    input  logic        start,
    input  logic        write,
    input  logic [31:0] addr,
    input  logic [31:0] wdata,
    input  logic [3:0]  strb,

    // Master response
    output logic [31:0] rdata,
    output logic        done,
    output logic        error,

    // APB4 master interface
    output logic        PSEL,
    output logic        PENABLE,
    output logic        PWRITE,
    output logic [31:0] PADDR,
    output logic [31:0] PWDATA,
    output logic [3:0]  PSTRB,

    // APB4 slave response
    input  logic [31:0] PRDATA,
    input  logic        PREADY,
    input  logic        PSLVERR
);

    typedef enum logic [1:0] {
        IDLE,
        SETUP,
        ACCESS
    } state_t;

    state_t state;

    logic [31:0] addr_reg;
    logic [31:0] wdata_reg;
    logic [3:0]  strb_reg;
    logic        write_reg;

    // ------------------------------------------
    // SEQUENTIAL CONTROL
    // ------------------------------------------

    always_ff @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin

            state     <= IDLE;
            addr_reg  <= 0;
            wdata_reg <= 0;
            strb_reg  <= 0;
            write_reg <= 0;

            rdata <= 0;
            done  <= 0;
            error <= 0;

        end

        else begin

            done <= 0;

            case (state)

                IDLE: begin

                    if (start) begin

                        addr_reg  <= addr;
                        wdata_reg <= wdata;
                        strb_reg  <= strb;
                        write_reg <= write;

                        error <= 0;
                        state <= SETUP;

                    end

                end

                SETUP: begin
                    state <= ACCESS;
                end

                ACCESS: begin

                    // Complete only when slave is ready
                    if (PREADY) begin

                        if (!write_reg)
                            rdata <= PRDATA;

                        error <= PSLVERR;
                        done  <= 1'b1;
                        state <= IDLE;

                    end

                end

                default: begin
                    state <= IDLE;
                end

            endcase

        end

    end

    // ------------------------------------------
    // APB4 OUTPUT CONTROL
    // ------------------------------------------

    always @(*) begin

        PSEL    = 1'b0;
        PENABLE = 1'b0;

        PWRITE = write_reg;
        PADDR  = addr_reg;
        PWDATA = wdata_reg;
        PSTRB  = strb_reg;

        case (state)

            SETUP: begin
                PSEL    = 1'b1;
                PENABLE = 1'b0;
            end

            ACCESS: begin
                PSEL    = 1'b1;
                PENABLE = 1'b1;
            end

            default: begin
                PSEL    = 1'b0;
                PENABLE = 1'b0;
            end

        endcase

    end

endmodule

