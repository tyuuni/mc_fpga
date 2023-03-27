`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_SPI_Message_Dispatcher;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock;

    reg i_data_ready;
    reg [7:0] i_data_bits;
    wire o_is_top_level_command;
    wire o_is_motion_bufferring_command;
    wire [7:0] o_data_bits;
    wire [1:0] d_state;
    wire [3:0] d_count;

    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, in bits: %2x, \n\tis top: %b, is motion: %b, out bits: %2x, state: %2b, count: %d",
            $time, sys_clock, i_data_ready, i_data_bits, o_is_top_level_command, o_is_motion_bufferring_command, o_data_bits, d_state, d_count);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            sys_clock = 1'b0;
        end

        `TEST_CASE("should output top-level command correctly") begin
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
            i_data_ready = 1'b1;
            i_data_bits = 8'h90;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'h81);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'h90);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'hE8;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'h03);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b0;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'hE8);

        end

        `TEST_CASE("should be able to handle consecutive commands -- bufferring after top-level") begin
            @(negedge sys_clock);
            i_data_ready = 1'b1;
            i_data_bits = 8'h00;
            displayAll();

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h01;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'h00);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h02;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'h01);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'h02);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h04;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'h03);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h05;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'h04);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h06;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'h05);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h07;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'h06);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h81;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b1);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b0);
            `CHECK_EQUAL(o_data_bits, 8'h07);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'hff;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'h81);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'hff);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'hE8;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'h03);

            @(negedge sys_clock);
            displayAll();
            i_data_ready = 1'b1;
            i_data_bits = 8'h01;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_is_top_level_command, 1'b0);
            `CHECK_EQUAL(o_is_motion_bufferring_command, 1'b1);
            `CHECK_EQUAL(o_data_bits, 8'hE8);
        end
    end

    SPI_Message_Dispatcher #(
        .TOP_LEVEL_COMMAND_SIZE_IN_BYTES(8),
        .MOTION_BUFFERRING_COMMAND_SIZE_IN_BYTES(16)
    ) test_instance (
        .i_sys_clock(sys_clock),
        .i_data_ready(i_data_ready),
        .i_data_bits(i_data_bits),
        .o_is_top_level_command(o_is_top_level_command),
        .o_is_motion_bufferring_command(o_is_motion_bufferring_command),
        .o_data_bits(o_data_bits),
        .d_state(d_state),
        .d_count(d_count)
    );

endmodule
