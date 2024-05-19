`include "./include/config.vh"

module Top_V1_1 (
    input i_sys_clock,

    input  i_spi_clock,
    output o_spi_miso,
    input  i_spi_mosi,
    input  i_spi_ss,     // active low

    input i_axis0_positive_limit_switch_signal,
    input i_axis0_negative_limit_switch_signal,
    input i_axis1_positive_limit_switch_signal,
    input i_axis1_negative_limit_switch_signal,
    input i_axis2_positive_limit_switch_signal,
    input i_axis2_negative_limit_switch_signal,
    input i_axis3_positive_limit_switch_signal,
    input i_axis3_negative_limit_switch_signal,
    input i_axis4_positive_limit_switch_signal,
    input i_axis4_negative_limit_switch_signal,

    output o_axis0_direction,
    output o_axis0_pulse,
    output o_axis1_direction,
    output o_axis1_pulse,
    output o_axis2_direction,
    output o_axis2_pulse,
    output o_axis3_direction,
    output o_axis3_pulse,
    output o_axis4_direction,
    output o_axis4_pulse
);

    wire sys_clock;
    PLL __ (
        .CLKI (i_sys_clock),
        .CLKOP(sys_clock)
    );

    wire spi_tx_data_bit;
    wire spi_tx_ack;
    wire spi_rx_data_bit;
    wire spi_rx_data_valid;

    SPI_Slave_V1_1 spi_instance (
        .i_sys_clock(sys_clock),
        .o_tx_acknowledged(spi_tx_ack),
        .o_rx_data_valid(spi_rx_data_valid),
        .o_rx_data_bit(spi_rx_data_bit),

        .i_spi_clock(i_spi_clock),
        .i_spi_mosi(i_spi_mosi),
        .i_spi_slave_select(i_spi_ss)
    );

    localparam SPI_RX_DATA_N_BITS_PER_SEGMENT = 9;
    wire spi_rx_data_bits_ready;
    wire [SPI_RX_DATA_N_BITS_PER_SEGMENT - 1:0] spi_rx_data_bits;

    Bit_Connector #(
        .N(SPI_RX_DATA_N_BITS_PER_SEGMENT)
    ) spi_rx_data_connector (
        .i_sys_clock(sys_clock),
        .i_ready(spi_rx_data_valid),
        .i_bit(spi_rx_data_bit),
        .o_ready(spi_rx_data_bits_ready),
        .o_bits(spi_rx_data_bits)
    );

    wire [8:0] dispatched_spi_message;

    wire dispatched_top_level_command_flag;
    wire dispatched_motion_command_flag;

    SPI_Message_Dispatcher_V1_1 spi_message_dispatcher (
        .i_sys_clock(sys_clock),
        .i_data_ready(spi_rx_data_bits_ready),
        .i_data_bits(spi_rx_data_bits),
        .o_is_motion_command(dispatched_motion_command_flag),
        .o_is_top_level_command(dispatched_top_level_command_flag),
        .o_data_bits(dispatched_spi_message)
    );

    wire top_level_command_ready;
    wire [8 * (`TOP_LEVEL_COMMAND_SIZE_IN_BYTES) - 1:0] top_level_command_bits;

    Bits_Connector #(
        .BASE(9),
        .N(8)
    ) top_level_command_connector (
        .i_sys_clock(sys_clock),
        .i_ready(dispatched_top_level_command_flag),
        .i_bits(dispatched_spi_message),
        .o_ready(top_level_command_ready),
        .o_bits(top_level_command_bits)
    );

    wire reset;
    wire set_origin;
    wire version_query;

    wire polarity_config;
    wire [`AXIS_NUMBER - 1:0] polarity_config_axis_mask;
    wire polarity_config_positive_direction_voltage_polarity;
    wire polarity_config_pulse_enabling_voltage_polarity;
    wire polarity_config_positive_limit_switch_enabling_polarity;
    wire polarity_config_negative_limit_switch_enabling_polarity;
    wire [8:0] polarity_config_pulse_width;

    wire set_triggers;
    wire [`AXIS_NUMBER - 1:0] enable_triggers;

    wire [`AXIS_NUMBER - 1:0] working_axis_mask;
    wire [`AXIS_NUMBER - 1:0] motion_axis_mask;
    wire start_work;
    wire motion_stop;

    wire motion_state_query;
    wire motion_result_query;
    wire [2:0] motion_query_axis_no;

    wire should_reset_direction;
    wire [`AXIS_NUMBER - 1:0] direction_reset_mask;

    Top_Level_Command_Decoder_V1_1 top_level_decoder (
        .i_sys_clock(sys_clock),
        .i_instruction_ready(top_level_command_ready),
        .i_instruction_bits(top_level_command_bits[8*(`TOP_LEVEL_COMMAND_SIZE_IN_BYTES)-1:8]),

        .o_reset(reset),
        .o_set_origin(set_origin),
        .o_version_query(version_query),

        .o_polarity_config_ready(polarity_config),
        .o_polarity_config_axis_mask(polarity_config_axis_mask),
        .o_polarity_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .o_polarity_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .o_polarity_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .o_polarity_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .o_polarity_config_pulse_width(polarity_config_pulse_width),

        .o_trigger_config_ready (set_triggers),
        .o_trigger_config_enable(enable_triggers),

        .o_should_reset_direction(should_reset_direction),
        .o_direction_reset_mask  (direction_reset_mask),

        .o_motion_axis_mask(working_axis_mask),
        .o_motion_start(start_work),
        .o_motion_stop(motion_stop),

        .o_motion_state_query  (motion_state_query),
        .o_motion_result_query (motion_result_query),
        .o_motion_query_axis_no(motion_query_axis_no)
    );

    wire start_motion;
    wire motion_started;
    wire is_under_motion;
    wire [`AXIS_NUMBER - 1:0] axis_limit_triggered_duraing_motion;
    wire [`AXIS_NUMBER - 1:0] axis_triggered_instant;
    wire [`AXIS_NUMBER - 1:0] axis_positive_limit_triggered;
    wire [`AXIS_NUMBER - 1:0] axis_positive_limit_steady;
    wire [`AXIS_NUMBER - 1:0] axis_negative_limit_triggered;
    wire [`AXIS_NUMBER - 1:0] axis_negative_limit_steady;

    Debounced_Limit_Trigger_V1_1 axis0_limit_trigger (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_config(polarity_config & polarity_config_axis_mask[`AXIS_ONE]),
        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_set(set_triggers),
        .i_enable(enable_triggers[`AXIS_ONE]),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_ONE]),
        .i_positive_limit_switch_signal(i_axis0_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis0_negative_limit_switch_signal),
        .o_triggered(axis_triggered_instant[`AXIS_ONE]),
        .o_is_triggered_during_motion(axis_limit_triggered_duraing_motion[`AXIS_ONE]),
        .o_positive_steady(axis_positive_limit_steady[`AXIS_ONE]),
        .o_positive_triggered(axis_positive_limit_triggered[`AXIS_ONE]),
        .o_negative_steady(axis_negative_limit_steady[`AXIS_ONE]),
        .o_negative_triggered(axis_negative_limit_triggered[`AXIS_ONE])
    );

    Debounced_Limit_Trigger_V1_1 axis1_limit_trigger (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_config(polarity_config & polarity_config_axis_mask[`AXIS_TWO]),
        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_set(set_triggers),
        .i_enable(enable_triggers[`AXIS_TWO]),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_TWO]),
        .i_positive_limit_switch_signal(i_axis1_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis1_negative_limit_switch_signal),
        .o_triggered(axis_triggered_instant[`AXIS_TWO]),
        .o_is_triggered_during_motion(axis_limit_triggered_duraing_motion[`AXIS_TWO]),
        .o_positive_steady(axis_positive_limit_steady[`AXIS_TWO]),
        .o_positive_triggered(axis_positive_limit_triggered[`AXIS_TWO]),
        .o_negative_steady(axis_negative_limit_steady[`AXIS_TWO]),
        .o_negative_triggered(axis_negative_limit_triggered[`AXIS_TWO])
    );

    Debounced_Limit_Trigger_V1_1 axis2_limit_trigger (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_config(polarity_config & polarity_config_axis_mask[`AXIS_THREE]),
        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_set(set_triggers),
        .i_enable(enable_triggers[`AXIS_THREE]),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_THREE]),
        .i_positive_limit_switch_signal(i_axis2_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis2_negative_limit_switch_signal),
        .o_triggered(axis_triggered_instant[`AXIS_THREE]),
        .o_is_triggered_during_motion(axis_limit_triggered_duraing_motion[`AXIS_THREE]),
        .o_positive_steady(axis_positive_limit_steady[`AXIS_THREE]),
        .o_positive_triggered(axis_positive_limit_triggered[`AXIS_THREE]),
        .o_negative_steady(axis_negative_limit_steady[`AXIS_THREE]),
        .o_negative_triggered(axis_negative_limit_triggered[`AXIS_THREE])
    );

    Debounced_Limit_Trigger_V1_1 axis3_limit_trigger (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_config(polarity_config & polarity_config_axis_mask[`AXIS_FOUR]),
        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_set(set_triggers),
        .i_enable(enable_triggers[`AXIS_FOUR]),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_FOUR]),
        .i_positive_limit_switch_signal(i_axis3_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis3_negative_limit_switch_signal),
        .o_triggered(axis_triggered_instant[`AXIS_FOUR]),
        .o_is_triggered_during_motion(axis_limit_triggered_duraing_motion[`AXIS_FOUR]),
        .o_positive_steady(axis_positive_limit_steady[`AXIS_FOUR]),
        .o_positive_triggered(axis_positive_limit_triggered[`AXIS_FOUR]),
        .o_negative_steady(axis_negative_limit_steady[`AXIS_FOUR]),
        .o_negative_triggered(axis_negative_limit_triggered[`AXIS_FOUR])
    );

    Debounced_Limit_Trigger_V1_1 axis4_limit_trigger (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_config(polarity_config & polarity_config_axis_mask[`AXIS_FIVE]),
        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_set(set_triggers),
        .i_enable(enable_triggers[`AXIS_FIVE]),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_FIVE]),
        .i_positive_limit_switch_signal(i_axis4_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis4_negative_limit_switch_signal),
        .o_triggered(axis_triggered_instant[`AXIS_FIVE]),
        .o_is_triggered_during_motion(axis_limit_triggered_duraing_motion[`AXIS_FIVE]),
        .o_positive_steady(axis_positive_limit_steady[`AXIS_FIVE]),
        .o_positive_triggered(axis_positive_limit_triggered[`AXIS_FIVE]),
        .o_negative_steady(axis_negative_limit_steady[`AXIS_FIVE]),
        .o_negative_triggered(axis_negative_limit_triggered[`AXIS_FIVE])
    );

    wire is_indicator;
    wire [8:0] indicator_bits;
    wire is_motion;
    wire [`AXIS_NUMBER - 1:0] bufferring_axis_no_mask;
    wire [17:0] motion_bits;

    Motion_Command_Byte_By_Byte_Parser_V1_1 parser (
        .i_sys_clock(sys_clock),
        .i_instruction_ready(dispatched_motion_command_flag),
        .i_instruction_bits(dispatched_spi_message),
        .o_axis_mask(bufferring_axis_no_mask),
        .o_is_indicator(is_indicator),
        .o_indicator_bits(indicator_bits),
        .o_is_motion(is_motion),
        .o_motion_bits(motion_bits)
    );

    wire [35:0] axis0_next_motion;
    wire [`AXIS_NUMBER - 1:0] switch_to_next;
    wire [`AXIS_NUMBER - 1:0] next_motion_valid;
    wire [`AXIS_NUMBER - 1:0] axis_read_next_motion;
    wire [`AXIS_NUMBER - 1:0] axis_next_buffer_empty;

    Motion_Buffer_V1_1 axis0_motion_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),

        .i_motion_ready(is_motion & bufferring_axis_no_mask[`AXIS_ONE]),
        .i_motion_bits (motion_bits),

        .o_has_next_motion(next_motion_valid[`AXIS_ONE]),
        .o_next_motion_bits(axis0_next_motion),
        .i_read_next(axis_read_next_motion[`AXIS_ONE]),

        .o_next_buffer_empty(axis_next_buffer_empty[`AXIS_ONE])
    );

    wire [35:0] axis1_next_motion;

    Motion_Buffer_V1_1 axis1_motion_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),

        .i_motion_ready(is_motion & bufferring_axis_no_mask[`AXIS_TWO]),
        .i_motion_bits (motion_bits),

        .o_has_next_motion(next_motion_valid[`AXIS_TWO]),
        .o_next_motion_bits(axis1_next_motion),
        .i_read_next(axis_read_next_motion[`AXIS_TWO]),

        .o_next_buffer_empty(axis_next_buffer_empty[`AXIS_TWO])
    );

    wire [35:0] axis2_next_motion;

    Motion_Buffer_V1_1 axis2_motion_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),

        .i_motion_ready(is_motion & bufferring_axis_no_mask[`AXIS_THREE]),
        .i_motion_bits (motion_bits),

        .o_has_next_motion(next_motion_valid[`AXIS_THREE]),
        .o_next_motion_bits(axis2_next_motion),
        .i_read_next(axis_read_next_motion[`AXIS_THREE]),

        .o_next_buffer_empty(axis_next_buffer_empty[`AXIS_THREE])
    );

    wire [35:0] axis3_next_motion;

    Motion_Buffer_V1_1 axis3_motion_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),

        .i_motion_ready(is_motion & bufferring_axis_no_mask[`AXIS_FOUR]),
        .i_motion_bits (motion_bits),

        .o_has_next_motion(next_motion_valid[`AXIS_FOUR]),
        .o_next_motion_bits(axis3_next_motion),
        .i_read_next(axis_read_next_motion[`AXIS_FOUR]),

        .o_next_buffer_empty(axis_next_buffer_empty[`AXIS_FOUR])
    );

    wire [35:0] axis4_next_motion;

    Motion_Buffer_V1_1 axis4_motion_buffer (
        .i_sys_clock(sys_clock),
        .i_reset(reset),

        .i_motion_ready(is_motion & bufferring_axis_no_mask[`AXIS_FIVE]),
        .i_motion_bits (motion_bits),

        .o_has_next_motion(next_motion_valid[`AXIS_FIVE]),
        .o_next_motion_bits(axis4_next_motion),
        .i_read_next(axis_read_next_motion[`AXIS_FIVE]),

        .o_next_buffer_empty(axis_next_buffer_empty[`AXIS_FIVE])
    );

    wire preprare_first_pulse;
    wire [`AXIS_NUMBER - 1:0] force_stop;
    wire [`AXIS_NUMBER - 1:0] axis_halted;
    wire [31:0] elapsed_time;

    Motion_Director_V1_1 motion_director (
        .i_sys_clock  (sys_clock),
        .i_axis_halted(axis_halted),

        .o_initial(preprare_first_pulse),
        .o_start_motion(start_motion),
        .o_motion_started(motion_started),
        .o_is_under_motion(is_under_motion),
        .o_force_stop(force_stop),

        .i_reset(reset),

        .i_working_axis_mask(working_axis_mask),
        .o_motion_axis_mask(motion_axis_mask),
        .i_start(start_work),
        .i_stop(motion_stop),

        .o_elapsed_time(elapsed_time)
    );

    wire [`AXIS_NUMBER - 1:0] axis_next_emit_pulse;
    wire [`AXIS_NUMBER - 1:0] axis_next_reverse_direction;
    wire [`AXIS_NUMBER - 1:0] reverse_direction_after_pulse;
    wire [`AXIS_NUMBER - 1:0] enable_pulses;
    wire [19:0] axis0_count_down;
    wire [19:0] axis1_count_down;
    wire [19:0] axis2_count_down;
    wire [19:0] axis3_count_down;
    wire [19:0] axis4_count_down;

    Pulse_Counting_Down_V1_1 axis0_counting_down (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_initial(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_ONE]),
        .i_halted(axis_halted[`AXIS_ONE]),
        .i_next_emit_pulse(axis_next_emit_pulse[`AXIS_ONE]),
        .i_next_reverse_direction(axis_next_reverse_direction[`AXIS_ONE]),
        .i_next_t(axis0_count_down),
        .i_motion_time(elapsed_time[19:0]),
        .o_switch_to_next(switch_to_next[`AXIS_ONE]),
        .o_enable_pulse(enable_pulses[`AXIS_ONE]),
        .o_reverse_direction(reverse_direction_after_pulse[`AXIS_ONE])
    );

    Pulse_Counting_Down_V1_1 axis1_counting_down (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_initial(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_TWO]),
        .i_halted(axis_halted[`AXIS_TWO]),
        .i_next_emit_pulse(axis_next_emit_pulse[`AXIS_TWO]),
        .i_next_reverse_direction(axis_next_reverse_direction[`AXIS_TWO]),
        .i_next_t(axis1_count_down),
        .i_motion_time(elapsed_time[19:0]),
        .o_switch_to_next(switch_to_next[`AXIS_TWO]),
        .o_enable_pulse(enable_pulses[`AXIS_TWO]),
        .o_reverse_direction(reverse_direction_after_pulse[`AXIS_TWO])
    );

    Pulse_Counting_Down_V1_1 axis2_counting_down (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_initial(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_THREE]),
        .i_halted(axis_halted[`AXIS_THREE]),
        .i_next_emit_pulse(axis_next_emit_pulse[`AXIS_THREE]),
        .i_next_reverse_direction(axis_next_reverse_direction[`AXIS_THREE]),
        .i_next_t(axis2_count_down),
        .i_motion_time(elapsed_time[19:0]),
        .o_switch_to_next(switch_to_next[`AXIS_THREE]),
        .o_enable_pulse(enable_pulses[`AXIS_THREE]),
        .o_reverse_direction(reverse_direction_after_pulse[`AXIS_THREE])
    );

    Pulse_Counting_Down_V1_1 axis3_counting_down (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_initial(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_FOUR]),
        .i_halted(axis_halted[`AXIS_FOUR]),
        .i_next_emit_pulse(axis_next_emit_pulse[`AXIS_FOUR]),
        .i_next_reverse_direction(axis_next_reverse_direction[`AXIS_FOUR]),
        .i_next_t(axis3_count_down),
        .i_motion_time(elapsed_time[19:0]),
        .o_switch_to_next(switch_to_next[`AXIS_FOUR]),
        .o_enable_pulse(enable_pulses[`AXIS_FOUR]),
        .o_reverse_direction(reverse_direction_after_pulse[`AXIS_FOUR])
    );

    Pulse_Counting_Down_V1_1 axis4_counting_down (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_initial(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_FIVE]),
        .i_halted(axis_halted[`AXIS_FIVE]),
        .i_next_emit_pulse(axis_next_emit_pulse[`AXIS_FIVE]),
        .i_next_reverse_direction(axis_next_reverse_direction[`AXIS_FIVE]),
        .i_next_t(axis4_count_down),
        .i_motion_time(elapsed_time[19:0]),
        .o_switch_to_next(switch_to_next[`AXIS_FIVE]),
        .o_enable_pulse(enable_pulses[`AXIS_FIVE]),
        .o_reverse_direction(reverse_direction_after_pulse[`AXIS_FIVE])
    );

    Speed_Controller_V1_1 axis0_speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(start_work & working_axis_mask[`AXIS_ONE]),

        .i_initial_switch(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_ONE]),
        .i_force_stop(force_stop[`AXIS_ONE]),
        .i_limit_triggered(axis_limit_triggered_duraing_motion[`AXIS_ONE]),
        .i_switch_to_next(switch_to_next[`AXIS_ONE]),
        .i_has_next_motion(next_motion_valid[`AXIS_ONE]),
        .i_next_motion_bits(axis0_next_motion),
        .o_read_next_motion_bits(axis_read_next_motion[`AXIS_ONE]),

        .o_next_t(axis0_count_down),
        .o_halted(axis_halted[`AXIS_ONE]),
        .o_next_emit_pulse(axis_next_emit_pulse[`AXIS_ONE]),
        .o_next_reverse_direction(axis_next_reverse_direction[`AXIS_ONE])
    );

    Speed_Controller_V1_1 axis1_speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(start_work & working_axis_mask[`AXIS_TWO]),

        .i_initial_switch(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_TWO]),
        .i_force_stop(force_stop[`AXIS_TWO]),
        .i_limit_triggered(axis_limit_triggered_duraing_motion[`AXIS_TWO]),
        .i_switch_to_next(switch_to_next[`AXIS_TWO]),
        .i_has_next_motion(next_motion_valid[`AXIS_TWO]),
        .i_next_motion_bits(axis1_next_motion),
        .o_read_next_motion_bits(axis_read_next_motion[`AXIS_TWO]),

        .o_next_t(axis1_count_down),
        .o_halted(axis_halted[`AXIS_TWO]),
        .o_next_emit_pulse(axis_next_emit_pulse[`AXIS_TWO]),
        .o_next_reverse_direction(axis_next_reverse_direction[`AXIS_TWO])
    );

    Speed_Controller_V1_1 axis2_speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(start_work & working_axis_mask[`AXIS_THREE]),

        .i_initial_switch(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_THREE]),
        .i_force_stop(force_stop[`AXIS_THREE]),
        .i_limit_triggered(axis_limit_triggered_duraing_motion[`AXIS_THREE]),
        .i_switch_to_next(switch_to_next[`AXIS_THREE]),
        .i_has_next_motion(next_motion_valid[`AXIS_THREE]),
        .i_next_motion_bits(axis2_next_motion),
        .o_read_next_motion_bits(axis_read_next_motion[`AXIS_THREE]),

        .o_next_t(axis2_count_down),
        .o_halted(axis_halted[`AXIS_THREE]),
        .o_next_emit_pulse(axis_next_emit_pulse[`AXIS_THREE]),
        .o_next_reverse_direction(axis_next_reverse_direction[`AXIS_THREE])
    );

    Speed_Controller_V1_1 axis3_speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(start_work & working_axis_mask[`AXIS_FOUR]),

        .i_initial_switch(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_FOUR]),
        .i_force_stop(force_stop[`AXIS_FOUR]),
        .i_limit_triggered(axis_limit_triggered_duraing_motion[`AXIS_FOUR]),
        .i_switch_to_next(switch_to_next[`AXIS_FOUR]),
        .i_has_next_motion(next_motion_valid[`AXIS_FOUR]),
        .i_next_motion_bits(axis3_next_motion),
        .o_read_next_motion_bits(axis_read_next_motion[`AXIS_FOUR]),

        .o_next_t(axis3_count_down),
        .o_halted(axis_halted[`AXIS_FOUR]),
        .o_next_emit_pulse(axis_next_emit_pulse[`AXIS_FOUR]),
        .o_next_reverse_direction(axis_next_reverse_direction[`AXIS_FOUR])
    );

    Speed_Controller_V1_1 axis4_speed_controller (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_start(start_work & working_axis_mask[`AXIS_FIVE]),

        .i_initial_switch(preprare_first_pulse),
        .i_start_motion(start_motion & motion_axis_mask[`AXIS_FIVE]),
        .i_force_stop(force_stop[`AXIS_FIVE]),
        .i_limit_triggered(axis_limit_triggered_duraing_motion[`AXIS_FIVE]),
        .i_switch_to_next(switch_to_next[`AXIS_FIVE]),
        .i_has_next_motion(next_motion_valid[`AXIS_FIVE]),
        .i_next_motion_bits(axis4_next_motion),
        .o_read_next_motion_bits(axis_read_next_motion[`AXIS_FIVE]),

        .o_next_t(axis4_count_down),
        .o_halted(axis_halted[`AXIS_FIVE]),
        .o_next_emit_pulse(axis_next_emit_pulse[`AXIS_FIVE]),
        .o_next_reverse_direction(axis_next_reverse_direction[`AXIS_FIVE])
    );

    wire [`AXIS_NUMBER - 1:0] in_positive_directions;
    wire [`AXIS_NUMBER - 1:0] reverse_directions;

    Direction_Controller_V1_1 direction_controller (
        .i_sys_clock(sys_clock),
        .i_polarity_config(polarity_config),
        .i_polarity_config_axis_mask(polarity_config_axis_mask),
        .i_polarity_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .i_set_direction(should_reset_direction),
        .i_direction_mask(direction_reset_mask),
        .i_reverse_direction(reverse_directions),
        .o_in_positive_directions(in_positive_directions),
        .o_dir_pulse({
            o_axis4_direction,
            o_axis3_direction,
            o_axis2_direction,
            o_axis1_direction,
            o_axis0_direction
        })
    );

    Simple_Pulse_Issuer_V1_1 axis0_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_mask[`AXIS_ONE]),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_ONE]),
        .i_reverse_direction(reverse_direction_after_pulse[`AXIS_ONE]),
        .o_pulse(o_axis0_pulse),
        .o_reverse_direction(reverse_directions[`AXIS_ONE])
    );

    Simple_Pulse_Issuer_V1_1 axis1_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_mask[`AXIS_TWO]),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_TWO]),
        .i_reverse_direction(reverse_direction_after_pulse[`AXIS_TWO]),
        .o_pulse(o_axis1_pulse),
        .o_reverse_direction(reverse_directions[`AXIS_TWO])
    );

    Simple_Pulse_Issuer_V1_1 axis2_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_mask[`AXIS_THREE]),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_THREE]),
        .i_reverse_direction(reverse_direction_after_pulse[`AXIS_THREE]),
        .o_pulse(o_axis2_pulse),
        .o_reverse_direction(reverse_directions[`AXIS_THREE])
    );

    Simple_Pulse_Issuer_V1_1 axis3_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_mask[`AXIS_FOUR]),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_FOUR]),
        .i_reverse_direction(reverse_direction_after_pulse[`AXIS_FOUR]),
        .o_pulse(o_axis3_pulse),
        .o_reverse_direction(reverse_directions[`AXIS_FOUR])
    );

    Simple_Pulse_Issuer_V1_1 axis4_pulse_issuer (
        .i_sys_clock(sys_clock),
        .i_config(polarity_config && polarity_config_axis_mask[`AXIS_FIVE]),
        .i_config_pulse_width_bits(polarity_config_pulse_width),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),
        .i_reset(reset),
        .i_enable(enable_pulses[`AXIS_FIVE]),
        .i_reverse_direction(reverse_direction_after_pulse[`AXIS_FIVE]),
        .o_pulse(o_axis4_pulse),
        .o_reverse_direction(reverse_directions[`AXIS_FIVE])
    );

    wire [19:0] axis0_positive_pulse_count;
    wire [19:0] axis0_negative_pulse_count;
    wire [19:0] axis1_positive_pulse_count;
    wire [19:0] axis1_negative_pulse_count;
    wire [19:0] axis2_positive_pulse_count;
    wire [19:0] axis2_negative_pulse_count;
    wire [19:0] axis3_positive_pulse_count;
    wire [19:0] axis3_negative_pulse_count;
    wire [19:0] axis4_positive_pulse_count;
    wire [19:0] axis4_negative_pulse_count;

    wire [19:0] axis0_positive_pulse_count_on_limit_triggered;
    wire [19:0] axis0_negative_pulse_count_on_limit_triggered;
    wire [19:0] axis1_positive_pulse_count_on_limit_triggered;
    wire [19:0] axis1_negative_pulse_count_on_limit_triggered;
    wire [19:0] axis2_positive_pulse_count_on_limit_triggered;
    wire [19:0] axis2_negative_pulse_count_on_limit_triggered;
    wire [19:0] axis3_positive_pulse_count_on_limit_triggered;
    wire [19:0] axis3_negative_pulse_count_on_limit_triggered;
    wire [19:0] axis4_positive_pulse_count_on_limit_triggered;
    wire [19:0] axis4_negative_pulse_count_on_limit_triggered;

    Pulse_Counter_V1_1 axis0_pulse_counter (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_clear(set_origin),
        .i_enable_pulse(enable_pulses[`AXIS_ONE]),
        .i_in_positive_direction(in_positive_directions[`AXIS_ONE]),
        .i_record_current(axis_triggered_instant[`AXIS_ONE]),
        .o_positive_count(axis0_positive_pulse_count),
        .o_negative_count(axis0_negative_pulse_count),
        .o_recorded_positive_count(axis0_positive_pulse_count_on_limit_triggered),
        .o_recorded_negative_count(axis0_negative_pulse_count_on_limit_triggered)
    );

    Pulse_Counter_V1_1 axis1_pulse_counter (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_clear(set_origin),
        .i_enable_pulse(enable_pulses[`AXIS_TWO]),
        .i_in_positive_direction(in_positive_directions[`AXIS_TWO]),
        .i_record_current(axis_triggered_instant[`AXIS_TWO]),
        .o_positive_count(axis1_positive_pulse_count),
        .o_negative_count(axis1_negative_pulse_count),
        .o_recorded_positive_count(axis1_positive_pulse_count_on_limit_triggered),
        .o_recorded_negative_count(axis1_negative_pulse_count_on_limit_triggered)
    );

    Pulse_Counter_V1_1 axis2_pulse_counter (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_clear(set_origin),
        .i_enable_pulse(enable_pulses[`AXIS_THREE]),
        .i_in_positive_direction(in_positive_directions[`AXIS_THREE]),
        .i_record_current(axis_triggered_instant[`AXIS_THREE]),
        .o_positive_count(axis2_positive_pulse_count),
        .o_negative_count(axis2_negative_pulse_count),
        .o_recorded_positive_count(axis2_positive_pulse_count_on_limit_triggered),
        .o_recorded_negative_count(axis2_negative_pulse_count_on_limit_triggered)
    );

    Pulse_Counter_V1_1 axis3_pulse_counter (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_clear(set_origin),
        .i_enable_pulse(enable_pulses[`AXIS_FOUR]),
        .i_in_positive_direction(in_positive_directions[`AXIS_FOUR]),
        .i_record_current(axis_triggered_instant[`AXIS_FOUR]),
        .o_positive_count(axis3_positive_pulse_count),
        .o_negative_count(axis3_negative_pulse_count),
        .o_recorded_positive_count(axis3_positive_pulse_count_on_limit_triggered),
        .o_recorded_negative_count(axis3_negative_pulse_count_on_limit_triggered)
    );

    Pulse_Counter_V1_1 axis4_pulse_counter (
        .i_sys_clock(sys_clock),
        .i_reset(reset),
        .i_clear(set_origin),
        .i_enable_pulse(enable_pulses[`AXIS_FIVE]),
        .i_in_positive_direction(in_positive_directions[`AXIS_FIVE]),
        .i_record_current(axis_triggered_instant[`AXIS_FIVE]),
        .o_positive_count(axis4_positive_pulse_count),
        .o_negative_count(axis4_negative_pulse_count),
        .o_recorded_positive_count(axis4_positive_pulse_count_on_limit_triggered),
        .o_recorded_negative_count(axis4_negative_pulse_count_on_limit_triggered)
    );

    reg [8 * (`TOP_LEVEL_COMMAND_SIZE_IN_BYTES) - 1:0] axis_state;

    always @(posedge sys_clock) begin
        if (motion_state_query) begin
            case (motion_query_axis_no)
                0: begin
                    axis_state <= {
                        {motion_started, is_under_motion, 1'b0, axis_halted},
                        {3'd0, next_motion_valid},
                        {3'd0, axis_next_buffer_empty},
                        8'd0,
                        elapsed_time,
                        8'd0
                    };
                end
                1: begin
                    axis_state <= {
                        {
                            axis_halted[`AXIS_ONE],
                            axis_limit_triggered_duraing_motion[`AXIS_ONE],
                            axis_positive_limit_steady[`AXIS_ONE],
                            axis_positive_limit_triggered[`AXIS_ONE],
                            axis_negative_limit_steady[`AXIS_ONE],
                            axis_negative_limit_triggered[`AXIS_ONE],
                            2'b0
                        },
                        {16'd0},
                        {4'd0, axis0_positive_pulse_count},
                        {4'd0, axis0_negative_pulse_count}
                    };
                end
                2: begin
                    axis_state <= {
                        {
                            axis_halted[`AXIS_TWO],
                            axis_limit_triggered_duraing_motion[`AXIS_TWO],
                            axis_positive_limit_steady[`AXIS_TWO],
                            axis_positive_limit_triggered[`AXIS_TWO],
                            axis_negative_limit_steady[`AXIS_TWO],
                            axis_negative_limit_triggered[`AXIS_TWO],
                            2'b0
                        },
                        {16'd0},
                        {4'd0, axis1_positive_pulse_count},
                        {4'd0, axis1_negative_pulse_count}
                    };
                end
                3: begin
                    axis_state <= {
                        {
                            axis_halted[`AXIS_THREE],
                            axis_limit_triggered_duraing_motion[`AXIS_THREE],
                            axis_positive_limit_steady[`AXIS_THREE],
                            axis_positive_limit_triggered[`AXIS_THREE],
                            axis_negative_limit_steady[`AXIS_THREE],
                            axis_negative_limit_triggered[`AXIS_THREE],
                            2'b0
                        },
                        {16'd0},
                        {4'd0, axis2_positive_pulse_count},
                        {4'd0, axis2_negative_pulse_count}
                    };
                end
                4: begin
                    axis_state <= {
                        {
                            axis_halted[`AXIS_FOUR],
                            axis_limit_triggered_duraing_motion[`AXIS_FOUR],
                            axis_positive_limit_steady[`AXIS_FOUR],
                            axis_positive_limit_triggered[`AXIS_FOUR],
                            axis_negative_limit_steady[`AXIS_FOUR],
                            axis_negative_limit_triggered[`AXIS_FOUR],
                            2'b0
                        },
                        {16'd0},
                        {4'd0, axis3_positive_pulse_count},
                        {4'd0, axis3_negative_pulse_count}
                    };
                end
                5: begin
                    axis_state <= {
                        {
                            axis_halted[`AXIS_FIVE],
                            axis_limit_triggered_duraing_motion[`AXIS_FIVE],
                            axis_positive_limit_steady[`AXIS_FIVE],
                            axis_positive_limit_triggered[`AXIS_FIVE],
                            axis_negative_limit_steady[`AXIS_FIVE],
                            axis_negative_limit_triggered[`AXIS_FIVE],
                            2'b0
                        },
                        {16'd0},
                        {4'd0, axis4_positive_pulse_count},
                        {4'd0, axis4_negative_pulse_count}
                    };
                end
            endcase
        end
    end

    reg [8 * (`TOP_LEVEL_COMMAND_SIZE_IN_BYTES) - 1:0] axis_result;

    always @(posedge sys_clock) begin
        if (motion_result_query) begin
            case (motion_query_axis_no)
                0: begin

                end
                1: begin
                    axis_result <= {
                        {4'd0, axis0_positive_pulse_count_on_limit_triggered},
                        {4'd0, axis0_negative_pulse_count_on_limit_triggered},
                        24'd0
                    };
                end
                2: begin
                    axis_result <= {
                        {4'd0, axis1_positive_pulse_count_on_limit_triggered},
                        {4'd0, axis1_negative_pulse_count_on_limit_triggered},
                        24'd0
                    };
                end
                3: begin
                    axis_result <= {
                        {4'd0, axis2_positive_pulse_count_on_limit_triggered},
                        {4'd0, axis2_negative_pulse_count_on_limit_triggered},
                        24'd0
                    };
                end
                4: begin
                    axis_result <= {
                        {4'd0, axis3_positive_pulse_count_on_limit_triggered},
                        {4'd0, axis3_negative_pulse_count_on_limit_triggered},
                        24'd0
                    };
                end
                5: begin
                    axis_result <= {
                        {4'd0, axis4_positive_pulse_count_on_limit_triggered},
                        {4'd0, axis4_negative_pulse_count_on_limit_triggered},
                        24'd0
                    };
                end
            endcase
        end
    end

    reg delayed_motion_state_query;
    always @(posedge sys_clock) begin
        delayed_motion_state_query <= motion_state_query;
    end

    reg delayed_motion_result_query;
    always @(posedge sys_clock) begin
        delayed_motion_result_query <= motion_result_query;
    end

    reg [8 * (`TOP_LEVEL_COMMAND_SIZE_IN_BYTES) - 1:0] reply_data_bits;

    assign o_spi_miso = reply_data_bits[8*(`TOP_LEVEL_COMMAND_SIZE_IN_BYTES)-1];

    always @(posedge sys_clock) begin
        if (reset) begin
            reply_data_bits <= `SPI_INIT_MAGIC_NUMBER;
        end
        if (version_query) begin
            reply_data_bits <= `CONFIGUREWARE_VERSION;
        end
        if (delayed_motion_state_query) begin
            reply_data_bits <= axis_state;
        end
        if (delayed_motion_result_query) begin
            reply_data_bits <= axis_result;
        end
        if (spi_tx_ack) begin
            reply_data_bits <= {reply_data_bits[8*(`TOP_LEVEL_COMMAND_SIZE_IN_BYTES)-2:0], 1'b0};
        end
    end

endmodule
