
`timescale 1ns/1ps

module unified_amba_peripheral_subsystem (
    input logic ACLK,
    input logic ARESETn,

    // ==========================================
    // AXI4 INPUT INTERFACE
    // ==========================================
    input logic [31:0] AXI_AWADDR,
    input logic [7:0] AXI_AWLEN,
    input logic [2:0] AXI_AWSIZE,
    input logic [1:0] AXI_AWBURST,
    input logic AXI_AWVALID,
    output logic AXI_AWREADY,

    input logic [31:0] AXI_WDATA,
    input logic [3:0] AXI_WSTRB,
    input logic AXI_WLAST,
    input logic AXI_WVALID,
    output logic AXI_WREADY,

    output logic [1:0] AXI_BRESP,
    output logic AXI_BVALID,
    input logic AXI_BREADY,

    input logic [31:0] AXI_ARADDR,
    input logic [7:0] AXI_ARLEN,
    input logic [2:0] AXI_ARSIZE,
    input logic [1:0] AXI_ARBURST,
    input logic AXI_ARVALID,
    output logic AXI_ARREADY,

    output logic [31:0] AXI_RDATA,
    output logic [1:0] AXI_RRESP,
    output logic AXI_RLAST,
    output logic AXI_RVALID,
    input logic AXI_RREADY,

    // ==========================================
    // AHB-LITE INPUT INTERFACE
    // ==========================================
    input logic [31:0] AHB_HADDR,
    input logic [1:0] AHB_HTRANS,
    input logic AHB_HWRITE,
    input logic [2:0] AHB_HSIZE,
    input logic [2:0] AHB_HBURST,
    input logic AHB_HSEL,
    input logic AHB_HREADY,
    input logic [31:0] AHB_HWDATA,

    output logic [31:0] AHB_HRDATA,
    output logic AHB_HREADYOUT,
    output logic AHB_HRESP
);

    // ==========================================
    // AXI4-TO-APB4 INTERNAL SIGNALS
    // ==========================================

    logic axi_psel;
    logic axi_penable;
    logic axi_pwrite;
    logic [31:0] axi_paddr;
    logic [31:0] axi_pwdata;
    logic [3:0] axi_pstrb;

    logic [31:0] axi_prdata;
    logic axi_pready;
    logic axi_pslverr;

    // ==========================================
    // AHB-LITE-TO-APB4 INTERNAL SIGNALS
    // ==========================================

    logic ahb_psel;
    logic ahb_penable;
    logic ahb_pwrite;
    logic [31:0] ahb_paddr;
    logic [31:0] ahb_pwdata;
    logic [3:0] ahb_pstrb;

    logic [31:0] ahb_prdata;
    logic ahb_pready;
    logic ahb_pslverr;

    // ==========================================
    // AXI4-TO-APB4 BRIDGE
    // ==========================================

    axi4_to_apb4_bridge u_axi4_to_apb4_bridge (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .AWADDR(AXI_AWADDR),
        .AWLEN(AXI_AWLEN),
        .AWSIZE(AXI_AWSIZE),
        .AWBURST(AXI_AWBURST),
        .AWVALID(AXI_AWVALID),
        .AWREADY(AXI_AWREADY),

        .WDATA(AXI_WDATA),
        .WSTRB(AXI_WSTRB),
        .WLAST(AXI_WLAST),
        .WVALID(AXI_WVALID),
        .WREADY(AXI_WREADY),

        .BRESP(AXI_BRESP),
        .BVALID(AXI_BVALID),
        .BREADY(AXI_BREADY),

        .ARADDR(AXI_ARADDR),
        .ARLEN(AXI_ARLEN),
        .ARSIZE(AXI_ARSIZE),
        .ARBURST(AXI_ARBURST),
        .ARVALID(AXI_ARVALID),
        .ARREADY(AXI_ARREADY),

        .RDATA(AXI_RDATA),
        .RRESP(AXI_RRESP),
        .RLAST(AXI_RLAST),
        .RVALID(AXI_RVALID),
        .RREADY(AXI_RREADY),

        .PSEL(axi_psel),
        .PENABLE(axi_penable),
        .PWRITE(axi_pwrite),
        .PADDR(axi_paddr),
        .PWDATA(axi_pwdata),
        .PSTRB(axi_pstrb),

        .PRDATA(axi_prdata),
        .PREADY(axi_pready),
        .PSLVERR(axi_pslverr)
    );

    // ==========================================
    // AXI APB4 PERIPHERAL
    // ==========================================

    apb4_slave u_axi_apb4_slave (
        .PCLK(ACLK),
        .PRESETn(ARESETn),

        .PSEL(axi_psel),
        .PENABLE(axi_penable),
        .PWRITE(axi_pwrite),
        .PADDR(axi_paddr),
        .PWDATA(axi_pwdata),
        .PSTRB(axi_pstrb),

        .PRDATA(axi_prdata),
        .PREADY(axi_pready),
        .PSLVERR(axi_pslverr)
    );

    // ==========================================
    // AHB-LITE-TO-APB4 BRIDGE
    // ==========================================

    ahb_lite_to_apb4_bridge u_ahb_lite_to_apb4_bridge (
        .HCLK(ACLK),
        .HRESETn(ARESETn),

        .HADDR(AHB_HADDR),
        .HTRANS(AHB_HTRANS),
        .HWRITE(AHB_HWRITE),
        .HSIZE(AHB_HSIZE),
        .HBURST(AHB_HBURST),
        .HSEL(AHB_HSEL),
        .HREADY(AHB_HREADY),
        .HWDATA(AHB_HWDATA),

        .HRDATA(AHB_HRDATA),
        .HREADYOUT(AHB_HREADYOUT),
        .HRESP(AHB_HRESP),

        .PSEL(ahb_psel),
        .PENABLE(ahb_penable),
        .PWRITE(ahb_pwrite),
        .PADDR(ahb_paddr),
        .PWDATA(ahb_pwdata),
        .PSTRB(ahb_pstrb),

        .PRDATA(ahb_prdata),
        .PREADY(ahb_pready),
        .PSLVERR(ahb_pslverr)
    );

    // ==========================================
    // AHB APB4 PERIPHERAL
    // ==========================================

    apb4_slave u_ahb_apb4_slave (
        .PCLK(ACLK),
        .PRESETn(ARESETn),

        .PSEL(ahb_psel),
        .PENABLE(ahb_penable),
        .PWRITE(ahb_pwrite),
        .PADDR(ahb_paddr),
        .PWDATA(ahb_pwdata),
        .PSTRB(ahb_pstrb),

        .PRDATA(ahb_prdata),
        .PREADY(ahb_pready),
        .PSLVERR(ahb_pslverr)
    );

endmodule

