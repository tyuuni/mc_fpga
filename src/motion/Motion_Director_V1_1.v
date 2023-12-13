`include "../include/config.vh"

module Motion_Director_V1_1 (
    input i_sys_clock,
    input [`AXIS_NUMBER - 1:0] i_axis_halted,

    output o_initial,
    output o_start_motion,
    output [`AXIS_NUMBER - 1:0] o_motion_axis_mask,
    output o_motion_started,
    output o_is_under_motion,
    output [`AXIS_NUMBER - 1:0] o_force_stop,

    input i_reset,

    input [`AXIS_NUMBER - 1:0] i_working_axis_mask,
    input i_start,
    input i_stop,

    output [31:0] o_elapsed_time
);
    reg [`AXIS_NUMBER - 1:0] axis_halted;

    always @(posedge i_sys_clock) begin
        axis_halted <= i_axis_halted;
    end

    reg [`AXIS_NUMBER - 1:0] motion_axis_mask;
    assign o_motion_axis_mask = motion_axis_mask;

    always @(posedge i_sys_clock) begin
        if (i_start) begin
            motion_axis_mask <= i_working_axis_mask;
        end
    end

    reg [`AXIS_NUMBER - 1:0] force_stop;
    assign o_force_stop = force_stop;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            force_stop <= `MASK_ONES;
        end
        if (i_start) begin
            force_stop <= 0;
        end
        if (i_stop) begin
            force_stop <= i_working_axis_mask;
        end
    end

    reg is_under_preparation_stg1;
    reg is_under_preparation_stg2;
    reg is_under_motion;

    assign o_is_under_motion = is_under_motion;

    reg  [31:0] time_counter;
    wire [31:0] time_counter_plus_one;
    assign o_elapsed_time = time_counter;

    Adder adder1 (
        .DataA (time_counter),
        .DataB (1),
        .Result(time_counter_plus_one)
    );

    wire prepration_time_over = time_counter[10];

    always @(posedge i_sys_clock) begin
        if (i_start || ((is_under_preparation_stg1 || is_under_preparation_stg2) && prepration_time_over)) begin
            time_counter <= 0;
        end else begin
            if (is_under_preparation_stg1 || is_under_preparation_stg2 || is_under_motion) begin
                time_counter <= time_counter_plus_one;
            end
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_preparation_stg1 <= 0;
        end
        if (i_start) begin
            is_under_preparation_stg1 <= 1;
        end
        if (is_under_preparation_stg1 && prepration_time_over) begin
            is_under_preparation_stg1 <= 0;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_preparation_stg2 <= 0;
        end
        if (i_start) begin
            is_under_preparation_stg2 <= 0;
        end
        if (is_under_preparation_stg1 && prepration_time_over) begin
            is_under_preparation_stg2 <= 1;
        end
        if (is_under_preparation_stg2 && prepration_time_over) begin
            is_under_preparation_stg2 <= 0;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset || i_start) begin
            is_under_motion <= 0;
        end
        if (is_under_preparation_stg2 && prepration_time_over) begin
            is_under_motion <= 1;
        end
        if (is_under_motion) begin
            if (axis_halted == `MASK_ONES) begin
                is_under_motion <= 0;
            end
        end
    end

    reg motion_started;
    assign o_motion_started = motion_started;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_start) begin
            motion_started <= 0;
        end
        if (is_under_preparation_stg2 && prepration_time_over) begin
            motion_started <= 1;
        end
    end

    reg initial_state_ready;
    assign o_initial = initial_state_ready;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            initial_state_ready <= 0;
        end
        if (initial_state_ready) begin
            initial_state_ready <= 0;
        end
        if (is_under_preparation_stg1 && prepration_time_over) begin
            initial_state_ready <= 1;
        end
    end

    reg start_motion;
    assign o_start_motion = start_motion;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            start_motion <= 0;
        end
        if (start_motion) begin
            start_motion <= 0;
        end
        if (is_under_preparation_stg2 && prepration_time_over) begin
            start_motion <= 1;
        end
    end

endmodule
