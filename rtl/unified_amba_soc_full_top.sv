
`timescale 1ns/1ps

module unified_amba_soc_full_top (
    input logic ACLK,
    input logic ARESETn,

    // =================================================
    // MAIN SOC: AXI4 MEMORY INTERFACE
    // =================================================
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

    // =================================================
    // MAIN SOC: AHB-LITE MEMORY INTERFACE
    // =================================================
    input logic ahb_start,
    input logic ahb_write,
    input logic [31:0] ahb_addr,
    input logic [31:0] ahb_wdata,
    input logic [2:0] ahb_size,
    output logic [31:0] ahb_rdata,
    output logic ahb_done,
    output logic ahb_error,

    // =================================================
    // ACE COHERENCY INTERFACE
    // =================================================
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

    // =================================================
    // CHI REQUEST INTERFACE
    // =================================================
    input logic chi_req_valid,
    input logic [3:0] chi_req_txn_id,
    input logic chi_req_write,
    input logic [31:0] chi_req_addr,
    input logic [31:0] chi_req_wdata,
    output logic chi_req_ready,
    output logic chi_req_accept,

    // =================================================
    // CHI RESPONSE INTERFACE
    // =================================================
    input logic chi_rsp_valid,
    input logic [3:0] chi_rsp_txn_id,
    input logic [31:0] chi_rsp_rdata,
    input logic chi_rsp_error,
    output logic chi_rsp_ready,

    // =================================================
    // CHI COMPLETION / STATUS
    // =================================================
    output logic chi_completion_valid,
    output logic [3:0] chi_completion_txn_id,
    output logic chi_completion_write,
    output logic [31:0] chi_completion_rdata,
    output logic chi_completion_error,
    output logic [2:0] chi_outstanding_count,
    output logic chi_protocol_error,

    // =================================================
    // PERIPHERAL SUBSYSTEM: AXI4 INPUT
    // =================================================
    input logic [31:0] periph_axi_awaddr,
    input logic [7:0] periph_axi_awlen,
    input logic [2:0] periph_axi_awsize,
    input logic [1:0] periph_axi_awburst,
    input logic periph_axi_awvalid,
    output logic periph_axi_awready,

    input logic [31:0] periph_axi_wdata,
    input logic [3:0] periph_axi_wstrb,
    input logic periph_axi_wlast,
    input logic periph_axi_wvalid,
    output logic periph_axi_wready,

    output logic [1:0] periph_axi_bresp,
    output logic periph_axi_bvalid,
    input logic periph_axi_bready,

    input logic [31:0] periph_axi_araddr,
    input logic [7:0] periph_axi_arlen,
    input logic [2:0] periph_axi_arsize,
    input logic [1:0] periph_axi_arburst,
    input logic periph_axi_arvalid,
    output logic periph_axi_arready,

    output logic [31:0] periph_axi_rdata,
    output logic [1:0] periph_axi_rresp,
    output logic periph_axi_rlast,
    output logic periph_axi_rvalid,
    input logic periph_axi_rready,

    // =================================================
    // PERIPHERAL SUBSYSTEM: AHB-LITE INPUT
    // =================================================
    input logic [31:0] periph_ahb_haddr,
    input logic [1:0] periph_ahb_htrans,
    input logic periph_ahb_hwrite,
    input logic [2:0] periph_ahb_hsize,
    input logic [2:0] periph_ahb_hburst,
    input logic periph_ahb_hsel,
    input logic periph_ahb_hready,
    input logic [31:0] periph_ahb_hwdata,

    output logic [31:0] periph_ahb_hrdata,
    output logic periph_ahb_hreadyout,
    output logic periph_ahb_hresp
);

    // =================================================
    // MAIN SOC SUBSYSTEM
    // =================================================

    unified_amba_soc_top u_unified_amba_soc_top (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        // AXI4 memory interface
        .axi_start(axi_start),
        .axi_write(axi_write),
        .axi_addr(axi_addr),
        .axi_wburst_data(axi_wburst_data),
        .axi_wburst_strb(axi_wburst_strb),
        .axi_burst_len(axi_burst_len),
        .axi_rready_enable(axi_rready_enable),
        .axi_rburst_data(axi_rburst_data),
        .axi_done(axi_done),
        .axi_error(axi_error),

        // AHB-Lite memory interface
        .ahb_start(ahb_start),
        .ahb_write(ahb_write),
        .ahb_addr(ahb_addr),
        .ahb_wdata(ahb_wdata),
        .ahb_size(ahb_size),
        .ahb_rdata(ahb_rdata),
        .ahb_done(ahb_done),
        .ahb_error(ahb_error),

        // ACE coherency
        .ace_cpu_req_valid(ace_cpu_req_valid),
        .ace_cpu_req_write(ace_cpu_req_write),
        .ace_cpu_wdata(ace_cpu_wdata),
        .ace_memory_rdata(ace_memory_rdata),
        .ace_snoop_valid(ace_snoop_valid),
        .ace_snoop_op(ace_snoop_op),
        .ace_cpu_req_ready(ace_cpu_req_ready),
        .ace_cpu_resp_valid(ace_cpu_resp_valid),
        .ace_cpu_rdata(ace_cpu_rdata),
        .ace_snoop_ready(ace_snoop_ready),
        .ace_snoop_resp_valid(ace_snoop_resp_valid),
        .ace_snoop_data(ace_snoop_data),
        .ace_snoop_dirty(ace_snoop_dirty),
        .ace_memory_writeback(ace_memory_writeback),
        .ace_cache_state(ace_cache_state),
        .ace_cache_data(ace_cache_data),

        // CHI request
        .chi_req_valid(chi_req_valid),
        .chi_req_txn_id(chi_req_txn_id),
        .chi_req_write(chi_req_write),
        .chi_req_addr(chi_req_addr),
        .chi_req_wdata(chi_req_wdata),
        .chi_req_ready(chi_req_ready),
        .chi_req_accept(chi_req_accept),

        // CHI response
        .chi_rsp_valid(chi_rsp_valid),
        .chi_rsp_txn_id(chi_rsp_txn_id),
        .chi_rsp_rdata(chi_rsp_rdata),
        .chi_rsp_error(chi_rsp_error),
        .chi_rsp_ready(chi_rsp_ready),

        // CHI completion/status
        .chi_completion_valid(chi_completion_valid),
        .chi_completion_txn_id(chi_completion_txn_id),
        .chi_completion_write(chi_completion_write),
        .chi_completion_rdata(chi_completion_rdata),
        .chi_completion_error(chi_completion_error),
        .chi_outstanding_count(chi_outstanding_count),
        .chi_protocol_error(chi_protocol_error)
    );

    // =================================================
    // PERIPHERAL SUBSYSTEM
    // =================================================

    unified_amba_peripheral_subsystem u_unified_amba_peripheral_subsystem (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        // AXI4 peripheral interface
        .AXI_AWADDR(periph_axi_awaddr),
        .AXI_AWLEN(periph_axi_awlen),
        .AXI_AWSIZE(periph_axi_awsize),
        .AXI_AWBURST(periph_axi_awburst),
        .AXI_AWVALID(periph_axi_awvalid),
        .AXI_AWREADY(periph_axi_awready),

        .AXI_WDATA(periph_axi_wdata),
        .AXI_WSTRB(periph_axi_wstrb),
        .AXI_WLAST(periph_axi_wlast),
        .AXI_WVALID(periph_axi_wvalid),
        .AXI_WREADY(periph_axi_wready),

        .AXI_BRESP(periph_axi_bresp),
        .AXI_BVALID(periph_axi_bvalid),
        .AXI_BREADY(periph_axi_bready),

        .AXI_ARADDR(periph_axi_araddr),
        .AXI_ARLEN(periph_axi_arlen),
        .AXI_ARSIZE(periph_axi_arsize),
        .AXI_ARBURST(periph_axi_arburst),
        .AXI_ARVALID(periph_axi_arvalid),
        .AXI_ARREADY(periph_axi_arready),

        .AXI_RDATA(periph_axi_rdata),
        .AXI_RRESP(periph_axi_rresp),
        .AXI_RLAST(periph_axi_rlast),
        .AXI_RVALID(periph_axi_rvalid),
        .AXI_RREADY(periph_axi_rready),

        // AHB-Lite peripheral interface
        .AHB_HADDR(periph_ahb_haddr),
        .AHB_HTRANS(periph_ahb_htrans),
        .AHB_HWRITE(periph_ahb_hwrite),
        .AHB_HSIZE(periph_ahb_hsize),
        .AHB_HBURST(periph_ahb_hburst),
        .AHB_HSEL(periph_ahb_hsel),
        .AHB_HREADY(periph_ahb_hready),
        .AHB_HWDATA(periph_ahb_hwdata),

        .AHB_HRDATA(periph_ahb_hrdata),
        .AHB_HREADYOUT(periph_ahb_hreadyout),
        .AHB_HRESP(periph_ahb_hresp)
    );

endmodule

