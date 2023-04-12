`include "vunit_defines.svh"

`timescale 1ns / 10 ps

module tb_Signed_True_Form_Adder_Substractor_64bit;
    reg [64:0] i_a;
    reg [64:0] i_b;
    reg i_is_adding;
    wire [63:0] o_a;
    wire [63:0] o_b;
    wire o_is_adding;
    wire o_sign;

    task displayAll();
        $display("is adding: %b -> %b, ab: %17x %17x -> %17x %17x, sign: %b",
            i_is_adding, o_is_adding, i_a, i_b, o_a, o_b, o_sign);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_a = 0;
            i_b = 0;
            i_is_adding = 0;
        end

        `TEST_CASE("-0 plus 0") begin
            i_a = 65'h10000000000000000;
            i_b = 65'h00000000000000000;
            i_is_adding = 1'b1;

            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000000);
            `CHECK_EQUAL(o_b, 64'h0000000000000000);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("-0 plus -0") begin
            i_a = 65'h10000000000000000;
            i_b = 65'h10000000000000000;
            i_is_adding = 1'b1;

            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b1);
            `CHECK_EQUAL(o_a, 64'h0000000000000000);
            `CHECK_EQUAL(o_b, 64'h0000000000000000);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("-0 subtract 0") begin
            i_a = 65'h10000000000000000;
            i_b = 65'h00000000000000000;
            i_is_adding = 1'b0;

            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b1);
            `CHECK_EQUAL(o_a, 64'h0000000000000000);
            `CHECK_EQUAL(o_b, 64'h0000000000000000);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

        `TEST_CASE("-0 subtract -0") begin
            i_a = 65'h10000000000000000;
            i_b = 65'h10000000000000000;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000000);
            `CHECK_EQUAL(o_b, 64'h0000000000000000);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("0 plus 0") begin
            i_a = 65'h0000000000000000;
            i_b = 65'h0000000000000000;
            i_is_adding = 1'b1;

            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b1);
            `CHECK_EQUAL(o_a, 64'h0000000000000000);
            `CHECK_EQUAL(o_b, 64'h0000000000000000);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

        `TEST_CASE("0 plus -0") begin
            i_a = 65'h0000000000000000;
            i_b = 65'h10000000000000000;
            i_is_adding = 1'b1;

            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000000);
            `CHECK_EQUAL(o_b, 64'h0000000000000000);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

        `TEST_CASE("0 subtract 0") begin
            i_a = 65'h00000000000000000;
            i_b = 65'h00000000000000000;
            i_is_adding = 1'b0;

            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000000);
            `CHECK_EQUAL(o_b, 64'h0000000000000000);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

        `TEST_CASE("0 subtract -0") begin
            i_a = 65'h00000000000000000;
            i_b = 65'h10000000000000000;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b1);
            `CHECK_EQUAL(o_a, 64'h0000000000000000);
            `CHECK_EQUAL(o_b, 64'h0000000000000000);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("1 plus 2") begin
            i_a = 65'h0000000000000001;
            i_b = 65'h0000000000000002;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b1);
            `CHECK_EQUAL(o_a, 64'h0000000000000001);
            `CHECK_EQUAL(o_b, 64'h0000000000000002);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

        `TEST_CASE("1 plus -2") begin
            i_a = 65'h0000000000000001;
            i_b = 65'h10000000000000002;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000002);
            `CHECK_EQUAL(o_b, 64'h0000000000000001);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("1 plus -1") begin
            i_a = 65'h0000000000000001;
            i_b = 65'h10000000000000001;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000001);
            `CHECK_EQUAL(o_b, 64'h0000000000000001);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

        `TEST_CASE("1 subtract -2") begin
            i_a = 65'h00000000000000001;
            i_b = 65'h10000000000000002;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b1);
            `CHECK_EQUAL(o_a, 64'h0000000000000001);
            `CHECK_EQUAL(o_b, 64'h0000000000000002);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

        `TEST_CASE("1 subtract 3") begin
            i_a = 65'h00000000000000001;
            i_b = 65'h00000000000000003;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000003);
            `CHECK_EQUAL(o_b, 64'h0000000000000001);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("-2 plus 1") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h00000000000000001;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000002);
            `CHECK_EQUAL(o_b, 64'h0000000000000001);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("-2 plus 2") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h00000000000000002;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000002);
            `CHECK_EQUAL(o_b, 64'h0000000000000002);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("-2 plus 3") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h00000000000000003;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000003);
            `CHECK_EQUAL(o_b, 64'h0000000000000002);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

        `TEST_CASE("-2 subtract 1") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h00000000000000001;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b1);
            `CHECK_EQUAL(o_a, 64'h0000000000000002);
            `CHECK_EQUAL(o_b, 64'h0000000000000001);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("-2 subtract -2") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h10000000000000002;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000002);
            `CHECK_EQUAL(o_b, 64'h0000000000000002);
            `CHECK_EQUAL(o_sign, 1'b1);
        end

        `TEST_CASE("-2 subtract -3") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h10000000000000003;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_is_adding, 1'b0);
            `CHECK_EQUAL(o_a, 64'h0000000000000003);
            `CHECK_EQUAL(o_b, 64'h0000000000000002);
            `CHECK_EQUAL(o_sign, 1'b0);
        end

    end

    Sign_Handler_64bit test_instance (
        .i_is_adding(i_is_adding),
        .i_a(i_a),
        .i_b(i_b),
        .o_a(o_a),
        .o_b(o_b),
        .o_is_adding(o_is_adding),
        .o_sign(o_sign)
    );
endmodule
