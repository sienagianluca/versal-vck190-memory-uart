`timescale 1 ns / 1 ps

module uart_tx #(
    parameter integer CLK_FREQ_HZ = 99999908, // clock della tua IP
    parameter integer BAUD_RATE   = 115200
)(
    input  wire clk,          // clock della IP
    input  wire resetn,       // reset attivo basso
    input  wire start,        // impulso per inviare un byte
    input  wire [7:0] data,   // byte da trasmettere
    output reg tx,            // linea TX
    output reg busy           // segnala se la UART sta trasmettendo
);

    // Calcolo dei cicli per bit
    localparam integer CLKS_PER_BIT = CLK_FREQ_HZ / BAUD_RATE;

    // FSM states
    localparam STATE_IDLE      = 0;
    localparam STATE_START_BIT = 1;
    localparam STATE_DATA_BITS = 2;
    localparam STATE_STOP_BIT  = 3;

    reg [1:0] state = STATE_IDLE;
    reg [31:0] clk_cnt = 0;
    reg [2:0] bit_index = 0;
    reg [7:0] data_reg = 0;

    initial tx = 1'b1; // idle high

    always @(posedge clk) begin
        if (!resetn) begin
            state <= STATE_IDLE;
            tx <= 1'b1;
            busy <= 0;
            clk_cnt <= 0;
            bit_index <= 0;
            data_reg <= 0;
        end else begin
            case(state)
                STATE_IDLE: begin
                    tx <= 1'b1;
                    busy <= 0;
                    clk_cnt <= 0;
                    bit_index <= 0;
                    if (start) begin
                        state <= STATE_START_BIT;
                        data_reg <= data;
                        busy <= 1;
                    end
                end
                STATE_START_BIT: begin
                    tx <= 1'b0; // start bit
                    if (clk_cnt < CLKS_PER_BIT-1)
                        clk_cnt <= clk_cnt + 1;
                    else begin
                        clk_cnt <= 0;
                        state <= STATE_DATA_BITS;
                    end
                end
                STATE_DATA_BITS: begin
                    tx <= data_reg[bit_index];
                    if (clk_cnt < CLKS_PER_BIT-1)
                        clk_cnt <= clk_cnt + 1;
                    else begin
                        clk_cnt <= 0;
                        if (bit_index < 7)
                            bit_index <= bit_index + 1;
                        else begin
                            bit_index <= 0;
                            state <= STATE_STOP_BIT;
                        end
                    end
                end
                STATE_STOP_BIT: begin
                    tx <= 1'b1; // stop bit
                    if (clk_cnt < CLKS_PER_BIT-1)
                        clk_cnt <= clk_cnt + 1;
                    else begin
                        clk_cnt <= 0;
                        state <= STATE_IDLE;
                        busy <= 0;
                    end
                end
                default: state <= STATE_IDLE;
            endcase
        end
    end

endmodule