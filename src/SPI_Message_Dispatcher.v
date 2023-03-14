

module SPI_Message_Dispatcher(
    input i_sys_clock,
    input i_data_ready,
    input [7:0] i_data_bits,

    output o_is_top_level_command,
    output o_is_motion_bufferring_command,
    output [7:0] o_data_bits,

    output d_is_valid,
    output [7:0] d_data_bits,
    output [1:0] d_state,
    output [4:0] d_count
);
    reg is_valid;
    reg [7:0] data_bits;

    localparam DISTINGUISHING_BIT = 7;
    localparam TOP_LEVEL_COMMAND_COMMAND_SIZE_MINUS_1_IN_BYTE = 2'd3;
    localparam MOTION_BUFFERRING_COMMAND_SIZE_MINUS_1_IN_BYTES = 5'd17;

    localparam IDLE_STATE = 2'b00;
    localparam DISPATCHING_TOP_LEVEL_CMD_STATE = 2'b10;
    localparam DISPATCHING_MOTION_BUFFERRING_CMD_STATE = 2'b11;

    reg [1:0] state;
    reg [4:0] count;

    assign d_state = state;
    assign d_count = count;

    assign o_is_top_level_command = is_valid & state == DISPATCHING_TOP_LEVEL_CMD_STATE;
    assign o_is_motion_bufferring_command = is_valid & state == DISPATCHING_MOTION_BUFFERRING_CMD_STATE;
    assign o_data_bits = data_bits;

    initial begin
        state <= IDLE_STATE;
        count <= 5'h0;
        is_valid <= 1'b0;
        data_bits <= 8'h00;
    end

    always @(posedge i_sys_clock) begin
        is_valid <= i_data_ready;
        data_bits <= i_data_bits;
    end

    always @(posedge i_sys_clock) begin
        if (state == IDLE_STATE) begin
            if (i_data_ready) begin
                state <= i_data_bits[DISTINGUISHING_BIT] ? DISPATCHING_MOTION_BUFFERRING_CMD_STATE : DISPATCHING_TOP_LEVEL_CMD_STATE;
                count <= 5'd0;
            end
        end else begin
            if (i_data_ready) begin
                count <= count + 1;
                if ((state == DISPATCHING_TOP_LEVEL_CMD_STATE && count[1:0] == TOP_LEVEL_COMMAND_COMMAND_SIZE_MINUS_1_IN_BYTE)
                    || (state == DISPATCHING_MOTION_BUFFERRING_CMD_STATE && count == MOTION_BUFFERRING_COMMAND_SIZE_MINUS_1_IN_BYTES)) begin
                    state <= IDLE_STATE;
                end
            end
        end
    end

endmodule