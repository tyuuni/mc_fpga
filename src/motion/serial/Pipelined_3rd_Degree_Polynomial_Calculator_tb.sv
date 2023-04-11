
`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_Pipelined_3rd_Degree_Polynomial_Calculator;
    localparam integer clk_period_ns = 10;

    reg i_sys_clock;

    reg i_data_ready;
    reg [15:0] i_unsigned_t;
    reg [36:0] i_a3;
    reg [36:0] i_a2;
    reg [36:0] i_a1;
    reg [36:0] i_a0;

    wire o_result_ready;
    wire [36:0] o_result;

    wire [15:0] o_multipler;
    wire [36:0] o_multiplicand;
    reg [36:0] i_product;

    wire [36:0] o_addend1;
    wire [36:0] o_addend2;
    reg [36:0] i_sum;

    wire d_is_under_calculation;
    wire [2:0] d_stage;

    always #(clk_period_ns / 2) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("time %d: clock: %b, cal: %b, stage: %d, res: %s%d",
            $time, i_sys_clock, d_is_under_calculation, d_stage, o_result[36] ? "-" : "+", o_result[36:0]);
        $display("\tmultiplication: %d x %s%d = %s%d",
            o_multipler, o_multiplicand[36] ? "-" : "+", o_multiplicand[36:0], i_product[36] ? "-" : "+", i_product[36:0]);
        $display("\taddition: %s%d x %s%d = %s%d",
            o_addend1[36] ? "-" : "+", o_addend1[36:0], o_addend2[36] ? "-" : "+", o_addend2[36:0], i_sum[36] ? "-" : "+", i_sum[36:0]);
        $display("\tinput: ready: %b, t: %d, a3: %s%d, a2: %s%d, a1: %s%d, a0: %s%d",
            i_data_ready, i_unsigned_t, i_a3[36] ? "-" : "+", i_a3[36:0], i_a2[36] ? "-" : "+", i_a2[36:0],
            i_a1[36] ? "-" : "+", i_a1[36:0], i_a0[36] ? "-" : "+", i_a0[36:0]);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 1'b0;
        end

        `TEST_CASE("should output result correctly") begin
            @(negedge i_sys_clock);
            i_data_ready = 1'b1;
            i_unsigned_t = 16'd11;
            i_a3 = 37'd2;
            i_a2 = 37'd3;
            i_a1 = 37'd5;
            i_a0 = 37'd7;

            @(posedge i_sys_clock);
            displayAll();

            @(negedge i_sys_clock);
            displayAll();
            i_data_ready = 1'b0;
            i_product = 37'd22;
            i_sum = 37'd25;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_is_under_calculation, 1'b1);
            `CHECK_EQUAL(o_result_ready, 1'b0);
            `CHECK_EQUAL(d_stage, 2'd0);
            `CHECK_EQUAL(o_multipler, 16'd11);
            `CHECK_EQUAL(o_multiplicand, 37'd2);
            `CHECK_EQUAL(o_addend2, 37'd3);

            @(negedge i_sys_clock);
            displayAll();
            i_product = 37'd275;
            i_sum = 37'd280;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_is_under_calculation, 1'b1);
            `CHECK_EQUAL(o_result_ready, 1'b0);
            `CHECK_EQUAL(d_stage, 2'd1);
            `CHECK_EQUAL(o_multipler, 16'd11);
            `CHECK_EQUAL(o_multiplicand, 37'd25);
            `CHECK_EQUAL(o_addend2, 37'd5);

            @(negedge i_sys_clock);
            displayAll();
            i_product = 37'd3080;
            i_sum = 37'd3087;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_is_under_calculation, 1'b1);
            `CHECK_EQUAL(o_result_ready, 1'b0);
            `CHECK_EQUAL(d_stage, 2'd2);
            `CHECK_EQUAL(o_multipler, 16'd11);
            `CHECK_EQUAL(o_multiplicand, 37'd280);
            `CHECK_EQUAL(o_addend2, 37'd7);

            @(negedge i_sys_clock);
            displayAll();

            @(posedge i_sys_clock);
            `CHECK_EQUAL(d_is_under_calculation, 1'b0);
            `CHECK_EQUAL(o_result_ready, 1'b1);
            `CHECK_EQUAL(d_stage, 2'd3);
            `CHECK_EQUAL(o_result, 37'd3087);

            @(posedge i_sys_clock);
            `CHECK_EQUAL(d_is_under_calculation, 1'b0);
            `CHECK_EQUAL(o_result_ready, 1'b0);
            `CHECK_EQUAL(d_stage, 2'd3);

        end
    end

    Pipelined_3rd_Degree_Polynomial_Calculator test_instance (
        .i_sys_clock(i_sys_clock),
        .i_data_ready(i_data_ready),
        .i_unsigned_t(i_unsigned_t),
        .i_a3(i_a3),
        .i_a2(i_a2),
        .i_a1(i_a1),
        .i_a0(i_a0),
        .o_result_ready(o_result_ready),
        .o_result(o_result),

        .o_multipler(o_multipler),
        .o_multiplicand(o_multiplicand),
        .i_product(i_product),

        .o_addend1(o_addend1),
        .o_addend2(o_addend2),
        .i_sum(i_sum),

        .d_is_under_calculation(d_is_under_calculation),
        .d_stage(d_stage)
    );

endmodule

