
module Top(
    input i_sys_clock,
    output o_rx_data_valid,
    output [7:0] o_rx_data_byte,

    input i_spi_clock,
    output o_spi_miso,
    input i_spi_mosi,
    input i_spi_ss        // active low
);

    wire i_tx_data_valid;
    wire [7:0] i_tx_data_byte;

    always @(negedge i_sys_clock) begin

    end

    SPI_Slave spi_instance (
        .i_sys_clock(i_sys_clock),          // FPGA Clock
        .o_rx_data_valid(o_rx_data_valid),      // Data Valid pulse (1 clock cycle)
        .o_rx_data_byte(o_rx_data_byte),  // Byte received on MOSI

        .i_spi_clock(i_spi_clock),
        .o_spi_miso(o_spi_miso),
        .i_spi_mosi(i_spi_mosi),
        .i_spi_slave_select(i_spi_ss)
    );


endmodule