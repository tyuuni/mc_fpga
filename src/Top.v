`include "./include/config.vh"

module Top(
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

    output o_axis1_direction,
    output o_axis1_pulse,
    output o_axis2_direction,
    output o_axis2_pulse,
    output o_axis3_direction,
    output o_axis3_pulse
);

    wire i_tx_data_valid;
    wire [7:0] i_tx_data_byte;

    wire spi_tx_ready;
    wire [7:0] spi_tx_bits;
    wire spi_tx_next_bit;
    wire spi_tx_ack;

    wire [7:0] spi_rx_data_bits;
    wire spi_rx_data_valid;

    SPI_Slave spi_instance (
        .i_sys_clock(i_sys_clock),          // FPGA Clock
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
    wire dispatched_motion_bufferring_command_flag;
	
	SPI_Message_Dispatcher #(
        .TOP_LEVEL_COMMAND_SIZE_IN_BYTES(`TOP_COMMAND_SIZE_IN_BYTES),
        .MOTION_BUFFERRING_COMMAND_SIZE_IN_BYTES(`MOTION_BUFFERRING_COMMAND_SIZE_IN_BYTES + 1)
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

    wire reset;
    wire version_query;

    wire polarity_config;
    wire [1:0] polarity_config_axis_no;
    wire polarity_config_positive_direction_voltage_polarity;
    wire polarity_config_pulse_enabling_voltage_polarity;
    wire polarity_config_positive_limit_switch_enabling_polarity;
    wire polarity_config_negative_limit_switch_enabling_polarity;
    wire [3:0] polarity_config_deceleration;
    wire [7:0] polarity_config_pulse_width;

    wire trigger_config_ready;
    wire trigger_config_enable_triggers;

    wire motion_start;
    wire motion_stop;

    wire motion_state_query;
    wire [1:0] motion_state_query_axis_no;

    TopLevelCommandDecoder top_level_decoder(
        .i_sys_clock(i_sys_clock),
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
        .o_polarity_config_deceleration(polarity_config_deceleration),
        .o_polarity_config_pulse_width(polarity_config_pulse_width),

        .o_trigger_config_ready(trigger_config_ready),
        .o_trigger_config_enable_triggers(trigger_config_enable_triggers),

        .o_motion_start(motion_start),
        .o_motion_stop(motion_stop),

        .o_motion_state_query(motion_state_query),
        .o_motion_state_query_axis_no(motion_state_query_axis_no)
    );

    wire cross_axis_command_ready;
    wire single_axis_command_ready;
    wire [7:0] bufferring_command_bits;

    Buffering_Command_Byte_By_Byte_Parser parser (
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(dispatched_motion_bufferring_command_flag),
        .i_instruction_bits(dispatched_spi_message),
        .o_is_cross_axis_command(cross_axis_command_ready),
        .o_is_single_axis_command(single_axis_command_ready),
        .o_command_bits(bufferring_command_bits)
    );

    wire is_under_motion;
    wire [7:0] command_no_under_execution;
    wire [19:0] elapsed_time;

    wire [32:0] axis1_position_bits;
    wire [32:0] axis2_position_bits;
    wire [32:0] axis3_position_bits;
    wire [32:0] axis1_next_position_bits;
    wire [32:0] axis2_next_position_bits;
    wire [32:0] axis3_next_position_bits;

    wire diff_calculated;
    wire [1:0] axis_no_under_diff_calculation;
    wire [8:0] diff;
    wire enable_output;
    wire should_switch_to_next;

    Composed_Serialized_Motion_Orchestrator motion_orchestrator (
        .i_sys_clock(i_sys_clock),

        .i_cross_axis_bufferring_command_ready(cross_axis_command_ready),
        .i_single_axis_bufferring_command_ready(single_axis_command_ready),
        .i_bufferring_command_bits(bufferring_command_bits),

        .i_start(motion_start),
        .i_stop(motion_stop),
        .i_reset(reset),

        .o_is_under_motion(is_under_motion),
        .o_command_no_under_execution(command_no_under_execution),
        .o_elapsed_time(elapsed_time),

        .i_axis1_rounded_position_bits(axis1_position_bits),
        .i_axis2_rounded_position_bits(axis2_position_bits),
        .i_axis3_rounded_position_bits(axis3_position_bits),

        .o_axis1_next_rounded_position_bits(axis1_next_position_bits),
        .o_axis2_next_rounded_position_bits(axis2_next_position_bits),
        .o_axis3_next_rounded_position_bits(axis3_next_position_bits),

        .o_enable_output(enable_output),
        .o_should_switch_to_next(should_switch_to_next),

        .o_diff_calculated(diff_calculated),
        .o_diff(diff),
        .o_axis_no_under_diff_calculation(axis_no_under_diff_calculation)
    );

    wire axis1_limit_triggerd;
    wire axis1_positive_limit_triggered;
    wire [15:0] axis1_position_overflow;
    wire axis2_limit_triggerd;
    wire axis2_positive_limit_triggered;
    wire [15:0] axis2_position_overflow;
    wire axis3_limit_triggerd;
    wire axis3_positive_limit_triggered;
    wire [15:0] axis3_position_overflow;


    Differential_Pulse_Issuer_With_Limit_Switches axis1_pulse_issuer (
        .i_sys_clock(i_sys_clock),

        .i_reset(reset),

        .i_config_data_ready(polarity_config && polarity_config_axis_no == 0),
        .i_config_pulse_width(polarity_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),

        .i_trigger_config_ready(trigger_config_ready),
        .i_trigger_config_enable_triggers(trigger_config_enable_triggers),

        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_config_decelaration_bits(polarity_config_deceleration),

        .i_positive_limit_switch_signal(i_axis1_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis1_negative_limit_switch_signal),

        .i_is_under_motion(is_under_motion),
        .i_switch_to_next(should_switch_to_next),
        .i_next_position_bits(axis1_next_position_bits),
        .i_diff_ready(diff_calculated && axis_no_under_diff_calculation == 0),
        .i_difference_bits(diff),

        .i_output_enable(enable_output),

        .o_pulse(o_axis1_pulse),
        .o_direction(o_axis1_direction),

        .o_position_bits(axis1_position_bits),

        .o_is_triggered(axis1_limit_triggerd),
        .o_is_positive_triggered(axis1_positive_limit_triggered),
        .o_position_overflow(axis1_position_overflow)
    );

    Differential_Pulse_Issuer_With_Limit_Switches axis2_pulse_issuer (
        .i_sys_clock(i_sys_clock),

        .i_reset(reset),

        .i_config_data_ready(polarity_config && polarity_config_axis_no == 1),
        .i_config_pulse_width(polarity_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),

        .i_trigger_config_ready(trigger_config_ready),
        .i_trigger_config_enable_triggers(trigger_config_enable_triggers),

        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_config_decelaration_bits(polarity_config_deceleration),

        .i_positive_limit_switch_signal(i_axis2_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis2_negative_limit_switch_signal),

        .i_is_under_motion(is_under_motion),
        .i_switch_to_next(should_switch_to_next),
        .i_next_position_bits(axis2_next_position_bits),
        .i_diff_ready(diff_calculated && axis_no_under_diff_calculation == 1),
        .i_difference_bits(diff),

        .i_output_enable(enable_output),

        .o_pulse(o_axis2_pulse),
        .o_direction(o_axis2_direction),

        .o_position_bits(axis2_position_bits),

        .o_is_triggered(axis2_limit_triggerd),
        .o_is_positive_triggered(axis2_positive_limit_triggered),
        .o_position_overflow(axis2_position_overflow)
    );

    Differential_Pulse_Issuer_With_Limit_Switches axis3_pulse_issuer (
        .i_sys_clock(i_sys_clock),

        .i_reset(reset),

        .i_config_data_ready(polarity_config && polarity_config_axis_no == 2),
        .i_config_pulse_width(polarity_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(polarity_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(polarity_config_pulse_enabling_voltage_polarity),

        .i_trigger_config_ready(trigger_config_ready),
        .i_trigger_config_enable_triggers(trigger_config_enable_triggers),

        .i_config_positive_limit_switch_enabling_polarity(polarity_config_positive_limit_switch_enabling_polarity),
        .i_config_negative_limit_switch_enabling_polarity(polarity_config_negative_limit_switch_enabling_polarity),
        .i_config_decelaration_bits(polarity_config_deceleration),

        .i_positive_limit_switch_signal(i_axis3_positive_limit_switch_signal),
        .i_negative_limit_switch_signal(i_axis3_negative_limit_switch_signal),

        .i_is_under_motion(is_under_motion),
        .i_switch_to_next(should_switch_to_next),
        .i_next_position_bits(axis3_next_position_bits),
        .i_diff_ready(diff_calculated && axis_no_under_diff_calculation == 2),
        .i_difference_bits(diff),

        .i_output_enable(enable_output),

        .o_pulse(o_axis3_pulse),
        .o_direction(o_axis3_direction),

        .o_position_bits(axis3_position_bits),

        .o_is_triggered(axis3_limit_triggerd),
        .o_is_positive_triggered(axis3_positive_limit_triggered),
        .o_position_overflow(axis3_position_overflow)
    );

    reg reply_data_ready;
    reg [63:0] reply_data_bits;

    always @(posedge i_sys_clock) begin
        reply_data_ready <= version_query || motion_state_query;
        if (version_query) begin
            reply_data_bits <= `CONFIGUREWARE_VERSION;
        end else if (motion_state_query) begin
            case (motion_state_query_axis_no)
                0: begin
                    reply_data_bits <= { command_no_under_execution, 3'd0, is_under_motion, elapsed_time,
                    5'd0, axis1_limit_triggerd, axis2_limit_triggerd, axis3_limit_triggerd, 24'd0 };
                end
                1: begin
                    reply_data_bits <= { axis1_position_bits[31:0],
                    axis1_limit_triggerd, axis1_positive_limit_triggered, 5'd0, axis1_position_bits[32], 8'd0,
                        axis1_position_overflow };
                end
                2: begin
                    reply_data_bits <= { axis2_position_bits[31:0],
                        axis2_limit_triggerd, axis2_positive_limit_triggered, 5'd0, axis2_position_bits[32], 8'd0,
                        axis2_position_overflow };
                end
                3: begin
                    reply_data_bits <= { axis3_position_bits[31:0],
                        axis3_limit_triggerd, axis3_positive_limit_triggered, 5'd0, axis3_position_bits[32], 8'd0,
                        axis3_position_overflow };
                end
            endcase
        end
    end

    SPI_Replier spi_replier (
        .i_sys_clock(i_sys_clock),
        .i_reset(reset),
        .i_spi_tx_acknowledged(spi_tx_ack),
        .i_reply_data_ready(reply_data_ready),
        .i_reply_data_bits(reply_data_bits),
        .o_spi_tx_ready(spi_tx_ready),
        .o_spi_tx_bits(spi_tx_bits),
        .o_spi_tx_next_bit(spi_tx_next_bit)
    );

endmodule