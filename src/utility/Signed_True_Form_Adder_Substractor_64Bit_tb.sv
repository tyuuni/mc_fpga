`include "vunit_defines.svh"

`timescale 1ns / 10 ps

module tb_Signed_True_Form_Adder_Substractor_64bit;
    reg [64:0] i_a;
    reg [64:0] i_b;
    reg i_is_adding;
    wire [64:0] o_result;

    task displayAll();
        $display("is adding: %b, ab: %17x %17x -> %17x",
            i_is_adding, i_a, i_b, o_result);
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
            `CHECK_EQUAL(o_result, 65'h10000000000000000);
        end

        `TEST_CASE("-0 plus -0") begin
            i_a = 65'h10000000000000000;
            i_b = 65'h10000000000000000;
            i_is_adding = 1'b1;

            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000000);
        end

        `TEST_CASE("-0 substract 0") begin
            i_a = 65'h10000000000000000;
            i_b = 65'h00000000000000000;
            i_is_adding = 1'b0;

            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000000);
        end

        `TEST_CASE("-0 substract -0") begin
            i_a = 65'h10000000000000000;
            i_b = 65'h10000000000000000;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000000);
        end

        `TEST_CASE("0 plus 0") begin
            i_a = 65'h0000000000000000;
            i_b = 65'h0000000000000000;
            i_is_adding = 1'b1;

            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000000);
        end

        `TEST_CASE("0 plus -0") begin
            i_a = 65'h0000000000000000;
            i_b = 65'h10000000000000000;
            i_is_adding = 1'b1;

            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000000);
        end

        `TEST_CASE("0 substract 0") begin
            i_a = 65'h00000000000000000;
            i_b = 65'h00000000000000000;
            i_is_adding = 1'b0;

            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000000);
        end

        `TEST_CASE("0 substract -0") begin
            i_a = 65'h00000000000000000;
            i_b = 65'h10000000000000000;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000000);
        end

        `TEST_CASE("1 plus 2") begin
            i_a = 65'h0000000000000001;
            i_b = 65'h0000000000000002;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000003);
        end

        `TEST_CASE("1 plus -2") begin
            i_a = 65'h0000000000000001;
            i_b = 65'h10000000000000002;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000001);
        end

        `TEST_CASE("1 plus -1") begin
            i_a = 65'h0000000000000001;
            i_b = 65'h10000000000000001;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000000);
        end

        `TEST_CASE("1 substract -2") begin
            i_a = 65'h00000000000000001;
            i_b = 65'h10000000000000002;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000003);
        end

        `TEST_CASE("1 substract 3") begin
            i_a = 65'h00000000000000001;
            i_b = 65'h00000000000000003;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000002);
        end

        `TEST_CASE("-2 plus 1") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h00000000000000001;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000001);
        end

        `TEST_CASE("-2 plus 2") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h00000000000000002;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000000);
        end

        `TEST_CASE("-2 plus 3") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h00000000000000003;
            i_is_adding = 1'b1;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000001);
        end

        `TEST_CASE("-2 substract 1") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h00000000000000001;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000003);
        end

        `TEST_CASE("-2 substract -2") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h10000000000000002;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h10000000000000000);
        end

        `TEST_CASE("-2 substract -3") begin
            i_a = 65'h10000000000000002;
            i_b = 65'h10000000000000003;
            i_is_adding = 1'b0;
            #10
            displayAll();
            `CHECK_EQUAL(o_result, 65'h00000000000000001);
        end

    end

    Signed_True_Form_Adder_Substractor_64Bit test_instance (
        .i_is_adding(i_is_adding),
        .i_a(i_a),
        .i_b(i_b),
        .o_result(o_result)
    );
endmodule
