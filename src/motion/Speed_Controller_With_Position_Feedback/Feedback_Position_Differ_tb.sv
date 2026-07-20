`include "vunit_defines.svh"

`timescale 1ns / 1 ps


module tb_Feedback_Position_Differ;
    localparam integer sys_clk_period_ns = 10;

    reg i_sys_clock;
    reg i_reset;
    reg i_set_feedback_interval;
    reg [15:0] i_feedback_interval_bits;
    reg [11:0] i_position_feedback;
    reg i_initial_sampling;
    reg i_start_tracing;
    reg i_stop_tracing;
    reg i_moving_in_positive_direction;
    reg i_position_increment;
    wire o_diff_sign;
    wire [10:0] o_diff_value;

    integer j;

    always #(sys_clk_period_ns / 2) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("clock: %b, pos: %c%d",
                 i_sys_clock, o_diff_sign ? "-" : "+", o_diff_value);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 0;
            i_reset = 1;
            #(sys_clk_period_ns / 2);
            i_reset = 0;
        end


        `TEST_CASE("should output on 2nd posedge. case 2") begin

            @(negedge i_sys_clock);
            i_initial_sampling = 1;
            i_position_feedback = 12'h0001;

            @(negedge i_sys_clock);
            i_initial_sampling = 0;

            @(posedge i_sys_clock);
            displayAll();

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_diff_sign, 0);
            `CHECK_EQUAL(o_diff_value, 1);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_diff_sign, 0);
            `CHECK_EQUAL(o_diff_value, 1);
        end

        `TEST_CASE("should output on 2nd posedge. case 1") begin

            @(negedge i_sys_clock);
            i_initial_sampling = 1;
            i_position_feedback = 12'hfff;

            @(negedge i_sys_clock);
            i_initial_sampling = 0;

            @(posedge i_sys_clock);
            displayAll();

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_diff_sign, 1);
            `CHECK_EQUAL(o_diff_value, 1);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_diff_sign, 1);
            `CHECK_EQUAL(o_diff_value, 1);
        end

    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    Feedback_Position_Differ test_instance (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_set_feedback_interval(i_set_feedback_interval),
        .i_feedback_interval_bits(i_feedback_interval_bits),
        .i_position_feedback(i_position_feedback),
        .i_initial_sampling(i_initial_sampling),
        .i_start_tracing(i_start_tracing),
        .i_stop_tracing(i_stop_tracing),
        .i_moving_in_positive_direction(i_moving_in_positive_direction),
        .i_position_increment(i_position_increment),
        .o_diff_sign(o_diff_sign),
        .o_diff_value(o_diff_value)
    );

endmodule

