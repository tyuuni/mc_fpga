`include "./config.vh"

// TODO: 压缩存储
module Motion_Command_Byte_By_Byte_Parser_V1_1 (
    input i_sys_clock,

    input i_reset,

    input i_instruction_ready,
    input [7:0] i_instruction_bits,

    output o_is_cross_axis_command,
    output o_is_single_axis_command,
    output [7:0] o_command_bits
);

    localparam IDLE_STATE = 2'b00;
    localparam BUFFERING_CROSS_COMMAND_STATE = 2'b01;
    localparam AWAITING_SINGLE_AXIS_BUFFERING_STATE = 2'b10;
    localparam BUFFERING_SINGLE_AXIS_STATE = 2'b11;

    reg [7:0] instruction_bits;

    assign o_command_bits = instruction_bits;

    reg [1:0] state;
    reg [$clog2(`MAX_MOTION_COMMAND_SIZE):0] buffered_count;
    reg single_axis_data_selected;
    reg cross_axis_selected;
    wire [$clog2(`MAX_MOTION_COMMAND_SIZE):0] next_count;

    assign o_is_cross_axis_command = cross_axis_selected;
    assign o_is_single_axis_command = single_axis_data_selected;
    assign next_count = buffered_count + 1;

    always @(posedge i_sys_clock) begin
        if (i_instruction_ready) begin
            instruction_bits <= i_instruction_bits;
        end
        if (i_reset) begin
            state <= IDLE_STATE;
            buffered_count <= 0;
            cross_axis_selected <= 1'b0;
            single_axis_data_selected <= 1'b0;
        end
        case (state)
            IDLE_STATE: begin
                if (i_instruction_ready && i_instruction_bits == `BUFFERRING_CROSS_AXIS_COMMAND_LABEL) begin
                    state <= BUFFERING_CROSS_COMMAND_STATE;
                    buffered_count <= 0;
                    cross_axis_selected <= 1'b0;
                end
            end
            BUFFERING_CROSS_COMMAND_STATE: begin
                if (i_instruction_ready) begin
                    cross_axis_selected <= 1'b1;
                    buffered_count <= next_count;
                    if (next_count == `CROSS_AXIS_COMMAND_SIZE_IN_BYTES) begin
                        state <= AWAITING_SINGLE_AXIS_BUFFERING_STATE;
                    end
                end else begin
                    cross_axis_selected <= 1'b0;
                end
            end
            AWAITING_SINGLE_AXIS_BUFFERING_STATE: begin
                cross_axis_selected <= 1'b0;
                single_axis_data_selected <= 1'b0;
                if (i_instruction_ready) begin
                    if (i_instruction_bits == `BUFFERRING_SINGLE_AXIS_COMMAND_LABEL) begin
                        state <= BUFFERING_SINGLE_AXIS_STATE;
                        buffered_count <= 0;
                    end else if (i_instruction_bits == `FINISH_BUFFERRING_COMMAND_LABEL) begin
                        state <= IDLE_STATE;
                    end
                end
            end
            BUFFERING_SINGLE_AXIS_STATE: begin
                if (i_instruction_ready) begin
                    buffered_count <= next_count;
                    single_axis_data_selected <= 1'b1;
                    if (next_count == `MAX_MOTION_COMMAND_SIZE) begin
                        state <= AWAITING_SINGLE_AXIS_BUFFERING_STATE;
                    end
                end else begin
                    single_axis_data_selected <= 1'b0;
                end
            end
        endcase
    end
endmodule
