
module Bits_Connector_Byte_To_N_Bytes #(
    parameter N = 16
)(
    input i_sys_clock,
    input i_reset,
    input i_data_ready,
    input [7:0] i_data_bits,

    output o_data_ready,
    output reg [8 * N - 1:0] o_data_bits
);
    reg is_under_work;
    reg [$clog2(N):0] count;
    wire [$clog2(N):0] next_count;

    Adder adder (
        .DataA(count),
        .DataB(64'hffffffffffffffff),
        .Result(next_count)
    );

    reg data_ready;
    assign o_data_ready = data_ready;

    initial begin
        is_under_work <= 0;
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_work <= 0;
        end
        if (data_ready) begin
            data_ready <= 0;
        end
        if (i_data_ready) begin
            if (is_under_work) begin
                count <= next_count;
                if (count == 1) begin
                    is_under_work <= 0;
                    data_ready <= 1;
                end
            end else begin
                is_under_work <= 1;
                count <= N - 1;
            end
            o_data_bits <= { o_data_bits[8 * (N - 1) - 1:0], i_data_bits };
        end
    end
endmodule