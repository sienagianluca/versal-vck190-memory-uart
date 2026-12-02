`timescale 1ns/1ps

module tb_axi_uart;
    localparam logic [31:0] BASE = 32'h4000_0000;
    localparam int BURST_BEATS = 16;
    localparam int WORDS = 1024;
    localparam time UART_BIT = 8680ns;
    localparam logic [143:0] UART_TEXT = {"W=00001", 8'h0d, 8'h0a,
                                        "W=00017", 8'h0d, 8'h0a};

    logic clk = 0;
    logic resetn = 0;
    logic init_txn = 0;
    logic corrupt_read = 0;
    always #5ns clk = ~clk;

    wire done, error, tx;
    wire [31:0] awaddr, wdata, araddr, rdata;
    wire [7:0] awlen, arlen;
    wire [2:0] awsize, arsize;
    wire [1:0] awburst, arburst;
    wire [3:0] wstrb;
    wire awvalid, wvalid, wlast, bready, arvalid, rready;
    wire awready, wready, arready, rvalid, rlast;
    logic bvalid = 0;

    custom_axi_uart_master #(
        .C_M00_AXI_TARGET_SLAVE_BASE_ADDR(BASE),
        .C_M00_AXI_BURST_LEN(BURST_BEATS),
        .C_M00_AXI_BUSER_WIDTH(1),
        .C_M00_AXI_RUSER_WIDTH(1)
    ) dut (
        .uart_tx(tx),
        .m00_axi_aclk(clk), .m00_axi_aresetn(resetn),
        .m00_axi_init_axi_txn(init_txn), .m00_axi_txn_done(done), .m00_axi_error(error),
        .m00_axi_awaddr(awaddr), .m00_axi_awlen(awlen),
        .m00_axi_awsize(awsize), .m00_axi_awburst(awburst),
        .m00_axi_awvalid(awvalid), .m00_axi_awready(awready),
        .m00_axi_wdata(wdata), .m00_axi_wstrb(wstrb), .m00_axi_wlast(wlast),
        .m00_axi_wvalid(wvalid), .m00_axi_wready(wready),
        .m00_axi_bid(1'b0), .m00_axi_bresp(2'b00), .m00_axi_buser(1'b0),
        .m00_axi_bvalid(bvalid), .m00_axi_bready(bready),
        .m00_axi_araddr(araddr), .m00_axi_arlen(arlen),
        .m00_axi_arsize(arsize), .m00_axi_arburst(arburst),
        .m00_axi_arvalid(arvalid), .m00_axi_arready(arready),
        .m00_axi_rid(1'b0), .m00_axi_rdata(rdata), .m00_axi_rresp(2'b00),
        .m00_axi_rlast(rlast), .m00_axi_ruser(1'b0),
        .m00_axi_rvalid(rvalid), .m00_axi_rready(rready)
    );

    logic [31:0] ram [WORDS];
    int cycle = 0;
    int write_base = 0, write_left = 0;
    int read_word = 0, read_left = 0;
    int final_b_delay = 0;
    int aw_count = 0, ar_count = 0, w_count = 0, r_count = 0, b_count = 0;
    int stalled_write_cycles = 0;
    wire take_aw = awvalid && awready;
    wire take_w = wvalid && wready;

    // One outstanding burst per direction. Accept AW and W together, and
    // stall W every fourth clock. Delay the final B response by eight clocks.
    assign awready = resetn && write_left == 0 && !bvalid && final_b_delay == 0;
    assign wready = resetn && (write_left > 0 || take_aw) && cycle % 4 != 0;
    assign arready = resetn && read_left == 0;
    assign rvalid = read_left > 0;
    assign rlast = read_left == 1;
    assign rdata = rvalid ? ram[read_word] ^ (corrupt_read && read_word == WORDS - 1 ? 32'd1 : 32'd0)
                          : 32'd0;

    always @(posedge clk) begin
        if (!resetn) begin
            cycle <= 0;
            write_base <= 0;
            write_left <= 0;
            read_word <= 0;
            read_left <= 0;
            aw_count <= 0;
            ar_count <= 0;
            w_count <= 0;
            r_count <= 0;
            b_count <= 0;
            stalled_write_cycles <= 0;
            bvalid <= 0;
            final_b_delay <= 0;
        end else begin
            cycle <= cycle + 1;
            if (final_b_delay > 0) begin
                final_b_delay <= final_b_delay - 1;
                if (final_b_delay == 1)
                    bvalid <= 1;
            end
            if (wvalid && !wready)
                stalled_write_cycles <= stalled_write_cycles + 1;
            if (bvalid && bready) begin
                b_count <= b_count + 1;
                bvalid <= 0;
            end
            if (take_aw) begin
                if (awaddr !== BASE + 4 * BURST_BEATS * aw_count
                    || awlen !== BURST_BEATS - 1 || awsize !== 3'd2 || awburst !== 2'b01)
                    $fatal(1, "Invalid AW burst at address %h (%0d)", awaddr, aw_count);
                aw_count <= aw_count + 1;
                write_base <= (awaddr - BASE) / 4;
                write_left <= BURST_BEATS;
            end
            if (take_w) begin
                if (w_count >= WORDS || wdata !== w_count + 1 || wstrb !== 4'hf
                    || wlast !== (w_count % BURST_BEATS == BURST_BEATS - 1))
                    $fatal(1, "Invalid W beat %0d, data=%h, last=%b", w_count, wdata, wlast);
                if (take_aw) begin
                    ram[(awaddr - BASE) / 4] <= wdata;
                    write_base <= (awaddr - BASE) / 4 + 1;
                    write_left <= BURST_BEATS - 1;
                end else begin
                    ram[write_base] <= wdata;
                    write_base <= write_base + 1;
                    write_left <= write_left - 1;
                end
                w_count <= w_count + 1;
                if (wlast) begin
                    if (w_count == WORDS - 1)
                        final_b_delay <= 8;
                    else
                        bvalid <= 1;
                end
            end
            if (arvalid && arready) begin
                if (b_count != WORDS / BURST_BEATS)
                    $fatal(1, "Read issued before all write responses were accepted");
                if (araddr !== BASE + 4 * BURST_BEATS * ar_count
                    || arlen !== BURST_BEATS - 1 || arsize !== 3'd2 || arburst !== 2'b01)
                    $fatal(1, "Invalid AR burst at address %h (%0d)", araddr, ar_count);
                ar_count <= ar_count + 1;
                read_word <= (araddr - BASE) / 4;
                read_left <= BURST_BEATS;
            end
            if (rvalid && rready) begin
                if (r_count >= WORDS || ram[read_word] !== r_count + 1
                    || rlast !== (r_count % BURST_BEATS == BURST_BEATS - 1))
                    $fatal(1, "Invalid RAM readback at beat %0d", r_count);
                read_word <= read_word + 1;
                read_left <= read_left - 1;
                r_count <= r_count + 1;
            end
        end
    end

    task automatic run_axi(input bit inject_error);
        resetn = 0;
        corrupt_read = inject_error;
        repeat (6) @(negedge clk);
        resetn = 1;
        repeat (3) @(negedge clk);
        init_txn = 1;
        @(negedge clk);
        init_txn = 0;

        wait (done === 1'b1);
        @(negedge clk);
        if (error !== inject_error || aw_count != WORDS / BURST_BEATS
            || ar_count != WORDS / BURST_BEATS || b_count != WORDS / BURST_BEATS
            || w_count != WORDS || r_count != WORDS || stalled_write_cycles == 0)
            $fatal(1, "Unexpected AXI result: error=%b, AW=%0d B=%0d AR=%0d W=%0d R=%0d",
                   error, aw_count, b_count, ar_count, w_count, r_count);
        $display("PASS AXI: %0d write and read beats, %0d W stall cycles, ERROR=%b",
                 w_count, stalled_write_cycles, error);
    endtask

    bit uart_verified = 0;
    initial begin : monitor_uart
        logic [7:0] received;
        wait (resetn == 1);
        for (int n = 0; n < 18; n++) begin
            @(negedge tx);
            #(UART_BIT / 2);
            if (tx !== 1'b0)
                $fatal(1, "UART start bit was not low");
            for (int i = 0; i < 8; i++) begin
                #UART_BIT;
                received[i] = tx;
            end
            #UART_BIT;
            if (tx !== 1'b1 || received !== UART_TEXT[143 - 8*n -: 8])
                $fatal(1, "UART byte %0d: expected %h, received %h",
                       n, UART_TEXT[143 - 8*n -: 8], received);
        end
        uart_verified = 1;
        $display("PASS UART 115200 8N1: W=00001 and W=00017");
    end

    initial begin
        run_axi(0);
        wait (uart_verified);
        @(negedge clk);
        run_axi(1);
        $display("PASS tb_axi_uart");
        $finish;
    end

    initial begin
        #3ms;
        $fatal(1, "Test timed out");
    end
endmodule
