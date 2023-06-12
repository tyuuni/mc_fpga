
`define COMMAND_BITS 63:56

// 需要保证输出的信号横跨一个完整时钟周期
module Top_Level_Command_Decoder_V1_1 (
    input i_sys_clock,
    input i_instruction_ready,
    input [63:0] i_instruction_bits,

    // output
    output o_reset,

    output o_version_query,

    output o_polarity_config_ready,
    output [1:0] o_polarity_config_axis_no,
    output o_polarity_config_positive_direction_voltage_polarity,
    output o_polarity_config_pulse_enabling_voltage_polarity,
    output o_polarity_config_positive_limit_switch_enabling_polarity,
    output o_polarity_config_negative_limit_switch_enabling_polarity,
    output [7:0] o_polarity_config_pulse_width,

    output o_trigger_config_ready,
    output o_trigger_config_enable_triggers,

    output o_set_speed,
    output [1:0] o_set_speed_axis_no,
    output [8:0] o_set_speed_level,
    output [17:0] o_set_speed_reciprocal,

    output o_should_reset_direction,
    output [2:0] o_direction_reset_mask,

    output o_motion_start,
    output o_motion_stop,

    output o_motion_state_query,
    output [1:0] o_motion_state_query_axis_no,

    output d_is_valid,
    output [63:0] d_instruction_bits
);
    localparam SPECIAL_COMMAND = 8'h00;

    localparam SPECIAL_RESET = 8'h01;
    localparam SPECIAL_VERSION_QUERY = 8'h02;
    localparam SPECIAL_SET_POSITIONS_TO_ZERO = 8'h03;
    localparam SPECIAL_LIMIT_SWITCH_ENABLING = 8'h04;
    localparam SPECIAL_RESET_DIRECTIONS = 8'h05;

    localparam POLARITY_CONFIG = 8'h01;

    localparam MOTION_START = 8'h02;
    localparam MOTION_STOP = 8'h03;
    localparam SET_SPEED = 8'h04;

    localparam MOTION_STATE_QUERY = 8'h10;

    reg instruction_ready;
    wire is_valid_instruction = instruction_ready;
    reg [63:0] instruction_bits;

    assign d_is_valid = is_valid_instruction;
    assign d_instruction_bits = instruction_bits;

    assign o_reset = is_valid_instruction
        && (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND)
        && (instruction_bits[55:48] == SPECIAL_RESET);

    assign o_version_query = is_valid_instruction
        && (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND)
        && (instruction_bits[55:48] == SPECIAL_VERSION_QUERY);

    assign o_polarity_config_ready = is_valid_instruction && (instruction_bits[`COMMAND_BITS] == POLARITY_CONFIG);
    assign o_polarity_config_axis_no = instruction_bits[49:48];
    assign o_polarity_config_positive_direction_voltage_polarity = instruction_bits[47];
    assign o_polarity_config_pulse_enabling_voltage_polarity = instruction_bits[46];
    assign o_polarity_config_positive_limit_switch_enabling_polarity = instruction_bits[45];
    assign o_polarity_config_negative_limit_switch_enabling_polarity = instruction_bits[44];
    assign o_polarity_config_pulse_width = instruction_bits[39:32];

    assign o_motion_start = is_valid_instruction && (instruction_bits[`COMMAND_BITS] == MOTION_START);
    assign o_motion_stop = is_valid_instruction & (instruction_bits[`COMMAND_BITS] == MOTION_STOP);

    assign o_motion_state_query = is_valid_instruction && (instruction_bits[`COMMAND_BITS] == MOTION_STATE_QUERY);
    assign o_motion_state_query_axis_no = instruction_bits[49:48];

    assign o_set_speed = is_valid_instruction && (instruction_bits[`COMMAND_BITS] == SET_SPEED);
    assign o_set_speed_axis_no = instruction_bits[49:48];
    assign o_set_speed_level = { instruction_bits[55], instruction_bits[47:40] };
    assign o_set_speed_reciprocal = { instruction_bits[54:53], instruction_bits[39:24] };

    assign o_trigger_config_ready = is_valid_instruction
        && (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND)
        && (instruction_bits[55:48] == SPECIAL_LIMIT_SWITCH_ENABLING);
    assign o_trigger_config_enable_triggers = instruction_bits[40];

    assign o_should_reset_direction = is_valid_instruction
        && (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND)
        && (instruction_bits[55:48] == SPECIAL_RESET_DIRECTIONS);
    assign o_direction_reset_mask = instruction_bits[42:40];

    always @(posedge i_sys_clock) begin
        instruction_ready <= i_instruction_ready;
        if (i_instruction_ready) begin
            instruction_bits <= i_instruction_bits;
        end
    end


endmodule