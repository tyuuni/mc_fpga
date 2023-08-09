module SPI_Slave_V1_1(
    input i_sys_clock,
    output o_tx_acknowledged,
    output o_rx_data_valid,
    output o_rx_data_bit,

    // SPI
    input i_spi_clock, // active high
    input i_spi_slave_select, // active low
    input i_spi_mosi
);

    reg [1:0] sampled_slave_select;
    reg [1:0] sampled_spi_clock;
    reg sampled_rx_bit;

    always @(posedge i_sys_clock) begin
        sampled_slave_select <= { sampled_slave_select[0], i_spi_slave_select };
        sampled_spi_clock <= { sampled_spi_clock[0], i_spi_clock };
        sampled_rx_bit <= i_spi_mosi;
    end

    localparam SLAVE_SELECTED = 2'b00;

    reg is_selected;
    always @(posedge i_sys_clock) begin
        if (sampled_slave_select == SLAVE_SELECTED) begin
            is_selected <= 1;
        end else begin
            is_selected <= 0;
        end
    end


    localparam RISING_EDGE = 2'b01;
    assign o_rx_data_valid = is_selected & (sampled_spi_clock == RISING_EDGE);
    assign o_rx_data_bit = sampled_rx_bit;

    localparam FALLING_EDGE = 2'b10;

    assign o_tx_acknowledged = o_rx_data_valid;

endmodule
