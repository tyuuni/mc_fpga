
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
    output o_positive_steady,
    output o_positive_triggered,
    output o_negative_steady,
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

    Debouncer debouncer_positive (
        .i_sys_clock(i_sys_clock),
        .i_original(i_positive_limit_switch_signal),
        .o_steady(o_positive_steady),
        .o_debounced(debounce_positive_signal)
    );

    Debouncer debouncer_negative (
        .i_sys_clock(i_sys_clock),
        .i_original(i_negative_limit_switch_signal),
        .o_steady(o_negative_steady),
        .o_debounced(debounce_negative_signal)
    );

    wire positive_triggered = debounce_positive_signal == positive_limit_switch_enabling_polarity;
    assign o_positive_triggered = positive_triggered;

    wire negative_triggered = debounce_negative_signal == negative_limit_switch_enabling_polarity;
    assign o_negative_triggered = negative_triggered;

    reg is_triggered_during_motion;
    assign o_is_triggered_during_motion = is_triggered_during_motion;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_triggered_during_motion <= 0;
        end
        if (is_enabled && is_under_motion && !is_triggered_during_motion) begin
            if ((o_positive_steady && positive_triggered)
             || (o_negative_steady && negative_triggered)) begin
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
            if ((o_positive_steady && positive_triggered) 
            || (o_negative_steady && negative_triggered)) begin
                triggered_moment <= 1;
            end
        end
    end

endmodule

module Debouncer (
    input  i_sys_clock,
    input  i_original,
    output o_steady,
    output o_debounced
);

    reg sampled_signal;
    always @(posedge i_sys_clock) begin
        sampled_signal <= i_original;
    end

    reg last_signal;
    reg [29:0] counter;

    always @(posedge i_sys_clock) begin
        // 由于后面判定的存在，等价于不相同时候才赋值
        last_signal <= sampled_signal;
    end

    wire [29:0] counter_plus_one;

    Adder adder (
        .DataA ({34'd0, counter}),
        .DataB (64'd1),
        .Result(counter_plus_one)
    );

    always @(posedge i_sys_clock) begin
        if (sampled_signal == last_signal) begin
            counter <= counter_plus_one;
        end else begin
            counter <= 0;
        end
    end

    localparam INTERVAL_TO_BE_STEADY = 30'd100000;

    reg steady;
    assign o_steady = steady;

    always @(posedge i_sys_clock) begin
        if (sampled_signal != last_signal) begin
            steady <= 0;
        end else begin
            if (counter == INTERVAL_TO_BE_STEADY) begin
                steady <= 1;
            end
        end
    end

    reg deounced_signal;

    assign o_debounced = deounced_signal;

    always @(posedge i_sys_clock) begin
        if (counter == INTERVAL_TO_BE_STEADY) begin
            deounced_signal <= last_signal;
        end
    end

endmodule
