
module Differential_Pulse_Issuer_With_Limit_Switches(
    input i_sys_clock,

    // config related
    input i_config_data_ready,
    input [7:0] i_config_pulse_width,
    input i_config_positive_direction_voltage_polarity,
    input i_config_pulse_enabling_voltage_polarity,
    input i_config_positive_limit_switch_enabling_polarity,
    input i_config_negative_limit_switch_enabling_polarity,
    input [3:0] i_config_decelaration_bits,

    input i_is_under_motion,
    // position related
    input i_reset,
    input i_switch_to_next,
    input [32:0] i_next_position_bits,
    input i_diff_ready,
    input [8:0] i_difference_bits,
    input i_output_enable,

    input i_clear_limit_switch_trigger_status,
    input i_positive_limit_switch_signal,
    input i_negative_limit_switch_signal,

    output o_pulse,
    output o_direction,

    output [36:0] o_position_bits,

    output reg o_is_triggered,
    output reg o_is_positive_triggered,
    output [15:0] o_position_overflow
);
    reg positive_limit_switch_enabling_polarity;
    reg negative_limit_switch_enabling_polarity;

    wire positive_trigger = i_positive_limit_switch_signal == positive_limit_switch_enabling_polarity;
    wire negative_trigger = i_negative_limit_switch_signal == negative_limit_switch_enabling_polarity;

    wire [8:0] diff;
    reg [7:0] pulse_to_emit;
    reg [3:0] deceleration;
    reg [15:0] position_overflow;

    assign o_position_overflow = position_overflow;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear_limit_switch_trigger_status) begin
            o_is_triggered <= 1'b0;
            position_overflow <= 0;
        end
        if (i_config_data_ready) begin
            positive_limit_switch_enabling_polarity <= i_config_positive_limit_switch_enabling_polarity;
            negative_limit_switch_enabling_polarity <= i_config_negative_limit_switch_enabling_polarity;
            deceleration <= i_config_decelaration_bits;
        end
        if (i_switch_to_next && o_is_triggered) begin
            position_overflow <= position_overflow + pulse_to_emit;
            if (pulse_to_emit > {4'd0, deceleration}) begin
                pulse_to_emit <= pulse_to_emit - deceleration;
            end else begin
                pulse_to_emit <= 0;
            end
        end
        if (!o_is_triggered && i_is_under_motion) begin
            if (positive_trigger || negative_trigger) begin
                o_is_triggered <= 1'b1;
                o_is_positive_triggered <= positive_trigger;
                pulse_to_emit <= diff[7:0];
            end
        end
    end

    Differential_Periodical_Pulse_Issuer differential_pulse_issuer_instance (
        .i_sys_clock(i_sys_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),

        .i_output_enable(i_output_enable),

        .i_reset(i_reset),
        .i_switch_to_next(i_switch_to_next && !o_is_triggered),
        .i_next_position_bits(i_next_position_bits),
        .i_diff_ready(i_diff_ready),
        .i_difference_bits(o_is_triggered ? { ~o_is_positive_triggered, pulse_to_emit } : i_difference_bits),

        .o_pulse(o_pulse),
        .o_direction(o_direction),

        .o_position_bits(o_position_bits),
        .o_difference_bits(diff)
    );

endmodule