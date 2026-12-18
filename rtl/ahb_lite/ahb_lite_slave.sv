
`timescale 1ns/1ps

module ahb_lite_slave (
    input  logic        HCLK,
    input  logic        HRESETn,

    input  logic [31:0] HADDR,
    input  logic [1:0]  HTRANS,
    input  logic        HWRITE,
    input  logic [2:0]  HSIZE,
    input  logic [31:0] HWDATA,

    output logic [31:0] HRDATA,
    output logic        HREADY,
    output logic        HRESP
);

    logic [31:0] memory [0:15];

    logic [31:0] saved_addr;
    logic        saved_write;
    logic [2:0]  saved_size;

    typedef enum logic [2:0] {
        IDLE,
        WAIT1,
        WAIT2,
        COMPLETE,
        ERROR1,
        ERROR2
    } state_t;

    state_t state;

    integer i;

    // Address phase capture and transfer control
    always_ff @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            state       <= IDLE;
            saved_addr  <= 0;
            saved_write <= 0;
            saved_size  <= 0;

            for (i = 0; i < 16; i = i + 1)
                memory[i] <= 0;

        end else begin
            case (state)

                IDLE: begin
                    if (HTRANS[1]) begin
                        saved_addr  <= HADDR;
                        saved_write <= HWRITE;
                        saved_size  <= HSIZE;

                        // Check address range and alignment
                        if ((HADDR[31:6] != 0) ||
                            (HSIZE > 3'b010) ||
                            ((HSIZE == 3'b001) && HADDR[0]) ||
                            ((HSIZE == 3'b010) &&
                             (HADDR[1:0] != 2'b00))) begin
                            state <= ERROR1;
                        end else begin
                            state <= WAIT1;
                        end
                    end
                end

                WAIT1: state <= WAIT2;

                WAIT2: state <= COMPLETE;

                COMPLETE: begin
                    // Perform write in the data phase
                    if (saved_write) begin
                        case (saved_size)

                            3'b000: begin
                                case (saved_addr[1:0])
                                    2'b00:
                                        memory[saved_addr[5:2]][7:0]
                                            <= HWDATA[7:0];
                                    2'b01:
                                        memory[saved_addr[5:2]][15:8]
                                            <= HWDATA[7:0];
                                    2'b10:
                                        memory[saved_addr[5:2]][23:16]
                                            <= HWDATA[7:0];
                                    2'b11:
                                        memory[saved_addr[5:2]][31:24]
                                            <= HWDATA[7:0];
                                endcase
                            end

                            3'b001: begin
                                if (saved_addr[1] == 1'b0)
                                    memory[saved_addr[5:2]][15:0]
                                        <= HWDATA[15:0];
                                else
                                    memory[saved_addr[5:2]][31:16]
                                        <= HWDATA[15:0];
                            end

                            3'b010:
                                memory[saved_addr[5:2]] <= HWDATA;

                            default: ;
                        endcase
                    end

                    state <= IDLE;
                end

                ERROR1: state <= ERROR2;

                ERROR2: state <= IDLE;

                default: state <= IDLE;

            endcase
        end
    end

    // AHB-Lite response signals
    always @(*) begin
        HRDATA = 32'b0;
        HREADY = 1'b1;
        HRESP  = 1'b0;

        case (state)

            WAIT1, WAIT2: begin
                HREADY = 1'b0;
            end

            COMPLETE: begin
                HREADY = 1'b1;
                HRESP  = 1'b0;

                if (!saved_write)
                    HRDATA = memory[saved_addr[5:2]];
            end

            ERROR1: begin
                HREADY = 1'b0;
                HRESP  = 1'b1;
            end

            ERROR2: begin
                HREADY = 1'b1;
                HRESP  = 1'b1;
            end

            default: begin
                HREADY = 1'b1;
                HRESP  = 1'b0;
            end

        endcase
    end

endmodule

