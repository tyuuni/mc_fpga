
module Bits_Connector_8_To_32(
    input i_sys_clock,
    input i_data_ready,
    input [7:0] i_data_bits,

    output o_data_ready,
    output reg [31:0] o_data_bits
);
    reg [2:0] count;

    initial begin
        count <= 3'd0;
    end

    assign o_data_ready = count[2];

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            case (count)
                3'b001: begin
                    count <= 3'b010;
                    o_data_bits[23:16] <= i_data_bits;
                end
                3'b010: begin
                    count <= 3'b011;
                    o_data_bits[15:8] <= i_data_bits;
                end
                3'b011: begin
                    count <= 3'b100;
                    o_data_bits[7:0] <= i_data_bits;
                end
                default : begin
                    count <= 3'b001;
                    o_data_bits[31:24] <= i_data_bits;
                end
            endcase
        end if (o_data_ready) begin
            count <= 3'd0;
        end
    end
endmodule