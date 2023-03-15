
module Bits_Connector_8_To_128(
    input i_sys_clock,
    input i_data_ready,
    input [7:0] i_data_bits,

    output o_data_ready,
    output reg [127:0] o_data_bits
);
    reg [4:0] count;

    initial begin
        count <= 5'd0;
    end

    assign o_data_ready = count[4];

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            count <= o_data_ready ? 5'd0 : count + 1;
            o_data_bits <= {o_data_bits[119:0], i_data_bits};
        end if (o_data_ready) begin
            count <= 5'd0;
        end
    end
endmodule