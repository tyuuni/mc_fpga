`include "../include/config.vh"

module Pulse_Counting_Down_V1_1 (
    input i_sys_clock,
    input i_reset,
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

    reg [19:0] next_t;
    reg should_emit_pulse;
    reg should_reverse_direction;

    reg switch_to_next;
    assign o_switch_to_next = switch_to_next;
    reg enable_pulse;
    assign o_enable_pulse = enable_pulse;
    assign o_reverse_direction = should_reverse_direction;

    always @(posedge i_sys_clock) begin
        if (enable_pulse) begin
            enable_pulse <= 0;
        end
        if (switch_to_next) begin
            switch_to_next <= 0;
        end
        if (i_start_motion) begin
            switch_to_next <= 1;
            next_t <= i_next_t;
            should_emit_pulse <= i_next_emit_pulse;
            should_reverse_direction <= i_next_reverse_direction;
        end
        if (is_under_motion && !halted) begin
            if (motion_time[19:10] == next_t[19:10] && motion_time[9:0] == next_t[9:0]) begin
                switch_to_next <= 1;
                next_t <= i_next_t;
                should_emit_pulse <= i_next_emit_pulse;
                should_reverse_direction <= i_next_reverse_direction;
                enable_pulse <= should_emit_pulse;
            end
        end
    end

endmodule