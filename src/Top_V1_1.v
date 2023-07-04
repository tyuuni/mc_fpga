`include "./include/config.vh"
`include "./motion/config.vh"

module Top_V1_1(
    input i_sys_clock,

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
    input i_axis4_positive_limit_switch_signal,
    input i_axis4_negative_limit_switch_signal,
    input i_axis5_positive_limit_switch_signal,
    input i_axis5_negative_limit_switch_signal,

    output o_axis1_direction,
    output o_axis1_pulse,
    output o_axis2_direction,
    output o_axis2_pulse,
    output o_axis3_direction,
    output o_axis3_pulse,
    output o_axis4_direction,
    output o_axis4_pulse,
    output o_axis5_direction,
    output o_axis5_pulse
);

    wire sys_clock;
    PLL __ (.CLKI(i_sys_clock), .CLKOP(sys_clock));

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
//        .i_reset(reset),
        .i_data_ready(dispatched_top_level_command_flag),
        .i_data_bits(dispatched_spi_message),
        .o_data_ready(top_level_command_ready),
        .o_data_bits(top_level_command_bits)
    );

    wire version_query;

    wire polarity_config;
    wire [`AXIS_NUMBER - 1:0] polarity_config_axis_mask;
    wire polarity_config_positive_direction_voltage_polarity;
    wire polarity_config_pulse_enabling_voltage_polarity;
    wire polarity_config_positive_limit_switch_enabling_polarity;
    wire polarity_config_negative_limit_switch_enabling_polarity;
    wire [7:0] polarity_config_pulse_width;

    wire trigger_config_ready;
    wire trigger_config_enable_triggers;

    wire set_speed;
    wire [`AXIS_NUMBER - 1:0] set_speed_axis_mask;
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
        .o_polarity_config_axis_mask(polarity_config_axis_mask),
        .o_polarity_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .o_polarity_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .o_polarity_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .o_polarity_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .o_polarity_config_pulse_width(polarity_config_pulse_width),

        .o_trigger_config_ready(trigger_config_ready),
        .o_trigger_config_enable_triggers(trigger_config_enable_triggers),

        .o_set_speed(set_speed),
        .o_set_speed_axis_mask(set_speed_axis_mask),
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
        .i_config(polarity_config & polarity_config_axis_mask[`AXIS_ONE]),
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
        .i_config(polarity_config & polarity_config_axis_mask[`AXIS_TWO]),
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
        .i_config(polarity_config & polarity_config_axis_mask[`AXIS_THREE]),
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

    wire is_indicator;
    wire is_motion;
    wire [`AXIS_NUMBER - 1:0] bufferring_axis_no_mask;
    wire [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] indicator_bits;
    wire [`MOTION_COMMAND_BIT_WIDTH - 1:0] motion_bits;

    Motion_Command_Byte_By_Byte_Parser_V1_1 parser (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_instruction_ready(dispatched_motion_command_flag),
        .i_instruction_bits(dispatched_spi_message),
        .o_axis_mask(bufferring_axis_no_mask),
        .o_is_indicator(is_indicator),
        .o_indicator_bits(indicator_bits),
        .o_is_motion(is_motion),
        .o_motion_bits(motion_bits)
    );

    wire initialize_speed;
    wire [1:0] axis1_next_motion;
    wire [`AXIS_NUMBER - 1:0] switch_to_next;
    wire [`AXIS_NUMBER - 1:0] next_motion_valid;
    wire [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] axis1_current_indicator;
    wire axis1_has_next_indicator;

    Motion_Buffer_V1_1 axis1_motion_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .o_empty(),

        .i_indicator_ready(is_indicator & bufferring_axis_no_mask[`AXIS_ONE]),
        .i_indicator_bits(indicator_bits),
        .i_motion_ready(is_motion & bufferring_axis_no_mask[`AXIS_ONE]),
        .i_motion_bits(motion_bits),

        .i_start(motion_start),
        .i_stop(motion_stop),

        .o_next_motion_valid(next_motion_valid[`AXIS_ONE]),
        .o_next_motion(axis1_next_motion),
        .i_read_next(initialize_speed | switch_to_next[`AXIS_ONE]),
        .o_current_indicator(axis1_current_indicator),
        .o_next_indicator_valid(axis1_has_next_indicator)
    );

    wire [1:0] axis2_next_motion;
    wire [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] axis2_current_indicator;
    wire axis2_has_next_indicator;

    Motion_Buffer_V1_1 axis2_motion_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .o_empty(),

        .i_indicator_ready(is_indicator & bufferring_axis_no_mask[`AXIS_TWO]),
        .i_indicator_bits(indicator_bits),
        .i_motion_ready(is_motion & bufferring_axis_no_mask[`AXIS_TWO]),
        .i_motion_bits(motion_bits),

        .i_start(motion_start),
        .i_stop(motion_stop),

        .o_next_motion_valid(next_motion_valid[`AXIS_TWO]),
        .o_next_motion(axis2_next_motion),
        .i_read_next(initialize_speed | switch_to_next[`AXIS_TWO]),
        .o_current_indicator(axis2_current_indicator),
        .o_next_indicator_valid(axis2_has_next_indicator)
    );

    wire [1:0] axis3_next_motion;
    wire [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] axis3_current_indicator;
    wire axis3_has_next_indicator;

    Motion_Buffer_V1_1 axis3_motion_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .o_empty(),

        .i_indicator_ready(is_indicator & bufferring_axis_no_mask[`AXIS_THREE]),
        .i_indicator_bits(indicator_bits),
        .i_motion_ready(is_motion & bufferring_axis_no_mask[`AXIS_THREE]),
        .i_motion_bits(motion_bits),


        .i_start(motion_start),
        .i_stop(motion_stop),

        .o_next_motion_valid(next_motion_valid[`AXIS_THREE]),
        .o_next_motion(axis3_next_motion),
        .i_read_next(initialize_speed | switch_to_next[`AXIS_THREE]),
        .o_current_indicator(axis3_current_indicator),
        .o_next_indicator_valid(axis3_has_next_indicator)
    );

    wire force_stop;
    wire [`AXIS_NUMBER - 1:0] axis_halted;
    wire [`AXIS_NUMBER - 1:0] axis_stopped;
    wire [31:0] elapsed_time;

    Motion_Director_V1_1 motion_director (
        .i_sys_clock(sys_clock),
        .i_limit_triggered(axis_limit_triggerd),
        .i_axis_halted(axis_halted),
        .i_axis_stopped(axis_stopped),

        .o_is_under_motion(is_under_motion),
        .o_force_stop(force_stop),
        .o_initialize(initialize_speed),

        .i_reset(reset),
        .i_start(motion_start),
        .i_stop(motion_stop),

        .o_elapsed_time(elapsed_time)
    );

    wire [`AXIS_NUMBER - 1:0] axis_next_stopped;
    wire [`AXIS_NUMBER - 1:0] enable_pulses;
    wire [17:0] axis1_count_down;
    wire [17:0] axis2_count_down;
    wire [17:0] axis3_count_down;

    Pulse_Counting_Down_V1_1 axis1_counting_down (
        .i_sys_clock(sys_clock),
        .i_is_under_motion(is_under_motion),
        .i_axis_halted(axis_halted[`AXIS_ONE]),
        .i_next_axis_stopped(axis_next_stopped[`AXIS_ONE]),
        .i_axis_next_count_down(axis1_count_down),
        .o_switch_to_next(switch_to_next[`AXIS_ONE]),
        .o_enable_pulse(enable_pulses[`AXIS_ONE])
    );

    Pulse_Counting_Down_V1_1 axis2_counting_down (
        .i_sys_clock(sys_clock),
        .i_is_under_motion(is_under_motion),
        .i_axis_halted(axis_halted[`AXIS_TWO]),
        .i_next_axis_stopped(axis_next_stopped[`AXIS_TWO]),
        .i_axis_next_count_down(axis2_count_down),
        .o_switch_to_next(switch_to_next[`AXIS_TWO]),
        .o_enable_pulse(enable_pulses[`AXIS_TWO])
    );

    Pulse_Counting_Down_V1_1 axis3_counting_down (
        .i_sys_clock(sys_clock),
        .i_is_under_motion(is_under_motion),
        .i_axis_halted(axis_halted[`AXIS_THREE]),
        .i_next_axis_stopped(axis_next_stopped[`AXIS_THREE]),
        .i_axis_next_count_down(axis3_count_down),
        .o_switch_to_next(switch_to_next[`AXIS_THREE]),
        .o_enable_pulse(enable_pulses[`AXIS_THREE])
    );

    wire [8:0] axis1_speed_level;
    wire [8:0] axis1_speed_level_when_limit_triggered;
    wire [8:0] axis2_speed_level;
    wire [8:0] axis2_speed_level_when_limit_triggered;
    wire [8:0] axis3_speed_level;
    wire [8:0] axis3_speed_level_when_limit_triggered;

    Speed_Controller_V1_1 axis1_speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(motion_start),

        .i_save_speed(set_speed && set_speed_axis_mask[`AXIS_ONE]),
        .i_speed_level(set_speed_level),
        .i_reciprocal_of_speed(set_speed_reciprocal),

        .i_is_under_motion(is_under_motion),
        .i_force_stop(force_stop),
        .i_initialize(initialize_speed),
        .i_limit_triggered(axis_limit_triggerd[`AXIS_ONE]),
        .i_switch_to_next(switch_to_next[`AXIS_ONE]),
        .i_axis_next_motion_valid(next_motion_valid[`AXIS_ONE]),
        .i_axis_next_motion(axis1_next_motion),

        .o_axis_next_count_down(axis1_count_down),
        .o_axis_halted(axis_halted[`AXIS_ONE]),
        .o_axis_stopped(axis_stopped[`AXIS_ONE]),
        .o_next_axis_stopped(axis_next_stopped[`AXIS_ONE]),

        .o_axis_speed_level(axis1_speed_level),
        .o_axis_speed_level_when_limit_triggered(axis1_speed_level_when_limit_triggered)
    );

    Speed_Controller_V1_1 axis2_speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(motion_start),

        .i_save_speed(set_speed && set_speed_axis_mask[`AXIS_TWO]),
        .i_speed_level(set_speed_level),
        .i_reciprocal_of_speed(set_speed_reciprocal),

        .i_is_under_motion(is_under_motion),
        .i_force_stop(force_stop),
        .i_initialize(initialize_speed),
        .i_limit_triggered(axis_limit_triggerd[`AXIS_TWO]),
        .i_switch_to_next(switch_to_next[`AXIS_TWO]),
        .i_axis_next_motion_valid(next_motion_valid[`AXIS_TWO]),
        .i_axis_next_motion(axis2_next_motion),

        .o_axis_next_count_down(axis2_count_down),
        .o_axis_halted(axis_halted[`AXIS_TWO]),
        .o_axis_stopped(axis_stopped[`AXIS_TWO]),
        .o_next_axis_stopped(axis_next_stopped[`AXIS_TWO]),

        .o_axis_speed_level(axis2_speed_level),
        .o_axis_speed_level_when_limit_triggered(axis2_speed_level_when_limit_triggered)
    );

    Speed_Controller_V1_1 axis3_speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(motion_start),

        .i_save_speed(set_speed && set_speed_axis_mask[`AXIS_THREE]),
        .i_speed_level(set_speed_level),
        .i_reciprocal_of_speed(set_speed_reciprocal),

        .i_is_under_motion(is_under_motion),
        .i_force_stop(force_stop),
        .i_initialize(initialize_speed),
        .i_limit_triggered(axis_limit_triggerd[`AXIS_THREE]),
        .i_switch_to_next(switch_to_next[`AXIS_THREE]),
        .i_axis_next_motion_valid(next_motion_valid[`AXIS_THREE]),
        .i_axis_next_motion(axis3_next_motion),

        .o_axis_next_count_down(axis3_count_down),
        .o_axis_halted(axis_halted[`AXIS_THREE]),
        .o_axis_stopped(axis_stopped[`AXIS_THREE]),
        .o_next_axis_stopped(axis_next_stopped[`AXIS_THREE]),

        .o_axis_speed_level(axis3_speed_level),
        .o_axis_speed_level_when_limit_triggered(axis3_speed_level_when_limit_triggered)
    );

    Direction_Controller_V1_1 direction_controller (
        .i_sys_clock(sys_clock),
        .i_polarity_config(polarity_config),
        .i_polarity_config_axis_mask(polarity_config_axis_mask),
        .i_polarity_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .i_set_direction(should_reset_direction),
        .i_direction_mask(direction_reset_mask),
        .o_directions({o_axis3_direction, o_axis2_direction, o_axis1_direction})
    );

    Simple_Pulse_Issuer_V1_1 axis1_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_mask[`AXIS_ONE]),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_ONE]),
        .o_pulse(o_axis1_pulse)
    );

    Simple_Pulse_Issuer_V1_1 axis2_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_mask[`AXIS_TWO]),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_TWO]),
        .o_pulse(o_axis2_pulse)
    );

    Simple_Pulse_Issuer_V1_1 axis3_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_mask[`AXIS_THREE]),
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
                    reply_data_bits <= { { is_under_motion, 4'd0, axis_limit_triggerd }, { 5'd0, axis_halted }, 16'd0,
                        elapsed_time };
                end
                1: begin
                    reply_data_bits <= {
                        { axis_halted[`AXIS_ONE], axis_limit_triggerd[`AXIS_ONE], next_motion_valid[`AXIS_ONE], axis1_has_next_indicator, 4'd0 },
                        { 7'd0, axis1_current_indicator }, 8'd0,
                        { 7'd0, axis1_speed_level_when_limit_triggered }, {7'd0, axis1_speed_level} };
                end
                2: begin
                    reply_data_bits <= {
                        { axis_halted[`AXIS_TWO], axis_limit_triggerd[`AXIS_TWO], next_motion_valid[`AXIS_TWO], axis2_has_next_indicator, 4'd0 },
                        { 7'd0, axis2_current_indicator }, 8'd0,
                        { 7'd0, axis2_speed_level_when_limit_triggered }, {7'd0, axis2_speed_level} };
                end
                3: begin
                    reply_data_bits <= {
                       { axis_halted[`AXIS_THREE], axis_limit_triggerd[`AXIS_THREE], next_motion_valid[`AXIS_THREE], axis3_has_next_indicator, 4'd0 },
                       { 7'd0, axis3_current_indicator }, 8'd0,
                       { 7'd0, axis3_speed_level_when_limit_triggered }, {7'd0, axis3_speed_level} };
                end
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