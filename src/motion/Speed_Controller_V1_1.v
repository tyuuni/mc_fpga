`include "../include/config.vh"

module Speed_Controller_V1_1 (
    input i_sys_clock,

    input i_reset,
    input i_start,
    input i_start_keep_speed,

    input i_save_speed,
    input [8:0] i_speed_level,
    input [17:0] i_reciprocal_of_speed,

    input i_is_under_motion,
    input i_limit_triggered,
    input i_force_stop,
    input i_initialize,
    input i_switch_to_next,
    input i_axis_next_motion_valid,
    input [1:0] i_axis_next_motion,

    output [17:0] o_axis_next_count_down,
    output o_axis_halted,
    output o_axis_stopped,
    output o_next_axis_stopped,
    output o_next_axis_reverse_direction,

    output [8:0] o_axis_speed_level,
    output [8:0] o_axis_speed_level_when_limit_triggered
);

    reg [8:0] current_speed_level;
    reg [8:0] next_speed_level;
    wire [8:0] next_speed_level_plus_one;
    wire [8:0] next_speed_level_minus_one;

    Adder adder (
        .DataA(next_speed_level),
        .DataB(64'd1),
        .Result(next_speed_level_plus_one)
    );

    Adder subtractor (
        .DataA(next_speed_level),
        .DataB(64'hffffffffffffffff),
        .Result(next_speed_level_minus_one)
    );

    assign o_axis_speed_level = current_speed_level;

    localparam MAX_SPEED_LEVEL = 9'b111111111;
    localparam MIN_SPEED_LEVEL = 0;

    reg axis_halted;
    assign o_axis_halted = axis_halted;

    reg current_axis_stopped;
    reg next_axis_stopped;
    assign o_axis_stopped = current_axis_stopped;
    assign o_next_axis_stopped = next_axis_stopped;

    localparam KEEP_SPEED = 2'b00;
    localparam REVERSE_DIRECTION = 2'b10;
    localparam INCREASE_SPEED = 2'b01;
    localparam DECREASE_SPEED = 2'b11;

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            current_speed_level <= 0;
            current_axis_stopped <= 1;
        end
        if (i_switch_to_next) begin
            current_speed_level <= next_speed_level;
            current_axis_stopped <= next_axis_stopped;
        end
    end

    reg speed_recorded;
    reg [8:0] triggered_speed_level;
    assign o_axis_speed_level_when_limit_triggered = triggered_speed_level;

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            speed_recorded <= 0;
        end
        if (i_limit_triggered) begin
            if (!speed_recorded) begin
                speed_recorded <= 1;
                triggered_speed_level = current_speed_level;
            end
        end
    end

    reg stop_on_invalid_instruction;

    reg stopping_phase;
    localparam CAUSE_LIMIT_TRIGGERED = 0;
    localparam CAUSE_MOTION_EXHAUSTED = 1;
    localparam CAUSE_MANUAL = 2;
    reg [1:0] cause_of_stopping;

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            axis_halted <= 0;
            next_axis_stopped <= 1;
            next_speed_level <= 0;
            stopping_phase <= 0;
        end
        if (i_start) begin
            if (i_start_keep_speed) begin
                stop_on_invalid_instruction <= 0;
            end else begin
                stop_on_invalid_instruction <= 1;
            end
        end
        if (i_is_under_motion && !stopping_phase) begin
            if (i_limit_triggered) begin
                stopping_phase <= 1;
                cause_of_stopping <= CAUSE_LIMIT_TRIGGERED;
            end else if (!i_axis_next_motion_valid && stop_on_invalid_instruction) begin
                stopping_phase <= 1;
                cause_of_stopping <= CAUSE_MOTION_EXHAUSTED;
            end else if (i_force_stop) begin
                stopping_phase <= 1;
                cause_of_stopping <= CAUSE_MANUAL;
            end
        end
        if (i_initialize || i_switch_to_next) begin
            if (next_axis_stopped && (stopping_phase || !i_axis_next_motion_valid)) begin
                axis_halted <= 1;
            end
            if (stopping_phase || (!i_axis_next_motion_valid && stop_on_invalid_instruction)) begin
                if (next_speed_level == MIN_SPEED_LEVEL) begin
                    next_axis_stopped <= 1;
                end else begin
                    next_speed_level <= next_speed_level_minus_one;
                end
            end else if (i_axis_next_motion_valid) begin
                case (i_axis_next_motion)
                    INCREASE_SPEED: begin
                        if (next_speed_level == MAX_SPEED_LEVEL) begin
                        end else begin
                            if (next_axis_stopped) begin
                                next_axis_stopped <= 0;
                                next_speed_level <= MIN_SPEED_LEVEL;
                            end else begin
                                next_speed_level <= next_speed_level_plus_one;
                            end
                        end
                    end
                    DECREASE_SPEED: begin
                        if (next_speed_level == MIN_SPEED_LEVEL) begin
                            next_axis_stopped <= 1;
                        end else begin
                            next_speed_level <= next_speed_level_minus_one;
                        end
                    end
                endcase
            end
        end
    end

    Pulse_Intervals_V1_1 pulse_intervals (
        .WrClock(i_sys_clock),
        .WrClockEn(1'b1),
        .WE(i_save_speed),
        .WrAddress(i_speed_level),
        .Data(i_reciprocal_of_speed),
        .RdClock(i_sys_clock),
        .RdAddress(next_speed_level),
        .RdClockEn(1'b1),
        .Reset(1'b0),
        .Q(o_axis_next_count_down));

endmodule
