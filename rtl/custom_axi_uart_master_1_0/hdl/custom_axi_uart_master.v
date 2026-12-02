
`timescale 1 ns / 1 ps

	module custom_axi_uart_master #
	(
		// Users to add parameters here

		// User parameters ends
		// Do not modify the parameters beyond this line


		// Parameters of Axi Master Bus Interface M00_AXI
		parameter  C_M00_AXI_TARGET_SLAVE_BASE_ADDR	= 32'h40000000,
		parameter integer C_M00_AXI_BURST_LEN	= 16,
		parameter integer C_M00_AXI_ID_WIDTH	= 1,
		parameter integer C_M00_AXI_ADDR_WIDTH	= 32,
		parameter integer C_M00_AXI_DATA_WIDTH	= 32,
		parameter integer C_M00_AXI_AWUSER_WIDTH	= 0,
		parameter integer C_M00_AXI_ARUSER_WIDTH	= 0,
		parameter integer C_M00_AXI_WUSER_WIDTH	= 0,
		parameter integer C_M00_AXI_RUSER_WIDTH	= 0,
		parameter integer C_M00_AXI_BUSER_WIDTH	= 0
	)
	(
		// Users to add ports here
		
		output wire uart_tx,  // porta esterna del top

		// User ports ends
		// Do not modify the ports beyond this line


		// Ports of Axi Master Bus Interface M00_AXI 
		input wire  m00_axi_init_axi_txn,
		output wire  m00_axi_txn_done,
		output wire  m00_axi_error,
		input wire  m00_axi_aclk,
		input wire  m00_axi_aresetn,
		output wire [C_M00_AXI_ID_WIDTH-1 : 0] m00_axi_awid,
		output wire [C_M00_AXI_ADDR_WIDTH-1 : 0] m00_axi_awaddr,
		output wire [7 : 0] m00_axi_awlen,
		output wire [2 : 0] m00_axi_awsize,
		output wire [1 : 0] m00_axi_awburst,
		output wire  m00_axi_awlock,
		output wire [3 : 0] m00_axi_awcache,
		output wire [2 : 0] m00_axi_awprot,
		output wire [3 : 0] m00_axi_awqos,
		output wire [C_M00_AXI_AWUSER_WIDTH-1 : 0] m00_axi_awuser,
		output wire  m00_axi_awvalid,
		input wire  m00_axi_awready,
		output wire [C_M00_AXI_DATA_WIDTH-1 : 0] m00_axi_wdata,
		output wire [C_M00_AXI_DATA_WIDTH/8-1 : 0] m00_axi_wstrb,
		output wire  m00_axi_wlast,
		output wire [C_M00_AXI_WUSER_WIDTH-1 : 0] m00_axi_wuser,
		output wire  m00_axi_wvalid,
		input wire  m00_axi_wready,
		input wire [C_M00_AXI_ID_WIDTH-1 : 0] m00_axi_bid,
		input wire [1 : 0] m00_axi_bresp,
		input wire [C_M00_AXI_BUSER_WIDTH-1 : 0] m00_axi_buser,
		input wire  m00_axi_bvalid,
		output wire  m00_axi_bready,
		output wire [C_M00_AXI_ID_WIDTH-1 : 0] m00_axi_arid,
		output wire [C_M00_AXI_ADDR_WIDTH-1 : 0] m00_axi_araddr,
		output wire [7 : 0] m00_axi_arlen,
		output wire [2 : 0] m00_axi_arsize,
		output wire [1 : 0] m00_axi_arburst,
		output wire  m00_axi_arlock,
		output wire [3 : 0] m00_axi_arcache,
		output wire [2 : 0] m00_axi_arprot,
		output wire [3 : 0] m00_axi_arqos,
		output wire [C_M00_AXI_ARUSER_WIDTH-1 : 0] m00_axi_aruser,
		output wire  m00_axi_arvalid,
		input wire  m00_axi_arready,
		input wire [C_M00_AXI_ID_WIDTH-1 : 0] m00_axi_rid,
		input wire [C_M00_AXI_DATA_WIDTH-1 : 0] m00_axi_rdata,
		input wire [1 : 0] m00_axi_rresp,
		input wire  m00_axi_rlast,
		input wire [C_M00_AXI_RUSER_WIDTH-1 : 0] m00_axi_ruser,
		input wire  m00_axi_rvalid,
		output wire  m00_axi_rready
	);
// Instantiation of Axi Bus Interface M00_AXI
	custom_axi_uart_master_master_full_v1_0_M00_AXI # ( 
		.C_M_TARGET_SLAVE_BASE_ADDR(C_M00_AXI_TARGET_SLAVE_BASE_ADDR),
		.C_M_AXI_BURST_LEN(C_M00_AXI_BURST_LEN),
		.C_M_AXI_ID_WIDTH(C_M00_AXI_ID_WIDTH),
		.C_M_AXI_ADDR_WIDTH(C_M00_AXI_ADDR_WIDTH),
		.C_M_AXI_DATA_WIDTH(C_M00_AXI_DATA_WIDTH),
		.C_M_AXI_AWUSER_WIDTH(C_M00_AXI_AWUSER_WIDTH),
		.C_M_AXI_ARUSER_WIDTH(C_M00_AXI_ARUSER_WIDTH),
		.C_M_AXI_WUSER_WIDTH(C_M00_AXI_WUSER_WIDTH),
		.C_M_AXI_RUSER_WIDTH(C_M00_AXI_RUSER_WIDTH),
		.C_M_AXI_BUSER_WIDTH(C_M00_AXI_BUSER_WIDTH)
	) custom_axi_uart_master_master_full_v1_0_M00_AXI_inst (
		.INIT_AXI_TXN(m00_axi_init_axi_txn),
		.TXN_DONE(m00_axi_txn_done),
		.ERROR(m00_axi_error),
		.M_AXI_ACLK(m00_axi_aclk),
		.M_AXI_ARESETN(m00_axi_aresetn),
		.M_AXI_AWID(m00_axi_awid),
		.M_AXI_AWADDR(m00_axi_awaddr),
		.M_AXI_AWLEN(m00_axi_awlen),
		.M_AXI_AWSIZE(m00_axi_awsize),
		.M_AXI_AWBURST(m00_axi_awburst),
		.M_AXI_AWLOCK(m00_axi_awlock),
		.M_AXI_AWCACHE(m00_axi_awcache),
		.M_AXI_AWPROT(m00_axi_awprot),
		.M_AXI_AWQOS(m00_axi_awqos),
		.M_AXI_AWUSER(m00_axi_awuser),
		.M_AXI_AWVALID(m00_axi_awvalid),
		.M_AXI_AWREADY(m00_axi_awready),
		.M_AXI_WDATA(m00_axi_wdata),
		.M_AXI_WSTRB(m00_axi_wstrb),
		.M_AXI_WLAST(m00_axi_wlast),
		.M_AXI_WUSER(m00_axi_wuser),
		.M_AXI_WVALID(m00_axi_wvalid),
		.M_AXI_WREADY(m00_axi_wready),
		.M_AXI_BID(m00_axi_bid),
		.M_AXI_BRESP(m00_axi_bresp),
		.M_AXI_BUSER(m00_axi_buser),
		.M_AXI_BVALID(m00_axi_bvalid),
		.M_AXI_BREADY(m00_axi_bready),
		.M_AXI_ARID(m00_axi_arid),
		.M_AXI_ARADDR(m00_axi_araddr),
		.M_AXI_ARLEN(m00_axi_arlen),
		.M_AXI_ARSIZE(m00_axi_arsize),
		.M_AXI_ARBURST(m00_axi_arburst),
		.M_AXI_ARLOCK(m00_axi_arlock),
		.M_AXI_ARCACHE(m00_axi_arcache),
		.M_AXI_ARPROT(m00_axi_arprot),
		.M_AXI_ARQOS(m00_axi_arqos),
		.M_AXI_ARUSER(m00_axi_aruser),
		.M_AXI_ARVALID(m00_axi_arvalid),
		.M_AXI_ARREADY(m00_axi_arready),
		.M_AXI_RID(m00_axi_rid),
		.M_AXI_RDATA(m00_axi_rdata),
		.M_AXI_RRESP(m00_axi_rresp),
		.M_AXI_RLAST(m00_axi_rlast),
		.M_AXI_RUSER(m00_axi_ruser),
		.M_AXI_RVALID(m00_axi_rvalid),
		.M_AXI_RREADY(m00_axi_rready)
	);

// Add user logic here

    // ============================================================
    // UART output
    // ============================================================

    wire uart_tx_int;
    wire uart_busy;
    reg  start_uart;

    localparam integer UART_CLK_FREQ_HZ = 99999908;

    // ============================================================
    // AXI write-data sampling
    // ============================================================

    wire axi_write_fire;
    assign axi_write_fire = m00_axi_wvalid && m00_axi_wready;

    // Rilevo fronte di init_axi_txn
    reg init_txn_d;
    wire init_txn_pulse;
    assign init_txn_pulse = m00_axi_init_axi_txn && !init_txn_d;

    reg capture_enable;

    // Campiono 1 dato ogni N scritture AXI
    localparam integer SAMPLE_EVERY_N_WRITES = 16;

    reg [15:0] sample_cnt;

    wire sample_this_write;
    assign sample_this_write = axi_write_fire && (sample_cnt == 16'd0);

    // ============================================================
    // FIFO per salvare campioni WDATA
    // ============================================================

    localparam integer FIFO_DEPTH = 256;

    reg [19:0] fifo_bcd [0:FIFO_DEPTH-1];  // BCD 5 cifre
    reg [7:0]  fifo_wr_ptr;
    reg [7:0]  fifo_rd_ptr;
    reg [8:0]  fifo_count;

    wire fifo_not_empty;
    assign fifo_not_empty = (fifo_count != 0);

    wire fifo_not_full;
    assign fifo_not_full = (fifo_count < FIFO_DEPTH);

    wire fifo_push;
    assign fifo_push = capture_enable && sample_this_write && fifo_not_full;


    // ============================================================
    // Conversione binario 16 bit -> BCD 5 cifre
    // Stampo m00_axi_wdata[15:0]
    // ============================================================

    function [19:0] bin16_to_bcd;
        input [15:0] bin;
        integer i;
        reg [35:0] shift;
        begin
            shift = 36'd0;
            shift[15:0] = bin;

            for (i = 0; i < 16; i = i + 1) begin
                if (shift[19:16] >= 5) shift[19:16] = shift[19:16] + 3;
                if (shift[23:20] >= 5) shift[23:20] = shift[23:20] + 3;
                if (shift[27:24] >= 5) shift[27:24] = shift[27:24] + 3;
                if (shift[31:28] >= 5) shift[31:28] = shift[31:28] + 3;
                if (shift[35:32] >= 5) shift[35:32] = shift[35:32] + 3;

                shift = shift << 1;
            end

            bin16_to_bcd = shift[35:16];
        end
    endfunction

    // ============================================================
    // FSM UART message
    // Stampa: W=xxxxx\r\n
    // ============================================================

    localparam UART_IDLE      = 2'd0;
    localparam UART_SEND_CHAR = 2'd1;
    localparam UART_WAIT_BUSY = 2'd2;
    localparam UART_WAIT_DONE = 2'd3;

    reg [1:0]  uart_msg_state;
    reg [3:0]  char_index;
    reg [19:0] current_bcd;

    wire [7:0] uart_data;

    assign uart_data =
        (char_index == 4'd0) ? 8'h57 :                        // 'W'
        (char_index == 4'd1) ? 8'h3D :                        // '='
        (char_index == 4'd2) ? (8'h30 + current_bcd[19:16]) : // decine di migliaia
        (char_index == 4'd3) ? (8'h30 + current_bcd[15:12]) : // migliaia
        (char_index == 4'd4) ? (8'h30 + current_bcd[11:8])  : // centinaia
        (char_index == 4'd5) ? (8'h30 + current_bcd[7:4])   : // decine
        (char_index == 4'd6) ? (8'h30 + current_bcd[3:0])   : // unità
        (char_index == 4'd7) ? 8'h0D :                        // '\r'
        (char_index == 4'd8) ? 8'h0A :                        // '\n'
                               8'h20;
    wire fifo_pop_event;
    assign fifo_pop_event =
    (uart_msg_state == UART_WAIT_DONE) &&
    (!uart_busy) &&
    (char_index == 4'd8) &&
    fifo_not_empty;
    
    always @(posedge m00_axi_aclk) begin
        if (!m00_axi_aresetn) begin
            init_txn_d      <= 1'b0;
            capture_enable  <= 1'b0;
            sample_cnt      <= 16'd0;

            fifo_wr_ptr     <= 8'd0;
            fifo_rd_ptr     <= 8'd0;
            fifo_count      <= 9'd0;

            start_uart      <= 1'b0;
            uart_msg_state  <= UART_IDLE;
            char_index      <= 4'd0;
            current_bcd     <= 20'd0;
        end else begin
            init_txn_d <= m00_axi_init_axi_txn;

            // Default
            start_uart <= 1'b0;

            // Avvio cattura SOLO sul fronte di init_txn
            if (init_txn_pulse) begin
                capture_enable <= 1'b1;
                sample_cnt     <= 16'd0;

                fifo_wr_ptr    <= 8'd0;
                fifo_rd_ptr    <= 8'd0;
                fifo_count     <= 9'd0;

                uart_msg_state <= UART_IDLE;
                char_index     <= 4'd0;
            end

            // Fine cattura quando la transazione AXI è completa
            if (m00_axi_txn_done) begin
                capture_enable <= 1'b0;
            end

            // Contatore di sottocampionamento sulle scritture AXI reali
            if (capture_enable && axi_write_fire) begin
                if (sample_cnt == SAMPLE_EVERY_N_WRITES - 1)
                    sample_cnt <= 16'd0;
                else
                    sample_cnt <= sample_cnt + 1'b1;
            end

            // Salvo in FIFO solo alcuni WDATA reali
            if (fifo_push) begin
                fifo_bcd[fifo_wr_ptr] <= bin16_to_bcd(m00_axi_wdata[15:0]);
                fifo_wr_ptr <= fifo_wr_ptr + 1'b1;
            end

            // FSM UART: stampa i campioni salvati
            case (uart_msg_state)

                UART_IDLE: begin
                    if (fifo_not_empty && !uart_busy) begin
                        current_bcd    <= fifo_bcd[fifo_rd_ptr];
                        char_index     <= 4'd0;
                        uart_msg_state <= UART_SEND_CHAR;
                    end
                end

                UART_SEND_CHAR: begin
                    if (!uart_busy) begin
                        start_uart     <= 1'b1;
                        uart_msg_state <= UART_WAIT_BUSY;
                    end
                end

                UART_WAIT_BUSY: begin
                    if (uart_busy) begin
                        uart_msg_state <= UART_WAIT_DONE;
                    end
                end

                UART_WAIT_DONE: begin
                    if (!uart_busy) begin
                        if (char_index == 4'd8) begin
                            fifo_rd_ptr    <= fifo_rd_ptr + 1'b1;
                            char_index     <= 4'd0;
                            uart_msg_state <= UART_IDLE;
                        end else begin
                            char_index     <= char_index + 1'b1;
                            uart_msg_state <= UART_SEND_CHAR;
                        end
                    end
                end

                default: begin
                    uart_msg_state <= UART_IDLE;
                end

            endcase

            // Aggiornamento FIFO count
            case ({fifo_push, fifo_pop_event})
        2'b10: fifo_count <= fifo_count + 1'b1;
        2'b01: fifo_count <= fifo_count - 1'b1;
        default: fifo_count <= fifo_count;
    endcase
        end
    end

    uart_tx #(
        .CLK_FREQ_HZ(UART_CLK_FREQ_HZ),
        .BAUD_RATE(115200)
    ) uart_tx_inst (
        .clk    (m00_axi_aclk),
        .resetn (m00_axi_aresetn),
        .start  (start_uart),
        .data   (uart_data),
        .tx     (uart_tx_int),
        .busy   (uart_busy)
    );

    assign uart_tx = uart_tx_int;

// User logic ends

	endmodule
