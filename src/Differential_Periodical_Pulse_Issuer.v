
module Differential_Periodical_Pulse_Issuer(
    input i_sys_clock,

    // config related
    input i_config_data_ready,
    input [31:0] i_config_period,
    input [15:0] i_config_pulse_width,
    input i_config_positive_direction_voltage_polarity,
    input i_config_pulse_enabling_voltage_polarity,

    // position related
    input i_reset,
    input i_switch_to_next,
    input i_next_position_ready,
    input [36:0] i_next_position_bits,
    input [16:0] i_difference_bits,

    input i_output_enable,

    output o_pulse,
    output o_direction,

    output [36:0] o_position_bits
);
    reg [36:0] position;
    reg [36:0] next_position;
    reg [16:0] diff;

    assign o_position_bits = position;

    initial begin
        position <= 0;
        next_position <= 0;
    end

    always @(i_sys_clock) begin
        if (i_reset) begin
            position <= 0;
            next_position <= 0;
        end else if (i_switch_to_next) begin
            position <= next_position;
        end else if (i_next_position_ready) begin
            next_position <= i_next_position_bits;
            diff <= i_difference_bits;
        end
    end

    Periodical_Pulse_Issuer pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),

        .i_output_enable(i_output_enable),
        .i_pulses_to_emit(diff[15:0]),
        .i_is_positive_direction(~diff[16]),

        .o_pulse(o_pulse),
        .o_direction(o_direction)
    );

endmodule