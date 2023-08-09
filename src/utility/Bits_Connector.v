
module Bits_Connector #(
    parameter BASE = 9,
    parameter N = 8
)(
    input i_sys_clock,
    input i_ready,
    input [BASE - 1:0] i_bits,

    output o_ready,
    output [N * BASE - 1:0] o_bits
);
    reg is_under_work;
    reg [$clog2(N):0] count;
    wire [$clog2(N):0] next_count;

    Adder adder (
        .DataA(count),
        .DataB(64'hffffffffffffffff),
        .Result(next_count)
    );

    reg connected;
    assign o_ready = connected;

    reg [N * BASE - 1:0] bits;
    assign o_bits = bits;

    initial begin
        is_under_work <= 0;
    end

    always @(posedge i_sys_clock) begin
        if (connected) begin
            connected <= 0;
        end
        if (i_ready) begin
            if (is_under_work) begin
                count <= next_count;
                if (count == 0) begin
                    is_under_work <= 0;
                    connected <= 1;
                end
            end else begin
                is_under_work <= 1;
                count <= N - 2;
            end
            bits <= { bits[(N - 1) * BASE - 1:0], i_bits };
        end
    end
endmodule