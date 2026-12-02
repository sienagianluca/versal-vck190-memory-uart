`timescale 1 ns / 1 ps

module axi_counter_master #
(
    parameter C_M_TARGET_SLAVE_BASE_ADDR = 64'h40000000,
    parameter integer C_M_AXI_BURST_LEN  = 16,
    parameter integer C_M_AXI_ID_WIDTH   = 1,
    parameter integer C_M_AXI_ADDR_WIDTH = 64,
    parameter integer C_M_AXI_DATA_WIDTH = 64
)
(
    input wire INIT_AXI_TXN,
    output wire TXN_DONE,
    output wire ERROR,

    input wire m00_axi_aclk,
    input wire m00_axi_aresetn,

    // AXI WRITE ADDRESS CHANNEL
    output wire [C_M_AXI_ID_WIDTH-1 : 0]   m00_axi_awid,
    output wire [C_M_AXI_ADDR_WIDTH-1 : 0] m00_axi_awaddr,
    output wire [7 : 0]                    m00_axi_awlen,
    output wire [2 : 0]                    m00_axi_awsize,
    output wire [1 : 0]                    m00_axi_awburst,
    output wire                            m00_axi_awlock,
    output wire [3 : 0]                    m00_axi_awcache,
    output wire [2 : 0]                    m00_axi_awprot,
    output wire [3 : 0]                    m00_axi_awqos,
    output wire                            m00_axi_awvalid,
    input  wire                            m00_axi_awready,

    // AXI WRITE DATA CHANNEL
    output wire [C_M_AXI_DATA_WIDTH-1 : 0]   m00_axi_wdata,
    output wire [C_M_AXI_DATA_WIDTH/8-1 : 0] m00_axi_wstrb,
    output wire                              m00_axi_wlast,
    output wire                              m00_axi_wvalid,
    input  wire                              m00_axi_wready,

    // AXI WRITE RESPONSE CHANNEL
    input  wire [C_M_AXI_ID_WIDTH-1 : 0] m00_axi_bid,
    input  wire [1 : 0]                  m00_axi_bresp,
    input  wire                          m00_axi_bvalid,
    output wire                          m00_axi_bready,

    // AXI READ ADDRESS CHANNEL
    output wire [C_M_AXI_ID_WIDTH-1 : 0]   m00_axi_arid,
    output wire [C_M_AXI_ADDR_WIDTH-1 : 0] m00_axi_araddr,
    output wire [7 : 0]                    m00_axi_arlen,
    output wire [2 : 0]                    m00_axi_arsize,
    output wire [1 : 0]                    m00_axi_arburst,
    output wire                            m00_axi_arlock,
    output wire [3 : 0]                    m00_axi_arcache,
    output wire [2 : 0]                    m00_axi_arprot,
    output wire [3 : 0]                    m00_axi_arqos,
    output wire                            m00_axi_arvalid,
    input  wire                            m00_axi_arready,

    // AXI READ DATA CHANNEL
    input  wire [C_M_AXI_ID_WIDTH-1 : 0]   m00_axi_rid,
    input  wire [C_M_AXI_DATA_WIDTH-1 : 0] m00_axi_rdata,
    input  wire [1 : 0]                    m00_axi_rresp,
    input  wire                            m00_axi_rlast,
    input  wire                            m00_axi_rvalid,
    output wire                            m00_axi_rready
);

    wire [0:0] unused_awuser;
    wire [0:0] unused_wuser;
    wire [0:0] unused_aruser;

    axi_counter_master_master_full_v1_0_M00_AXI #(
        .C_M_TARGET_SLAVE_BASE_ADDR(C_M_TARGET_SLAVE_BASE_ADDR),
        .C_M_AXI_BURST_LEN(C_M_AXI_BURST_LEN),
        .C_M_AXI_ID_WIDTH(C_M_AXI_ID_WIDTH),
        .C_M_AXI_ADDR_WIDTH(C_M_AXI_ADDR_WIDTH),
        .C_M_AXI_DATA_WIDTH(C_M_AXI_DATA_WIDTH),

        // Manteniamo le user width a 1 per evitare bus a larghezza zero.
        .C_M_AXI_AWUSER_WIDTH(1),
        .C_M_AXI_ARUSER_WIDTH(1),
        .C_M_AXI_WUSER_WIDTH(1),
        .C_M_AXI_RUSER_WIDTH(1),
        .C_M_AXI_BUSER_WIDTH(1)
    ) inst_m00_axi (
        .INIT_AXI_TXN(INIT_AXI_TXN),
        .TXN_DONE(TXN_DONE),
        .ERROR(ERROR),

        .M_AXI_ACLK(m00_axi_aclk),
        .M_AXI_ARESETN(m00_axi_aresetn),

        // WRITE ADDRESS
        .M_AXI_AWID(m00_axi_awid),
        .M_AXI_AWADDR(m00_axi_awaddr),
        .M_AXI_AWLEN(m00_axi_awlen),
        .M_AXI_AWSIZE(m00_axi_awsize),
        .M_AXI_AWBURST(m00_axi_awburst),
        .M_AXI_AWLOCK(m00_axi_awlock),
        .M_AXI_AWCACHE(m00_axi_awcache),
        .M_AXI_AWPROT(m00_axi_awprot),
        .M_AXI_AWQOS(m00_axi_awqos),
        .M_AXI_AWUSER(unused_awuser),
        .M_AXI_AWVALID(m00_axi_awvalid),
        .M_AXI_AWREADY(m00_axi_awready),

        // WRITE DATA
        .M_AXI_WDATA(m00_axi_wdata),
        .M_AXI_WSTRB(m00_axi_wstrb),
        .M_AXI_WLAST(m00_axi_wlast),
        .M_AXI_WUSER(unused_wuser),
        .M_AXI_WVALID(m00_axi_wvalid),
        .M_AXI_WREADY(m00_axi_wready),

        // WRITE RESPONSE
        .M_AXI_BID(m00_axi_bid),
        .M_AXI_BRESP(m00_axi_bresp),
        .M_AXI_BUSER(1'b0),
        .M_AXI_BVALID(m00_axi_bvalid),
        .M_AXI_BREADY(m00_axi_bready),

        // READ ADDRESS
        .M_AXI_ARID(m00_axi_arid),
        .M_AXI_ARADDR(m00_axi_araddr),
        .M_AXI_ARLEN(m00_axi_arlen),
        .M_AXI_ARSIZE(m00_axi_arsize),
        .M_AXI_ARBURST(m00_axi_arburst),
        .M_AXI_ARLOCK(m00_axi_arlock),
        .M_AXI_ARCACHE(m00_axi_arcache),
        .M_AXI_ARPROT(m00_axi_arprot),
        .M_AXI_ARQOS(m00_axi_arqos),
        .M_AXI_ARUSER(unused_aruser),
        .M_AXI_ARVALID(m00_axi_arvalid),
        .M_AXI_ARREADY(m00_axi_arready),

        // READ DATA
        .M_AXI_RID(m00_axi_rid),
        .M_AXI_RDATA(m00_axi_rdata),
        .M_AXI_RRESP(m00_axi_rresp),
        .M_AXI_RLAST(m00_axi_rlast),
        .M_AXI_RUSER(1'b0),
        .M_AXI_RVALID(m00_axi_rvalid),
        .M_AXI_RREADY(m00_axi_rready)
    );

endmodule
