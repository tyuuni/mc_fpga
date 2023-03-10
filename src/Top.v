
module Top(
    input i_sys_clock,

    input i_spi_clock,
    output o_spi_miso,
    input i_spi_mosi,
    input i_spi_ss        // active low
);

    wire i_tx_data_valid;
    wire [7:0] i_tx_data_byte;

    reg tx_ready;
    reg [31:0] tx_bits;

    wire spi_tx_ready;
    wire [7:0] spi_tx_bits;
    wire spi_tx_ack;

    initial begin
        tx_ready = 1'b1;
        tx_bits = 32'h12345678;
    end

    SPI_Slave spi_instance (
        .i_sys_clock(i_sys_clock),          // FPGA Clock
        .o_tx_acknowldged(spi_tx_ack),
        .i_tx_data_valid(spi_tx_ready),
        .i_tx_data_bits(spi_tx_bits),
        .o_rx_data_valid(o_rx_data_valid),
        .o_rx_data_bits(o_rx_data_bits),

        .i_spi_clock(i_spi_clock),
        .o_spi_miso(o_spi_miso),
        .i_spi_mosi(i_spi_mosi),
        .i_spi_slave_select(i_spi_ss)
    );

    SPI_Replier spi_replier (
        .i_sys_clock(i_sys_clock),
        .i_spi_tx_acknowledged(spi_tx_ack),
        .i_reply_data_ready(tx_ready),
        .i_reply_data_bits(tx_bits),
        .o_spi_tx_ready(spi_tx_ready),
        .o_spi_tx_bits(spi_tx_bits)
    );


endmodule