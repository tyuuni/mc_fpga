`include "../../include/config.vh"

module Feedback_Position_Differ (
    input i_sys_clock,

    input i_reset,

    input i_set_feedback_interval,
    input [15:0] i_feedback_interval_bits,

    input [`TRACING_AXIS_POSITION_FEEDBACK_WIDTH] i_position_feedback,

    input i_initial_sampling,
    input i_start_tracing,
    input i_stop_tracing,

    input i_moving_in_positive_direction,
    input i_position_increment,

    output o_diff_sign,
    output [10:0] o_diff_value
);
    reg is_under_tracing;

    initial begin
        is_under_tracing <= 0;
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_tracing <= 0;
        end
        if (i_start_tracing) begin
            is_under_tracing <= 1;
        end
        if (i_stop_tracing) begin
            is_under_tracing <= 0;
        end
    end

    reg [15:0] feedback_interval;

    always @(posedge i_sys_clock) begin
        if (i_set_feedback_interval) begin
            feedback_interval <= i_feedback_interval_bits;
        end
    end

    reg  [15:0] feedback_counter;
    wire [15:0] feedback_counter_minus_one;

    Adder adder (
        .DataA ({48'd0, feedback_counter}),
        .DataB (64'hffffffffffffffff),
        .Result(feedback_counter_minus_one)
    );

    always @(posedge i_sys_clock) begin
        if (is_under_tracing) begin
            if (feedback_counter == 0) begin
                feedback_counter <= feedback_interval;
            end else begin
                feedback_counter <= feedback_counter_minus_one;
            end
        end else begin
            feedback_counter <= feedback_interval;
        end
    end

    reg [`TRACING_AXIS_POSITION_FEEDBACK_WIDTH] destination_position_2s_compliment;

    always @(posedge i_sys_clock) begin
        if (i_initial_sampling) begin
            destination_position_2s_compliment <= i_position_feedback;
        end
        if (is_under_tracing) begin
            if (feedback_counter == 0) begin
                destination_position_2s_compliment <= i_position_feedback;
            end
        end
    end


    reg  [11:0] current_position_2s_compliment;

    wire [11:0] current_position_plus_one;

    Adder current_position_add_1 (
        .DataA ({52'd0, current_position_2s_compliment}),
        .DataB (1),
        .Result(current_position_plus_one)
    );

    wire [11:0] current_position_minus_one;

    Adder current_position_minus_1 (
        .DataA ({52'd0, current_position_2s_compliment}),
        .DataB (64'hffffffffffffffff),
        .Result(current_position_minus_one)
    );

    always @(posedge i_sys_clock) begin
        if (i_initial_sampling) begin
            current_position_2s_compliment <= 0;
        end
        if (is_under_tracing) begin
            if (i_position_increment) begin
                if (i_moving_in_positive_direction) begin
                    current_position_2s_compliment <= current_position_plus_one;
                end else begin
                    current_position_2s_compliment <= current_position_minus_one;
                end
            end
        end
    end

    wire [`TRACING_AXIS_POSITION_FEEDBACK_WIDTH] destination_minus_current;

    Signed_Subtractor diff_calculator (
        .DataA (destination_position_2s_compliment),
        .DataB (current_position_2s_compliment),
        .Result(destination_minus_current)
    );

    reg [`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT - 1:0] diff_between_destination_and_current;

    assign o_diff_sign  = destination_minus_current[`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT];
    assign o_diff_value = diff_between_destination_and_current;

    always @(posedge i_sys_clock) begin
        if (destination_minus_current[`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT]) begin
            diff_between_destination_and_current <= ~destination_minus_current[`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT - 1:0] + 1;
        end else begin
            diff_between_destination_and_current <= destination_minus_current[`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT - 1:0];
        end
    end

endmodule
