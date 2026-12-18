module axi4_backpressure_tb;

logic ACLK = 0;
logic ARESETn = 0;
always #5 ACLK = ~ACLK;

logic start, write;
logic [31:0] addr;
logic [127:0] wburst_data;
logic [15:0] wburst_strb;
logic [1:0] burst_len;

logic wready_enable_driver;
wire wready_enable = wready_enable_driver;

wire [127:0] rburst_data;
wire done, error;

wire [31:0] AWADDR, WDATA, ARADDR, RDATA;
wire [7:0] AWLEN, ARLEN;
wire [2:0] AWSIZE, ARSIZE;
wire [1:0] AWBURST, BRESP, ARBURST, RRESP;
wire AWVALID, AWREADY, WLAST, WVALID, WREADY;
wire BVALID, BREADY, ARVALID, ARREADY, RLAST, RVALID, RREADY;
wire [3:0] WSTRB;

integer stall_cycles = 0;
integer timeout_count;
integer passed = 0;

axi4_master master (
.ACLK(ACLK), .ARESETn(ARESETn),
.start(start), .write(write), .addr(addr),
.wburst_data(wburst_data), .wburst_strb(wburst_strb),
.burst_len(burst_len),
.rburst_data(rburst_data), .done(done), .error(error),

.AWADDR(AWADDR), .AWLEN(AWLEN), .AWSIZE(AWSIZE),
.AWBURST(AWBURST), .AWVALID(AWVALID), .AWREADY(AWREADY),

.WDATA(WDATA), .WSTRB(WSTRB), .WLAST(WLAST),
.WVALID(WVALID), .WREADY(WREADY),

.BRESP(BRESP), .BVALID(BVALID), .BREADY(BREADY),

.ARADDR(ARADDR), .ARLEN(ARLEN), .ARSIZE(ARSIZE),
.ARBURST(ARBURST), .ARVALID(ARVALID), .ARREADY(ARREADY),

.RDATA(RDATA), .RRESP(RRESP), .RLAST(RLAST),
.RVALID(RVALID), .RREADY(RREADY),

.rready_enable(1'b1)
);

axi4_slave slave (
.ACLK(ACLK), .ARESETn(ARESETn),

.AWADDR(AWADDR), .AWLEN(AWLEN), .AWSIZE(AWSIZE),
.AWBURST(AWBURST), .AWVALID(AWVALID), .AWREADY(AWREADY),

.WDATA(WDATA), .WSTRB(WSTRB), .WLAST(WLAST),
.WVALID(WVALID), .WREADY(WREADY),
.wready_enable(wready_enable),

.BRESP(BRESP), .BVALID(BVALID), .BREADY(BREADY),

.ARADDR(ARADDR), .ARLEN(ARLEN), .ARSIZE(ARSIZE),
.ARBURST(ARBURST), .ARVALID(ARVALID), .ARREADY(ARREADY),

.RDATA(RDATA), .RRESP(RRESP), .RLAST(RLAST),
.RVALID(RVALID), .RREADY(RREADY)
);

initial begin
$dumpfile("sim/waves/axi4_backpressure_wave.vcd");
$dumpvars(0, axi4_backpressure_tb);

start = 0;
write = 1;
addr = 32'h00000030;
wburst_data = 128'h44444444_33333333_22222222_11111111;
wburst_strb = 16'hFFFF;
burst_len = 2'd3;
wready_enable_driver = 0;

repeat (3) @(negedge ACLK);
ARESETn = 1;

@(negedge ACLK);
start = 1;
@(negedge ACLK);
start = 0;

wait (WVALID === 1'b1);

$display("");
$display("TEST: WRITE DATA BACKPRESSURE");

repeat (3) begin
@(posedge ACLK);
#1;

if (WVALID !== 1'b1 ||
WREADY !== 1'b0 ||
WDATA !== 32'h11111111 ||
WSTRB !== 4'b1111 ||
WLAST !== 1'b0) begin
$display("FAIL: Write backpressure stability check");
$display("WVALID=%b WREADY=%b WDATA=%h",
WVALID, WREADY, WDATA);
$finish;
end

stall_cycles = stall_cycles + 1;
$display("STALL %0d: WVALID=%b WREADY=%b WDATA=%h",
stall_cycles, WVALID, WREADY, WDATA);
end

@(negedge ACLK);
wready_enable_driver = 1;

$display("Backpressure released.");

timeout_count = 0;
while (done !== 1'b1 && timeout_count < 60) begin
@(negedge ACLK);
timeout_count = timeout_count + 1;
end

if (done !== 1'b1) begin
            $display("FAIL: Write transaction timeout");
            $finish;
        end

if (error !== 1'b0) begin
            $display("FAIL: Write response error");
            $finish;
        end

if (stall_cycles == 3) begin
            passed = 1;
            $display("TEST: PASS");
            $display("WVALID remained HIGH during backpressure.");
            $display("WREADY remained LOW for three cycles.");
            $display("WDATA, WSTRB and WLAST remained stable.");
            $display("Four-beat write completed successfully.");
        end

$display("");
        $display("========================================");
        $display("WRITE BACKPRESSURE TESTS PASSED: %0d / 1", passed);
        $display("========================================");

#20;
        $finish;
    end

endmodule
