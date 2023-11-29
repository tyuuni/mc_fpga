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

    wire has_counted_down = is_under_motion && !halted && (motion_time[19:10] == next_t[19:10] && motion_time[9:0] == next_t[9:0]);

    reg [19:0] next_t;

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

    reg switch_to_next;
    assign o_switch_to_next = switch_to_next;

    always @(posedge i_sys_clock) begin
        if (switch_to_next) begin
            switch_to_next <= 0;
        end
        if (has_counted_down) begin
            switch_to_next <= 1;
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

    reg reverse_direction;
    assign o_reverse_direction = reverse_direction;

    always @(posedge i_sys_clock) begin
        if (reverse_direction) begin
            reverse_direction <= 0;
        end
        if (has_counted_down) begin
            reverse_direction <= should_reverse_direction;
        end
    end

endmodule
