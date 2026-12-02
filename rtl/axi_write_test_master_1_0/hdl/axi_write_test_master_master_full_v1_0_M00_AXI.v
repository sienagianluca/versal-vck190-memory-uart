`timescale 1 ns / 1 ps

module axi_write_test_master_master_full_v1_0_M00_AXI #
(
    parameter C_M_TARGET_SLAVE_BASE_ADDR = 32'h40000000,
    parameter integer C_M_AXI_BURST_LEN  = 16,
    parameter integer C_M_AXI_ID_WIDTH   = 1,
    parameter integer C_M_AXI_ADDR_WIDTH = 32,
    parameter integer C_M_AXI_DATA_WIDTH = 32,
    parameter integer C_M_AXI_AWUSER_WIDTH = 0,
    parameter integer C_M_AXI_ARUSER_WIDTH = 0,
    parameter integer C_M_AXI_WUSER_WIDTH  = 0,
    parameter integer C_M_AXI_RUSER_WIDTH  = 0,
    parameter integer C_M_AXI_BUSER_WIDTH  = 0
)
(
    input  wire INIT_AXI_TXN,
    output wire TXN_DONE,
    output reg  ERROR,

    input  wire M_AXI_ACLK,
    input  wire M_AXI_ARESETN,

    output wire [C_M_AXI_ID_WIDTH-1 : 0]     M_AXI_AWID,
    output wire [C_M_AXI_ADDR_WIDTH-1 : 0]   M_AXI_AWADDR,
    output wire [7 : 0]                      M_AXI_AWLEN,
    output wire [2 : 0]                      M_AXI_AWSIZE,
    output wire [1 : 0]                      M_AXI_AWBURST,
    output wire                              M_AXI_AWLOCK,
    output wire [3 : 0]                      M_AXI_AWCACHE,
    output wire [2 : 0]                      M_AXI_AWPROT,
    output wire [3 : 0]                      M_AXI_AWQOS,
    output wire [C_M_AXI_AWUSER_WIDTH-1 : 0] M_AXI_AWUSER,
    output wire                              M_AXI_AWVALID,
    input  wire                              M_AXI_AWREADY,

    output wire [C_M_AXI_DATA_WIDTH-1 : 0]   M_AXI_WDATA,
    output wire [C_M_AXI_DATA_WIDTH/8-1 : 0] M_AXI_WSTRB,
    output wire                              M_AXI_WLAST,
    output wire [C_M_AXI_WUSER_WIDTH-1 : 0]  M_AXI_WUSER,
    output wire                              M_AXI_WVALID,
    input  wire                              M_AXI_WREADY,

    input  wire [C_M_AXI_ID_WIDTH-1 : 0]     M_AXI_BID,
    input  wire [1 : 0]                      M_AXI_BRESP,
    input  wire [C_M_AXI_BUSER_WIDTH-1 : 0]  M_AXI_BUSER,
    input  wire                              M_AXI_BVALID,
    output wire                              M_AXI_BREADY,

    output wire [C_M_AXI_ID_WIDTH-1 : 0]     M_AXI_ARID,
    output wire [C_M_AXI_ADDR_WIDTH-1 : 0]   M_AXI_ARADDR,
    output wire [7 : 0]                      M_AXI_ARLEN,
    output wire [2 : 0]                      M_AXI_ARSIZE,
    output wire [1 : 0]                      M_AXI_ARBURST,
    output wire                              M_AXI_ARLOCK,
    output wire [3 : 0]                      M_AXI_ARCACHE,
    output wire [2 : 0]                      M_AXI_ARPROT,
    output wire [3 : 0]                      M_AXI_ARQOS,
    output wire [C_M_AXI_ARUSER_WIDTH-1 : 0] M_AXI_ARUSER,
    output wire                              M_AXI_ARVALID,
    input  wire                              M_AXI_ARREADY,

    input  wire [C_M_AXI_ID_WIDTH-1 : 0]     M_AXI_RID,
    input  wire [C_M_AXI_DATA_WIDTH-1 : 0]   M_AXI_RDATA,
    input  wire [1 : 0]                      M_AXI_RRESP,
    input  wire                              M_AXI_RLAST,
    input  wire [C_M_AXI_RUSER_WIDTH-1 : 0]  M_AXI_RUSER,
    input  wire                              M_AXI_RVALID,
    output wire                              M_AXI_RREADY
);

    function integer clogb2(input integer bit_depth);
    begin
        for (clogb2 = 0; bit_depth > 0; clogb2 = clogb2 + 1)
            bit_depth = bit_depth >> 1;
    end
    endfunction

    localparam [2:0]
        ST_IDLE = 3'd0,
        ST_AW   = 3'd1,
        ST_W    = 3'd2,
        ST_DONE = 3'd3;

    reg [2:0] state;
    reg init_d1, init_d2;
    wire init_rise;

    reg awvalid_r;
    reg wvalid_r;
    reg wlast_r;
    reg bready_r;
    reg done_r;
    reg [7:0] beat_cnt;
    reg [C_M_AXI_DATA_WIDTH-1:0] wdata_r;

    assign init_rise = init_d1 & ~init_d2;

    // -----------------------------
    // AXI WRITE ADDRESS CHANNEL
    // -----------------------------
    assign M_AXI_AWID     = {C_M_AXI_ID_WIDTH{1'b0}};
    assign M_AXI_AWADDR   = C_M_TARGET_SLAVE_BASE_ADDR[C_M_AXI_ADDR_WIDTH-1:0];
    assign M_AXI_AWLEN    = C_M_AXI_BURST_LEN - 1;
    assign M_AXI_AWSIZE   = clogb2((C_M_AXI_DATA_WIDTH/8)-1);
    assign M_AXI_AWBURST  = 2'b01;       // INCR
    assign M_AXI_AWLOCK   = 1'b0;
    assign M_AXI_AWCACHE  = 4'b0010;
    assign M_AXI_AWPROT   = 3'b000;
    assign M_AXI_AWQOS    = 4'b0000;
    assign M_AXI_AWUSER   = {C_M_AXI_AWUSER_WIDTH{1'b0}};
    assign M_AXI_AWVALID  = awvalid_r;

    // -----------------------------
    // AXI WRITE DATA CHANNEL
    // -----------------------------
    assign M_AXI_WDATA    = wdata_r;
    assign M_AXI_WSTRB    = {(C_M_AXI_DATA_WIDTH/8){1'b1}};
    assign M_AXI_WLAST    = wlast_r;
    assign M_AXI_WUSER    = {C_M_AXI_WUSER_WIDTH{1'b0}};
    assign M_AXI_WVALID   = wvalid_r;

    // -----------------------------
    // AXI WRITE RESPONSE CHANNEL
    // Kept high during/after the burst. ERROR is optionally set if BRESP error is observed.
    // TXN_DONE in this debug version is asserted after the last write beat is accepted.
    // -----------------------------
    assign M_AXI_BREADY   = bready_r;

    // -----------------------------
    // AXI READ CHANNELS DISABLED
    // -----------------------------
    assign M_AXI_ARID     = {C_M_AXI_ID_WIDTH{1'b0}};
    assign M_AXI_ARADDR   = {C_M_AXI_ADDR_WIDTH{1'b0}};
    assign M_AXI_ARLEN    = 8'd0;
    assign M_AXI_ARSIZE   = clogb2((C_M_AXI_DATA_WIDTH/8)-1);
    assign M_AXI_ARBURST  = 2'b01;
    assign M_AXI_ARLOCK   = 1'b0;
    assign M_AXI_ARCACHE  = 4'b0010;
    assign M_AXI_ARPROT   = 3'b000;
    assign M_AXI_ARQOS    = 4'b0000;
    assign M_AXI_ARUSER   = {C_M_AXI_ARUSER_WIDTH{1'b0}};
    assign M_AXI_ARVALID  = 1'b0;
    assign M_AXI_RREADY   = 1'b0;

    assign TXN_DONE = done_r;

    always @(posedge M_AXI_ACLK) begin
        if (!M_AXI_ARESETN) begin
            init_d1 <= 1'b0;
            init_d2 <= 1'b0;
        end else begin
            init_d1 <= INIT_AXI_TXN;
            init_d2 <= init_d1;
        end
    end

    always @(posedge M_AXI_ACLK) begin
        if (!M_AXI_ARESETN) begin
            state     <= ST_IDLE;
            awvalid_r <= 1'b0;
            wvalid_r  <= 1'b0;
            wlast_r   <= 1'b0;
            bready_r  <= 1'b0;
            done_r    <= 1'b0;
            ERROR     <= 1'b0;
            beat_cnt  <= 8'd0;
            wdata_r   <= {{(C_M_AXI_DATA_WIDTH-8){1'b0}}, 8'h01};
        end else begin
            // Optional: if a write response is seen, latch BRESP error.
            if (M_AXI_BVALID && bready_r && M_AXI_BRESP[1]) begin
                ERROR <= 1'b1;
            end

            case (state)
                ST_IDLE: begin
                    awvalid_r <= 1'b0;
                    wvalid_r  <= 1'b0;
                    wlast_r   <= 1'b0;
                    bready_r  <= 1'b0;
                    beat_cnt  <= 8'd0;
                    wdata_r   <= {{(C_M_AXI_DATA_WIDTH-8){1'b0}}, 8'h01};

                    // Re-arm when INIT is low.
                    if (!INIT_AXI_TXN) begin
                        done_r <= 1'b0;
                        ERROR  <= 1'b0;
                    end

                    if (init_rise) begin
                        done_r    <= 1'b0;
                        ERROR     <= 1'b0;
                        awvalid_r <= 1'b1;
                        bready_r  <= 1'b1;
                        state     <= ST_AW;
                    end
                end

                ST_AW: begin
                    // Hold AWVALID until accepted.
                    if (awvalid_r && M_AXI_AWREADY) begin
                        awvalid_r <= 1'b0;
                        wvalid_r  <= 1'b1;
                        wlast_r   <= (C_M_AXI_BURST_LEN == 1);
                        beat_cnt  <= 8'd0;
                        state     <= ST_W;
                    end
                end

                ST_W: begin
                    // Hold WVALID until each beat is accepted. Advance only on WREADY.
                    if (wvalid_r && M_AXI_WREADY) begin
                        wdata_r <= wdata_r + 1'b1;

                        if (beat_cnt == C_M_AXI_BURST_LEN-1) begin
                            // Last beat accepted. For this debug/test master, declare done here.
                            wvalid_r <= 1'b0;
                            wlast_r  <= 1'b0;
                            done_r   <= 1'b1;
                            state    <= ST_DONE;
                        end else begin
                            beat_cnt <= beat_cnt + 1'b1;
                            wlast_r  <= (beat_cnt == C_M_AXI_BURST_LEN-2);
                        end
                    end
                end

                ST_DONE: begin
                    awvalid_r <= 1'b0;
                    wvalid_r  <= 1'b0;
                    wlast_r   <= 1'b0;
                    bready_r  <= 1'b1;
                    done_r    <= 1'b1;

                    // Return to idle when INIT is brought back low.
                    if (!INIT_AXI_TXN) begin
                        state <= ST_IDLE;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                end
            endcase
        end
    end

endmodule
