`include "./include/config.vh"

module Single_Axis_Command_Buffer_V1_1 (
    input i_sys_clock,
    input i_reset,
    input i_data_ready,
    input [7:0] i_data_bits,
    input i_read_enable,
    output o_command_ready,
    output [8 * (`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES) - 1: 0] o_command_bits
);
    wire no_more_data;
    reg is_reading;
    reg read_data_ready;
    reg [$clog2(`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES):0] count;
    wire [$clog2(`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES):0] next_count = count + 1;

    always @(posedge i_sys_clock) begin
        if (i_read_enable) begin
            is_reading <= ~no_more_data;
            count <= 0;
        end else if (is_reading) begin
            count <= next_count;
            if (next_count ==  `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES) begin
                is_reading <= 0;
            end
        end
        read_data_ready <= is_reading;
    end

    wire [7:0] read_data;

    Axis_Motion_Command_FIFO axis_motion_command_buffer (
        .Data(i_data_bits),
        .WrClock(i_sys_clock),
        .WrEn(i_data_ready),
        .RdClock(i_sys_clock),
        .RdEn(is_reading),
        .Reset(i_reset),
        .RPReset(i_reset),
        .Q(read_data),
        .Empty(no_more_data),
        .Full(),
        .AlmostEmpty(),
        .AlmostFull());

    Bits_Connector_Byte_To_N_Bytes #(.N(`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES)) bits_connector (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_data_ready(read_data_ready),
        .i_data_bits(read_data),
        .o_data_ready(o_command_ready),
        .o_data_bits(o_command_bits)
    );
endmodule
