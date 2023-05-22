
module Differential_Periodical_Pulse_Issuer(
    input i_sys_clock,

    // config related
    input i_config_data_ready,
    input [31:0] i_config_period,
    input [7:0] i_config_pulse_width,
    input i_config_positive_direction_voltage_polarity,
    input i_config_pulse_enabling_voltage_polarity,

    // position related
    input i_reset,
    input i_switch_to_next,
    input [32:0] i_next_position_bits,
    input i_diff_ready,
    input [8:0] i_difference_bits,

    input i_output_enable,

    output o_pulse,
    output o_direction,

    output [32:0] o_position_bits,
    output [8:0] o_difference_bits
);
    reg [32:0] position;
    reg [8:0] diff;

    assign o_position_bits = position;
    assign o_difference_bits = diff;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            position <= 0;
            diff <= 0;
        end
        if (i_switch_to_next) begin
            position <= i_next_position_bits;
        end
        if (i_diff_ready) begin
            diff <= i_difference_bits;
        end
    end

    Periodical_Pulse_Issuer pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),

        .i_output_enable(i_output_enable),
        .i_pulses_to_emit(diff[7:0]),
        .i_is_positive_direction(~diff[8]),

        .o_pulse(o_pulse),
        .o_direction(o_direction)
    );

endmodule