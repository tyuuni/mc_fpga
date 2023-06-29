`include "../include/config.vh"

module Motion_Director_V1_1 (
    input i_sys_clock,
    input [`AXIS_NUMBER - 1:0] i_limit_triggered,
    input [`AXIS_NUMBER - 1:0] i_axis_stopped,
    input [`AXIS_NUMBER - 1:0] i_axis_halted,

    output o_is_under_motion,
    output o_force_stop,
    output o_initialize,
    output o_us_elapsed,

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

    reg us_elapsed;
    assign o_us_elapsed = us_elapsed;

    localparam N_SYS_CLOCK_PER_US = 100;

    reg [6:0] us_counter;
    wire [6:0] us_counter_minus_one;

    Adder adder2 (
        .DataA(us_counter),
        .DataB(7'h7f),
        .Result(us_counter_minus_one)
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
            us_elapsed <= 0;
        end
        if (i_start) begin
            stage <= STAGE_PREPRARE_COMMANDS;
            is_under_motion <= 0;
            force_stop <= 0;
            time_counter <= 0;
            us_elapsed <= 0;
        end
        if (i_stop) begin
            force_stop <= 1;
        end
        if (stage == STAGE_PREPRARE_COMMANDS) begin
            if (time_counter[3:0] == INITIAL_PREPARATION_TIME) begin
                stage <= STAGE_EXECUTION;
                time_counter <= 0;
                is_under_motion <= 1;
                us_counter <= N_SYS_CLOCK_PER_US - 1;
            end else begin
                if (time_counter[2:0] == MOTION_BUFFER_FINISHED_INITIAL_READ) begin
                    initialize <= 1;
                end
                time_counter <= time_counter_plus_one;
            end
        end else if (stage == STAGE_EXECUTION) begin
            if (us_counter == 0) begin
                us_counter <= N_SYS_CLOCK_PER_US - 1;
                us_elapsed <= 1;
            end else begin
                us_counter <= us_counter_minus_one;
                us_elapsed <= 0;
            end
            if (i_axis_halted == `MASK_ONES) begin
                is_under_motion <= 0;
                stage <= STAGE_IDLE;
            end
            time_counter <= time_counter_plus_one;
        end
    end
endmodule