`include "./include/config.vh"

`define COMMAND_BITS 63:56

// 需要保证输出的信号横跨一个完整时钟周期
module Top_Level_Command_Decoder_V1_1 (
    input i_sys_clock,
    input i_instruction_ready,
    input [63:0] i_instruction_bits,

    output o_reset,
    output o_set_origin,

    output o_version_query,

    output o_polarity_config_ready,
    output [`AXIS_NUMBER - 1:0] o_polarity_config_axis_mask,
    output o_polarity_config_positive_direction_voltage_polarity,
    output o_polarity_config_pulse_enabling_voltage_polarity,
    output o_polarity_config_positive_limit_switch_enabling_polarity,
    output o_polarity_config_negative_limit_switch_enabling_polarity,
    output [8:0] o_polarity_config_pulse_width,

    output o_trigger_config_ready,
    output [`AXIS_NUMBER - 1:0] o_trigger_config_enable,

    output [ 8:0] o_set_speed_level,
    output [17:0] o_set_speed_reciprocal,

    output o_should_reset_direction,
    output [`AXIS_NUMBER - 1:0] o_direction_reset_mask,

    output [`AXIS_NUMBER - 1:0] o_motion_axis_mask,
    output o_motion_start,
    output o_motion_stop,

    output o_motion_state_query,
    output o_motion_result_query,
    output [2:0] o_motion_query_axis_no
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
    localparam MOTION_RESULT_QUERY = 8'h11;

    reg instruction_valid;
    reg [63:0] instruction_bits;

    always @(posedge i_sys_clock) begin
        instruction_valid <= i_instruction_ready;
        if (i_instruction_ready) begin
            instruction_bits <= i_instruction_bits;
        end
    end

    reg reset;
    assign o_reset = reset;

    always @(posedge i_sys_clock) begin
        if (reset) begin
            reset <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND
                && instruction_bits[55:48] == SPECIAL_RESET) begin
                reset <= 1;
            end
        end
    end

    reg set_origin;
    assign o_set_origin = set_origin;

    always @(posedge i_sys_clock) begin
        if (set_origin) begin
            set_origin <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND
                && instruction_bits[55:48] == SPECIAL_SET_POSITIONS_TO_ZERO) begin
                set_origin <= 1;
            end
        end
    end

    reg version_query;
    assign o_version_query = version_query;

    always @(posedge i_sys_clock) begin
        if (version_query) begin
            version_query <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND
                && instruction_bits[55:48] == SPECIAL_VERSION_QUERY) begin
                version_query <= 1;
            end
        end
    end

    reg polarity_config_ready;
    assign o_polarity_config_ready = polarity_config_ready;
    reg [`AXIS_NUMBER - 1:0] polarity_config_axis_mask;
    assign o_polarity_config_axis_mask = polarity_config_axis_mask;
    assign o_polarity_config_positive_direction_voltage_polarity = instruction_bits[47];
    assign o_polarity_config_pulse_enabling_voltage_polarity = instruction_bits[46];
    assign o_polarity_config_positive_limit_switch_enabling_polarity = instruction_bits[45];
    assign o_polarity_config_negative_limit_switch_enabling_polarity = instruction_bits[44];
    assign o_polarity_config_pulse_width = instruction_bits[40:32];

    always @(posedge i_sys_clock) begin
        if (polarity_config_ready) begin
            polarity_config_ready <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == POLARITY_CONFIG) begin
                polarity_config_ready <= 1;
                polarity_config_axis_mask[`AXIS_ONE] <= instruction_bits[50:48] == `AXIS_ONE;
                polarity_config_axis_mask[`AXIS_TWO] <= instruction_bits[50:48] == `AXIS_TWO;
                polarity_config_axis_mask[`AXIS_THREE] <= instruction_bits[50:48] == `AXIS_THREE;
                polarity_config_axis_mask[`AXIS_FOUR] <= instruction_bits[50:48] == `AXIS_FOUR;
                polarity_config_axis_mask[`AXIS_FIVE] <= instruction_bits[50:48] == `AXIS_FIVE;
            end
        end
    end

    reg set_speed;
    assign o_set_speed = set_speed;
    assign o_set_speed_level = instruction_bits[48:40];
    assign o_set_speed_reciprocal = instruction_bits[33:16];

    always @(posedge i_sys_clock) begin
        if (set_speed) begin
            set_speed <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == SET_SPEED) begin
                set_speed <= 1;
            end
        end
    end


    assign o_motion_axis_mask = instruction_bits[47:40];

    reg motion_start;
    assign o_motion_start = motion_start;

    always @(posedge i_sys_clock) begin
        if (motion_start) begin
            motion_start <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == MOTION_START) begin
                motion_start <= 1;
            end
        end
    end

    reg motion_stop;
    assign o_motion_stop = motion_stop;

    always @(posedge i_sys_clock) begin
        if (motion_stop) begin
            motion_stop <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == MOTION_STOP) begin
                motion_stop <= 1;
            end
        end
    end

    reg motion_state_query;
    assign o_motion_state_query   = motion_state_query;
    assign o_motion_query_axis_no = instruction_bits[50:48];

    always @(posedge i_sys_clock) begin
        if (motion_state_query) begin
            motion_state_query <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == MOTION_STATE_QUERY) begin
                motion_state_query <= 1;
            end
        end
    end

    reg motion_result_query;
    assign o_motion_result_query = motion_result_query;

    always @(posedge i_sys_clock) begin
        if (motion_result_query) begin
            motion_result_query <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == MOTION_RESULT_QUERY) begin
                motion_result_query <= 1;
            end
        end
    end

    reg trigger_config_ready;
    assign o_trigger_config_ready  = trigger_config_ready;
    assign o_trigger_config_enable = instruction_bits[40+`AXIS_NUMBER-1:40];

    always @(posedge i_sys_clock) begin
        if (trigger_config_ready) begin
            trigger_config_ready <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND
                && instruction_bits[55:48] == SPECIAL_LIMIT_SWITCH_ENABLING) begin
                trigger_config_ready <= 1;
            end
        end
    end

    reg reset_direction;
    assign o_should_reset_direction = reset_direction;
    assign o_direction_reset_mask   = instruction_bits[40+`AXIS_NUMBER-1:40];

    always @(posedge i_sys_clock) begin
        if (reset_direction) begin
            reset_direction <= 0;
        end
        if (instruction_valid) begin
            if (instruction_bits[`COMMAND_BITS] == SPECIAL_COMMAND
                && instruction_bits[55:48] == SPECIAL_RESET_DIRECTIONS) begin
                reset_direction <= 1;
            end
        end
    end


endmodule
