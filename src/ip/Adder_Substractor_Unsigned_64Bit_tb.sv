`include "vunit_defines.svh"

`timescale 1 ns / 1 ns

// 本单元测试用来确保ip核特性是所需的
module tb_Adder_Substractor_Unsigned_64Bit;
    reg [63:0] DataA;
    reg [63:0] DataB;
    reg Add_Sub;
    wire [63:0] Result;
    localparam ADD = 1'b1;

    task displayAll();
        $display("%b %16x %16x %16x", Add_Sub, DataA, DataB, Result);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            DataA = 0;
            DataB = 0;
            Add_Sub = 0;
        end

        `TEST_CASE("1 minus 1") begin
            DataA = 64'd1;
            DataB = 64'd1;
            Add_Sub = ~ADD;

            #10
            displayAll();
            `CHECK_EQUAL(Result, 64'd0);
        end

        `TEST_CASE("2 minus 1") begin
            DataA = 64'd2;
            DataB = 64'd1;
            Add_Sub = ~ADD;

            #10
            displayAll();
            `CHECK_EQUAL(Result, 64'd1);
        end

        `TEST_CASE("0 minus 1") begin
            DataA = 64'd0;
            DataB = 64'd1;
            Add_Sub = ~ADD;

            #10
            displayAll();
            `CHECK_EQUAL(Result, 64'hffffffffffffffff);
        end

        `TEST_CASE("1 plus 3") begin
            DataA = 64'd1;
            DataB = 64'd3;
            Add_Sub = ADD;
            #10
            displayAll();
            `CHECK_EQUAL(Result, 64'd4);
        end

        `TEST_CASE("0x800000001 plus 0x7ffffffff") begin
            DataA = 64'h8000000000000001;
            DataB = 64'h7fffffffffffffff;
            Add_Sub = ADD;
            #10
            displayAll();
            `CHECK_EQUAL(Result, 64'd0);
        end

    end

    Adder_Substractor_Unsigned_64Bit test_instance (
        .DataA(DataA),
        .DataB(DataB),
        .Add_Sub(Add_Sub),
        .Result(Result)
    );
endmodule