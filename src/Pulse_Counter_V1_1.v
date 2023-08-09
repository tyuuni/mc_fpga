
module Pulse_Counter_V1_1 (
    input i_sys_clock,
    input i_reset,
    input i_clear,
    input i_enable_pulse,

    output [31:0] o_count
);
    reg [31:0] count;
    wire [31:0] next_count;

    assign o_count = count;

    Adder adder (
        .DataA(count),
        .DataB(1),
        .Result(next_count)
    );

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear) begin
            count <= 0;
        end
        if (i_enable_pulse) begin
            count <= next_count;
        end
    end

endmodule
