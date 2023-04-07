`define CROSS_AXIS_COMMAND_SIZE_IN_BYTES 10
`define SINGLE_AXIS_COMMAND_SIZE_IN_BYTES 20

module Motion_Command_Carrier(
    input i_sys_clock,
    input i_instruction_ready,
    input [7:0] i_instruction_bits,

    output o_cross_axis_command_ready,
    output [8 * (`CROSS_AXIS_COMMAND_SIZE_IN_BYTES) - 1:0] o_cross_axis_command_bits,

    output o_single_axis_command_ready,
    output [8 * (`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES) - 1:0] o_single_axis_command_bits
);

    wire cross_axis_selected;
    wire single_axis_data_selected;
    wire [7:0] instruction_bits;

    Buffering_Command_Byte_By_Byte_Parser parser (
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(i_instruction_ready),
        .i_instruction_bits(i_instruction_bits),
        .o_is_cross_axis_command(cross_axis_selected),
        .o_is_single_axis_command(single_axis_data_selected),
        .o_command_bits(instruction_bits)
    );

    // TODO: 以后资源实在不够还可以优化这部分, 共用一个Bits_Connector_Byte_To_N_Bytes
    Bits_Connector_Byte_To_N_Bytes #(.N(`CROSS_AXIS_COMMAND_SIZE_IN_BYTES)) cross_axis_command_connector(
        .i_sys_clock(i_sys_clock),
        .i_data_ready(cross_axis_selected),
        .i_data_bits(instruction_bits),
        .o_data_ready(o_cross_axis_command_ready),
        .o_data_bits(o_cross_axis_command_bits)
    );

    Bits_Connector_Byte_To_N_Bytes #(.N(`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES)) single_axis_command_connector(
        .i_sys_clock(i_sys_clock),
        .i_data_ready(single_axis_data_selected),
        .i_data_bits(instruction_bits),
        .o_data_ready(o_single_axis_command_ready),
        .o_data_bits(o_single_axis_command_bits)
    );
endmodule
