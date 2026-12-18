
`timescale 1ns/1ps

module ahb_lite_master (

    // Clock and reset
    input  logic        HCLK,
    input  logic        HRESETn,

    // User request interface
    input  logic        start,
    input  logic        write,
    input  logic [31:0] addr,
    input  logic [31:0] wdata,
    input  logic [2:0]  size,

    // Master response
    output logic [31:0] rdata,
    output logic        done,
    output logic        error,

    // AHB-Lite address/control signals
    output logic [31:0] HADDR,
    output logic [1:0]  HTRANS,
    output logic        HWRITE,
    output logic [2:0]  HSIZE,
    output logic [2:0]  HBURST,
    output logic [3:0]  HPROT,

    // AHB-Lite write data
    output logic [31:0] HWDATA,

    // Slave response
    input  logic [31:0] HRDATA,
    input  logic        HREADY,
    input  logic        HRESP
);

    // FSM states
    typedef enum logic [1:0] {
        IDLE,
        ADDRESS,
        DATA
    } state_t;

    state_t state;

    // Internal request registers
    logic [31:0] addr_reg;
    logic [31:0] wdata_reg;

    logic [2:0] size_reg;
    logic write_reg;

    // --------------------------------
    // SEQUENTIAL FSM
    // --------------------------------

    always_ff @(posedge HCLK or negedge HRESETn) begin

        if (!HRESETn) begin

            state     <= IDLE;

            addr_reg  <= 32'b0;
            wdata_reg <= 32'b0;

            size_reg  <= 3'b010;
            write_reg <= 1'b0;

            rdata <= 32'b0;
            done  <= 1'b0;
            error <= 1'b0;

        end

        else begin

            done <= 1'b0;

            case (state)

                IDLE: begin

                    if (start) begin

                        addr_reg  <= addr;
                        wdata_reg <= wdata;

                        size_reg  <= size;
                        write_reg <= write;

                        error <= 1'b0;

                        state <= ADDRESS;

                    end

                end

                ADDRESS: begin

                    if (HREADY) begin

                        state <= DATA;

                    end

                end

                DATA: begin

                    if (HREADY) begin

                        if (!write_reg)
                            rdata <= HRDATA;

                        error <= HRESP;

                        done <= 1'b1;

                        state <= IDLE;

                    end

                end

                default: begin

                    state <= IDLE;

                end

            endcase

        end

    end

    // --------------------------------
    // AHB-Lite OUTPUT CONTROL
    // --------------------------------

    always @(*) begin

        HADDR  = addr_reg;
        HWRITE = write_reg;
        HSIZE  = size_reg;

        // SINGLE burst
        HBURST = 3'b000;

        // Normal, non-cacheable data access
        HPROT = 4'b0011;

        HTRANS = 2'b00;
        HWDATA = 32'b0;

        case (state)

            ADDRESS: begin

                HTRANS = 2'b10;  // NONSEQ

            end

            DATA: begin

                HTRANS = 2'b00;  // IDLE address phase
                HWDATA = wdata_reg;

            end

            default: begin

                HTRANS = 2'b00;
                HWDATA = 32'b0;

            end

        endcase

    end

endmodule

