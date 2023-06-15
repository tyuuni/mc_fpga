`include "./include/config.vh"

module SPI_Message_Dispatcher_V1_1 (
    input i_sys_clock,
    input i_data_ready,
    input [7:0] i_data_bits,

    output o_is_top_level_command,
    output o_is_motion_command,
    output [7:0] o_data_bits
);
    reg is_valid;
    reg [7:0] data_bits;

    localparam DISTINGUISHING_BIT = 7;

    localparam IDLE_STATE = 2'b00;
    localparam DISPATCHING_TOP_LEVEL_CMD_STATE = 2'b10;
    localparam DISPATCHING_MOTION_BUFFERRING_CMD_STATE = 2'b11;

    reg [1:0] state;
    reg [$clog2(`SPI_DISPATCHING_MOTION_COMMAND_BYTE_COUNT):0] count;
    wire [$clog2(`SPI_DISPATCHING_MOTION_COMMAND_BYTE_COUNT):0] next_count = count + 1;

    assign o_is_top_level_command = is_valid && state == DISPATCHING_TOP_LEVEL_CMD_STATE;
    assign o_is_motion_command = is_valid && state == DISPATCHING_MOTION_BUFFERRING_CMD_STATE;
    assign o_data_bits = data_bits;

    initial begin
        state <= IDLE_STATE;
        count <= 0;
    end

    always @(posedge i_sys_clock) begin
        is_valid <= i_data_ready;
        data_bits <= i_data_bits;
    end

    always @(posedge i_sys_clock) begin
        if (state == IDLE_STATE
            || (state == DISPATCHING_TOP_LEVEL_CMD_STATE && next_count == `SPI_DISPATCHING_TOP_LEVEL_COMMAND_BYTE_COUNT)
            || (state == DISPATCHING_MOTION_BUFFERRING_CMD_STATE && next_count == `SPI_DISPATCHING_MOTION_COMMAND_BYTE_COUNT)) begin
            count <= 0;
            if (i_data_ready) begin
                if (i_data_bits[DISTINGUISHING_BIT]) begin
                    state <= DISPATCHING_MOTION_BUFFERRING_CMD_STATE;
                end else begin
                    state <= DISPATCHING_TOP_LEVEL_CMD_STATE;
                end
            end else begin
                state <= IDLE_STATE;
            end
        end else begin
            if (i_data_ready) begin
                count <= next_count;
            end
        end
    end

endmodule