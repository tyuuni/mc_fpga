`include "vunit_defines.svh"

`timescale 1ns / 1ps

module tb_Signed_True_Form_Subtractor_N_Bits_Keeping_Sign_Of_B;
    reg [3:0] i_a;
    reg [3:0] i_b;
    wire [3:0] o_diff;

    task displayAll();
        $display("i_a: %4b, i_b: %4b, o_diff: %4b",
            i_a, i_b, o_diff);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_a = 0;
            i_b = 0;
        end

        `TEST_CASE("-0 subtract 0") begin
            i_a = 4'b1000;
            i_b = 4'b0000;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b0000);
        end

        `TEST_CASE("-0 subtract -0") begin
            i_a = 4'b1000;
            i_b = 4'b1000;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b1000);
        end

        `TEST_CASE("0 subtract 0") begin
            i_a = 4'b0000;
            i_b = 4'b0000;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b0000);
        end

        `TEST_CASE("0 subtract -0") begin
            i_a = 4'b0000;
            i_b = 4'b1000;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b1000);
        end

        `TEST_CASE("1 subtract -2") begin
            i_a = 4'b0001;
            i_b = 4'b1010;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b0011);
        end

        `TEST_CASE("1 subtract 3") begin
            i_a = 4'b0001;
            i_b = 4'b0011;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b1010);
        end

        `TEST_CASE("-2 subtract 1") begin
            i_a = 4'b1010;
            i_b = 4'b0001;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b1011);
        end

        `TEST_CASE("-2 subtract -2") begin
            i_a = 4'b1010;
            i_b = 4'b1010;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b1000);
        end

        `TEST_CASE("-2 subtract -3") begin
            i_a = 4'b1010;
            i_b = 4'b1011;

            #10
            displayAll();
            `CHECK_EQUAL(o_diff, 4'b0001);
        end

    end

    Signed_True_Form_Subtractor_N_Bits_Keeping_Sign_Of_B #(.N(4)) test_instance (
        .i_a(i_a),
        .i_b(i_b),
        .o_diff(o_diff)
    );
endmodule

