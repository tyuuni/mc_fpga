`include "./include/config.vh"

module SPI_Message_Dispatcher_V1_1 (
    input i_sys_clock,
    input i_data_ready,
    input [8:0] i_data_bits,

    output o_is_top_level_command,
    output o_is_motion_command,
    output [8:0] o_data_bits
);
    reg [8:0] data_bits;

    localparam DISTINGUISHING_BIT = 8;

    reg [10:0] count;
    wire [10:0] next_count;

    Adder adder (
        .DataA(count),
        .DataB(64'hffffffffffffffff),
        .Result(next_count)
    );

    reg is_top_level_command;
    assign o_is_top_level_command = is_top_level_command;
    reg is_motion_command;
    assign o_is_motion_command = is_motion_command;
    assign o_data_bits = data_bits;

    reg is_dispatching;
    reg is_dispatching_top_level_command;

    initial begin
        is_dispatching <= 0;
    end

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            data_bits <= i_data_bits;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            if (is_dispatching) begin
                is_top_level_command <= is_dispatching_top_level_command;
                is_motion_command <= !is_dispatching_top_level_command;
                if (count == 0) begin
                    is_dispatching <= 0;
                end else begin
                    count <= next_count;
                end
            end else begin
                is_dispatching <= 1;
                if (i_data_bits[DISTINGUISHING_BIT]) begin
                    count <= `SPI_DISPATCHING_MOTION_COMMAND_COUNT - 2;
                    is_dispatching_top_level_command <= 0;
                    is_motion_command <= 1;
                end else begin
                    count <= `SPI_DISPATCHING_TOP_LEVEL_COMMAND_COUNT - 2;
                    is_dispatching_top_level_command <= 1;
                    is_top_level_command <= 1;
                end
            end
        end else begin
            is_top_level_command <= 0;
            is_motion_command <= 0;
        end
    end

endmodule