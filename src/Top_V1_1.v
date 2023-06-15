`include "./include/config.vh"
`include "./motion/config.vh"

module Top_V1_1(
    input sys_clock,

    input i_spi_clock,
    output o_spi_miso,
    input i_spi_mosi,
    input i_spi_ss,        // active low

    input i_axis1_positive_limit_switch_signal,
    input i_axis1_negative_limit_switch_signal,
    input i_axis2_positive_limit_switch_signal,
    input i_axis2_negative_limit_switch_signal,
    input i_axis3_positive_limit_switch_signal,
    input i_axis3_negative_limit_switch_signal,

    output o_axis1_direction,
    output o_axis1_pulse,
    output o_axis2_direction,
    output o_axis2_pulse,
    output o_axis3_direction,
    output o_axis3_pulse
);

    // wire sys_clock;
    // PLL __ (.CLKI(i_sys_clock), .CLKOP(sys_clock));

    wire spi_tx_ready;
    wire [7:0] spi_tx_bits;
    wire spi_tx_next_bit;
    wire spi_tx_ack;

    wire [7:0] spi_rx_data_bits;
    wire spi_rx_data_valid;

    SPI_Slave spi_instance (
        .i_sys_clock(sys_clock),          // FPGA Clock
        .o_tx_acknowldged(spi_tx_ack),
        .i_tx_data_valid(spi_tx_ready),
        .i_tx_data_bits(spi_tx_bits),
        .i_tx_data_next_bit(spi_tx_next_bit),
        .o_rx_data_valid(spi_rx_data_valid),
        .o_rx_data_bits(spi_rx_data_bits),

        .i_spi_clock(i_spi_clock),
        .o_spi_miso(o_spi_miso),
        .i_spi_mosi(i_spi_mosi),
        .i_spi_slave_select(i_spi_ss)
    );

    wire [7:0] dispatched_spi_message;

    wire dispatched_top_level_command_flag;
    wire dispatched_motion_command_flag;

    SPI_Message_Dispatcher_V1_1 spi_message_dispatcher (
        .i_sys_clock(sys_clock),
        .i_data_ready(spi_rx_data_valid),
        .i_data_bits(spi_rx_data_bits),
        .o_is_motion_command(dispatched_motion_command_flag),
        .o_is_top_level_command(dispatched_top_level_command_flag),
        .o_data_bits(dispatched_spi_message)
    );

    wire top_level_command_ready;
    wire [8 * (`TOP_LEVEL_COMMAND_SIZE_IN_BYTES) - 1:0] top_level_command_bits;
    wire reset;

    Bits_Connector_Byte_To_N_Bytes #(.N(`TOP_LEVEL_COMMAND_SIZE_IN_BYTES)) top_level_command_connector(
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_data_ready(dispatched_top_level_command_flag),
        .i_data_bits(dispatched_spi_message),
        .o_data_ready(top_level_command_ready),
        .o_data_bits(top_level_command_bits)
    );

    wire version_query;

    wire polarity_config;
    wire [1:0] polarity_config_axis_no;
    wire polarity_config_positive_direction_voltage_polarity;
    wire polarity_config_pulse_enabling_voltage_polarity;
    wire polarity_config_positive_limit_switch_enabling_polarity;
    wire polarity_config_negative_limit_switch_enabling_polarity;
    wire [7:0] polarity_config_pulse_width;

    wire trigger_config_ready;
    wire trigger_config_enable_triggers;

    wire set_speed;
    wire [1:0] set_speed_axis_no;
    wire [8:0] set_speed_level;
    wire [17:0] set_speed_reciprocal;

    wire motion_start;
    wire motion_stop;

    wire motion_state_query;
    wire [1:0] motion_state_query_axis_no;

    wire should_reset_direction;
    wire [2:0] direction_reset_mask;

    Top_Level_Command_Decoder_V1_1 top_level_decoder(
        .i_sys_clock(sys_clock),
        .i_instruction_ready(top_level_command_ready),
        .i_instruction_bits(top_level_command_bits),

        .o_reset(reset),
        .o_version_query(version_query),

        .o_polarity_config_ready(polarity_config),
        .o_polarity_config_axis_no(polarity_config_axis_no),
        .o_polarity_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .o_polarity_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .o_polarity_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .o_polarity_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .o_polarity_config_pulse_width(polarity_config_pulse_width),

        .o_trigger_config_ready(trigger_config_ready),
        .o_trigger_config_enable_triggers(trigger_config_enable_triggers),

        .o_set_speed(set_speed),
        .o_set_speed_axis_no(set_speed_axis_no),
        .o_set_speed_level(set_speed_level),
        .o_set_speed_reciprocal(set_speed_reciprocal),

        .o_should_reset_direction(should_reset_direction),
        .o_direction_reset_mask(direction_reset_mask),

        .o_motion_start(motion_start),
        .o_motion_stop(motion_stop),

        .o_motion_state_query(motion_state_query),
        .o_motion_state_query_axis_no(motion_state_query_axis_no)
    );

    wire is_under_motion;
    wire [`AXIS_NUMBER - 1:0] axis_limit_triggerd;

    Debounced_Limit_Trigger_V1_1 axis1_limit_trigger (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_config(polarity_config && polarity_config_axis_no == `AXIS_ONE),
        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_set_monitoring_direction(should_reset_direction),
        .i_set_monitoring_direction_to_positive(direction_reset_mask[`AXIS_ONE]),
        .i_set(trigger_config_ready),
        .i_enable(trigger_config_enable_triggers),
        .i_is_under_motion(is_under_motion),
        .i_positive_limit_switch_signal(i_axis1_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis1_negative_limit_switch_signal),
        .o_is_triggered(axis_limit_triggerd[`AXIS_ONE])
    );

    Debounced_Limit_Trigger_V1_1 axis2_limit_trigger (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_config(polarity_config && polarity_config_axis_no == `AXIS_TWO),
        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_set_monitoring_direction(should_reset_direction),
        .i_set_monitoring_direction_to_positive(direction_reset_mask[`AXIS_TWO]),
        .i_set(trigger_config_ready),
        .i_enable(trigger_config_enable_triggers),
        .i_is_under_motion(is_under_motion),
        .i_positive_limit_switch_signal(i_axis2_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis2_negative_limit_switch_signal),
        .o_is_triggered(axis_limit_triggerd[`AXIS_TWO])
    );

    Debounced_Limit_Trigger_V1_1 axis3_limit_trigger (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_config(polarity_config && polarity_config_axis_no == `AXIS_THREE),
        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_set_monitoring_direction(should_reset_direction),
        .i_set_monitoring_direction_to_positive(direction_reset_mask[`AXIS_THREE]),
        .i_set(trigger_config_ready),
        .i_enable(trigger_config_enable_triggers),
        .i_is_under_motion(is_under_motion),
        .i_positive_limit_switch_signal(i_axis3_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis3_negative_limit_switch_signal),
        .o_is_triggered(axis_limit_triggerd[`AXIS_THREE])
    );

    wire cross_axis_command_parsed;
    wire single_axis_command_parsed;
    wire [7:0] bufferring_command_bits;

    Motion_Command_Byte_By_Byte_Parser_V1_1 parser (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_instruction_ready(dispatched_motion_command_flag),
        .i_instruction_bits(dispatched_spi_message),
        .o_is_cross_axis_command(cross_axis_command_parsed),
        .o_is_single_axis_command(single_axis_command_parsed),
        .o_command_bits(bufferring_command_bits)
    );

    wire read_cross_axis_command;
    wire has_read_cross_axis_command;
    wire [8 * (`CROSS_AXIS_COMMAND_SIZE_IN_BYTES) - 1: 0] read_cross_axis_command_bits;
    wire has_no_next_command;

    Cross_Axis_Command_Buffer_V1_1 cross_axis_command_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_data_ready(cross_axis_command_parsed),
        .i_data_bits(bufferring_command_bits),
        .i_read_enable(read_cross_axis_command),
        .o_command_ready(has_read_cross_axis_command),
        .o_command_bits(read_cross_axis_command_bits),
        .o_empty(has_no_next_command)
    );

    wire cross_axis_command_decoded;
    wire [7:0] decoded_command_no;
    wire [31:0] decoded_motion_time;

    Cross_Axis_Motion_Command_Decoder_V1_1 cross_axis_command_decoder (
        .i_sys_clock(sys_clock),
        .i_instruction_ready(has_read_cross_axis_command),
        .i_instruction_bits(read_cross_axis_command_bits),
        .o_ready(cross_axis_command_decoded),
        .o_command_no(decoded_command_no),
        .o_motion_time(decoded_motion_time)
    );

    wire read_single_axis_command;
    wire has_read_single_axis_command;
    wire [8 * (`MAX_MOTION_COMMAND_SIZE) - 1: 0] read_single_axis_command_bits;

    Single_Axis_Command_Buffer_V1_1 single_axis_motion_command_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_data_ready(single_axis_command_parsed),
        .i_data_bits(bufferring_command_bits),
        .i_read_enable(read_single_axis_command),
        .o_command_ready(has_read_single_axis_command),
        .o_command_bits(read_single_axis_command_bits)
    );

    wire speed_change;
    wire [1:0] speed_change_axis_no;
    wire speed_change_direction;
    wire speed_changed;
    wire should_stop;
    wire [17:0] reciprocal_of_speed;
    wire [`AXIS_NUMBER - 1:0] axis_stopped;
    wire [8:0] axis1_speed_level;
    wire [8:0] axis2_speed_level;
    wire [8:0] axis3_speed_level;

    Speed_Controller_V1_1 speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(motion_start),
        .i_save_speed(set_speed),
        .i_save_axis_no(set_speed_axis_no),
        .i_speed_level(set_speed_level),
        .i_reciprocal_of_speed(set_speed_reciprocal),
        .i_change_speed(speed_change),
        .i_change_axis_no(speed_change_axis_no),
        .i_increase_or_decrease(speed_change_direction),
        .o_speed_changed(speed_changed),
        .o_should_stop(should_stop),
        .o_reciprocal_of_speed(reciprocal_of_speed),
        .o_axis_stopped(axis_stopped),
        .o_axis1_speed_level(axis1_speed_level),
        .o_axis2_speed_level(axis2_speed_level),
        .o_axis3_speed_level(axis3_speed_level)
    );

    wire should_calculate;
    wire calculate_time_overflows;
    wire [31:0] calculate_time;
    wire [8 * (`MAX_MOTION_COMMAND_SIZE) - 1: 0] calculate_motion_command;
    wire [`AXIS_NUMBER - 1:0] enable_pulses;

    wire [7:0] command_no_under_execution;
    wire [31:0] elapsed_time;

    wire motion_position_calculated;
    wire [36:0] calculated_motion_position_bits;

    Central_Controller_V1_1 central_controller (
        .i_sys_clock(sys_clock),

        .i_cross_axis_command_buffer_has_next(~has_no_next_command),
        .o_read_cross_axis_command(read_cross_axis_command),
        .i_decoded_cross_axis_command_ready(cross_axis_command_decoded),
        .i_decoded_cross_axis_command_no(decoded_command_no),
        .i_decoded_cross_axis_motion_time(decoded_motion_time),
        .i_decoded_cross_axis_axis1_transformation_label(),
        .i_decoded_cross_axis_axis2_transformation_label(),
        .i_decoded_cross_axis_axis3_transformation_label(),

        .o_read_axis_motion_command(read_single_axis_command),
        .i_axis_motion_command_ready(has_read_single_axis_command),
        .i_axis_motion_command_bits(read_single_axis_command_bits),

        .o_calculate(should_calculate),
        .o_calculate_time_overflows(calculate_time_overflows),
        .o_cacluate_time(calculate_time),
        .o_calculate_motion_command(calculate_motion_command),

        .i_calculated(motion_position_calculated),
        .i_calculated_bits(calculated_motion_position_bits),

        .i_axis_stopped(axis_stopped),
        .o_should_change_speed(speed_change),
        .o_axis_no_to_change_speed_for(speed_change_axis_no),
        .o_should_increase_speed(speed_change_direction),
        .i_speed_changed(speed_changed),
        .i_should_stop_after_change(should_stop),
        .i_reciprocal_of_speed(reciprocal_of_speed),

        .i_axis_limit_triggered(axis_limit_triggerd),
        .o_enable_pulses(enable_pulses),

        .i_reset(reset),
        .i_start(motion_start),
        .i_stop(motion_stop),

        .o_is_under_motion(is_under_motion),
        .o_command_no_under_execution(command_no_under_execution),
        .o_elapsed_time(elapsed_time)
    );

    wire decoded_is_at_rest;
    wire [31:0] decoded_resting_position;
    wire decoded_is_polynomial_3rd_degree;
    wire [36:0] decoded_a3_polynomial_3rd_degree;
    wire [36:0] decoded_a2_polynomial_3rd_degree;
    wire [36:0] decoded_a1_polynomial_3rd_degree;
    wire [36:0] decoded_a0_polynomial_3rd_degree;
    wire [31:0] decoded_ending_position_polynomial_3rd_degree;

    wire decoded_is_simple_harmonic;
    wire [36:0] decoded_amplitude_simple_harmonic;
    wire [21:0] decoded_omega_simple_harmonic;
    wire [17:0] decoded_phi0_simple_harmonic;
    wire [36:0] decoded_p0_simple_harmonic;
    wire [31:0] decoded_ending_position_simple_harmonic;

    Single_Axis_Motion_Command_Decoder_V1_1 single_axis_command_decoder (
        .i_sys_clock(sys_clock),
        .i_instruction_ready(should_calculate),
        .i_instruction_bits(calculate_motion_command),

        .o_is_at_rest(decoded_is_at_rest),
        .o_resting_position(decoded_resting_position),

        .o_is_polynomial_3rd_degree(decoded_is_polynomial_3rd_degree),
        .o_a3_polynomial_3rd_degree(decoded_a3_polynomial_3rd_degree),
        .o_a2_polynomial_3rd_degree(decoded_a2_polynomial_3rd_degree),
        .o_a1_polynomial_3rd_degree(decoded_a1_polynomial_3rd_degree),
        .o_a0_polynomial_3rd_degree(decoded_a0_polynomial_3rd_degree),
        .o_ending_position_polynomial_3rd_degree(decoded_ending_position_polynomial_3rd_degree),

        .o_is_simple_harmonic(decoded_is_simple_harmonic),
        .o_amplitude_simple_harmonic(decoded_amplitude_simple_harmonic),
        .o_omega_simple_harmonic(decoded_omega_simple_harmonic),
        .o_phi0_simple_harmonic(decoded_phi0_simple_harmonic),
        .o_p0_simple_harmonic(decoded_p0_simple_harmonic),
        .o_ending_position_simple_harmonic(decoded_ending_position_simple_harmonic)
    );

    wire [64:0] motion_addend1;
    wire [64:0] motion_addend2;

    wire [64:0] addend1 = motion_addend1;
    wire [64:0] addend2 = motion_addend2;
    wire [64:0] sum;

    Signed_True_Form_Adder_Substractor_64Bit adder_instance (
        .i_is_adding(1'b1),
        .i_a(addend1),
        .i_b(addend2),
        .o_result(sum)
    );

    wire [36:0] motion_multiplier;
    wire [36:0] motion_multiplicand;

    wire [36:0] vector_multiplier;
    wire [36:0] vector_multiplicand;

    wire [36:0] multiplier = motion_multiplier;
    wire [36:0] multiplicand = motion_multiplicand;
    wire [72:0] product;

    Signed_True_Form_Multiplier_36x36 multiplier_instance (
        .i_mulplier(multiplier),
        .i_multiplicand(multiplicand),
        .o_product(product)
    );

    Serialized_Motion_Calculator_V1_1 calculator_instance (
        .i_sys_clock(sys_clock),
        .i_t_overflows(calculate_time_overflows),
        .i_unsigned_t(calculate_time),
        .i_is_at_rest(decoded_is_at_rest),
        .i_resting_position_bits(decoded_resting_position),

        .i_is_3rd_degree_polynomial(decoded_is_polynomial_3rd_degree),
        .i_a3(decoded_a3_polynomial_3rd_degree),
        .i_a2(decoded_a2_polynomial_3rd_degree),
        .i_a1(decoded_a1_polynomial_3rd_degree),
        .i_a0(decoded_a0_polynomial_3rd_degree),
        .i_ending_position_3rd_degree_polynomial(decoded_ending_position_polynomial_3rd_degree),

        .i_is_harmonic(decoded_is_simple_harmonic),
        .i_amplitude_bits(decoded_amplitude_simple_harmonic),
        .i_omega_bits(decoded_omega_simple_harmonic),
        .i_phi0_bits(decoded_phi0_simple_harmonic),
        .i_p0_bits(decoded_p0_simple_harmonic),
        .i_ending_position_harmonic(decoded_ending_position_simple_harmonic),

        .o_multipler(motion_multiplier),
        .o_multiplicand(motion_multiplicand),
        .i_product(product),

        .o_addend1(motion_addend1),
        .o_addend2(motion_addend2),
        .i_sum(sum),

        .o_position_ready(motion_position_calculated),
        .o_position_bits(calculated_motion_position_bits)
    );

    Direction_Controller_V1_1 direction_controller (
        .i_sys_clock(sys_clock),
        .i_polarity_config(polarity_config),
        .i_polarity_config_axis_no(polarity_config_axis_no),
        .i_polarity_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .i_set_direction(should_reset_direction),
        .i_direction_mask(direction_reset_mask),
        .o_directions({o_axis3_direction, o_axis2_direction, o_axis1_direction})
    );

    Simple_Pulse_Issuer_V1_1 axis1_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_no == `AXIS_ONE),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_ONE]),
        .o_pulse(o_axis1_pulse)
    );

    Simple_Pulse_Issuer_V1_1 axis2_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_no == `AXIS_TWO),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_TWO]),
        .o_pulse(o_axis2_pulse)
    );

    Simple_Pulse_Issuer_V1_1 axis3_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_no == `AXIS_THREE),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_THREE]),
        .o_pulse(o_axis3_pulse)
    );

    reg reply_data_ready;
    reg [63:0] reply_data_bits;

    always @(posedge sys_clock) begin
        reply_data_ready <= version_query || motion_state_query;
        if (version_query) begin
            reply_data_bits <= `CONFIGUREWARE_VERSION;
        end else if (motion_state_query) begin
            case (motion_state_query_axis_no)
                0: begin
                    reply_data_bits <= { command_no_under_execution, { is_under_motion, 4'd0, axis_limit_triggerd }, 16'd0,
                        elapsed_time };
                end
                1: begin
                    reply_data_bits <= { 32'd0,
                        { axis_limit_triggerd[`AXIS_ONE], 7'd0 }, {15'd0, axis1_speed_level} };
                end
                // 2: begin
                //     reply_data_bits <= { 32'd0,
                //         { axis_limit_triggerd[`AXIS_TWO], 7'd0 }, 24'd0 };
                // end
                // 3: begin
                //     reply_data_bits <= { 32'd0,
                //         { axis_limit_triggerd[`AXIS_THREE], 7'd0 }, 24'd0 };
                // end
            endcase
        end
    end

    SPI_Replier spi_replier (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_spi_tx_acknowledged(spi_tx_ack),
        .i_reply_data_ready(reply_data_ready),
        .i_reply_data_bits(reply_data_bits),
        .o_spi_tx_ready(spi_tx_ready),
        .o_spi_tx_bits(spi_tx_bits),
        .o_spi_tx_next_bit(spi_tx_next_bit)
    );

endmodule