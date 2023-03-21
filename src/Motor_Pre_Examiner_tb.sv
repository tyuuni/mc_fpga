`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_Motor_Pre_Examiner;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock;

    reg i_config_ppi_data_ready;
    reg [31:0] i_config_period;
    reg [15:0] i_config_pulse_width;
    reg i_config_positive_direction_voltage_polarity;
    reg i_config_pulse_enabling_voltage_polarity;

    reg i_config_velocity_ready;
    reg [15:0] i_config_max_speed;
    reg [7:0] i_config_acceleration;
    reg [7:0] i_config_deceleration;

    reg i_config_length_ready;
    reg i_config_in_positive_direction;
    reg [31:0] i_config_length_at_max_speed;

    reg i_sys_clock;
    reg i_start;
    reg i_stop;

    wire o_pulse;
    wire o_direction;
    wire [31:0] o_position;
    wire [15:0] o_speed;
    wire o_enable_pulse_output;
    wire o_in_positive_direction;


    wire [31:0] d_period;
    wire [15:0] d_max_speed;
    wire [7:0] d_acceleration;
    wire [7:0] d_deceleration;
    wire d_in_positive_direction;
    wire [31:0] d_length_at_max_speed;
    wire [1:0] d_state;
    wire [31:0] d_period_counter;
    wire [31:0] d_moved_length_at_max_speed;


    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, period: %d, max speed: %d, accel: %d, decel: %d, length: %d",
            $time, sys_clock, d_period, d_max_speed, d_acceleration, d_deceleration, d_length_at_max_speed);
        $display("\tstate: %2b, counter: %d, speed: %d, pos: %d, length: %d, enable: %b, dir: %b",
            d_state, d_period_counter, o_speed, o_position, d_moved_length_at_max_speed, o_enable_pulse_output, o_in_positive_direction);
    endtask

    task setConfigAndCheck(
        input [31:0] period,
        input [15:0] pulse_width,
        input [7:0] acceleration,
        input [7:0] deceleration,
        input [15:0] max_speed,
        input in_posive_direction,
        input [31:0] length_at_max_speed
    );

        @(negedge sys_clock);
        i_config_ppi_data_ready = 1'b1;
        i_config_period = period;
        i_config_pulse_width = pulse_width;
        i_config_positive_direction_voltage_polarity = 1'b0;
        i_config_pulse_enabling_voltage_polarity = 1'b0;
        displayAll();

        @(posedge sys_clock);
        displayAll();

        @(negedge sys_clock);
        i_config_ppi_data_ready = 1'b0;
        i_config_velocity_ready = 1'b1;
        i_config_acceleration = acceleration;
        i_config_deceleration = deceleration;
        i_config_max_speed = max_speed;
        displayAll();

        @(posedge sys_clock);
        displayAll();

        @(negedge sys_clock);
        i_config_velocity_ready = 1'b0;
        i_config_length_ready = 1'b1;
        i_config_in_positive_direction = in_posive_direction;
        i_config_length_at_max_speed = length_at_max_speed;

        @(posedge sys_clock);
        displayAll();

        @(negedge sys_clock);
        i_config_length_ready = 1'b0;

        @(posedge sys_clock);
        displayAll();
        `CHECK_EQUAL(d_period, period);
        `CHECK_EQUAL(d_acceleration, acceleration);
        `CHECK_EQUAL(d_deceleration, deceleration);
        `CHECK_EQUAL(d_max_speed, max_speed);
        `CHECK_EQUAL(d_length_at_max_speed, length_at_max_speed);
    endtask

    task verifyAcceleration(
        input [31:0] period,
        input [15:0] pulse_width,
        input [7:0] acceleration,
        input [7:0] deceleration,
        input [15:0] max_speed,
        input in_posive_direction,
        input [31:0] length_at_max_speed
    );
        static int count;
        static int speed;
        speed = 0;

        @(posedge sys_clock);
        displayAll();

        @(posedge sys_clock);
        displayAll();

        $display("-----------------------------");
        @(negedge sys_clock);
        i_start = 1'b1;

        @(posedge sys_clock);
        i_start <= 1'b0;
        $display("------------ start acceleration -----------------");

        do begin
            speed = speed + acceleration;
            count = 0;
            while (count < period) begin
                @(posedge sys_clock);
                displayAll();
                count = count + 1;
            end
        end while (speed < max_speed);
    endtask

    task verifyUniformMotion(input [31:0] period,
        input [15:0] pulse_width,
        input [7:0] acceleration,
        input [7:0] deceleration,
        input [15:0] max_speed,
        input in_posive_direction,
        input [31:0] length_at_max_speed
    );
        static int count;
        static int length;

        length = 0;
        $display("------------ uniform motion -----------------");
        do begin
            length = length + max_speed;
            count = 0;
            while (count < period) begin
                @(posedge sys_clock);
                displayAll();
                count = count + 1;
            end
        end while (length < length_at_max_speed);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            sys_clock = 1'b0;
            i_config_ppi_data_ready = 1'b0;
            i_config_velocity_ready = 1'b0;
            i_config_length_ready = 1'b0;
        end

        `TEST_CASE("should move correctly") begin
            setConfigAndCheck(32'h0010, 16'h0002, 8'd1, 8'd1, 16'd4, 1'b1, 31'd100);
            verifyAcceleration(32'h0010, 16'h0002, 8'd1, 8'd1, 16'd4, 1'b1, 31'd100);
            verifyUniformMotion(32'h0010, 16'h0002, 8'd1, 8'd1, 16'd4, 1'b1, 31'd100);
        end
    end

    Motor_Pre_Examiner motor_pre_examiner(
        .i_config_clock(sys_clock),
        .i_config_ppi_data_ready(i_config_ppi_data_ready),
        .i_config_period(i_config_period),
        .i_config_pulse_width(i_config_pulse_width),

        .i_config_velocity_ready(i_config_velocity_ready),
        .i_config_max_speed(i_config_max_speed),
        .i_config_acceleration(i_config_acceleration),
        .i_config_deceleration(i_config_deceleration),

        .i_config_length_ready(i_config_length_ready),
        .i_config_in_positive_direction(i_config_in_positive_direction),
        .i_config_length_at_max_speed(i_config_length_at_max_speed),

        .i_sys_clock(sys_clock),
        .i_start(i_start),
        .i_stop(i_stop),

        .o_position(o_position),
        .o_speed(o_speed),
        .o_enable_pulse_output(o_enable_pulse_output),
        .o_in_positive_direction(o_in_positive_direction),

        .d_period(d_period),
        .d_max_speed(d_max_speed),
        .d_acceleration(d_acceleration),
        .d_deceleration(d_deceleration),
        .d_length_at_max_speed(d_length_at_max_speed),
        .d_state(d_state),
        .d_period_counter(d_period_counter),
        .d_moved_length_at_max_speed(d_moved_length_at_max_speed)
    );

endmodule

