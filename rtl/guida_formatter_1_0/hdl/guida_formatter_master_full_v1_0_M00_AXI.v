`timescale 1 ns / 1 ps

module guida_formatter_master_lite_v1_0_M00_AXI #
(
    parameter  C_M_START_DATA_VALUE  = 32'hAA000000,
    parameter  C_M_TARGET_SLAVE_BASE_ADDR  = 32'h40600000, // Ho lasciato l'indirizzo corretto di default!
    parameter integer C_M_AXI_ADDR_WIDTH  = 32,
    parameter integer C_M_AXI_DATA_WIDTH  = 32,
    parameter integer C_M_TRANSACTIONS_NUM  = 4
)
(
    // IL NOSTRO INGRESSO DAL CONTATORE
    input wire [31:0] counter_in,

    // PORTE AXI STANDARD
    input wire  M_AXI_ACLK,
    input wire  M_AXI_ARESETN,
    
    output wire [C_M_AXI_ADDR_WIDTH-1 : 0] M_AXI_AWADDR,
    output wire [2 : 0] M_AXI_AWPROT,
    output reg  M_AXI_AWVALID,
    input wire  M_AXI_AWREADY,
    
    output reg  [C_M_AXI_DATA_WIDTH-1 : 0] M_AXI_WDATA,
    output wire [C_M_AXI_DATA_WIDTH/8-1 : 0] M_AXI_WSTRB,
    output reg  M_AXI_WVALID,
    input wire  M_AXI_WREADY,
    
    input wire [1 : 0] M_AXI_BRESP,
    input wire  M_AXI_BVALID,
    output reg  M_AXI_BREADY,
    
    output wire [C_M_AXI_ADDR_WIDTH-1 : 0] M_AXI_ARADDR,
    output wire [2 : 0] M_AXI_ARPROT,
    output reg  M_AXI_ARVALID,
    input wire  M_AXI_ARREADY,
    
    input wire [C_M_AXI_DATA_WIDTH-1 : 0] M_AXI_RDATA,
    input wire [1 : 0] M_AXI_RRESP,
    input wire  M_AXI_RVALID,
    output reg  M_AXI_RREADY
);

    assign M_AXI_AWPROT = 3'b000;
    assign M_AXI_ARPROT = 3'b000;
    assign M_AXI_WSTRB  = 4'b1111; 

    // Offsets Registri AXI Uartlite
    localparam UART_RX_TX_FIFO = 32'h00000004;
    localparam UART_STAT_REG   = 32'h00000008;

    assign M_AXI_AWADDR = C_M_TARGET_SLAVE_BASE_ADDR + UART_RX_TX_FIFO;
    assign M_AXI_ARADDR = C_M_TARGET_SLAVE_BASE_ADDR + UART_STAT_REG;

    // Stati della FSM (Aggiunti i due stati per la conversione BCD)
    localparam S_IDLE         = 0;
    localparam S_BCD_CHECK    = 1;
    localparam S_BCD_SHIFT    = 2;
    localparam S_READ_STAT_A  = 3;
    localparam S_READ_STAT_D  = 4;
    localparam S_EVAL_STAT    = 5;
    localparam S_WRITE_DATA_A = 6;
    localparam S_WRITE_DATA_D = 7;
    localparam S_WRITE_RESP   = 8;
    localparam S_NEXT_CHAR    = 9;

    reg [3:0] state;

    // Timer per campionamento 
    reg [31:0] timer;
    localparam TIMER_MAX = 100_000; // Impostato veloce per Baud 115200

    // Registri per conversione Binario -> Decimale (Double-Dabble)
    reg [31:0] bin_reg;       // Conterrà il numero binario decrescente
    reg [39:0] bcd_reg;       // 10 cifre decimali (4 bit ciascuna) = 40 bit totali
    reg [5:0]  shift_count;   // Conta i 32 shift necessari

    reg [3:0]  char_index;    // Conta i caratteri da inviare: 0 a 11 (10 cifre + \r + \n)

    // Multiplexer per estrarre la cifra decimale corretta dal registro BCD
    wire [3:0] current_digit;
    assign current_digit = (char_index == 0) ? bcd_reg[39:36] : // Miliardi
                           (char_index == 1) ? bcd_reg[35:32] : // Centinaia di Milioni
                           (char_index == 2) ? bcd_reg[31:28] : // Decine di Milioni
                           (char_index == 3) ? bcd_reg[27:24] : // Milioni
                           (char_index == 4) ? bcd_reg[23:20] : // Centinaia di Migliaia
                           (char_index == 5) ? bcd_reg[19:16] : // Decine di Migliaia
                           (char_index == 6) ? bcd_reg[15:12] : // Migliaia
                           (char_index == 7) ? bcd_reg[11:8]  : // Centinaia
                           (char_index == 8) ? bcd_reg[7:4]   : // Decine
                                               bcd_reg[3:0];    // Unità

    // Conversione da cifra (0-9) a carattere ASCII ('0' è 0x30)
    wire [7:0] dec_to_ascii;
    assign dec_to_ascii = 8'h30 + current_digit;

    wire [7:0] char_to_send;
    assign char_to_send = (char_index < 10)  ? dec_to_ascii :
                          (char_index == 10) ? 8'h0D : // Carriage Return (\r)
                                               8'h0A;  // Line Feed (\n)

    always @(posedge M_AXI_ACLK) begin
        if (M_AXI_ARESETN == 0) begin
            state <= S_IDLE;
            timer <= 0;
            char_index <= 0;
            shift_count <= 0;
            M_AXI_ARVALID <= 0;
            M_AXI_RREADY  <= 0;
            M_AXI_AWVALID <= 0;
            M_AXI_WVALID  <= 0;
            M_AXI_BREADY  <= 0;
        end else begin
            case (state)
                // 1. Aspetta il Timer. Quando scade, carica i registri.
                S_IDLE: begin
                    if (timer >= TIMER_MAX) begin
                        timer <= 0;
                        bin_reg <= counter_in;
                        bcd_reg <= 40'd0;
                        shift_count <= 32;
                        state <= S_BCD_CHECK;
                    end else begin
                        timer <= timer + 1;
                    end
                end

                // 2. Double-Dabble: Se una cifra BCD è >= 5, aggiungi 3
                S_BCD_CHECK: begin
                    bcd_reg[3:0]   <= (bcd_reg[3:0] >= 5)   ? bcd_reg[3:0] + 3   : bcd_reg[3:0];
                    bcd_reg[7:4]   <= (bcd_reg[7:4] >= 5)   ? bcd_reg[7:4] + 3   : bcd_reg[7:4];
                    bcd_reg[11:8]  <= (bcd_reg[11:8] >= 5)  ? bcd_reg[11:8] + 3  : bcd_reg[11:8];
                    bcd_reg[15:12] <= (bcd_reg[15:12] >= 5) ? bcd_reg[15:12] + 3 : bcd_reg[15:12];
                    bcd_reg[19:16] <= (bcd_reg[19:16] >= 5) ? bcd_reg[19:16] + 3 : bcd_reg[19:16];
                    bcd_reg[23:20] <= (bcd_reg[23:20] >= 5) ? bcd_reg[23:20] + 3 : bcd_reg[23:20];
                    bcd_reg[27:24] <= (bcd_reg[27:24] >= 5) ? bcd_reg[27:24] + 3 : bcd_reg[27:24];
                    bcd_reg[31:28] <= (bcd_reg[31:28] >= 5) ? bcd_reg[31:28] + 3 : bcd_reg[31:28];
                    bcd_reg[35:32] <= (bcd_reg[35:32] >= 5) ? bcd_reg[35:32] + 3 : bcd_reg[35:32];
                    bcd_reg[39:36] <= (bcd_reg[39:36] >= 5) ? bcd_reg[39:36] + 3 : bcd_reg[39:36];
                    state <= S_BCD_SHIFT;
                end

                // 3. Double-Dabble: Shift a sinistra di 1 bit
                S_BCD_SHIFT: begin
                    bcd_reg <= {bcd_reg[38:0], bin_reg[31]};
                    bin_reg <= {bin_reg[30:0], 1'b0};
                    
                    if (shift_count == 1) begin
                        char_index <= 0;
                        state <= S_READ_STAT_A; // Conversione finita, inizia l'invio UART!
                    end else begin
                        shift_count <= shift_count - 1;
                        state <= S_BCD_CHECK;   // Continua il loop
                    end
                end

                // --- INIZIO TRASMISSIONE UART (Identica a prima) ---
                S_READ_STAT_A: begin
                    M_AXI_ARVALID <= 1;
                    if (M_AXI_ARVALID && M_AXI_ARREADY) begin
                        M_AXI_ARVALID <= 0;
                        M_AXI_RREADY <= 1;
                        state <= S_READ_STAT_D;
                    end
                end

                S_READ_STAT_D: begin
                    if (M_AXI_RVALID && M_AXI_RREADY) begin
                        M_AXI_RREADY <= 0;
                        state <= S_EVAL_STAT;
                    end
                end

                S_EVAL_STAT: begin
                    if (M_AXI_RDATA[3] == 1'b1) begin
                        state <= S_READ_STAT_A;
                    end else begin
                        state <= S_WRITE_DATA_A;
                    end
                end

                S_WRITE_DATA_A: begin
                    M_AXI_AWVALID <= 1;
                    if (M_AXI_AWVALID && M_AXI_AWREADY) begin
                        M_AXI_AWVALID <= 0;
                        M_AXI_WDATA <= {24'b0, char_to_send}; 
                        M_AXI_WVALID <= 1;
                        state <= S_WRITE_DATA_D;
                    end
                end

                S_WRITE_DATA_D: begin
                    if (M_AXI_WVALID && M_AXI_WREADY) begin
                        M_AXI_WVALID <= 0;
                        M_AXI_BREADY <= 1;
                        state <= S_WRITE_RESP;
                    end
                end

                S_WRITE_RESP: begin
                    if (M_AXI_BVALID && M_AXI_BREADY) begin
                        M_AXI_BREADY <= 0;
                        state <= S_NEXT_CHAR;
                    end
                end

                S_NEXT_CHAR: begin
                    // Inviamo 12 byte ora (10 cifre + \r + \n)
                    if (char_index == 11) begin
                        state <= S_IDLE; 
                    end else begin
                        char_index <= char_index + 1;
                        state <= S_READ_STAT_A; 
                    end
                end
            endcase
        end
    end

endmodule