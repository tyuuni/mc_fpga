`include "../include/config.vh"
`include "./config.vh"

module Motion_Command_Byte_By_Byte_Parser_V1_1 (
    input i_sys_clock,

    input i_reset,

    input i_instruction_ready,
    input [7:0] i_instruction_bits,

    output [`AXIS_NUMBER - 1:0] o_axis_mask,
    output o_is_indicator,
    output [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] o_indicator_bits,
    output o_is_motion,
    output [`MOTION_COMMAND_BIT_WIDTH - 1:0] o_motion_bits
);

    localparam STATE_IDLE = 0;
    localparam STATE_PARSING_INDICATOR = 1;
    localparam STATE_PARSING_MOTION = 2;
    reg [1:0] state;

    reg is_indicator;
    assign o_is_indicator = is_indicator;
    reg is_motion;
    assign o_is_motion = is_motion;

    reg [`AXIS_NUMBER - 1:0] axis_mask;
    assign o_axis_mask = axis_mask;

    reg [`MOTION_COMMAND_BIT_WIDTH - 1:0] buffered_bits;
    assign o_indicator_bits = buffered_bits[`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0];
    assign o_motion_bits = buffered_bits;

    reg [1:0] buffered_count;
    wire [1:0] next_count = buffered_count + 1;

    always @(posedge i_sys_clock) begin
        if (is_indicator) begin
            is_indicator <= 0;
        end
        if (is_motion) begin
            is_motion <= 0;
        end
        if (i_reset) begin
            state <= STATE_IDLE;
        end
        case (state)
            STATE_IDLE: begin
                if (i_instruction_ready) begin
                    if (i_instruction_bits == `BUFFER_INDICATOR_LABEL) begin
                        state <= STATE_PARSING_INDICATOR;
                        buffered_count <= 0;
                    end
                    if (i_instruction_bits == `BUFFER_MOTION_LABEL) begin
                        state <= STATE_PARSING_MOTION;
                        buffered_count <= 0;
                    end
                end
            end
            STATE_PARSING_INDICATOR: begin
                if (i_instruction_ready) begin
                    buffered_count <= next_count;
                    case (buffered_count)
                        0:begin
                            buffered_bits[8] <= i_instruction_bits[0];
                            if (i_instruction_bits[7:6] == `AXIS_ONE) begin
                                axis_mask <= `MASK_AXIS_ONE;
                            end
                            if (i_instruction_bits[7:6] == `AXIS_TWO) begin
                                axis_mask <= `MASK_AXIS_TWO;
                            end
                            if (i_instruction_bits[7:6] == `AXIS_THREE) begin
                                axis_mask <= `MASK_AXIS_THREE;
                            end
                        end
                        1:begin
                            buffered_bits[7:0] <= i_instruction_bits;
                            is_indicator <= 1;
                            state <= STATE_IDLE;
                        end
                    endcase
                end
            end
            STATE_PARSING_MOTION: begin
                if (i_instruction_ready) begin
                    buffered_count <= next_count;
                    case (buffered_count)
                        0:begin
                            buffered_bits[17:16] <= i_instruction_bits[1:0];
                        end
                        1:begin
                            buffered_bits[15:8] <= i_instruction_bits;
                        end
                        2:begin
                            buffered_bits[7:0] <= i_instruction_bits;
                            is_motion <= 1;
                            state <= STATE_IDLE;
                        end
                    endcase
                end
            end
        endcase
    end
endmodule
