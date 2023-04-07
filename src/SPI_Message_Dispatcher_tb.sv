`include "vunit_defines.svh"

`timescale 1ns / 1ns
// TODO: add assertion
module tb_SPI_Message_Dispatcher;
    localparam integer sys_clk_period_ns = 10;

    reg i_sys_clock;

    reg i_data_ready;
    reg [7:0] i_data_bits;
    wire o_is_top_level_command;
    wire o_is_motion_bufferring_command;
    wire [7:0] o_data_bits;
    wire [1:0] d_state;
    wire [3:0] d_count;

    always #(sys_clk_period_ns / 2) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, in bits: %2x, \n\tis top: %b, is motion: %b, out bits: %2x, state: %2b, count: %d",
            $time, i_sys_clock, i_data_ready, i_data_bits, o_is_top_level_command, o_is_motion_bufferring_command, o_data_bits, d_state, d_count);
    endtask

    task input_top_level_command_and_verify([63:0] data);
        static integer j;
        for (j = 0; j < 8; j = j + 1) begin
            @(negedge i_sys_clock);
            i_data_ready = 1'b1;
            i_data_bits = data[63:56];

            @(posedge i_sys_clock);
            displayAll();
            data = data << 8;
        end
    endtask

    task input_bufferring_command_and_verify([167:0] data);
        static integer j;
        for (j = 0; j < 21; j = j + 1) begin
            @(negedge i_sys_clock);
            i_data_ready = 1'b1;
            i_data_bits = data[167:160];

            @(posedge i_sys_clock);
            displayAll();
            data = data << 8;
        end
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 1'b0;
            i_data_ready = 1'b0;
        end

        `TEST_CASE("top") begin
            input_top_level_command_and_verify(64'h0803010000010000);
            @(negedge i_sys_clock);
            i_data_ready = 1'b0;
            @(posedge i_sys_clock);
            displayAll();
            @(posedge i_sys_clock);
            displayAll();
        end

        `TEST_CASE("top-buff") begin
            input_top_level_command_and_verify(64'h0BFFFFFFFFFFFFFF);
            input_bufferring_command_and_verify(168'h8301FF000000011000000000000000000000000000);
            @(negedge i_sys_clock);
            i_data_ready = 1'b0;
            @(posedge i_sys_clock);
            displayAll();
            @(posedge i_sys_clock);
            displayAll();
        end

        `TEST_CASE("top-buff-top") begin
            input_top_level_command_and_verify(64'h0803010000010000);
            input_bufferring_command_and_verify(168'h8301FF000000011000000000000000000000000000);
            input_top_level_command_and_verify(64'h0BFFFFFFFFFFFFFF);
            @(negedge i_sys_clock);
            i_data_ready = 1'b0;
            @(posedge i_sys_clock);
            displayAll();
            @(posedge i_sys_clock);
            displayAll();
        end

        `TEST_CASE("real case 1") begin
            input_top_level_command_and_verify(64'h0803010000010000);
            input_bufferring_command_and_verify(168'h8100010100010000000000000000000000000000x00);
            input_bufferring_command_and_verify(168'h8301FF000000011000000000000000000000000000);
            input_bufferring_command_and_verify(168'h8301FF000000011000000000000000000000000000);
            input_bufferring_command_and_verify(168'h8301FF000000011000000000000000000000000000);
            input_bufferring_command_and_verify(168'h820000000000000000000000000000000000000000);
            input_top_level_command_and_verify(64'h0BFFFFFFFFFFFFFF);
            @(negedge i_sys_clock);
            i_data_ready = 1'b0;
            @(posedge i_sys_clock);
            displayAll();
            @(posedge i_sys_clock);
            displayAll();
        end
    end

    SPI_Message_Dispatcher #(
        .TOP_LEVEL_COMMAND_SIZE_IN_BYTES(8),
        .MOTION_BUFFERRING_COMMAND_SIZE_IN_BYTES(21)
    ) test_instance (
        .i_sys_clock(i_sys_clock),
        .i_data_ready(i_data_ready),
        .i_data_bits(i_data_bits),
        .o_is_top_level_command(o_is_top_level_command),
        .o_is_motion_bufferring_command(o_is_motion_bufferring_command),
        .o_data_bits(o_data_bits),
        .d_state(d_state),
        .d_count(d_count)
    );

endmodule
