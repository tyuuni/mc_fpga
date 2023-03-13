`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_SPI_SPI_Message_Dispatcher;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock;

    reg i_data_ready;
    reg [7:0] i_data_bits;
    wire o_is_top_level_command;
    wire o_is_motion_bufferring_command;
    wire [7:0] o_data_bits;
    wire d_is_valid;
    wire [7:0] d_data_bits;

    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, in bits: %8b, \n\tis top: %b, is motion: %b, out bits: %8b, is valid: %b, data bits: %8b",
            $time, sys_clock, i_data_ready, i_data_bits, o_is_top_level_command, o_is_motion_bufferring_command, o_data_bits, d_is_valid, d_data_bits);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            sys_clock = 1'b0;
        end

        `TEST_CASE("should output top level command correctly") begin
            @(negedge sys_clock);
            i_data_ready = 1'b1;
            i_data_bits = 8'b01101111;
            displayAll();

            @(posedge sys_clock);
            displayAll();


            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b0;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'b01101111);

        end

        `TEST_CASE("should output motion bufferring command correctly") begin
            @(negedge sys_clock);
            i_data_ready = 1'b1;
            i_data_bits = 8'h81;
            displayAll();

            @(posedge sys_clock);
            displayAll();

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b0;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'h81);

        end
    end

    SPI_Message_Dispatcher test_instance (
        .i_sys_clock(sys_clock),
        .i_data_ready(i_data_ready),
        .i_data_bits(i_data_bits),
        .o_is_top_level_command(o_is_top_level_command),
        .o_is_motion_bufferring_command(o_is_motion_bufferring_command),
        .o_data_bits(o_data_bits),
        .d_is_valid(d_is_valid),
        .d_data_bits(d_data_bits)
    );

endmodule
