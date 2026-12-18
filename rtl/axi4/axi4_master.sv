
`timescale 1ns/1ps

module axi4_master (
    input  logic         ACLK,
    input  logic         ARESETn,

    // Transaction request
    input  logic         start,
    input  logic         write,
    input  logic [31:0]  addr,
    input  logic [127:0] wburst_data,
    input  logic [15:0]  wburst_strb,
    input  logic [1:0]   burst_len,

    output logic [127:0] rburst_data,
    output logic         done,
    output logic         error,

    // Write address channel
    output logic [31:0] AWADDR,
    output logic [7:0]  AWLEN,
    output logic [2:0]  AWSIZE,
    output logic [1:0]  AWBURST,
    output logic        AWVALID,
    input  logic        AWREADY,

    // Write data channel
    output logic [31:0] WDATA,
    output logic [3:0]  WSTRB,
    output logic        WLAST,
    output logic        WVALID,
    input  logic        WREADY,

    // Write response channel
    input  logic [1:0]  BRESP,
    input  logic        BVALID,
    output logic        BREADY,

    // Read address channel
    output logic [31:0] ARADDR,
    output logic [7:0]  ARLEN,
    output logic [2:0]  ARSIZE,
    output logic [1:0]  ARBURST,
    output logic        ARVALID,
    input  logic        ARREADY,

    // Read data channel
    input  logic [31:0] RDATA,
    input  logic [1:0]  RRESP,
    input  logic        RLAST,
    input  logic        RVALID,
    output logic        RREADY,

    // Read backpressure control for verification
    input  logic        rready_enable
);

    typedef enum logic [2:0] {
        IDLE,
        WRITE_ADDR,
        WRITE_DATA,
        WRITE_RESP,
        READ_ADDR,
        READ_DATA
    } state_t;

    state_t state;

    logic [31:0] addr_reg;
    logic [127:0] write_data_reg;
    logic [15:0] write_strb_reg;

    logic [1:0] len_reg;
    logic [1:0] beat_count;

    // Sequential control
    always_ff @(posedge ACLK or negedge ARESETn) begin

        if (!ARESETn) begin
            state          <= IDLE;
            addr_reg       <= 0;
            write_data_reg <= 0;
            write_strb_reg <= 16'hFFFF;
            len_reg        <= 0;
            beat_count     <= 0;
            rburst_data    <= 0;
            done           <= 0;
            error          <= 0;
        end

        else begin

            done <= 1'b0;

            case (state)

                IDLE: begin
                    if (start) begin
                        addr_reg   <= addr;
                        len_reg    <= burst_len;
                        beat_count <= 0;
                        error      <= 0;

                        if (write) begin
                            write_data_reg <= wburst_data;
                            write_strb_reg <= wburst_strb;
                            state <= WRITE_ADDR;
                        end
                        else begin
                            state <= READ_ADDR;
                        end
                    end
                end

                WRITE_ADDR: begin
                    if (AWVALID && AWREADY) begin
                        beat_count <= 0;
                        state <= WRITE_DATA;
                    end
                end

                WRITE_DATA: begin
                    if (WVALID && WREADY) begin
                        if (beat_count == len_reg) begin
                            state <= WRITE_RESP;
                        end
                        else begin
                            beat_count <= beat_count + 1'b1;
                        end
                    end
                end

                WRITE_RESP: begin
                    if (BVALID && BREADY) begin
                        error <= (BRESP != 2'b00);
                        done  <= 1'b1;
                        state <= IDLE;
                    end
                end

                READ_ADDR: begin
                    if (ARVALID && ARREADY) begin
                        beat_count  <= 0;
                        rburst_data <= 0;
                        state <= READ_DATA;
                    end
                end

                READ_DATA: begin
                    if (RVALID && RREADY) begin

                        rburst_data[beat_count*32 +: 32] <= RDATA;

                        if (RRESP != 2'b00)
                            error <= 1'b1;

                        if (RLAST) begin
                            done  <= 1'b1;
                            state <= IDLE;
                        end
                        else begin
                            beat_count <= beat_count + 1'b1;
                        end
                    end
                end

                default: state <= IDLE;

            endcase
        end
    end

    // AXI4 channel outputs
    always_comb begin

        AWADDR  = addr_reg;
        AWLEN   = {6'b000000, len_reg};
        AWSIZE  = 3'b010;
        AWBURST = 2'b01;
        AWVALID = 1'b0;

        WDATA  = 0;
        WSTRB  = 4'b1111;
        WLAST  = 1'b0;
        WVALID = 1'b0;

        BREADY = 1'b0;

        ARADDR  = addr_reg;
        ARLEN   = {6'b000000, len_reg};
        ARSIZE  = 3'b010;
        ARBURST = 2'b01;
        ARVALID = 1'b0;

        RREADY = 1'b0;

        case (state)

            WRITE_ADDR: begin
                AWVALID = 1'b1;
            end

            WRITE_DATA: begin
                WVALID = 1'b1;
                WDATA = write_data_reg[beat_count*32 +: 32];
                WSTRB = write_strb_reg[beat_count*4 +: 4];
                WLAST = (beat_count == len_reg);
            end

            WRITE_RESP: begin
                BREADY = 1'b1;
            end

            READ_ADDR: begin
                ARVALID = 1'b1;
            end

            READ_DATA: begin
                RREADY = rready_enable;
            end

            default: ;
        endcase
    end

endmodule

