
module Top(
    input i_sys_clock,

    input i_spi_clock,
    output o_spi_miso,
    input i_spi_mosi,
    input i_spi_ss        // active low
);

    wire i_tx_data_valid;
    wire [7:0] i_tx_data_byte;

    wire spi_tx_ready;
    wire [7:0] spi_tx_bits;
    wire spi_tx_ack;

    wire [7:0] spi_rx_data_bits;
    wire spi_rx_data_valid;

    SPI_Slave spi_instance (
        .i_sys_clock(i_sys_clock),          // FPGA Clock
        .o_tx_acknowldged(spi_tx_ack),
        .i_tx_data_valid(spi_tx_ready),
        .i_tx_data_bits(spi_tx_bits),
        .o_rx_data_valid(spi_rx_data_valid),
        .o_rx_data_bits(spi_rx_data_bits),

        .i_spi_clock(i_spi_clock),
        .o_spi_miso(o_spi_miso),
        .i_spi_mosi(i_spi_mosi),
        .i_spi_slave_select(i_spi_ss)
    );

    wire [7:0] dispatched_spi_message;

    wire dispatched_top_level_command_flag;
    wire dispatched_motion_bufferring_command_flag;
	
	SPI_Message_Dispatcher spi_message_dispatcher (
        .i_sys_clock(i_sys_clock),
        .i_data_ready(spi_rx_data_valid),
        .i_data_bits(spi_rx_data_bits),
        .o_is_motion_bufferring_command(dispatched_motion_bufferring_command_flag),
        .o_is_top_level_command(dispatched_top_level_command_flag),
        .o_data_bits(dispatched_spi_message)
    );

    wire top_level_command_ready;
    wire [31:0] top_level_command_bits;

    Bits_Connector_8_To_32 top_level_command_connector(
        .i_sys_clock(i_sys_clock),
        .i_data_ready(dispatched_top_level_command_flag),
        .i_data_bits(dispatched_spi_message),
        .o_data_ready(top_level_command_ready),
        .o_data_bits(top_level_command_bits)
    );

    wire cross_axis_motion_command_ready;
    wire [2:0] selected_axis_no;
    wire [7:0] motion_bufferring_command_bits;

    Motion_Command_Carrier motion_bufferring_command_carrier(
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(dispatched_motion_bufferring_command_flag),
        .i_instruction_bits(dispatched_spi_message),
        .o_cross_axis_selected(cross_axis_motion_command_ready),
        .o_selected_axis_no(selected_axis_no),
        .o_instruction_bits(motion_bufferring_command_bits)
    );

    wire connected_cross_axis_motion_command_ready;
    wire [23:0] connected_cross_axis_motion_command_bits;

    Bits_Connector_8_To_24 cross_axis_command_connector(
        .i_sys_clock(i_sys_clock),
        .i_data_ready(cross_axis_motion_command_ready),
        .i_data_bits(motion_bufferring_command_bits),
        .o_data_ready(connected_cross_axis_motion_command_ready),
        .o_data_bits(connected_cross_axis_motion_command_bits)
    );

    SPI_Replier spi_replier (
        .i_sys_clock(i_sys_clock),
        .i_spi_tx_acknowledged(spi_tx_ack),
        .i_reply_data_ready(connected_cross_axis_motion_command_ready),
        .i_reply_data_bits(connected_cross_axis_motion_command_bits),
        .o_spi_tx_ready(spi_tx_ready),
        .o_spi_tx_bits(spi_tx_bits)
    );

endmodule