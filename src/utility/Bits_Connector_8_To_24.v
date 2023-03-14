
module Bits_Connector_8_To_24(
    input i_sys_clock,
    input i_data_ready,
    input [7:0] i_data_bits,

    output o_data_ready,
    output reg [23:0] o_data_bits
);
    reg [1:0] count;

    initial begin
        count <= 2'b00;
    end

    assign o_data_ready = count == 2'b11;

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            case (count)
                2'b01: begin
                    count <= 2'b10;
                    o_data_bits[15:8] <= i_data_bits;
                end
                2'b10: begin
                    count <= 2'b11;
                    o_data_bits[7:0] <= i_data_bits;
                end
                default : begin
                    count <= 2'b01;
                    o_data_bits[23:16] <= i_data_bits;
                end
            endcase
        end if (o_data_ready) begin
            count <= 2'b00;
        end
    end
endmodule