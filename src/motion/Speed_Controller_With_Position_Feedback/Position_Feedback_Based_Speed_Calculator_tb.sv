`include "vunit_defines.svh"

`timescale 1ns / 1 ps


module tb_Position_Feedback_Based_Speed_Calculator;
    localparam integer sys_clk_period_ns = 10;

    localparam integer STAGE_IDLE = 0;
    localparam integer STAGE_INITIAL = 1;
    localparam integer STAGE_DETERMINATION_FOR_MOVE_OR_STAY = 2;
    localparam integer STAGE_CALCULATE_NEXT_SPEED_LEVEL = 4;
    localparam integer STAGE_WAIT_FOR_PULSE = 5;

    localparam integer OPERATION_STOP = 0;
    localparam integer OPERATION_INCREASE_SPEED = 1;
    localparam integer OPERATION_DECREASE_SPEED = 2;
    localparam integer OPERATION_KEEP_SPEED = 3;

    reg i_sys_clock;
    reg i_moving_in_positive_direction;
    reg i_stopped;
    reg i_able_to_stop;
    reg [17:0] i_reciprocal_of_speed;

    reg i_diff_in_positive_direction;
    reg [10:0] i_diff_value;
    reg [15:0] i_time_left;

    reg i_initial_sampling;
    reg i_start_tracing;

    reg i_switch_to_next;

    wire [1:0] o_next_operation;

    reg d_initial;
    reg [2:0] d_initial_stage;
    wire [2:0] d_stage;
    wire [4:0] d_stage_counter;
    wire d_next_determined;

    integer j;

    always #(sys_clk_period_ns / 2) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("clock: %b time: %d",
                 i_sys_clock, i_time_left);
        $display("\tstage: %d counter: %d determined: %b", d_stage, d_stage_counter, d_next_determined);
        $display("\tdiff: %s%d i_able_to_stop: %b i_reciprocal_of_speed: %d initial: %b start: %b switch: %b op: %d",
                 i_diff_in_positive_direction ? "+" : "-", i_diff_value, i_able_to_stop, i_reciprocal_of_speed, i_initial_sampling, i_start_tracing, i_switch_to_next, o_next_operation);
        
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 0;
        end

        `TEST_CASE("stop case 1 - initial 0 diff") begin

            @(negedge i_sys_clock);
            i_initial_sampling = 1;
            i_moving_in_positive_direction = 1;
            i_stopped = 1;
            i_able_to_stop = 1;
            i_diff_in_positive_direction = 0;
            i_diff_value = 0;
            i_time_left = 60000;

            @(posedge i_sys_clock);
            displayAll();

            @(negedge i_sys_clock);
            i_initial_sampling = 0;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_INITIAL);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_INITIAL);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_DETERMINATION_FOR_MOVE_OR_STAY);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_DETERMINATION_FOR_MOVE_OR_STAY);
            `CHECK_EQUAL(d_next_determined, 1);
            `CHECK_EQUAL(o_next_operation, OPERATION_STOP);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_WAIT_FOR_PULSE);

        end

        `TEST_CASE("stop case 2 - 0 diff in motion") begin

            @(negedge i_sys_clock);
            d_initial = 1;
            d_initial_stage = STAGE_WAIT_FOR_PULSE;
            i_moving_in_positive_direction = 1;
            i_able_to_stop = 0;
            i_able_to_stop = 1;
            i_diff_in_positive_direction = 0;
            i_diff_value = 0;
            i_time_left = 60000;

            @(posedge i_sys_clock);
            displayAll();

            @(negedge i_sys_clock);
            d_initial = 0;
            i_switch_to_next = 1;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_WAIT_FOR_PULSE);

            @(negedge i_sys_clock);
            i_switch_to_next = 0;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_DETERMINATION_FOR_MOVE_OR_STAY);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_DETERMINATION_FOR_MOVE_OR_STAY);
            `CHECK_EQUAL(d_next_determined, 1);
            `CHECK_EQUAL(o_next_operation, OPERATION_STOP);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_WAIT_FOR_PULSE);
        end

        `TEST_CASE("stop case 3 - reverse dir") begin

            @(negedge i_sys_clock);
            d_initial = 1;
            d_initial_stage = STAGE_WAIT_FOR_PULSE;
            i_moving_in_positive_direction = 1;
            i_stopped = 0;
            i_able_to_stop = 1;
            i_diff_in_positive_direction = 0;
            i_diff_value = 11;
            i_time_left = 60000;

            @(posedge i_sys_clock);
            displayAll();

            @(negedge i_sys_clock);
            d_initial = 0;
            i_switch_to_next = 1;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_WAIT_FOR_PULSE);

            @(negedge i_sys_clock);
            i_switch_to_next = 0;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_DETERMINATION_FOR_MOVE_OR_STAY);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_DETERMINATION_FOR_MOVE_OR_STAY);
            `CHECK_EQUAL(d_next_determined, 1);
            `CHECK_EQUAL(o_next_operation, OPERATION_STOP);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_WAIT_FOR_PULSE);
        end


        `TEST_CASE("increase case 1 - initial") begin
            @(negedge i_sys_clock);
            i_initial_sampling = 1;
            i_moving_in_positive_direction = 1;
            i_stopped = 1;
            i_able_to_stop = 1;
            i_diff_in_positive_direction = 1;
            i_diff_value = 11;
            i_time_left = 60000;

            @(posedge i_sys_clock);
            displayAll();

            @(negedge i_sys_clock);
            i_initial_sampling = 0;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_INITIAL);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_INITIAL);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_DETERMINATION_FOR_MOVE_OR_STAY);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_DETERMINATION_FOR_MOVE_OR_STAY);
            `CHECK_EQUAL(d_next_determined, 1);
            `CHECK_EQUAL(o_next_operation, OPERATION_INCREASE_SPEED);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_stage, STAGE_WAIT_FOR_PULSE);
        end
    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    Position_Feedback_Based_Speed_Calculator test_instance (
        .i_sys_clock(i_sys_clock),
        .i_reciprocal_of_speed(i_reciprocal_of_speed),
        .i_moving_in_positive_direction(i_moving_in_positive_direction),
        .i_stopped(i_stopped),
        .i_able_to_stop(i_able_to_stop),
        .i_diff_in_positive_direction(i_diff_in_positive_direction),
        .i_diff_value(i_diff_value),
        .i_time_left(i_time_left),
        .i_initial_sampling(i_initial_sampling),
        .i_start_tracing(i_start_tracing),
        .i_switch_to_next(i_switch_to_next),
        .o_next_operation(o_next_operation),
        .d_initial(d_initial),
        .d_initial_stage(d_initial_stage),
        .d_stage(d_stage),
        .d_stage_counter(d_stage_counter),
        .d_next_determined(d_next_determined)
    );

endmodule
