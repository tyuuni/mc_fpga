
module Debounced_Limit_Trigger_V1_1 (
    input i_sys_clock,

    input i_config,
    input i_config_positive_limit_switch_enabling_polarity,
    input i_config_negative_limit_switch_enabling_polarity,

    input i_reset,

    input i_set,
    input i_enable,

    input i_start_motion,

    input i_positive_limit_switch_signal,
    input i_negative_limit_switch_signal,

    output o_triggered,
    output o_is_triggered_during_motion,
    output o_positive_triggered,
    output o_negative_triggered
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

    reg is_enabled;

    always @(posedge i_sys_clock) begin
        if (i_set) begin
            is_enabled <= i_enable;
        end
    end

    reg positive_limit_switch_enabling_polarity;
    reg negative_limit_switch_enabling_polarity;

    always @(posedge i_sys_clock) begin
        if (i_config) begin
            positive_limit_switch_enabling_polarity <= i_config_positive_limit_switch_enabling_polarity;
            negative_limit_switch_enabling_polarity <= i_config_negative_limit_switch_enabling_polarity;
        end
    end

    wire positive_untriggered_this_moment = i_positive_limit_switch_signal ^ positive_limit_switch_enabling_polarity;
    wire negative_untriggered_this_moment = i_negative_limit_switch_signal ^ negative_limit_switch_enabling_polarity;

    reg [4:0] sampled_positive_untriggered;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            sampled_positive_untriggered <= 1;
        end else begin
            sampled_positive_untriggered <= {
                sampled_positive_untriggered[3:0], positive_untriggered_this_moment
            };
        end
    end

    reg [4:0] sampled_negative_untriggered;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            sampled_negative_untriggered <= 1;
        end else begin
            sampled_negative_untriggered <= {
                sampled_negative_untriggered[3:0], negative_untriggered_this_moment
            };
        end
    end

    reg positive_triggered;
    assign o_positive_triggered = positive_triggered;

    always @(posedge i_sys_clock) begin
        if (sampled_positive_untriggered == 0) begin
            positive_triggered <= 1;
        end
        if (sampled_positive_untriggered == 5'b11111) begin
            positive_triggered <= 0;
        end
    end

    reg negative_triggered;
    assign o_negative_triggered = negative_triggered;

    always @(posedge i_sys_clock) begin
        if (sampled_negative_untriggered == 0) begin
            negative_triggered <= 1;
        end
        if (sampled_negative_untriggered == 5'b11111) begin
            negative_triggered <= 0;
        end
    end

    reg is_triggered_during_motion;
    assign o_is_triggered_during_motion = is_triggered_during_motion;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_triggered_during_motion <= 0;
        end
        if (is_enabled && is_under_motion && !is_triggered_during_motion) begin
            if (positive_triggered || negative_triggered) begin
                is_triggered_during_motion <= 1;
            end
        end
    end

    reg triggered_moment;
    assign o_triggered = triggered_moment;

    always @(posedge i_sys_clock) begin
        if (triggered_moment) begin
            triggered_moment <= 0;
        end
        if (is_enabled && is_under_motion && !is_triggered_during_motion) begin
            if (positive_triggered || negative_triggered) begin
                triggered_moment <= 1;
            end
        end
    end

endmodule
