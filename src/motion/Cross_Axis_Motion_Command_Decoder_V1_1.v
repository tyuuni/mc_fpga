`include "./config.vh"

module Cross_Axis_Motion_Command_Decoder_V1_1 (
    input i_sys_clock,
    input i_instruction_ready,
    input [`CROSS_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:0] i_instruction_bits,

    output o_ready,
    output [7:0] o_command_no,
    output [31:0] o_motion_time,
    output [2:0] o_aixs_transform_labels,
    output [8:0] o_transform_bits
);
    reg is_valid_instruction;
    reg delayed_is_valid_instruction;
    reg [`CROSS_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:0] instruction_bits;

    assign o_ready = ~is_valid_instruction & delayed_is_valid_instruction;
    assign o_command_no = instruction_bits[79:72];
    assign o_motion_time = instruction_bits[71:40];
    assign o_transform_labels = instruction_bits[39:31];
    assign o_aixs_transform_labels = instruction_bits[30:28];

    always @(posedge i_sys_clock) begin
        is_valid_instruction <= i_instruction_ready;
        delayed_is_valid_instruction <= is_valid_instruction;
        if (i_instruction_ready) begin
            instruction_bits <= i_instruction_bits;
        end
    end

endmodule