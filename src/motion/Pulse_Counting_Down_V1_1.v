`include "../include/config.vh"

module Pulse_Counting_Down_V1_1 (
    input i_sys_clock,
    input i_reset,
    input i_initial,
    input i_start_motion,
    input i_halted,
    input i_next_emit_pulse,
    input [19:0] i_next_t,
    input [19:0] i_motion_time,
    input i_next_reverse_direction,

    output o_switch_to_next,
    output o_enable_pulse,
    output o_reverse_direction
);
    reg halted;

    always @(posedge i_sys_clock) begin
        halted <= i_halted;
    end

    reg is_under_motion;

    initial begin
        is_under_motion <= 0;
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_motion <= 0;
        end
        if (i_start_motion) begin
            is_under_motion <= 1;
        end
    end

    reg [19:0] motion_time;

    always @(posedge i_sys_clock) begin
        motion_time <= i_motion_time;
    end

    reg [19:0] next_t;

    reg has_counted_down;
    assign o_switch_to_next = has_counted_down;

    always @(posedge i_sys_clock) begin
        if (is_under_motion && !halted) begin
            has_counted_down <= (motion_time[19:10] == next_t[19:10]) && (motion_time[9:0] == next_t[9:0]);
        end else begin
            has_counted_down <= 0;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_initial || has_counted_down) begin
            next_t <= i_next_t;
        end
    end

    reg should_emit_pulse;

    always @(posedge i_sys_clock) begin
        if (i_initial || has_counted_down) begin
            should_emit_pulse <= i_next_emit_pulse;
        end
    end

    reg should_reverse_direction;

    always @(posedge i_sys_clock) begin
        if (has_counted_down) begin
            should_reverse_direction <= i_next_reverse_direction;
        end
    end

    reg enable_pulse;
    assign o_enable_pulse = enable_pulse;

    always @(posedge i_sys_clock) begin
        if (enable_pulse) begin
            enable_pulse <= 0;
        end
        if (has_counted_down) begin
            enable_pulse <= should_emit_pulse;
        end
    end

    reg enable_reverse;
    assign o_reverse_direction = enable_reverse;

    always @(posedge i_sys_clock) begin
        if (enable_reverse) begin
            enable_reverse <= 0;
        end
        if (has_counted_down) begin
            enable_reverse <= should_reverse_direction;
        end
    end

endmodule
