`include "../include/config.vh"

module Motion_Director_V1_1 (
    input i_sys_clock,
    input [`AXIS_NUMBER - 1:0] i_axis_halted,

    output o_is_under_motion,
    output [`AXIS_NUMBER - 1:0] o_force_stop,

    input i_reset,

    input [`AXIS_NUMBER - 1:0] i_motion_axis_mask,
    input i_start,
    input i_stop,

    output [31:0] o_elapsed_time
);
    reg [`AXIS_NUMBER - 1:0] axis_halted;
    
    always @(posedge i_sys_clock) begin
        axis_halted <= i_axis_halted;
    end

    reg [`AXIS_NUMBER - 1:0] motion_axis_mask;

    always @(posedge i_sys_clock) begin
        if (i_start) begin
            motion_axis_mask <= i_motion_axis_mask;
        end
    end

    reg is_under_motion;
    assign o_is_under_motion = is_under_motion;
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
            force_stop <= i_motion_axis_mask;
        end
    end

    localparam STAGE_IDLE = 0;
    localparam STAGE_PREPARE_COMMANDS = 1;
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

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            stage <= STAGE_IDLE;
            is_under_motion <= 0;
        end
        if (i_start) begin
            stage <= STAGE_PREPARE_COMMANDS;
            is_under_motion <= 0;
            time_counter <= 0;
        end
        if (stage == STAGE_PREPARE_COMMANDS) begin
            if (time_counter[20]) begin
                stage <= STAGE_EXECUTION;
                time_counter <= 0;
                is_under_motion <= 1;
            end else begin
                time_counter <= time_counter_plus_one;
            end
        end else if (stage == STAGE_EXECUTION) begin
            if (axis_halted == `MASK_ONES) begin
                is_under_motion <= 0;
                stage <= STAGE_IDLE;
            end
            time_counter <= time_counter_plus_one;
        end
    end
endmodule