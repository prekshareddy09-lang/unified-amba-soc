
module unified_amba_soc_top (
    input logic ACLK,
    input logic ARESETn,

    // AXI4 master request
    input logic axi_start,
    input logic axi_write,
    input logic [31:0] axi_addr,
    input logic [127:0] axi_wburst_data,
    input logic [15:0] axi_wburst_strb,
    input logic [1:0] axi_burst_len,
    input logic axi_rready_enable,
    output logic [127:0] axi_rburst_data,
    output logic axi_done,
    output logic axi_error,

    // AHB-Lite master request
    input logic ahb_start,
    input logic ahb_write,
    input logic [31:0] ahb_addr,
    input logic [31:0] ahb_wdata,
    input logic [2:0] ahb_size,
    output logic [31:0] ahb_rdata,
    output logic ahb_done,
    output logic ahb_error,

    // ACE coherency interface
    input logic ace_cpu_req_valid,
    input logic ace_cpu_req_write,
    input logic [31:0] ace_cpu_wdata,
    input logic [31:0] ace_memory_rdata,
    input logic ace_snoop_valid,
    input logic [1:0] ace_snoop_op,
    output logic ace_cpu_req_ready,
    output logic ace_cpu_resp_valid,
    output logic [31:0] ace_cpu_rdata,
    output logic ace_snoop_ready,
    output logic ace_snoop_resp_valid,
    output logic [31:0] ace_snoop_data,
    output logic ace_snoop_dirty,
    output logic ace_memory_writeback,
    output logic [1:0] ace_cache_state,
    output logic [31:0] ace_cache_data,

    // CHI request interface
    input logic chi_req_valid,
    input logic [3:0] chi_req_txn_id,
    input logic chi_req_write,
    input logic [31:0] chi_req_addr,
    input logic [31:0] chi_req_wdata,
    output logic chi_req_ready,
    output logic chi_req_accept,

    // CHI response interface
    input logic chi_rsp_valid,
    input logic [3:0] chi_rsp_txn_id,
    input logic [31:0] chi_rsp_rdata,
    input logic chi_rsp_error,
    output logic chi_rsp_ready,

    // CHI completion/status
    output logic chi_completion_valid,
    output logic [3:0] chi_completion_txn_id,
    output logic chi_completion_write,
    output logic [31:0] chi_completion_rdata,
    output logic chi_completion_error,
    output logic [2:0] chi_outstanding_count,
    output logic chi_protocol_error
);

    // =====================================================
    // AXI4 INTERNAL CHANNELS
    // =====================================================

    logic [31:0] AWADDR;
    logic [7:0] AWLEN;
    logic [2:0] AWSIZE;
    logic [1:0] AWBURST;
    logic AWVALID, AWREADY;

    logic [31:0] WDATA;
    logic [3:0] WSTRB;
    logic WLAST, WVALID, WREADY;

    logic [1:0] BRESP;
    logic BVALID, BREADY;

    logic [31:0] ARADDR;
    logic [7:0] ARLEN;
    logic [2:0] ARSIZE;
    logic [1:0] ARBURST;
    logic ARVALID, ARREADY;

    logic [31:0] RDATA;
    logic [1:0] RRESP;
    logic RLAST, RVALID, RREADY;

    // =====================================================
    // AXI4 MASTER
    // =====================================================

    axi4_master u_axi4_master (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .start(axi_start),
        .write(axi_write),
        .addr(axi_addr),
        .wburst_data(axi_wburst_data),
        .wburst_strb(axi_wburst_strb),
        .burst_len(axi_burst_len),

        .rburst_data(axi_rburst_data),
        .done(axi_done),
        .error(axi_error),

        .AWADDR(AWADDR),
        .AWLEN(AWLEN),
        .AWSIZE(AWSIZE),
        .AWBURST(AWBURST),
        .AWVALID(AWVALID),
        .AWREADY(AWREADY),

        .WDATA(WDATA),
        .WSTRB(WSTRB),
        .WLAST(WLAST),
        .WVALID(WVALID),
        .WREADY(WREADY),

        .BRESP(BRESP),
        .BVALID(BVALID),
        .BREADY(BREADY),

        .ARADDR(ARADDR),
        .ARLEN(ARLEN),
        .ARSIZE(ARSIZE),
        .ARBURST(ARBURST),
        .ARVALID(ARVALID),
        .ARREADY(ARREADY),

        .RDATA(RDATA),
        .RRESP(RRESP),
        .RLAST(RLAST),
        .RVALID(RVALID),
        .RREADY(RREADY),

        .rready_enable(axi_rready_enable)
    );

    // =====================================================
    // AXI4 MEMORY SLAVE
    // =====================================================

    axi4_slave u_axi4_slave (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .AWADDR(AWADDR),
        .AWLEN(AWLEN),
        .AWSIZE(AWSIZE),
        .AWBURST(AWBURST),
        .AWVALID(AWVALID),
        .AWREADY(AWREADY),

        .WDATA(WDATA),
        .WSTRB(WSTRB),
        .WLAST(WLAST),
        .WVALID(WVALID),
        .WREADY(WREADY),
        .wready_enable(1'b1),

        .BRESP(BRESP),
        .BVALID(BVALID),
        .BREADY(BREADY),

        .ARADDR(ARADDR),
        .ARLEN(ARLEN),
        .ARSIZE(ARSIZE),
        .ARBURST(ARBURST),
        .ARVALID(ARVALID),
        .ARREADY(ARREADY),

        .RDATA(RDATA),
        .RRESP(RRESP),
        .RLAST(RLAST),
        .RVALID(RVALID),
        .RREADY(RREADY)
    );

    // =====================================================
    // AHB-LITE INTERNAL BUS
    // =====================================================

    logic [31:0] HADDR;
    logic [1:0] HTRANS;
    logic HWRITE;
    logic [2:0] HSIZE;
    logic [2:0] HBURST;
    logic [3:0] HPROT;
    logic [31:0] HWDATA;
    logic [31:0] HRDATA;
    logic HREADY;
    logic HRESP;

    // =====================================================
    // AHB-LITE MASTER
    // =====================================================

    ahb_lite_master u_ahb_master (
        .HCLK(ACLK),
        .HRESETn(ARESETn),

        .start(ahb_start),
        .write(ahb_write),
        .addr(ahb_addr),
        .wdata(ahb_wdata),
        .size(ahb_size),

        .rdata(ahb_rdata),
        .done(ahb_done),
        .error(ahb_error),

        .HADDR(HADDR),
        .HTRANS(HTRANS),
        .HWRITE(HWRITE),
        .HSIZE(HSIZE),
        .HBURST(HBURST),
        .HPROT(HPROT),
        .HWDATA(HWDATA),

        .HRDATA(HRDATA),
        .HREADY(HREADY),
        .HRESP(HRESP)
    );

    // =====================================================
    // AHB-LITE MEMORY SLAVE
    // =====================================================

    ahb_lite_slave u_ahb_slave (
        .HCLK(ACLK),
        .HRESETn(ARESETn),

        .HADDR(HADDR),
        .HTRANS(HTRANS),
        .HWRITE(HWRITE),
        .HSIZE(HSIZE),
        .HWDATA(HWDATA),

        .HRDATA(HRDATA),
        .HREADY(HREADY),
        .HRESP(HRESP)
    );

    // =====================================================
    // ACE COHERENCY CONTROLLER
    // =====================================================

    ace_coherency_controller u_ace_controller (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .cpu_req_valid(ace_cpu_req_valid),
        .cpu_req_write(ace_cpu_req_write),
        .cpu_wdata(ace_cpu_wdata),
        .memory_rdata(ace_memory_rdata),

        .cpu_req_ready(ace_cpu_req_ready),
        .cpu_resp_valid(ace_cpu_resp_valid),
        .cpu_rdata(ace_cpu_rdata),

        .snoop_valid(ace_snoop_valid),
        .snoop_op(ace_snoop_op),

        .snoop_ready(ace_snoop_ready),
        .snoop_resp_valid(ace_snoop_resp_valid),
        .snoop_data(ace_snoop_data),
        .snoop_dirty(ace_snoop_dirty),

        .memory_writeback(ace_memory_writeback),
        .cache_state(ace_cache_state),
        .cache_data(ace_cache_data)
    );

    // =====================================================
    // CHI TRANSACTION CONTROLLER
    // =====================================================

    chi_transaction_controller #(
        .ID_WIDTH(4),
        .DATA_WIDTH(32),
        .MAX_TXN(4)
    ) u_chi_controller (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .req_valid(chi_req_valid),
        .req_ready(chi_req_ready),
        .req_txn_id(chi_req_txn_id),
        .req_write(chi_req_write),
        .req_addr(chi_req_addr),
        .req_wdata(chi_req_wdata),
        .req_accept(chi_req_accept),

        .rsp_valid(chi_rsp_valid),
        .rsp_ready(chi_rsp_ready),
        .rsp_txn_id(chi_rsp_txn_id),
        .rsp_rdata(chi_rsp_rdata),
        .rsp_error(chi_rsp_error),

        .completion_valid(chi_completion_valid),
        .completion_txn_id(chi_completion_txn_id),
        .completion_write(chi_completion_write),
        .completion_rdata(chi_completion_rdata),
        .completion_error(chi_completion_error),

        .outstanding_count(chi_outstanding_count),
        .protocol_error(chi_protocol_error)
    );

endmodule

