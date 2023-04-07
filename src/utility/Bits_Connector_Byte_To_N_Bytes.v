
module Bits_Connector_Byte_To_N_Bytes #(
    parameter N = 16
)(
    input i_sys_clock,
    input i_reset,
    input i_data_ready,
    input [7:0] i_data_bits,

    output o_data_ready,
    output reg [8 * N - 1:0] o_data_bits,

    output [$clog2(N):0] d_count
);
    reg output_ready;
    reg delayed_output_ready;

    assign o_data_ready = ~output_ready & delayed_output_ready;
    reg [$clog2(N):0] count;

    wire [$clog2(N):0] next_count = count + 1;

    assign d_count = count;

    initial begin
        count <= 0;
     end

    always @(posedge i_sys_clock) begin
        delayed_output_ready <= output_ready;
        if (i_reset) begin
            count <= 0;
            output_ready <= 1'b0;
        end else begin
            if (i_data_ready) begin
                count <= output_ready ? 1 : next_count;
                o_data_bits <= {o_data_bits[8 * (N - 1) - 1:0], i_data_bits};
                output_ready <= next_count == N;
            end if (output_ready) begin
                output_ready <= 0;
                count <= 0;
            end
        end
    end
endmodule