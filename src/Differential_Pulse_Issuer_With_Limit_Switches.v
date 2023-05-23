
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

    input i_trigger_config_ready,
    input i_trigger_config_enable_triggers,

    input i_is_under_motion,
    // position related
    input i_reset,

    input i_should_reset_direction,
    input i_reset_direction_to_positive,

    input i_diff_ready,
    input [7:0] i_difference_bits,
    input i_output_enable,

    input i_clear_limit_switch_trigger_status,
    input i_positive_limit_switch_signal,
    input i_negative_limit_switch_signal,

    output o_pulse,
    output o_direction,

    output [36:0] o_position_bits,

    output reg o_is_triggered,
    output reg o_is_positive_triggered,
    output [7:0] o_speed_when_triggered
);
    reg [4:0] debouncing_positive_trigger;
    reg [4:0] debouncing_negative_trigger;

    reg is_enabled;
    reg positive_limit_switch_enabling_polarity;
    reg negative_limit_switch_enabling_polarity;

    wire sampled_positive_untriggered = i_positive_limit_switch_signal ^ positive_limit_switch_enabling_polarity;
    wire sampled_negative_untriggered = i_negative_limit_switch_signal ^ negative_limit_switch_enabling_polarity;

    wire positive_triggered = debouncing_positive_trigger == 0;
    wire negative_triggered = debouncing_negative_trigger == 0;

    reg delayed_diff_ready;
    reg [7:0] diff_override;
    reg [7:0] diff_when_triggered;
    reg [3:0] deceleration;

    assign o_speed_when_triggered = diff_when_triggered;

    initial begin
        is_enabled <= 0;
        o_is_triggered <= 0;
    end

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear_limit_switch_trigger_status) begin
            debouncing_positive_trigger <= 1;
            debouncing_negative_trigger <= 1;
        end else begin
            debouncing_positive_trigger <= { debouncing_positive_trigger[3:0], sampled_positive_untriggered };
            debouncing_negative_trigger <= { debouncing_negative_trigger[3:0], sampled_negative_untriggered };
        end
    end

    wire [7:0] decelerated_speed = diff_override > deceleration ? diff_override - deceleration : 0;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear_limit_switch_trigger_status) begin
            o_is_triggered <= 1'b0;
            diff_when_triggered <= 0;
            is_enabled <= 0;
        end
        if (i_trigger_config_ready) begin
            is_enabled <= i_trigger_config_enable_triggers;
        end
        if (i_config_data_ready) begin
            positive_limit_switch_enabling_polarity <= i_config_positive_limit_switch_enabling_polarity;
            negative_limit_switch_enabling_polarity <= i_config_negative_limit_switch_enabling_polarity;
            deceleration <= i_config_decelaration_bits;
        end
        delayed_diff_ready <= i_diff_ready;
        if (i_diff_ready) begin
            if (o_is_triggered) begin
                diff_override <= decelerated_speed;
            end else begin
                diff_override <= i_difference_bits;
            end
        end
        if (is_enabled && !o_is_triggered && i_is_under_motion) begin
            if (positive_triggered || negative_triggered) begin
                o_is_triggered <= 1'b1;
                o_is_positive_triggered <= positive_triggered;
                diff_when_triggered <= diff_override;
            end
        end
    end

    Periodical_Pulse_Issuer pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),

        .i_should_reset_direction(i_should_reset_direction),
        .i_reset_direction_to_positive(i_reset_direction_to_positive),

        .i_output_enable(i_output_enable),
        .i_pulses_to_emit(diff_override),

        .o_pulse(o_pulse),
        .o_direction(o_direction)
    );

endmodule