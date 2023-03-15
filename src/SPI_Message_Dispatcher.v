

module SPI_Message_Dispatcher(
    input i_sys_clock,
    input i_data_ready,
    input [7:0] i_data_bits,

    output reg o_is_top_level_command,
    output reg o_is_motion_bufferring_command,
    output [7:0] o_data_bits,

    output [7:0] d_data_bits,
    output [1:0] d_state,
    output [4:0] d_count
);
    reg [7:0] data_bits;

    localparam DISTINGUISHING_BIT = 7;
    localparam TOP_LEVEL_COMMAND_COMMAND_SIZE_MINUS_1_IN_BYTE = 5'd3;
    localparam MOTION_BUFFERRING_COMMAND_SIZE_MINUS_1_IN_BYTES = 5'd17;

    localparam IDLE_STATE = 2'b00;
    localparam DISPATCHING_TOP_LEVEL_CMD_STATE = 2'b10;
    localparam DISPATCHING_MOTION_BUFFERRING_CMD_STATE = 2'b11;

    reg [1:0] state;
    reg [4:0] count;

    assign d_state = state;
    assign d_count = count;

    assign o_data_bits = data_bits;

    initial begin
        state <= IDLE_STATE;
        count <= 5'h0;
        data_bits <= 8'h00;
        o_is_top_level_command <= 1'b0;
        o_is_motion_bufferring_command <= 1'b0;
    end

    always @(posedge i_sys_clock) begin
        data_bits <= i_data_bits;
    end

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            if (state == IDLE_STATE
                || (state == DISPATCHING_TOP_LEVEL_CMD_STATE && count == TOP_LEVEL_COMMAND_COMMAND_SIZE_MINUS_1_IN_BYTE)
                || (state == DISPATCHING_MOTION_BUFFERRING_CMD_STATE && count == MOTION_BUFFERRING_COMMAND_SIZE_MINUS_1_IN_BYTES)) begin
                if (i_data_bits[DISTINGUISHING_BIT]) begin
                    state <= DISPATCHING_MOTION_BUFFERRING_CMD_STATE;
                    o_is_top_level_command <= 1'b0;
                    o_is_motion_bufferring_command <= 1'b1;
                end else begin
                    state <= DISPATCHING_TOP_LEVEL_CMD_STATE;
                    o_is_top_level_command <= 1'b1;
                    o_is_motion_bufferring_command <= 1'b0;
                end
                count <= 5'd0;
            end else begin
                count <= count + 1;
                if (state == DISPATCHING_TOP_LEVEL_CMD_STATE) begin
                    o_is_top_level_command <= 1'b1;
                end else if (state == DISPATCHING_MOTION_BUFFERRING_CMD_STATE) begin
                    o_is_motion_bufferring_command <= 1'b1;
                end
            end
        end else begin
            o_is_top_level_command <= 1'b0;
            o_is_motion_bufferring_command <= 1'b0;
        end
    end

endmodule