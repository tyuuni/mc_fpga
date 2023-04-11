`include "vunit_defines.svh"

`timescale 1ns / 1ps

module tb_TopLevelCommandDecoder;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock;

    reg i_instruction_ready;
    reg [63:0] i_instruction_bits;

    wire o_meta_should_reply_with_version;
    wire [63:0] o_meta_version_number;

    wire o_pre_exam_config;
    wire [31:0] o_pre_exam_period;
    wire [15:0] o_pre_exam_pulse_width;
    wire o_pre_exam_positive_direction_voltage_polarity;
    wire o_pre_exam_pulse_enabling_voltage_polarity;

    wire o_pre_exam_config_acceleration;
    wire [7:0] o_pre_exam_acceleration;
    wire [7:0] o_pre_exam_deceleration;
    wire [15:0] o_pre_exam_max_speed;

    wire o_pre_exam_config_direction_and_length;
    wire o_pre_exam_move_along_positive_direction;
    wire [31:0] o_pre_exam_length_at_max_speed;

    wire o_pre_exam_start;
    wire o_pre_exam_stop;
    wire o_pre_exam_query_position_and_speed;

    wire d_is_valid;
    wire [63:0] d_instruction_bits;

    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, in bits: 0x%16x, d ready: %b, d bits: 0x%16x",
            $time, sys_clock, i_instruction_ready, i_instruction_bits, d_is_valid, d_instruction_bits);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            sys_clock = 1'b0;
        end

        `TEST_CASE("should handle version query correctly") begin
            @(posedge sys_clock);
            i_instruction_ready = 1'b0;

            @(posedge sys_clock);
            @(posedge sys_clock);

            @(negedge sys_clock);
            i_instruction_ready = 1'b1;
            i_instruction_bits = 64'h01FFFFFFFFFFFFFF;
            displayAll();

            @(posedge sys_clock);
            displayAll();

            @(negedge sys_clock);
            i_instruction_ready = 1'b0;
            i_instruction_bits = 64'h0000000000000000;
            displayAll();
            $display("\tquery version: %b", o_meta_should_reply_with_version);

            @(posedge sys_clock);
            displayAll();
            $display("\tquery version: %b", o_meta_should_reply_with_version);
            `CHECK_EQUAL(o_meta_should_reply_with_version, 1'b0);

            @(negedge sys_clock);
            displayAll();
            $display("\tquery version: %b", o_meta_should_reply_with_version);

            @(posedge sys_clock);
            displayAll();
            $display("\tquery version: %b", o_meta_should_reply_with_version);
            `CHECK_EQUAL(o_meta_should_reply_with_version, 1'b1);

            @(posedge sys_clock);
            $display("\tquery version: %b", o_meta_should_reply_with_version);
            displayAll();
            `CHECK_EQUAL(o_meta_should_reply_with_version, 1'b0);
        end

        `TEST_CASE("should handle o_pre_exam_config_acceleration correctly") begin
            @(posedge sys_clock);
            i_instruction_ready = 1'b0;

            @(posedge sys_clock);
            @(posedge sys_clock);

            @(negedge sys_clock);
            i_instruction_ready = 1'b1;
            i_instruction_bits = 64'h09FF010200000300;

            @(posedge sys_clock);
            displayAll();

            @(negedge sys_clock);
            i_instruction_ready = 1'b0;
            i_instruction_bits = 64'h0000000000000000;
            displayAll();

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_pre_exam_config_acceleration, 1'b0);

            @(negedge sys_clock);
            displayAll();

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_pre_exam_config_acceleration, 1'b1);
            `CHECK_EQUAL(o_pre_exam_acceleration, 8'h01);
            `CHECK_EQUAL(o_pre_exam_deceleration, 8'h02);
            `CHECK_EQUAL(o_pre_exam_max_speed, 16'h0300);

            @(negedge sys_clock);
            displayAll();

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_pre_exam_config_acceleration, 1'b0);
        end

        `TEST_CASE("should handle o_pre_exam_config_direction_and_length correctly") begin
            @(posedge sys_clock);
            i_instruction_ready = 1'b0;

            @(posedge sys_clock);
            @(posedge sys_clock);

            @(negedge sys_clock);
            i_instruction_ready = 1'b1;
            i_instruction_bits = 64'h0A01FFFF01000000;

            @(posedge sys_clock);
            displayAll();

            @(negedge sys_clock);
            i_instruction_ready = 1'b0;
            i_instruction_bits = 64'h0000000000000000;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_pre_exam_config_direction_and_length, 1'b0);

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_pre_exam_config_direction_and_length, 1'b1);
            `CHECK_EQUAL(o_pre_exam_move_along_positive_direction, 1'b1);
            `CHECK_EQUAL(o_pre_exam_length_at_max_speed, 32'h01000000);

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_pre_exam_config_direction_and_length, 1'b0);
        end
    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    TopLevelCommandDecoder test_instance (
        .i_sys_clock(sys_clock),
        .i_instruction_ready(i_instruction_ready),
        .i_instruction_bits(i_instruction_bits),

        .o_meta_should_reply_with_version(o_meta_should_reply_with_version),
        .o_meta_version_number(o_meta_version_number),

        .o_pre_exam_config(o_pre_exam_config),
        .o_pre_exam_period(o_pre_exam_period),
        .o_pre_exam_pulse_width(o_pre_exam_pulse_width),
        .o_pre_exam_positive_direction_voltage_polarity(o_pre_exam_positive_direction_voltage_polarity),
        .o_pre_exam_pulse_enabling_voltage_polarity(o_pre_exam_pulse_enabling_voltage_polarity),

        .o_pre_exam_config_acceleration(o_pre_exam_config_acceleration),
        .o_pre_exam_acceleration(o_pre_exam_acceleration),
        .o_pre_exam_deceleration(o_pre_exam_deceleration),
        .o_pre_exam_max_speed(o_pre_exam_max_speed),

        .o_pre_exam_config_direction_and_length(o_pre_exam_config_direction_and_length),
        .o_pre_exam_move_along_positive_direction(o_pre_exam_move_along_positive_direction),
        .o_pre_exam_length_at_max_speed(o_pre_exam_length_at_max_speed),

        .o_pre_exam_start(o_pre_exam_start),
        .o_pre_exam_stop(o_pre_exam_stop),

        .d_is_valid(d_is_valid),
        .d_instruction_bits(d_instruction_bits)
    );

endmodule
