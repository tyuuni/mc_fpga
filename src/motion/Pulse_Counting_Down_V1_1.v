`include "../include/config.vh"

module Pulse_Counting_Down_V1_1 (
    input i_sys_clock,
    input i_is_under_motion,
    input i_halted,
    input i_next_emit_pulse,
    input [19:0] i_next_t,
    input [19:0] i_motion_time,

    output o_switch_to_next,
    output o_enable_pulse
);
    reg halted;
    reg is_under_motion;
    reg [19:0] motion_time;
    reg [19:0] next_t;
    reg switch_to_next;
    assign o_switch_to_next = switch_to_next;
    reg enable_pulse;
    assign o_enable_pulse = enable_pulse;

    always @(posedge i_sys_clock) begin
        if (enable_pulse) begin
            enable_pulse <= 0;
        end
        if (switch_to_next) begin
            switch_to_next <= 0;
        end
        halted <= i_halted;
        is_under_motion <= i_is_under_motion;
        next_t <= i_next_t;
        motion_time <= i_motion_time;
        if (is_under_motion && !halted) begin
            if (motion_time[19:10] == next_t[19:10] && motion_time[9:0] == next_t[9:0]) begin
                switch_to_next <= 1;
                enable_pulse <= i_next_emit_pulse;
            end
        end
    end

endmodule