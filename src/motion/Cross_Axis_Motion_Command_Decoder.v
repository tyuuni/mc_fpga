
module Cross_Axis_Motion_Command_Decoder (
    input i_sys_clock,
    input i_instruction_ready,
    input [79:0] i_instruction_bits,

    output o_ready,
    output [15:0] o_command_no,
    output [15:0] o_motion_time,
    output [31:0] o_period,
    output [15:0] o_start_offset
);
    reg is_valid_instruction;
    reg delayed_is_valid_instruction;
    reg [79:0] instruction_bits;

    assign o_ready = ~is_valid_instruction & delayed_is_valid_instruction;
    assign o_command_no = instruction_bits[79:64];
    assign o_motion_time = instruction_bits[63:48];
    assign o_period = instruction_bits[47:16];
    assign o_start_offset = instruction_bits[15:0];

    initial begin
        is_valid_instruction = 1'b0;
    end

    always @(posedge i_sys_clock) begin
        is_valid_instruction <= i_instruction_ready;
        delayed_is_valid_instruction <= is_valid_instruction;
        if (i_instruction_ready) begin
            instruction_bits <= i_instruction_bits;
        end
    end

endmodule