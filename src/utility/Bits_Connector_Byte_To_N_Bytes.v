
module Bits_Connector_Byte_To_N_Bytes #(
    parameter N = 16
)(
    input i_sys_clock,
    input i_data_ready,
    input [7:0] i_data_bits,

    output reg o_data_ready,
    output reg [8 * N - 1:0] o_data_bits,

    output [$clog2(N):0] d_count
);
    reg [$clog2(N):0] count;

    wire [$clog2(N):0] next_count = count + 1;

    assign d_count = count;

    initial begin
        count <= 0;
        o_data_ready <= 1'b0;
    end

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            count <= o_data_ready ? 1 : next_count;
            o_data_bits <= {o_data_bits[8 * (N - 1) - 1:0], i_data_bits};
            o_data_ready <= next_count == N;
        end if (o_data_ready) begin
            o_data_ready <= 0;
            count <= 0;
        end
    end
endmodule