module SPI_MODULE
#(
    parameter CPOL             = 1'b0,
    parameter CPHA             = 1'b0,
    parameter LSB_FIRST        = 1'b0,
    parameter SPI_WORD_LENGTH  = 8,
    parameter HALF_PERIOD      = 25   // clk_50MHz cycles per half sclk period
)
(
    input wire clk_50MHz,
    input wire rst_n,

    input wire start,
    input wire [SPI_WORD_LENGTH-1:0] tx_data,
    input wire miso_input,

    output reg sclk_out,
    output reg cs_out,
    output reg mosi_output,

    output reg [SPI_WORD_LENGTH-1:0] rx_data,
    output reg busy
);

reg [$clog2(SPI_WORD_LENGTH+1):0] bit_count;
reg [$clog2(2*(HALF_PERIOD)):0]   cycle_count;

reg [SPI_WORD_LENGTH-1:0] temp_data;   // RX shift register
reg [SPI_WORD_LENGTH-1:0] tx_shift;    // TX shift register

always @(posedge clk_50MHz or negedge rst_n)
begin
    if (!rst_n) begin
        bit_count   <= 0;
        cycle_count <= -1; // 1 extra cycle for setup: cs_out and busy
        sclk_out    <= 0;
        cs_out      <= 1;
        busy        <= 0;
        temp_data   <= 0;
        mosi_output <= 0;
        rx_data     <= 0;
        tx_shift    <= 0;
    end

    else begin

        // ---------- start of a transfer (only when idle) ----------
        if (start == 1'b1 && cs_out == 1'b1 && busy == 1'b0) begin
            cs_out      <= 1'b0;
            busy        <= 1'b1;
            tx_shift    <= tx_data << 1;               // bit 7 goes out now, so pre-shift
            mosi_output <= tx_data[SPI_WORD_LENGTH-1];
        end

        // ---------- transfer in progress ----------
        if (cs_out == 1'b0 && busy == 1'b1) begin

            if (cycle_count == 2*(HALF_PERIOD)-1 || cycle_count == (HALF_PERIOD)-1) begin

                sclk_out <= ~sclk_out;

                if (cycle_count == 2*(HALF_PERIOD)-1) begin
                    // ---------- falling edge ----------
                    if (bit_count == SPI_WORD_LENGTH-1) begin
                        // last falling edge: finish on the same clock edge
                        cs_out      <= 1'b1;
                        busy        <= 1'b0;
                        rx_data     <= temp_data;
                        bit_count   <= 0;
                        cycle_count <= -1; // same reason as above
                    end
                    else begin
                        // normal falling edge: next MOSI bit
                        cycle_count <= 0;
                        bit_count   <= bit_count + 1;
                        mosi_output <= tx_shift[SPI_WORD_LENGTH-1];
                        tx_shift    <= tx_shift << 1;
                    end
                end
                else begin
                    // ---------- rising edge: sample MISO ----------
                    temp_data   <= {temp_data[SPI_WORD_LENGTH-2:0], miso_input};
                    cycle_count <= cycle_count + 1;
                end

            end
            else begin
                cycle_count <= cycle_count + 1;
            end

        end
    end
end

endmodule
