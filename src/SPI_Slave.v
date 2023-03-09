// SPI_MODE = 0, i_fpga_clock must be at least 4x faster than i_spi_clock
module SPI_Slave(
    input i_sys_clock,
    output o_rx_data_valid,
    output [7:0] o_rx_data_byte,

    // SPI
    input i_spi_clock, // active high
    input i_spi_slave_select, // active low
    input i_spi_mosi,
    output o_spi_miso,

    // debug only
    output [3:0] d_sampled_spi_clock,
    output d_sampled_slave_select,
    output d_sampled_rx_bit,
    output [3:0] d_recieved_data_count
);
    // 采样4次预防采到毛刺, sampled_spi_clock == 4'b0011时为稳定判断条件
    reg [3:0] sampled_spi_clock;
    reg sampled_slave_select;
    reg sampled_rx_bit;

    assign d_sampled_spi_clock = sampled_spi_clock;
    assign d_sampled_slave_select = sampled_slave_select;
    assign d_sampled_rx_bit = sampled_rx_bit;

    reg [3:0] recieved_data_count;
    reg [7:0] recieved_data_bits;

    assign d_recieved_data_count = recieved_data_count;

    localparam INACTIVE_SPI_CLOCK = 4'b0000;
    localparam INACTIVE_SLAVE_SELECT = 1'b1;

    wire is_spi_clock_rising_edge = ~sampled_spi_clock[3] & ~sampled_spi_clock[2] & sampled_spi_clock[1] & sampled_spi_clock[0];

    assign o_rx_data_valid = recieved_data_count[3];
    assign o_rx_data_byte = recieved_data_bits;

    initial begin
        recieved_data_count <= 4'b0000;
        recieved_data_bits <= 8'b00000000;
        sampled_rx_bit <= 1'b0;
        sampled_spi_clock <= INACTIVE_SPI_CLOCK;
        sampled_slave_select <= INACTIVE_SLAVE_SELECT;
    end

    always @(posedge i_sys_clock) begin
        sampled_spi_clock <= {sampled_spi_clock[2:0], i_spi_clock};
        sampled_slave_select <= i_spi_slave_select;
        sampled_rx_bit <= i_spi_mosi;
    end

    always @(posedge i_sys_clock) begin
        if (!sampled_slave_select && is_spi_clock_rising_edge) begin
            recieved_data_count <= recieved_data_count + 1;
            recieved_data_bits <= {recieved_data_bits[6:0], sampled_rx_bit};
        end else if (sampled_slave_select || o_rx_data_valid) begin
            recieved_data_count <= 0;
        end
    end

endmodule