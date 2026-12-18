
`timescale 1ns/1ps

module axi4_protocol_assertions (
    input logic ACLK,
    input logic ARESETn,

    // Write address channel
    input logic AWVALID,
    input logic AWREADY,
    input logic [7:0] AWLEN,

    // Write data channel
    input logic WVALID,
    input logic WREADY,
    input logic [31:0] WDATA,
    input logic [3:0] WSTRB,
    input logic WLAST,

    // Write response channel
    input logic BVALID,
    input logic BREADY,

    // Read address channel
    input logic ARVALID,
    input logic ARREADY,
    input logic [7:0] ARLEN,

    // Read data channel
    input logic RVALID,
    input logic RREADY,
    input logic [31:0] RDATA,
    input logic [1:0] RRESP,
    input logic RLAST
);

    // Previous-cycle stall tracking
    logic prev_aw_stall, prev_w_stall, prev_b_stall;
    logic prev_ar_stall, prev_r_stall;

    logic [7:0] prev_awlen, prev_arlen;
    logic [31:0] prev_wdata, prev_rdata;
    logic [3:0] prev_wstrb;
    logic prev_wlast, prev_rlast;
    logic [1:0] prev_rresp;

    // Burst tracking
    logic write_active, read_active;
    logic [7:0] expected_wlen, expected_rlen;
    logic [7:0] write_beat, read_beat;

    always @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            prev_aw_stall <= 1'b0;
            prev_w_stall  <= 1'b0;
            prev_b_stall  <= 1'b0;
            prev_ar_stall <= 1'b0;
            prev_r_stall  <= 1'b0;

            prev_awlen <= '0;
            prev_arlen <= '0;
            prev_wdata <= '0;
            prev_rdata <= '0;
            prev_wstrb <= '0;
            prev_wlast <= 1'b0;
            prev_rlast <= 1'b0;
            prev_rresp <= '0;

            write_active <= 1'b0;
            read_active  <= 1'b0;
            expected_wlen <= '0;
            expected_rlen <= '0;
            write_beat <= '0;
            read_beat  <= '0;
        end
        else begin

            // Check VALID stability after a stalled address/response.
            if (prev_aw_stall && (!AWVALID || AWLEN !== prev_awlen))
                $fatal(1, "AXI ASSERTION FAILED: AW channel changed while stalled");

            if (prev_ar_stall && (!ARVALID || ARLEN !== prev_arlen))
                $fatal(1, "AXI ASSERTION FAILED: AR channel changed while stalled");

            if (prev_b_stall && !BVALID)
                $fatal(1, "AXI ASSERTION FAILED: BVALID dropped while stalled");

            // Check write data stability during backpressure.
            if (prev_w_stall &&
                (!WVALID || WDATA !== prev_wdata ||
                 WSTRB !== prev_wstrb || WLAST !== prev_wlast))
                $fatal(1, "AXI ASSERTION FAILED: Write data changed while stalled");

            // Check read data stability during backpressure.
            if (prev_r_stall &&
                (!RVALID || RDATA !== prev_rdata ||
                 RRESP !== prev_rresp || RLAST !== prev_rlast))
                $fatal(1, "AXI ASSERTION FAILED: Read data changed while stalled");

            // Remember current stall conditions and payloads.
            prev_aw_stall <= AWVALID && !AWREADY;
            prev_ar_stall <= ARVALID && !ARREADY;
            prev_w_stall  <= WVALID && !WREADY;
            prev_b_stall  <= BVALID && !BREADY;
            prev_r_stall  <= RVALID && !RREADY;

            prev_awlen <= AWLEN;
            prev_arlen <= ARLEN;
            prev_wdata <= WDATA;
            prev_wstrb <= WSTRB;
            prev_wlast <= WLAST;
            prev_rdata <= RDATA;
            prev_rresp <= RRESP;
            prev_rlast <= RLAST;

            // Capture accepted write address and expected burst length.
            if (AWVALID && AWREADY) begin
                if (write_active)
                    $fatal(1, "AXI ASSERTION FAILED: Overlapping write address");

                write_active <= 1'b1;
                expected_wlen <= AWLEN;
                write_beat <= 0;
            end

            // Check WLAST against the accepted write burst length.
            if (WVALID && WREADY) begin
                if (!write_active)
                    $fatal(1, "AXI ASSERTION FAILED: Write data without accepted address");

                if (WLAST !== (write_beat == expected_wlen))
                    $fatal(1, "AXI ASSERTION FAILED: WLAST at incorrect beat");

                if (write_beat == expected_wlen)
                    write_active <= 1'b0;
                else
                    write_beat <= write_beat + 1'b1;
            end

            // Capture accepted read address and expected burst length.
            if (ARVALID && ARREADY) begin
                if (read_active)
                    $fatal(1, "AXI ASSERTION FAILED: Overlapping read address");

                read_active <= 1'b1;
                expected_rlen <= ARLEN;
                read_beat <= 0;
            end

            // Check RLAST against the accepted read burst length.
            if (RVALID && RREADY) begin
                if (!read_active)
                    $fatal(1, "AXI ASSERTION FAILED: Read data without accepted address");

                if (RLAST !== (read_beat == expected_rlen))
                    $fatal(1, "AXI ASSERTION FAILED: RLAST at incorrect beat");

                if (read_beat == expected_rlen)
                    read_active <= 1'b0;
                else
                    read_beat <= read_beat + 1'b1;
            end
        end
    end

endmodule

