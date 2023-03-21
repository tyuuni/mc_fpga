`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_Periodical_Pulse_Issuer;
    localparam integer sys_clk_period_ns = 10;
    localparam integer config_clock_period_ns = 50;

    reg config_clock;
    reg sys_clock;

    reg i_config_data_ready;
    reg [31:0] i_config_period;
    reg [15:0] i_config_pulse_width;
    reg i_config_positive_direction_voltage_polarity;
    reg i_config_pulse_enabling_voltage_polarity;

    reg i_output_enable;
    reg [15:0] i_pulses_to_emit;
    reg i_is_positive_direction;

    wire o_pulse;
    wire o_direction;

    wire [15:0] d_pulse_width;
    wire d_positive_direction_voltage_polarity;
    wire d_config_pulse_enabling_voltage_polarity;

    wire d_is_under_emitting;
    wire d_is_emitting_enabling_part;
    wire [15:0] d_pulses_to_emit;
    wire [15:0] d_emitted_pulses;
    wire [15:0] d_pulse_width_counter;

    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;
    always #(config_clock_period_ns / 2) config_clock = ~config_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, config clock: %b",
            $time, sys_clock, config_clock);
        $display("\t--config-- ready: %b, period: %d, pulse width: %d",
            i_config_data_ready, i_config_period, i_config_pulse_width);
        $display("\t--command-- enable: %b, pulses to emit: %d",
            i_output_enable, i_pulses_to_emit);
        $display("\t--output-- pulse: %b, direction: %d",
            o_pulse, o_direction);
        $display("\t--debug-- emitting: %b, part: %b, to emit: %d, emitted: %d, width counter: %d",
            d_is_under_emitting, d_is_emitting_enabling_part, d_pulses_to_emit, d_emitted_pulses, d_pulse_width_counter);
        $display("\t--debug-- pul width: %d, dir polar: %b, pul polar: %b",
            d_pulse_width, d_positive_direction_voltage_polarity, d_config_pulse_enabling_voltage_polarity);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            config_clock = 1'b0;
            sys_clock = 1'b0;
            i_config_positive_direction_voltage_polarity = 1'b1;
            i_config_pulse_enabling_voltage_polarity = 1'b1;
        end

        `TEST_CASE("should output pulse correctly") begin
            @(negedge config_clock);
            i_config_data_ready = 1'b1;
            i_config_period = 16;
            i_config_pulse_width = 4;
            displayAll();

            @(negedge config_clock);
            displayAll();
            `CHECK_EQUAL(d_pulse_width, 4);
            `CHECK_EQUAL(d_positive_direction_voltage_polarity, i_config_positive_direction_voltage_polarity);
            `CHECK_EQUAL(d_config_pulse_enabling_voltage_polarity, i_config_pulse_enabling_voltage_polarity);
            i_config_data_ready = 1'b0;

            @(negedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_pulse, ~d_config_pulse_enabling_voltage_polarity);

            enableOutputAndVerify(
                16,
                4,
                0,
                1
            );

            enableOutputAndVerify(
                16,
                4,
                1,
                1'b1
            );
            enableOutputAndVerify(
                16,
                4,
                2,
                1'b1
            );
        end
    end

    task enableOutputAndVerify(
        input [31:0] period,
        input [15:0] pulse_width,
        input [15:0] pulses_to_emit,
        input is_positive_direction);

        static int count;

        count = 0;

        $display("----- task begin ----- input: %d %d %d %b ", period, pulse_width, pulses_to_emit, is_positive_direction);

        @(negedge sys_clock);
        i_output_enable = 1'b1;
        i_is_positive_direction = is_positive_direction;
        i_pulses_to_emit = pulses_to_emit;
        displayAll();


        if (i_pulses_to_emit == 16'b0) begin
            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(d_is_under_emitting, 1'b0);
            `CHECK_EQUAL(o_pulse, ~d_config_pulse_enabling_voltage_polarity);
        end else begin
            @(posedge sys_clock);
            i_output_enable = 1'b0;
            displayAll();

            do begin
                @(posedge sys_clock);
                displayAll();
                `CHECK_EQUAL(o_direction, is_positive_direction ? i_config_positive_direction_voltage_polarity : ~i_config_positive_direction_voltage_polarity);
                if (count  >= i_pulses_to_emit * pulse_width * 2) begin
                    `CHECK_EQUAL(d_is_under_emitting, 1'b0);
                    `CHECK_EQUAL(o_pulse, ~d_config_pulse_enabling_voltage_polarity);
                end else begin
                    `CHECK_EQUAL(d_is_under_emitting, 1'b1);
                    if ((count % (2 * pulse_width)) >= pulse_width) begin
                        `CHECK_EQUAL(o_pulse, ~d_config_pulse_enabling_voltage_polarity);
                    end else begin
                        `CHECK_EQUAL(o_pulse, d_config_pulse_enabling_voltage_polarity);
                    end
                end
                count = count + 1;
            end while (count < period);
        end
    endtask

    Periodical_Pulse_Issuer test_instance(
        .i_config_clock(config_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_period(i_config_period),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),

        .i_sys_clock(sys_clock),
        .i_output_enable(i_output_enable),
        .i_pulses_to_emit(i_pulses_to_emit),
        .i_is_positive_direction(i_is_positive_direction),

        .o_pulse(o_pulse),
        .o_direction(o_direction),

        .d_pulse_width(d_pulse_width),
        .d_positive_direction_voltage_polarity(d_positive_direction_voltage_polarity),
        .d_config_pulse_enabling_voltage_polarity(d_config_pulse_enabling_voltage_polarity),

        .d_is_under_emitting(d_is_under_emitting),
        .d_is_emitting_enabling_part(d_is_emitting_enabling_part),
        .d_pulses_to_emit(d_pulses_to_emit),
        .d_emitted_pulses(d_emitted_pulses),
        .d_pulse_width_counter(d_pulse_width_counter)
    );

endmodule

