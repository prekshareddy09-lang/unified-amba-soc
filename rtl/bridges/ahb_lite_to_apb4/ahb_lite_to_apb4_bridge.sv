
`timescale 1ns/1ps

module ahb_lite_to_apb4_bridge (
    input  logic        HCLK,
    input  logic        HRESETn,

    // AHB-Lite interface
    input  logic [31:0] HADDR,
    input  logic [1:0]  HTRANS,
    input  logic        HWRITE,
    input  logic [2:0]  HSIZE,
    input  logic [2:0]  HBURST,
    input  logic        HSEL,
    input  logic        HREADY,
    input  logic [31:0] HWDATA,

    output logic [31:0] HRDATA,
    output logic        HREADYOUT,
    output logic        HRESP,

    // APB4 master interface
    output logic        PSEL,
    output logic        PENABLE,
    output logic        PWRITE,
    output logic [31:0] PADDR,
    output logic [31:0] PWDATA,
    output logic [3:0]  PSTRB,

    input  logic [31:0] PRDATA,
    input  logic        PREADY,
    input  logic        PSLVERR
);

    typedef enum logic [2:0] {
        IDLE,
        WRITE_DATA,
        APB_SETUP,
        APB_ACCESS,
        RESPONSE,
        ERROR_FIRST,
        ERROR_SECOND
    } state_t;

    state_t state;

    logic [31:0] addr_reg;
    logic [31:0] wdata_reg;
    logic [31:0] read_data_reg;

    logic        write_reg;
    logic [2:0]  size_reg;

    logic [3:0]  strb;

    logic transfer_valid;
    logic transfer_error;

    // ------------------------------------------------
    // AHB ADDRESS PHASE VALIDATION
    // ------------------------------------------------

    always @(*) begin
        transfer_valid = HSEL && HREADY && HTRANS[1] &&
                         ((state == IDLE) || (state == RESPONSE));

        transfer_error = 1'b0;

        if (transfer_valid) begin

            if (HBURST != 3'b000)
                transfer_error = 1'b1;

            else if (HSIZE > 3'b010)
                transfer_error = 1'b1;

            else if ((HSIZE == 3'b001) && HADDR[0])
                transfer_error = 1'b1;

            else if ((HSIZE == 3'b010) && (HADDR[1:0] != 2'b00))
                transfer_error = 1'b1;

        end
    end

    // ------------------------------------------------
    // APB BYTE STROBE GENERATION
    // ------------------------------------------------

    always @(*) begin

        case (size_reg)

            3'b000: begin
                case (addr_reg[1:0])
                    2'b00: strb = 4'b0001;
                    2'b01: strb = 4'b0010;
                    2'b10: strb = 4'b0100;
                    2'b11: strb = 4'b1000;
                    default: strb = 4'b0000;
                endcase
            end

            3'b001: begin
                strb = addr_reg[1] ? 4'b1100 : 4'b0011;
            end

            3'b010: begin
                strb = 4'b1111;
            end

            default: begin
                strb = 4'b0000;
            end

        endcase

    end

    // ------------------------------------------------
    // OUTPUT CONTROL
    // ------------------------------------------------

    always @(*) begin

        HRDATA = read_data_reg;

        HRESP = (state == ERROR_FIRST) ||
                (state == ERROR_SECOND);

        HREADYOUT = (state == IDLE) ||
                    (state == RESPONSE) ||
                    (state == ERROR_SECOND);

        PSEL = 1'b0;
        PENABLE = 1'b0;

        PWRITE = write_reg;

        // APB addresses are word aligned
        PADDR = {addr_reg[31:2], 2'b00};

        PWDATA = wdata_reg;
        PSTRB = strb;

        if (state == APB_SETUP) begin
            PSEL = 1'b1;
            PENABLE = 1'b0;
        end

        else if (state == APB_ACCESS) begin
            PSEL = 1'b1;
            PENABLE = 1'b1;
        end

    end

    // ------------------------------------------------
    // BRIDGE FSM
    // ------------------------------------------------

    always_ff @(posedge HCLK or negedge HRESETn) begin

        if (!HRESETn) begin

            state <= IDLE;

            addr_reg <= 0;
            wdata_reg <= 0;
            read_data_reg <= 0;

            write_reg <= 0;
            size_reg <= 0;

        end

        else begin

            case (state)

                // ------------------------------------
                // IDLE: accept an AHB address phase
                // ------------------------------------

                IDLE: begin

                    if (transfer_valid) begin

                        if (transfer_error) begin
                            state <= ERROR_FIRST;
                        end

                        else begin

                            addr_reg <= HADDR;
                            write_reg <= HWRITE;
                            size_reg <= HSIZE;

                            if (HWRITE)
                                state <= WRITE_DATA;
                            else
                                state <= APB_SETUP;

                        end

                    end

                end

                // ------------------------------------
                // WRITE DATA: capture AHB data phase
                // ------------------------------------

                WRITE_DATA: begin

                    wdata_reg <= HWDATA;

                    state <= APB_SETUP;

                end

                // ------------------------------------
                // APB SETUP
                // ------------------------------------

                APB_SETUP: begin

                    state <= APB_ACCESS;

                end

                // ------------------------------------
                // APB ACCESS
                // ------------------------------------

                APB_ACCESS: begin

                    if (PREADY) begin

                        if (PSLVERR) begin
                            state <= ERROR_FIRST;
                        end

                        else begin

                            if (!write_reg)
                                read_data_reg <= PRDATA;

                            state <= RESPONSE;

                        end

                    end

                end

                // ------------------------------------
                // AHB successful response
                // Also accept next address phase
                // ------------------------------------

                RESPONSE: begin

                    if (transfer_valid) begin

                        if (transfer_error) begin
                            state <= ERROR_FIRST;
                        end

                        else begin

                            addr_reg <= HADDR;
                            write_reg <= HWRITE;
                            size_reg <= HSIZE;

                            if (HWRITE)
                                state <= WRITE_DATA;
                            else
                                state <= APB_SETUP;

                        end

                    end

                    else begin
                        state <= IDLE;
                    end

                end

                // ------------------------------------
                // AHB ERROR response: first cycle
                // HREADYOUT=0, HRESP=1
                // ------------------------------------

                ERROR_FIRST: begin

                    state <= ERROR_SECOND;

                end

                // ------------------------------------
                // AHB ERROR response: second cycle
                // HREADYOUT=1, HRESP=1
                // ------------------------------------

                ERROR_SECOND: begin

                    state <= IDLE;

                end

                default: begin

                    state <= IDLE;

                end

            endcase

        end

    end

endmodule

