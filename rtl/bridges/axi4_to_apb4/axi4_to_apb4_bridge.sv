
`timescale 1ns/1ps

module axi4_to_apb4_bridge (
    input logic ACLK,
    input logic ARESETn,

    // AXI write address
    input logic [31:0] AWADDR,
    input logic [7:0] AWLEN,
    input logic [2:0] AWSIZE,
    input logic [1:0] AWBURST,
    input logic AWVALID,
    output logic AWREADY,

    // AXI write data
    input logic [31:0] WDATA,
    input logic [3:0] WSTRB,
    input logic WLAST,
    input logic WVALID,
    output logic WREADY,

    // AXI write response
    output logic [1:0] BRESP,
    output logic BVALID,
    input logic BREADY,

    // AXI read address
    input logic [31:0] ARADDR,
    input logic [7:0] ARLEN,
    input logic [2:0] ARSIZE,
    input logic [1:0] ARBURST,
    input logic ARVALID,
    output logic ARREADY,

    // AXI read data
    output logic [31:0] RDATA,
    output logic [1:0] RRESP,
    output logic RLAST,
    output logic RVALID,
    input logic RREADY,

    // APB4 master interface
    output logic PSEL,
    output logic PENABLE,
    output logic PWRITE,
    output logic [31:0] PADDR,
    output logic [31:0] PWDATA,
    output logic [3:0] PSTRB,

    input logic [31:0] PRDATA,
    input logic PREADY,
    input logic PSLVERR
);

    typedef enum logic [2:0] {
        IDLE,
        WAIT_W,
        APB_SETUP,
        APB_ACCESS,
        WRITE_RESP,
        READ_RESP
    } state_t;

    state_t state;

    logic [31:0] addr_reg;
    logic [31:0] wdata_reg;
    logic [3:0] strb_reg;

    logic transaction_write;
    logic transaction_error;

    logic [31:0] read_data_reg;

    // AXI channel readiness and responses
    always @(*) begin
        AWREADY = (state == IDLE);
        ARREADY = (state == IDLE);
        WREADY  = (state == WAIT_W);

        BVALID = (state == WRITE_RESP);
        BRESP = transaction_error ? 2'b10 : 2'b00;

        RVALID = (state == READ_RESP);
        RDATA = read_data_reg;
        RRESP = transaction_error ? 2'b10 : 2'b00;
        RLAST = (state == READ_RESP);
    end

    // APB outputs
    always @(*) begin
        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = transaction_write;
        PADDR = addr_reg;
        PWDATA = wdata_reg;
        PSTRB = strb_reg;

        if (state == APB_SETUP) begin
            PSEL = 1'b1;
            PENABLE = 1'b0;
        end
        else if (state == APB_ACCESS) begin
            PSEL = 1'b1;
            PENABLE = 1'b1;
        end
    end

    // Bridge controller
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            state <= IDLE;
            addr_reg <= 0;
            wdata_reg <= 0;
            strb_reg <= 0;
            transaction_write <= 0;
            transaction_error <= 0;
            read_data_reg <= 0;
        end
        else begin
            case (state)

                IDLE: begin
                    transaction_error <= 0;

                    if (AWVALID && AWREADY) begin
                        addr_reg <= AWADDR;
                        transaction_write <= 1'b1;

                        transaction_error <=
                            (AWLEN != 0) ||
                            (AWSIZE != 3'b010) ||
                            (AWBURST != 2'b01) ||
                            (AWADDR[1:0] != 0);

                        state <= WAIT_W;
                    end
                    else if (ARVALID && ARREADY) begin
                        addr_reg <= ARADDR;
                        transaction_write <= 1'b0;

                        transaction_error <=
                            (ARLEN != 0) ||
                            (ARSIZE != 3'b010) ||
                            (ARBURST != 2'b01) ||
                            (ARADDR[1:0] != 0);

                        if ((ARLEN != 0) ||
                            (ARSIZE != 3'b010) ||
                            (ARBURST != 2'b01) ||
                            (ARADDR[1:0] != 0)) begin
                            read_data_reg <= 0;
                            state <= READ_RESP;
                        end
                        else begin
                            state <= APB_SETUP;
                        end
                    end
                end

                WAIT_W: begin
                    if (WVALID && WREADY) begin
                        wdata_reg <= WDATA;
                        strb_reg <= WSTRB;

                        if (transaction_error || !WLAST) begin
                            transaction_error <= 1'b1;
                            state <= WRITE_RESP;
                        end
                        else begin
                            state <= APB_SETUP;
                        end
                    end
                end

                APB_SETUP: begin
                    state <= APB_ACCESS;
                end

                APB_ACCESS: begin
                    if (PREADY) begin
                        if (PSLVERR)
                            transaction_error <= 1'b1;

                        if (!transaction_write)
                            read_data_reg <= PRDATA;

                        if (transaction_write)
                            state <= WRITE_RESP;
                        else
                            state <= READ_RESP;
                    end
                end

                WRITE_RESP: begin
                    if (BVALID && BREADY)
                        state <= IDLE;
                end

                READ_RESP: begin
                    if (RVALID && RREADY)
                        state <= IDLE;
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule

