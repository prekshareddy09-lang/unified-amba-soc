
`timescale 1ns/1ps

module chi_transaction_controller #(
    parameter ID_WIDTH = 4,
    parameter DATA_WIDTH = 32,
    parameter MAX_TXN = 4
)(
    input  logic                  ACLK,
    input  logic                  ARESETn,

    // Request interface
    input  logic                  req_valid,
    output logic                  req_ready,
    input  logic [ID_WIDTH-1:0]   req_txn_id,
    input  logic                  req_write,
    input  logic [31:0]           req_addr,
    input  logic [DATA_WIDTH-1:0] req_wdata,

    // Request acceptance indication
    output logic                  req_accept,

    // Response interface
    input  logic                  rsp_valid,
    output logic                  rsp_ready,
    input  logic [ID_WIDTH-1:0]   rsp_txn_id,
    input  logic [DATA_WIDTH-1:0] rsp_rdata,
    input  logic                  rsp_error,

    // Completion interface
    output logic                  completion_valid,
    output logic [ID_WIDTH-1:0]   completion_txn_id,
    output logic                  completion_write,
    output logic [DATA_WIDTH-1:0] completion_rdata,
    output logic                  completion_error,

    // Status
    output logic [2:0]            outstanding_count,
    output logic                  protocol_error
);

    localparam IDLE = 1'b0;
    localparam ACTIVE = 1'b1;

    logic [MAX_TXN-1:0] txn_valid;
    logic [ID_WIDTH-1:0] txn_ids [0:MAX_TXN-1];
    logic txn_write [0:MAX_TXN-1];
    logic [31:0] txn_addr [0:MAX_TXN-1];
    logic [DATA_WIDTH-1:0] txn_wdata [0:MAX_TXN-1];

    integer i;
    integer free_slot;
    integer match_slot;
    integer active_count;
    logic duplicate_id;

    // Find free transaction slot and duplicate IDs
    always @(*) begin
        free_slot = -1;
        duplicate_id = 1'b0;
        active_count = 0;

        for (integer k = 0; k < MAX_TXN; k = k + 1) begin
            if (txn_valid[k]) begin
                active_count = active_count + 1;
                if (txn_ids[k] == req_txn_id)
                    duplicate_id = 1'b1;
            end

            if (!txn_valid[k] && free_slot == -1)
                free_slot = k;
        end
    end

    // Find matching response transaction
    always @(*) begin
        match_slot = -1;

        for (integer k = 0; k < MAX_TXN; k = k + 1) begin
            if (txn_valid[k] && txn_ids[k] == rsp_txn_id)
                match_slot = k;
        end
    end

    // Handshake signals
    always @(*) begin
        req_ready = ARESETn &&
                    (free_slot != -1) &&
                    !duplicate_id;

        rsp_ready = ARESETn &&
                    (match_slot != -1);
    end

    // Transaction tracking
    always @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            txn_valid <= '0;

            req_accept <= 1'b0;

            completion_valid <= 1'b0;
            completion_txn_id <= '0;
            completion_write <= 1'b0;
            completion_rdata <= '0;
            completion_error <= 1'b0;

            outstanding_count <= 0;
            protocol_error <= 1'b0;

            for (i = 0; i < MAX_TXN; i = i + 1) begin
                txn_ids[i] <= '0;
                txn_write[i] <= 1'b0;
                txn_addr[i] <= '0;
                txn_wdata[i] <= '0;
            end
        end
        else begin
            req_accept <= 1'b0;
            completion_valid <= 1'b0;

            // Accept a new request
            if (req_valid && req_ready) begin
                txn_valid[free_slot] <= 1'b1;
                txn_ids[free_slot] <= req_txn_id;
                txn_write[free_slot] <= req_write;
                txn_addr[free_slot] <= req_addr;
                txn_wdata[free_slot] <= req_wdata;

                req_accept <= 1'b1;
            end
            else if (req_valid && !req_ready) begin
                protocol_error <= 1'b1;
            end

            // Accept a response and complete its transaction
            if (rsp_valid && rsp_ready) begin
                txn_valid[match_slot] <= 1'b0;

                completion_valid <= 1'b1;
                completion_txn_id <= rsp_txn_id;
                completion_write <= txn_write[match_slot];
                completion_rdata <= rsp_rdata;
                completion_error <= rsp_error;
            end
            else if (rsp_valid && !rsp_ready) begin
                protocol_error <= 1'b1;
            end

            // Update outstanding transaction count
            case ({req_valid && req_ready,
                   rsp_valid && rsp_ready})
                2'b10: outstanding_count <= outstanding_count + 1'b1;
                2'b01: outstanding_count <= outstanding_count - 1'b1;
                default: outstanding_count <= outstanding_count;
            endcase
        end
    end

endmodule

