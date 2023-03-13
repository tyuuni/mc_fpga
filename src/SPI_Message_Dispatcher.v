

module SPI_Message_Dispatcher(
    input i_sys_clock,
    input i_data_ready,
    input [7:0] i_data_bits,

    output o_is_top_level_command,
    output o_is_motion_bufferring_command,
    output [7:0] o_data_bits,

    output d_is_valid,
    output [7:0] d_data_bits
);
    reg is_valid;
    reg [7:0] data_bits;

    assign o_is_top_level_command = is_valid & ~data_bits[7];
    assign o_is_motion_bufferring_command = is_valid & data_bits[7];
    assign o_data_bits = data_bits;

    initial begin
        is_valid <= 1'b0;
        data_bits <= 8'b00000000;
    end

    always @(posedge i_sys_clock) begin
        is_valid <= i_data_ready;
        data_bits <= i_data_bits;
    end

endmodule