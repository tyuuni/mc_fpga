
// 需要保证输出的信号横跨一个完整时钟周期
module TopLevelCommandDecoder (
    input i_sys_clock,
    input i_instruction_ready,
    input [63:0] i_instruction_bits,

    // output
    output o_reset,

    output o_meta_should_reply_with_version,
    output [31:0] o_meta_version_number,

    output o_pre_exam_config,
    output [31:0] o_pre_exam_period,
    output [15:0] o_pre_exam_pulse_width,
    output o_pre_exam_positive_direction_voltage_polarity,
    output o_pre_exam_pulse_enabling_voltage_polarity,

    output o_pre_exam_config_acceleration,
    output [7:0] o_pre_exam_acceleration,
    output [7:0] o_pre_exam_deceleration,
    output [15:0] o_pre_exam_max_speed,

    output o_pre_exam_config_direction_and_length,
    output o_pre_exam_move_along_positive_direction,
    output [31:0] o_pre_exam_length_at_max_speed,

    output o_pre_exam_start,
    output o_pre_exam_stop,
    output o_pre_exam_query_position_and_speed,

    output d_is_valid,
    output [63:0] d_instruction_bits
);
    localparam SPECIAL_COMMAND = 8'h00;
    localparam SPECIAL_RESET = 8'h01;

    localparam VERSION_QUERY = 8'h01;

    localparam PRE_EXAM_BASIC_CONFIG = 8'h08;
    localparam PRE_EXAM_CONFIG_ACCELARATION = 8'h09;
    localparam PRE_EXAM_CONFIG_DIRECTION_AND_LENGTH = 8'h0A;
    localparam PRE_EXAM_START = 8'h0B;
    localparam PRE_EXAM_STOP = 8'h0C;
    localparam PRE_EXAM_QUERY_POSITION_AND_SPEED = 8'h0D;

    // 由于实际的i_instruction_ready间隔很大，所以只要延迟标记位即可
    reg instruction_ready;
    reg delayed_instruction_ready;
    wire is_valid_instruction = ~instruction_ready & delayed_instruction_ready;
    reg [63:0] instruction_bits;

    assign d_is_valid = is_valid_instruction;
    assign d_instruction_bits = instruction_bits;

    assign o_reset = is_valid_instruction && (instruction_bits[63:56] == SPECIAL_COMMAND) && (instruction_bits[55:48] == SPECIAL_RESET);

    assign o_meta_should_reply_with_version = is_valid_instruction && (instruction_bits[63:56] == VERSION_QUERY);
    assign o_meta_version_number = 32'h00010001;

    assign o_pre_exam_config = is_valid_instruction && (instruction_bits[63:56] == PRE_EXAM_BASIC_CONFIG);
    assign o_pre_exam_period = instruction_bits[31:0];
    assign o_pre_exam_pulse_width = instruction_bits[47:32];
    assign o_pre_exam_positive_direction_voltage_polarity = instruction_bits[48];
    assign o_pre_exam_pulse_enabling_voltage_polarity = instruction_bits[49];

    assign o_pre_exam_config_acceleration = is_valid_instruction && (instruction_bits[63:56] == PRE_EXAM_CONFIG_ACCELARATION);
    assign o_pre_exam_acceleration = instruction_bits[47:40];
    assign o_pre_exam_deceleration = instruction_bits[39:32];
    assign o_pre_exam_max_speed = instruction_bits[15:0];

    assign o_pre_exam_config_direction_and_length = is_valid_instruction && (instruction_bits[63:56] == PRE_EXAM_CONFIG_DIRECTION_AND_LENGTH);
    assign o_pre_exam_move_along_positive_direction = instruction_bits[48];
    assign o_pre_exam_length_at_max_speed = instruction_bits[31:0];

    assign o_pre_exam_start = is_valid_instruction && (instruction_bits[63:56] == PRE_EXAM_START);
    assign o_pre_exam_stop = is_valid_instruction & (instruction_bits[63:56] == PRE_EXAM_STOP);
    assign o_pre_exam_query_position_and_speed = is_valid_instruction & (instruction_bits[63:56] == PRE_EXAM_QUERY_POSITION_AND_SPEED);

    always @(posedge i_sys_clock) begin
        instruction_ready <= i_instruction_ready;
        delayed_instruction_ready <= instruction_ready;
        if (i_instruction_ready) begin
            instruction_bits <= i_instruction_bits;
        end
    end


endmodule