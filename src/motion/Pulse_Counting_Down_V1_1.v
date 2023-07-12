`include "../include/config.vh"

module Pulse_Counting_Down_V1_1 (
    input i_sys_clock,
    input i_is_under_motion,
    input i_axis_halted,
    input i_next_axis_stopped,
    input [17:0] i_axis_next_count_down,

    output o_switch_to_next,
    output o_enable_pulse
);
    reg [17:0] pulse_emit_timing;
    reg [17:0] axis_count_down;
    wire [17:0] axis_count_down_next;
    reg switch_to_next;
    assign o_switch_to_next = switch_to_next;
    reg enable_pulse;
    assign o_enable_pulse = enable_pulse;

    Adder adder (
        .DataA(axis_count_down),
        .DataB(18'h3ffff),
        .Result(axis_count_down_next)
    );

    always @(posedge i_sys_clock) begin
        if (enable_pulse) begin
            enable_pulse <= 0;
        end
        if (switch_to_next) begin
            switch_to_next <= 0;
        end
        if (!i_is_under_motion) begin
            axis_count_down <= 0;
        end else begin
            if (!i_axis_halted) begin
                if (axis_count_down == 0) begin
                    axis_count_down <= i_axis_next_count_down;
                    pulse_emit_timing <= { 1'b0, i_axis_next_count_down[17:1] };
                end else begin
                    axis_count_down <= axis_count_down_next;
                end
                if (axis_count_down == pulse_emit_timing) begin
                    switch_to_next <= 1;
                    enable_pulse <= !i_next_axis_stopped;
                end
            end
        end
    end

endmodule