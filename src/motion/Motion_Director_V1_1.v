`include "../include/config.vh"

module Motion_Director_V1_1 (
    input i_sys_clock,
    input [`AXIS_NUMBER - 1:0] i_limit_triggered,
    input [`AXIS_NUMBER - 1:0] i_axis_stopped,
    input [`AXIS_NUMBER - 1:0] i_axis_halted,

    output o_is_under_motion,
    output o_force_stop,
    output o_initialize,

    input i_reset,

    input i_start,
    input i_stop,

    output [31:0] o_elapsed_time
);
    reg initialize;
    assign o_initialize = initialize;
    reg is_under_motion;
    assign o_is_under_motion = is_under_motion;
    reg force_stop;
    assign o_force_stop = force_stop;

    localparam STAGE_IDLE = 0;
    localparam STAGE_PREPRARE_COMMANDS = 1;
    localparam STAGE_EXECUTION = 2;
    reg [1:0] stage;

    reg [31:0] time_counter;
    wire [31:0] time_counter_plus_one;
    assign o_elapsed_time = time_counter;

    Adder adder1 (
        .DataA(time_counter),
        .DataB(31'd1),
        .Result(time_counter_plus_one)
    );

    localparam MOTION_BUFFER_FINISHED_INITIAL_READ = 7;
    localparam INITIAL_PREPARATION_TIME = 15;

    always @(posedge i_sys_clock) begin
        if (initialize) begin
            initialize <= 0;
        end
        if (i_reset) begin
            stage <= STAGE_IDLE;
            is_under_motion <= 0;
            force_stop <= 1;
        end
        if (i_start) begin
            stage <= STAGE_PREPRARE_COMMANDS;
            is_under_motion <= 0;
            force_stop <= 0;
            time_counter <= 0;
        end
        if (i_stop) begin
            force_stop <= 1;
        end
        if (stage == STAGE_PREPRARE_COMMANDS) begin
            if (time_counter[3:0] == INITIAL_PREPARATION_TIME) begin
                stage <= STAGE_EXECUTION;
                time_counter <= 0;
                is_under_motion <= 1;
            end else begin
                if (time_counter[2:0] == MOTION_BUFFER_FINISHED_INITIAL_READ) begin
                    initialize <= 1;
                end
                time_counter <= time_counter_plus_one;
            end
        end else if (stage == STAGE_EXECUTION) begin
            if (i_axis_halted == `MASK_ONES) begin
                is_under_motion <= 0;
                stage <= STAGE_IDLE;
            end
            time_counter <= time_counter_plus_one;
        end
    end
endmodule