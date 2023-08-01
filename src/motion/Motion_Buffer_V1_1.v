`include "./config.vh"

module Motion_Buffer_V1_1 (
    input i_sys_clock,
    input i_reset,

    // input i_indicator_ready,
    // input [8:0] i_indicator_bits, // n个18位需传n-1
    input i_motion_ready,
    input [17:0] i_motion_bits,

    // input i_start,

    output o_has_next_motion,
    output [35:0] o_next_motion_bits,
    input i_read_next,

    output o_next_buffer_empty
);

    wire empty;
    assign o_has_next_motion = ~empty;

    Motion_Buffer motion_buffer (
        .Reset(i_reset),
        .RPReset(i_reset),
        .WrClock(i_sys_clock),
        .WrEn(i_motion_ready),
        .Data(i_motion_bits),
        .RdClock(i_sys_clock),
        .RdEn(i_read_next),
        .ORdEn(1'b1),
        .Q(o_next_motion_bits),
        .Empty(empty),
        .Full(),
        .AlmostEmpty(o_next_buffer_empty),
        .AlmostFull());
endmodule
