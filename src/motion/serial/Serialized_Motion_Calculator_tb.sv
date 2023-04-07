
`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_Serialized_Motion_Calculator;
    localparam integer clk_period_ns = 10;

    reg i_sys_clock;
    reg [15:0] i_unsigned_t;

    reg [35:0] i_is_3rd_degree_polynomial;
    reg [35:0] i_3rd_degree_polynomial_a3;
    reg [35:0] i_3rd_degree_polynomial_a2;
    reg [35:0] i_3rd_degree_polynomial_a1;
    reg [35:0] i_3rd_degree_polynomial_a0;

    wire [35:0] o_multipler;
    wire [35:0] o_multiplicand;
    reg [71:0] i_product;

    wire [35:0] o_addend1;
    wire [35:0] o_addend2;
    reg [35:0] i_sum;

    wire o_position_ready;
    wire [35:0] o_position_bits;

    always #(clk_period_ns / 2) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("time %d: clock: %b, done: %b, pos: %d",
            $time, i_sys_clock, o_position_ready, o_position_bits);

    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 1'b0;
            i_product = 72'd0;
            i_sum = 36'd0;
            i_is_3rd_degree_polynomial = 0;
            i_3rd_degree_polynomial_a3 = 0;
            i_3rd_degree_polynomial_a2 = 0;
            i_3rd_degree_polynomial_a1 = 0;
            i_3rd_degree_polynomial_a0 = 0;
        end

        `TEST_CASE("should calculate polynomial correctly") begin
            @(negedge i_sys_clock);
            i_is_3rd_degree_polynomial = 1'b1;
            @(posedge i_sys_clock);
            displayAll();
            @(negedge i_sys_clock);
            i_is_3rd_degree_polynomial = 1'b0;
            i_product = 72'd2;
            i_sum = 36'd3;
            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_position_ready, 1'b0);
            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_position_ready, 1'b0);
            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_position_ready, 1'b0);
            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_position_ready, 1'b1);
            `CHECK_EQUAL(o_position_bits, 36'd3);
            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_position_ready, 1'b0);
        end
    end

    Serialized_Motion_Calculator test_instance (
        .i_sys_clock(i_sys_clock),
        .i_unsigned_t(i_unsigned_t),
        .i_is_3rd_degree_polynomial(i_is_3rd_degree_polynomial),
        .i_3rd_degree_polynomial_a3(i_3rd_degree_polynomial_a3),
        .i_3rd_degree_polynomial_a2(i_3rd_degree_polynomial_a2),
        .i_3rd_degree_polynomial_a1(i_3rd_degree_polynomial_a1),
        .i_3rd_degree_polynomial_a0(i_3rd_degree_polynomial_a0),

        .o_multipler(o_multipler),
        .o_multiplicand(o_multiplicand),
        .i_product(i_product),

        .o_addend1(o_addend1),
        .o_addend2(o_addend2),
        .i_sum(i_sum),

        .o_position_ready(o_position_ready),
        .o_position_bits(o_position_bits)
    );

endmodule

