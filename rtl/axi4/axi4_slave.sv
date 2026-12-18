
`timescale 1ns/1ps

module axi4_slave (
    input  logic        ACLK,
    input  logic        ARESETn,

    // Write address channel
    input  logic [31:0] AWADDR,
    input  logic [7:0]  AWLEN,
    input  logic [2:0]  AWSIZE,
    input  logic [1:0]  AWBURST,
    input  logic        AWVALID,
    output logic        AWREADY,

    // Write data channel
    input  logic [31:0] WDATA,
    input  logic [3:0]  WSTRB,
    input  logic        WLAST,
    input  logic        WVALID,
    output logic        WREADY,
    input  wire       wready_enable,

    // Write response channel
    output logic [1:0]  BRESP,
    output logic        BVALID,
    input  logic        BREADY,

    // Read address channel
    input  logic [31:0] ARADDR,
    input  logic [7:0]  ARLEN,
    input  logic [2:0]  ARSIZE,
    input  logic [1:0]  ARBURST,
    input  logic        ARVALID,
    output logic        ARREADY,

    // Read data channel
    output logic [31:0] RDATA,
    output logic [1:0]  RRESP,
    output logic        RLAST,
    output logic        RVALID,
    input  logic        RREADY
);

    logic [31:0] memory [0:63];

    typedef enum logic [1:0] {
        IDLE,
        WRITE_DATA,
        WRITE_RESP,
        READ_DATA
    } state_t;

    state_t state;

    logic [31:0] write_addr, read_addr;
    logic [7:0] write_len, read_len;
    logic [7:0] write_count, read_count;
    logic write_error, read_error;

    integer i;

    // Sequential logic
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            state       <= IDLE;
            write_addr  <= 0;
            read_addr   <= 0;
            write_len   <= 0;
            read_len    <= 0;
            write_count <= 0;
            read_count  <= 0;
            write_error <= 0;
            read_error  <= 0;

            for (i = 0; i < 64; i = i + 1)
                memory[i] <= 0;

        end else begin
            case (state)

                IDLE: begin
                    if (AWVALID && AWREADY) begin
                        write_addr  <= AWADDR;
                        write_len   <= AWLEN;
                        write_count <= 0;

                        write_error <=
                            (AWADDR[31:8] != 0) ||
                            (AWADDR[1:0] != 0) ||
                            (AWSIZE != 3'b010) ||
                            (AWBURST != 2'b01) ||
                            (AWLEN > 3);

                        state <= WRITE_DATA;
                    end
                    else if (ARVALID && ARREADY) begin
                        read_addr  <= ARADDR;
                        read_len   <= ARLEN;
                        read_count <= 0;

                        read_error <=
                            (ARADDR[31:8] != 0) ||
                            (ARADDR[1:0] != 0) ||
                            (ARSIZE != 3'b010) ||
                            (ARBURST != 2'b01) ||
                            (ARLEN > 3);

                        state <= READ_DATA;
                    end
                end

                WRITE_DATA: begin
                    if (WVALID && WREADY) begin

                        if (!write_error &&
                            (write_addr[31:8] == 0) &&
                            (write_addr[1:0] == 0)) begin

                            if (WSTRB[0])
                                memory[write_addr[7:2]][7:0]
                                    <= WDATA[7:0];

                            if (WSTRB[1])
                                memory[write_addr[7:2]][15:8]
                                    <= WDATA[15:8];

                            if (WSTRB[2])
                                memory[write_addr[7:2]][23:16]
                                    <= WDATA[23:16];

                            if (WSTRB[3])
                                memory[write_addr[7:2]][31:24]
                                    <= WDATA[31:24];
                        end

                        if (WLAST != (write_count == write_len))
                            write_error <= 1'b1;

                        if (WLAST || (write_count == write_len)) begin
                            state <= WRITE_RESP;
                        end
                        else begin
                            write_count <= write_count + 1'b1;
                            write_addr  <= write_addr + 4;
                        end
                    end
                end

                WRITE_RESP: begin
                    if (BVALID && BREADY)
                        state <= IDLE;
                end

                READ_DATA: begin
                    if (RVALID && RREADY) begin
                        if (read_count == read_len) begin
                            state <= IDLE;
                        end
                        else begin
                            read_count <= read_count + 1'b1;
                            read_addr  <= read_addr + 4;
                        end
                    end
                end

                default: state <= IDLE;

            endcase
        end
    end

    // Combinational channel outputs
    always @(*) begin

        AWREADY = 1'b0;
        WREADY  = 1'b0;
        BRESP   = 2'b00;
        BVALID  = 1'b0;

        ARREADY = 1'b0;
        RDATA   = 32'b0;
        RRESP   = 2'b00;
        RLAST   = 1'b0;
        RVALID  = 1'b0;

        case (state)

            IDLE: begin
                AWREADY = 1'b1;
                ARREADY = 1'b1;
            end

            WRITE_DATA: begin
                WREADY = wready_enable;
            end

            WRITE_RESP: begin
                BVALID = 1'b1;
                BRESP = write_error ? 2'b10 : 2'b00;
            end

            READ_DATA: begin
                RVALID = 1'b1;
                RLAST = (read_count == read_len);

                if (read_error ||
                    (read_addr[31:8] != 0) ||
                    (read_addr[1:0] != 0)) begin
                    RRESP = 2'b10;
                end
                else begin
                    RDATA = memory[read_addr[7:2]];
                    RRESP = 2'b00;
                end
            end

            default: ;

        endcase
    end

endmodule

