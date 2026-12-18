
`timescale 1ns/1ps

module ace_coherency_controller (

    input  logic        ACLK,
    input  logic        ARESETn,

    // Local processor request
    input  logic        cpu_req_valid,
    input  logic        cpu_req_write,
    input  logic [31:0] cpu_wdata,
    input  logic [31:0] memory_rdata,

    output logic        cpu_req_ready,
    output logic        cpu_resp_valid,
    output logic [31:0] cpu_rdata,

    // Snoop request
    input  logic        snoop_valid,
    input  logic [1:0]  snoop_op,

    output logic        snoop_ready,
    output logic        snoop_resp_valid,
    output logic [31:0] snoop_data,
    output logic        snoop_dirty,

    // Memory writeback indication
    output logic        memory_writeback,

    // Cache status: I=00, S=01, E=10, M=11
    output logic [1:0]  cache_state,
    output logic [31:0] cache_data
);

    localparam logic [1:0] INVALID   = 2'b00;
    localparam logic [1:0] SHARED    = 2'b01;
    localparam logic [1:0] EXCLUSIVE = 2'b10;
    localparam logic [1:0] MODIFIED  = 2'b11;

    // Snoop operations
    localparam logic [1:0] READ_SHARED  = 2'b00;
    localparam logic [1:0] INVALIDATE   = 2'b01;
    localparam logic [1:0] CLEAN        = 2'b10;
    localparam logic [1:0] CLEAN_INVALIDATE = 2'b11;

    logic [1:0] state_reg;
    logic [31:0] data_reg;

    assign cache_state = state_reg;
    assign cache_data  = data_reg;

    // Request acceptance
    always @(*) begin
        cpu_req_ready = ARESETn &&
                        (state_reg != INVALID ||
                         !snoop_valid);

        snoop_ready = ARESETn;
    end

    // Cache and coherency operations
    always_ff @(posedge ACLK or negedge ARESETn) begin

        if (!ARESETn) begin

            state_reg <= INVALID;
            data_reg <= 32'b0;

            cpu_resp_valid <= 1'b0;
            cpu_rdata <= 32'b0;

            snoop_resp_valid <= 1'b0;
            snoop_data <= 32'b0;
            snoop_dirty <= 1'b0;

            memory_writeback <= 1'b0;

        end

        else begin

            // Default pulse outputs
            cpu_resp_valid <= 1'b0;
            snoop_resp_valid <= 1'b0;
            snoop_dirty <= 1'b0;
            memory_writeback <= 1'b0;

            // Snoop has priority over local CPU request
            if (snoop_valid && snoop_ready) begin

                snoop_resp_valid <= 1'b1;
                snoop_data <= data_reg;

                case (snoop_op)

                    // Another agent requests a shared copy
                    READ_SHARED: begin

                        if (state_reg == MODIFIED) begin
                            snoop_dirty <= 1'b1;
                            memory_writeback <= 1'b1;
                            state_reg <= SHARED;
                        end

                        else if (state_reg == EXCLUSIVE) begin
                            state_reg <= SHARED;
                        end

                    end

                    // Another agent requests ownership
                    INVALIDATE: begin

                        if (state_reg == MODIFIED) begin
                            snoop_dirty <= 1'b1;
                            memory_writeback <= 1'b1;
                        end

                        state_reg <= INVALID;

                    end

                    // Clean a modified cache line
                    CLEAN: begin

                        if (state_reg == MODIFIED) begin
                            snoop_dirty <= 1'b1;
                            memory_writeback <= 1'b1;
                            state_reg <= SHARED;
                        end

                    end

                    // Write back and invalidate
                    CLEAN_INVALIDATE: begin

                        if (state_reg == MODIFIED) begin
                            snoop_dirty <= 1'b1;
                            memory_writeback <= 1'b1;
                        end

                        state_reg <= INVALID;

                    end

                    default: begin
                        state_reg <= state_reg;
                    end

                endcase

            end

            // Local processor transaction
            else if (cpu_req_valid && cpu_req_ready) begin

                if (cpu_req_write) begin

                    data_reg <= cpu_wdata;
                    state_reg <= MODIFIED;

                    cpu_rdata <= 32'b0;
                    cpu_resp_valid <= 1'b1;

                end

                else begin

                    if (state_reg == INVALID) begin

                        data_reg <= memory_rdata;
                        cpu_rdata <= memory_rdata;
                        state_reg <= EXCLUSIVE;

                    end

                    else begin

                        cpu_rdata <= data_reg;

                    end

                    cpu_resp_valid <= 1'b1;

                end

            end

        end

    end

endmodule

