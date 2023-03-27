`define TOP_COMMAND_SIZE_IN_BYTES 8
`define MOTION_BUFFERRING_COMMAND_SIZE_IN_BYTES 20

`define CROSS_AXIS_COMMAND_SIZE_IN_BYTES 8
`define SINGLE_AXIS_COMMAND_SIZE_IN_BYTES 20

// TODO: 协议参数使用统一宏定义
module Top(
    input i_sys_clock,

    input i_spi_clock,
    output o_spi_miso,
    input i_spi_mosi,
    input i_spi_ss,        // active low

    output o_motor_pre_examiner_pulse,
    output o_motor_pre_examiner_direction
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
	
	SPI_Message_Dispatcher #(
        .TOP_LEVEL_COMMAND_SIZE_IN_BYTES(`TOP_COMMAND_SIZE_IN_BYTES),
        .MOTION_BUFFERRING_COMMAND_SIZE_IN_BYTES(`MOTION_BUFFERRING_COMMAND_SIZE_IN_BYTES)
    ) spi_message_dispatcher (
        .i_sys_clock(i_sys_clock),
        .i_data_ready(spi_rx_data_valid),
        .i_data_bits(spi_rx_data_bits),
        .o_is_motion_bufferring_command(dispatched_motion_bufferring_command_flag),
        .o_is_top_level_command(dispatched_top_level_command_flag),
        .o_data_bits(dispatched_spi_message)
    );

    wire top_level_command_ready;
    wire [8 * (`TOP_COMMAND_SIZE_IN_BYTES) - 1:0] top_level_command_bits;

    Bits_Connector_Byte_To_N_Bytes #(.N(`TOP_COMMAND_SIZE_IN_BYTES)) top_level_command_connector(
        .i_sys_clock(i_sys_clock),
        .i_data_ready(dispatched_top_level_command_flag),
        .i_data_bits(dispatched_spi_message),
        .o_data_ready(top_level_command_ready),
        .o_data_bits(top_level_command_bits)
    );

    wire pre_exam_config;
    wire [31:0] pre_exam_period;
    wire [15:0] pre_exam_pulse_width;
    wire pre_exam_positive_direction_voltage_polarity;
    wire pre_exam_pulse_enabling_voltage_polarity;

    wire pre_exam_config_acceleration;
    wire [7:0] pre_exam_acceleration;
    wire [7:0] pre_exam_deceleration;
    wire [15:0] pre_exam_max_speed;

    wire pre_exam_config_direction_and_length;
    wire pre_exam_move_along_positive_direction;
    wire [31:0] pre_exam_length_at_max_speed;

    wire pre_exam_start;
    wire pre_exam_stop;

    TopLevelCommandDecoder top_level_decoder(
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(top_level_command_ready),
        .i_instruction_bits(top_level_command_bits),

        .o_pre_exam_config(pre_exam_config),
        .o_pre_exam_period(pre_exam_period),
        .o_pre_exam_pulse_width(pre_exam_pulse_width),
        .o_pre_exam_positive_direction_voltage_polarity(pre_exam_positive_direction_voltage_polarity),
        .o_pre_exam_pulse_enabling_voltage_polarity(pre_exam_pulse_enabling_voltage_polarity),

        .o_pre_exam_config_acceleration(pre_exam_config_acceleration),
        .o_pre_exam_acceleration(pre_exam_acceleration),
        .o_pre_exam_deceleration(pre_exam_deceleration),
        .o_pre_exam_max_speed(pre_exam_max_speed),

        .o_pre_exam_config_direction_and_length(pre_exam_config_direction_and_length),
        .o_pre_exam_move_along_positive_direction(pre_exam_move_along_positive_direction),
        .o_pre_exam_length_at_max_speed(pre_exam_length_at_max_speed),

        .o_pre_exam_start(pre_exam_start),
        .o_pre_exam_stop(pre_exam_stop)
    );

    wire motor_pre_examiner_enable_pulse_output;
    wire motor_pre_examiner_in_positive_direction;
    wire [15:0] motor_pre_examiner_speed;

    Motor_Pre_Examiner motor_pre_examiner(
        .i_config_clock(i_sys_clock),
        .i_config_ppi_data_ready(pre_exam_config),
        .i_config_period(pre_exam_period),
        .i_config_pulse_width(),

        .i_config_velocity_ready(pre_exam_config_acceleration),
        .i_config_max_speed(pre_exam_max_speed),
        .i_config_acceleration(pre_exam_acceleration),
        .i_config_deceleration(pre_exam_deceleration),

        .i_config_length_ready(pre_exam_config_direction_and_length),
        .i_config_in_positive_direction(pre_exam_move_along_positive_direction),
        .i_config_length_at_max_speed(pre_exam_length_at_max_speed),

        .i_sys_clock(i_sys_clock),
        .i_start(pre_exam_start),
        .i_stop(pre_exam_stop),

        .o_enable_pulse_output(motor_pre_examiner_enable_pulse_output),
        .o_in_positive_direction(motor_pre_examiner_in_positive_direction),
        .o_speed(motor_pre_examiner_speed),
        .o_position()
    );

    Periodical_Pulse_Issuer motor_pre_examiner_pulse_issuer(
        .i_config_clock(i_sys_clock),
        .i_config_period(),
        .i_config_data_ready(pre_exam_config),
        .i_config_pulse_width(pre_exam_pulse_width),
        .i_config_positive_direction_voltage_polarity(pre_exam_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(pre_exam_pulse_enabling_voltage_polarity),

        .i_sys_clock(i_sys_clock),
        .i_output_enable(motor_pre_examiner_enable_pulse_output),
        .i_pulses_to_emit(motor_pre_examiner_speed),
        .i_is_positive_direction(motor_pre_examiner_in_positive_direction),

        .o_pulse(o_motor_pre_examiner_pulse),
        .o_direction(o_motor_pre_examiner_direction)
    );



    wire cross_axis_command_ready;
    wire single_axis_command_ready;
    wire [8 * (`CROSS_AXIS_COMMAND_SIZE_IN_BYTES) - 1:0] cross_axis_command_bits;
    wire [8 * (`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES) - 1:0] single_axis_command_bits;

    Motion_Command_Carrier motion_bufferring_command_carrier(
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(dispatched_motion_bufferring_command_flag),
        .i_instruction_bits(dispatched_spi_message),
        .o_cross_axis_command_ready(cross_axis_command_ready),
        .o_cross_axis_command_bits(cross_axis_command_bits),
        .o_single_axis_command_ready(single_axis_command_ready),
        .o_single_axis_command_bits(single_axis_command_bits)
    );

    SPI_Replier spi_replier (
        .i_sys_clock(i_sys_clock),
        .i_spi_tx_acknowledged(spi_tx_ack),
        .i_reply_data_ready(top_level_command_ready),
        .i_reply_data_bits(top_level_command_bits),
        .o_spi_tx_ready(spi_tx_ready),
        .o_spi_tx_bits(spi_tx_bits)
    );

endmodule