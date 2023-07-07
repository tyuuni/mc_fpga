`include "../include/config.vh"
`include "./config.vh"

module Motion_Command_Byte_By_Byte_Parser_V1_1 (
    input i_sys_clock,

    input i_reset,

    input i_instruction_ready,
    input [8:0] i_instruction_bits,

    output [`AXIS_NUMBER - 1:0] o_axis_mask,
    output o_is_indicator,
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
    assign o_motion_bits = buffered_bits;

    reg [9:0] buffered_count;
    wire [9:0] next_count;

    Adder adder (
        .DataA(buffered_count),
        .DataB(64'hffffffffffffffff),
        .Result(next_count)
    );

    localparam FIRST_EIGHT_9BITS = 8;
    localparam LEFT_1024_9BITS = 1024;

    reg counter_two;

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
                    if (i_instruction_bits[8:7] == `BUFFER_MOTION_LABEL) begin
                        state <= STATE_PARSING_INDICATOR;
                        is_indicator <= 1;
                        buffered_count <= FIRST_EIGHT_9BITS - 2;
                        if (i_instruction_bits[2:1] == `AXIS_ONE) begin
                            axis_mask <= `MASK_AXIS_ONE;
                        end else if (i_instruction_bits[2:1] == `AXIS_TWO) begin
                            axis_mask <= `MASK_AXIS_TWO;
                        end else if (i_instruction_bits[2:1] == `AXIS_THREE) begin
                            axis_mask <= `MASK_AXIS_THREE;
                        end
                    end
                end
            end
            STATE_PARSING_INDICATOR: begin
                if (i_instruction_ready) begin
                    if (buffered_count == 0) begin
                        state <= STATE_PARSING_MOTION;
                        buffered_count <= LEFT_1024_9BITS - 1;
                    end else begin
                        buffered_count <= next_count;
                        counter_two <= 1;
                    end
                end
            end
            STATE_PARSING_MOTION: begin
                if (i_instruction_ready) begin
                    if (buffered_count == 0) begin
                        state <= STATE_IDLE;
                    end else begin
                        buffered_count <= next_count;
                    end
                    counter_two <= !counter_two;
                    is_motion <= !counter_two;
                    buffered_bits <= { buffered_bits[8:0], i_instruction_bits };
                end
            end
        endcase
    end
endmodule
