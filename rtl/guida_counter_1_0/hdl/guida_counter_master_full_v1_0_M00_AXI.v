`timescale 1 ns / 1 ps

    module guida_counter_master_full_v1_0_M00_AXI #
    (
        // Base address of targeted slave
        parameter  C_M_TARGET_SLAVE_BASE_ADDR    = 64'h40000000,
        // Burst Length. Supports 1, 2, 4, 8, 16, 32, 64, 128, 256 burst lengths
        parameter integer C_M_AXI_BURST_LEN    = 16,
        // Thread ID Width
        parameter integer C_M_AXI_ID_WIDTH    = 1,
        // Width of Address Bus
        parameter integer C_M_AXI_ADDR_WIDTH    = 64,
        // Width of Data Bus
        parameter integer C_M_AXI_DATA_WIDTH    = 32,
        // Width of User Write Address Bus
        parameter integer C_M_AXI_AWUSER_WIDTH    = 0,
        // Width of User Read Address Bus
        parameter integer C_M_AXI_ARUSER_WIDTH    = 0,
        // Width of User Write Data Bus
        parameter integer C_M_AXI_WUSER_WIDTH    = 0,
        // Width of User Read Data Bus
        parameter integer C_M_AXI_RUSER_WIDTH    = 0,
        // Width of User Response Bus
        parameter integer C_M_AXI_BUSER_WIDTH    = 0
    )
    (
        // Initiate AXI transactions
        input wire  INIT_AXI_TXN,
        // Asserts when transaction is complete
        output wire  TXN_DONE,
        // Asserts when ERROR is detected (Modificato da reg a wire)
        output wire  ERROR,
        // Porta personalizzata per esporre il contatore all'esterno
        output wire [C_M_AXI_DATA_WIDTH-1 : 0] current_count_out,
        // Global Clock Signal.
        input wire  M_AXI_ACLK,
        // Global Reset Singal. This Signal is Active Low
        input wire  M_AXI_ARESETN,
        
        // Write Address Channel
        output wire [C_M_AXI_ID_WIDTH-1 : 0] M_AXI_AWID,
        output wire [C_M_AXI_ADDR_WIDTH-1 : 0] M_AXI_AWADDR,
        output wire [7 : 0] M_AXI_AWLEN,
        output wire [2 : 0] M_AXI_AWSIZE,
        output wire [1 : 0] M_AXI_AWBURST,
        output wire  M_AXI_AWLOCK,
        output wire [3 : 0] M_AXI_AWCACHE,
        output wire [2 : 0] M_AXI_AWPROT,
        output wire [3 : 0] M_AXI_AWQOS,
        output wire [C_M_AXI_AWUSER_WIDTH-1 : 0] M_AXI_AWUSER,
        output reg   M_AXI_AWVALID,
        input wire   M_AXI_AWREADY,
        
        // Write Data Channel
        output reg  [C_M_AXI_DATA_WIDTH-1 : 0] M_AXI_WDATA,
        output wire [C_M_AXI_DATA_WIDTH/8-1 : 0] M_AXI_WSTRB,
        output reg   M_AXI_WLAST,
        output wire [C_M_AXI_WUSER_WIDTH-1 : 0] M_AXI_WUSER,
        output reg   M_AXI_WVALID,
        input wire   M_AXI_WREADY,
        
        // Write Response Channel
        input wire [C_M_AXI_ID_WIDTH-1 : 0] M_AXI_BID,
        input wire [1 : 0] M_AXI_BRESP,
        input wire [C_M_AXI_BUSER_WIDTH-1 : 0] M_AXI_BUSER,
        input wire   M_AXI_BVALID,
        output reg   M_AXI_BREADY,
        
        // Read Address Channel 
        output wire [C_M_AXI_ID_WIDTH-1 : 0] M_AXI_ARID,
        output wire [C_M_AXI_ADDR_WIDTH-1 : 0] M_AXI_ARADDR,
        output wire [7 : 0] M_AXI_ARLEN,
        output wire [2 : 0] M_AXI_ARSIZE,
        output wire [1 : 0] M_AXI_ARBURST,
        output wire  M_AXI_ARLOCK,
        output wire [3 : 0] M_AXI_ARCACHE,
        output wire [2 : 0] M_AXI_ARPROT,
        output wire [3 : 0] M_AXI_ARQOS,
        output wire [C_M_AXI_ARUSER_WIDTH-1 : 0] M_AXI_ARUSER,
        output reg   M_AXI_ARVALID,
        input wire   M_AXI_ARREADY,
        
        // Read Data Channel
        input wire [C_M_AXI_ID_WIDTH-1 : 0] M_AXI_RID,
        input wire [C_M_AXI_DATA_WIDTH-1 : 0] M_AXI_RDATA,
        input wire [1 : 0] M_AXI_RRESP,
        input wire   M_AXI_RLAST,
        input wire [C_M_AXI_RUSER_WIDTH-1 : 0] M_AXI_RUSER,
        input wire   M_AXI_RVALID,
        output reg   M_AXI_RREADY
    );

    function integer clogb2 (input integer bit_depth);              
      begin                                                           
        for(clogb2=0; bit_depth>0; clogb2=clogb2+1)                   
          bit_depth = bit_depth >> 1;                                 
      end                                                             
    endfunction                                                     

    // -------------------------------------------------------------------------
    // COSTANTI & PARAMETRI GLOBALI
    // -------------------------------------------------------------------------
    localparam MAX_COUNT = 5000000;
    // Calcolo automatico dei Burst necessari per arrivare a 5000
    localparam TARGET_BURSTS = (MAX_COUNT / C_M_AXI_BURST_LEN) + 1;

    // Stati del Supervisore Principale
    localparam [2:0] S_IDLE       = 3'd0,
                     S_WRITE      = 3'd1,
                     S_WAIT_B     = 3'd2,
                     S_READ       = 3'd3,
                     S_DONE       = 3'd4;

    reg [2:0] master_state;

    // Contatori per tenere traccia dei burst completati nei vari canali
    reg [31:0] aw_burst_cnt;
    reg [31:0] w_burst_cnt;
    reg [31:0] b_resp_cnt;
    reg [31:0] ar_burst_cnt;
    reg [31:0] r_burst_cnt;
    
    reg [7:0]  write_index;

    // --- NUOVI REGISTRI PER GLI ERRORI ---
    reg write_error;
    reg read_error;
    
    // OR logico: l'errore globale va a 1 se c'è un errore in scrittura o in lettura
    assign ERROR = write_error | read_error;
    // -------------------------------------

    assign TXN_DONE = (master_state == S_DONE);

    // -------------------------------------------------------------------------
    // IMPOSTAZIONI FISSE CANALI AXI
    // -------------------------------------------------------------------------
    // Write
    assign M_AXI_AWID     = 'b0;
    assign M_AXI_AWLEN    = C_M_AXI_BURST_LEN - 1;
    assign M_AXI_AWSIZE   = clogb2((C_M_AXI_DATA_WIDTH/8)-1);
    assign M_AXI_AWBURST  = 2'b01;   
    assign M_AXI_AWLOCK   = 1'b0;
    assign M_AXI_AWCACHE  = 4'b0010; 
    assign M_AXI_AWPROT   = 3'h0;
    assign M_AXI_AWQOS    = 4'h0;
    assign M_AXI_AWUSER   = 'b0;
    assign M_AXI_WSTRB    = {(C_M_AXI_DATA_WIDTH/8){1'b1}}; 
    assign M_AXI_WUSER    = 'b0;

    // Read 
    assign M_AXI_ARID     = 'b0;
    assign M_AXI_ARLEN    = C_M_AXI_BURST_LEN - 1;
    assign M_AXI_ARSIZE   = clogb2((C_M_AXI_DATA_WIDTH/8)-1);
    assign M_AXI_ARBURST  = 2'b01;
    assign M_AXI_ARLOCK   = 1'b0;
    assign M_AXI_ARCACHE  = 4'b0010;
    assign M_AXI_ARPROT   = 3'h0;
    assign M_AXI_ARQOS    = 4'h0;
    assign M_AXI_ARUSER   = 'b0;

    // -------------------------------------------------------------------------
    // RILEVAMENTO IMPULSO INIZIALE
    // -------------------------------------------------------------------------
    reg init_txn_ff, init_txn_ff2;
    wire init_txn_pulse;

    always @(posedge M_AXI_ACLK) begin
        if (M_AXI_ARESETN == 1'b0) begin
            init_txn_ff <= 1'b0;
            init_txn_ff2 <= 1'b0;
        end else begin
            init_txn_ff <= INIT_AXI_TXN;
            init_txn_ff2 <= init_txn_ff;
        end
    end
    assign init_txn_pulse = init_txn_ff && !init_txn_ff2;

    // -------------------------------------------------------------------------
    // SUPERVISORE (MACCHINA A STATI PRINCIPALE)
    // -------------------------------------------------------------------------
    always @(posedge M_AXI_ACLK) begin
        if (M_AXI_ARESETN == 0) begin
            master_state <= S_IDLE;
        end else begin
            case (master_state)
                S_IDLE: begin
                    if (init_txn_pulse) master_state <= S_WRITE;
                end
                S_WRITE: begin
                    if (w_burst_cnt == TARGET_BURSTS) master_state <= S_WAIT_B;
                end
                S_WAIT_B: begin
                    if (b_resp_cnt == TARGET_BURSTS) master_state <= S_READ;
                end
                S_READ: begin
                    if (r_burst_cnt == TARGET_BURSTS) master_state <= S_DONE;
                end
                S_DONE: begin
                    master_state <= S_DONE; 
                end
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // 1. CANALE AW (Indirizzi di Scrittura)
    // -------------------------------------------------------------------------
    reg [C_M_AXI_ADDR_WIDTH-1:0] current_awaddr;
    assign M_AXI_AWADDR = current_awaddr;

    always @(posedge M_AXI_ACLK) begin
        if (M_AXI_ARESETN == 0) begin
            M_AXI_AWVALID  <= 1'b0;
            current_awaddr <= C_M_TARGET_SLAVE_BASE_ADDR;
            aw_burst_cnt   <= 0;
        end else if (master_state == S_WRITE) begin
            if (!M_AXI_AWVALID && aw_burst_cnt < TARGET_BURSTS) begin
                M_AXI_AWVALID <= 1'b1;
            end else if (M_AXI_AWVALID && M_AXI_AWREADY) begin
                aw_burst_cnt   <= aw_burst_cnt + 1;
                current_awaddr <= current_awaddr + (C_M_AXI_BURST_LEN * (C_M_AXI_DATA_WIDTH/8));
                if (aw_burst_cnt < TARGET_BURSTS - 1)
                    M_AXI_AWVALID <= 1'b1; 
                else
                    M_AXI_AWVALID <= 1'b0; 
            end
        end else begin
            M_AXI_AWVALID <= 1'b0;
        end
    end

    // -------------------------------------------------------------------------
    // 2. CANALE W (Dati di Scrittura)
    // -------------------------------------------------------------------------
    always @(posedge M_AXI_ACLK) begin
        if (M_AXI_ARESETN == 0) begin
            M_AXI_WVALID  <= 1'b0;
            M_AXI_WDATA   <= 0;
            M_AXI_WLAST   <= 1'b0;
            write_index   <= 0;
            w_burst_cnt   <= 0;
        end else if (master_state == S_WRITE) begin
            if (!M_AXI_WVALID && w_burst_cnt < TARGET_BURSTS) begin
                M_AXI_WVALID <= 1'b1;
                if (C_M_AXI_BURST_LEN == 1) M_AXI_WLAST <= 1'b1;
            end else if (M_AXI_WVALID && M_AXI_WREADY) begin
                
                if (M_AXI_WDATA < MAX_COUNT) M_AXI_WDATA <= M_AXI_WDATA + 1;
                
                if (write_index == C_M_AXI_BURST_LEN - 2) begin
                    M_AXI_WLAST <= 1'b1;
                    write_index <= write_index + 1;
                end else if (write_index == C_M_AXI_BURST_LEN - 1) begin
                    M_AXI_WLAST <= 1'b0;
                    write_index <= 0;
                    w_burst_cnt <= w_burst_cnt + 1;
                    
                    if (w_burst_cnt < TARGET_BURSTS - 1) M_AXI_WVALID <= 1'b1;
                    else M_AXI_WVALID <= 1'b0; 
                end else begin
                    write_index <= write_index + 1;
                end
            end
        end else begin
            M_AXI_WVALID <= 1'b0;
        end
    end

    // -------------------------------------------------------------------------
    // 3. CANALE B (Risposte di Scrittura)
    // -------------------------------------------------------------------------
    always @(posedge M_AXI_ACLK) begin
        if (M_AXI_ARESETN == 0) begin
            M_AXI_BREADY <= 1'b0;
            b_resp_cnt   <= 0;
            write_error  <= 1'b0; // Reset modificato
        end else begin
            M_AXI_BREADY <= 1'b1; 
            if (M_AXI_BVALID && M_AXI_BREADY) begin
                b_resp_cnt <= b_resp_cnt + 1;
                if (M_AXI_BRESP[1]) write_error <= 1'b1; // Errore modificato
            end
        end
    end

    // -------------------------------------------------------------------------
    // 4. CANALE AR (Indirizzi di Lettura)
    // -------------------------------------------------------------------------
    reg [C_M_AXI_ADDR_WIDTH-1:0] current_araddr;
    assign M_AXI_ARADDR = current_araddr;

    always @(posedge M_AXI_ACLK) begin
        if (M_AXI_ARESETN == 0) begin
            M_AXI_ARVALID  <= 1'b0;
            current_araddr <= C_M_TARGET_SLAVE_BASE_ADDR; 
            ar_burst_cnt   <= 0;
        end else if (master_state == S_READ) begin
            if (!M_AXI_ARVALID && ar_burst_cnt < TARGET_BURSTS) begin
                M_AXI_ARVALID <= 1'b1;
            end else if (M_AXI_ARVALID && M_AXI_ARREADY) begin
                ar_burst_cnt   <= ar_burst_cnt + 1;
                current_araddr <= current_araddr + (C_M_AXI_BURST_LEN * (C_M_AXI_DATA_WIDTH/8));
                if (ar_burst_cnt < TARGET_BURSTS - 1)
                    M_AXI_ARVALID <= 1'b1;
                else
                    M_AXI_ARVALID <= 1'b0;
            end
        end else begin
            M_AXI_ARVALID <= 1'b0;
        end
    end

    // -------------------------------------------------------------------------
    // 5. CANALE R (Dati Riletti dalla memoria)
    // -------------------------------------------------------------------------
    always @(posedge M_AXI_ACLK) begin
        if (M_AXI_ARESETN == 0) begin
            M_AXI_RREADY <= 1'b0;
            r_burst_cnt  <= 0;
            read_error   <= 1'b0; // Reset aggiunto
        end else if (master_state == S_READ) begin
            M_AXI_RREADY <= 1'b1; 
            if (M_AXI_RVALID && M_AXI_RREADY) begin
                if (M_AXI_RLAST) begin
                    r_burst_cnt <= r_burst_cnt + 1;
                end
                
                if (M_AXI_RRESP[1]) read_error <= 1'b1; // Errore modificato
            end
        end else begin
            M_AXI_RREADY <= 1'b0;
        end
    end

    // -------------------------------------------------------------------------
    // EXPORT DEL CONTATORE VERSO L'ESTERNO
    // -------------------------------------------------------------------------
    assign current_count_out = M_AXI_WDATA;

endmodule