
module Debounced_Limit_Trigger_V1_1 (
    input i_sys_clock,

    input i_config,
    input i_config_positive_limit_switch_enabling_polarity,
    input i_config_negative_limit_switch_enabling_polarity,

    input i_reset,

    input i_set,
    input i_enable,
    input i_enable_positive_direction,

    input i_start_motion,

    input i_positive_limit_switch_signal,
    input i_negative_limit_switch_signal,

    output reg o_is_triggered
);
    reg is_under_motion;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_motion <= 0;
        end
        if (i_start_motion) begin
            is_under_motion <= 1;
        end
    end

    reg [4:0] trigger;

    reg is_enabled;
    reg is_monitoring_positive_direction;
    reg positive_limit_switch_enabling_polarity;
    reg negative_limit_switch_enabling_polarity;

    wire sampled_positive_untriggered = i_positive_limit_switch_signal ^ positive_limit_switch_enabling_polarity;
    wire sampled_negative_untriggered = i_negative_limit_switch_signal ^ negative_limit_switch_enabling_polarity;
    wire sampled_untriggered = is_monitoring_positive_direction ? sampled_positive_untriggered : sampled_negative_untriggered;

    always @(posedge i_sys_clock) begin
        if (i_config) begin
            positive_limit_switch_enabling_polarity <= i_config_positive_limit_switch_enabling_polarity;
            negative_limit_switch_enabling_polarity <= i_config_negative_limit_switch_enabling_polarity;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_set) begin
            is_enabled <= i_enable;
            is_monitoring_positive_direction <= i_enable_positive_direction;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            o_is_triggered <= 0;
            trigger <= 1;
        end else begin
            trigger <= { trigger[3:0], sampled_untriggered };
        end
        if (is_enabled && is_under_motion) begin
            if (trigger == 0) begin
                o_is_triggered <= 1;
            end
        end
    end
endmodule